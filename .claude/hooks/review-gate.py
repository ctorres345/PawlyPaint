#!/usr/bin/env python3
"""Gate PR creation behind a recorded review.

Hook mode (default): PreToolUse hook. Reads the hook JSON on stdin and, only for
`gh pr create` or a create-pull-request MCP tool, exits 2 (blocking) unless a review
marker matches the code being submitted. Every other call exits 0, and so does a create run
outside a git repo. An error while checking a create blocks.

Detection lives in pr_create_parser.py next to this file (its docstring has the known limits). The default-branch
rule lives in git_refs.py next to it, shared with tier.py.
If that module is missing, any command mentioning `gh` and `pr` blocks.

Body check (NFX-85): once the review check passes, a create also needs a `Review-Gate: <HEAD tree>` line in
its PR body (--body, -b, --body-file, -F, a heredoc inside --body "$(cat <<EOF ...)", or the `body` field
of a create-PR MCP tool). No body, --fill, a stale hash, a body built at run time or a file without the line
blocks, and the message prints the exact lines to paste (the output of `attest`) and, when the repo has one,
the path of its PR template (NFX-135).

Branch check (NFX-119): the branch must be named <prefix>/<JIRA-KEY> (for example cesar/MOB-23). The prefix is
`[branch] prefix` in ~/.config/nousfx/local.toml (the file sync reads; home from the user record, USERPROFILE on
Windows; sync's --state-home is ignored). With no usable prefix (no file, unreadable, invalid, or no tomllib before
Python 3.11) only the shape counts: lowercase letters, digits and dashes, a slash, a Jira key. A broken config never
blocks. If the user approves another name for this PR, `review-gate.py --allow-branch "reason"` records an
exception for the current branch (stored in the git dir, never committed).
`check-branch NAME` (CI) checks the shape only: exit 0 when NAME fits, 1 with the expected form when it does not.

Check mode: `review-gate.py check --cwd DIR --command "gh pr create"` asks the same question without
a hook payload (pre-push hook, CI, other tools). Exit 0 allows, 2 blocks, and bad input blocks.
The hook above parses its payload and calls the same evaluate() function.

Attest mode: `review-gate.py attest` prints `Review-Gate: <tree>` (with ` skipped: <reason>` for a skip)
when a valid mark covers the current code, else exits 2. A clean mark for older code carries to HEAD (NFX-302) when
every commit since it is a clean merge of the base branch --mark recorded (`--mark --base BRANCH`, default the
default branch), the PR diff is the same and the check passes on the new tree; see carry_over.
`verify-attestation --tree H --text-file F` (CI) exits 0 when F holds that line for tree H. An honor-system claim, see docs/review-gate.md.
`verify-tier --tier-json J --text-file F --author-association A` (CI, NFX-70) exits 2 when a `Review-Tier:` line
in F is below the tier in J (tier.py's JSON for the PR diff). Overrides count only for OWNER or MEMBER (NFX-95).
`check-commits BRANCH --base REF` (CI, NFX-86) exits 1 when a non-merge commit in REF..HEAD does not name the
branch's Jira key in its subject. The Claude hook also warns (never blocks) on a literal `git commit -m` subject.

`--repo-copy PATH` (the project's cloud fallback hook, NFX-107) runs this gate from the default branch's copy and blocks a PR
create when the repo's gate or parser at PATH differs from this one. A branch cannot pass itself by editing its copy.

Marker mode: `review-gate.py marker` (NFX-155) prints the sha256 of the marker file (`git rev-parse --git-path
claude-review-ok`) or `absent`, and only reads it. Around an implementer run the main session compares it, since
auto mode denies hashing the marker by hand. Exit 2 outside a git repo or when the marker cannot be read.

Mark mode: `review-gate.py --mark --findings N` or `--mark --skip "reason"` records that a
review ran for the current working tree. /review-loop runs it as its last step.
`--tier 0-3 [--reasons "..."]` (from the review loop's tier.py) is stored too; `attest` then prints a separate
`Review-Tier: N (reasons)` line after the `Review-Gate:` line. `--mark` runs tier.py (next to this hook's
skills folder) and refuses a --tier below the computed one unless `--tier-override "<reason>"` is given, which
`attest` then prints. A missing or failing tier.py counts as Tier 2. Only `--mark` reads the tier, never `check`.
Open findings above 0 keep the PR blocked unless a --skip reason was recorded.
`--mark --findings` also runs the project's check command (`[check] command` in .nousfx/project.toml, read
from the default branch, so a branch cannot weaken it) and refuses the mark when it fails, times out,
changes files, or is not configured. `--skip` runs no check.

Run-check mode: `review-gate.py run-check --ref REF` (CI) reads the check command from REF only and runs it
in the current checkout. Exit 0 when the command passes, 2 otherwise.
`run-check --stamp` (local, NFX-97) runs the check `--mark` would run and, when it passes without changing the
tree, writes a pass stamp signed with a key in the git dir. A `--mark --findings` on the same tree, branch, command
and source uses the stamp instead of running the check again, and deletes it.

The marker is keyed on a git tree hash of the working tree (tracked + untracked files,
.gitignore respected), so it survives committing but not further edits. It lives in the
git dir, so it is never committed and is per-worktree.
"""
import collections
import contextlib
import hashlib
import hmac
import json
import os
import re
import secrets
import shutil
import stat
import subprocess
import sys
import tempfile
import time

SCRIPT = os.path.abspath(__file__).replace("\\", "/")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # found even under python3 -P
sys.dont_write_bytecode = True  # a __pycache__ in a project's .claude/hooks would change the tree hash
try:
    import pr_create_parser
    from pr_create_parser import (API, CD_MENTION, HIDDEN, count_creates, create_calls, mentions_api_create,
                                  mentions_create, pr_body)
    PARSER_ERROR = None
except Exception as e:  # missing or broken: a crash exits 1, which lets the call through
    PARSER_ERROR, pr_create_parser = e, None

try:
    import tomllib
except ImportError:  # Python < 3.11
    tomllib = None

CHECK_FILE = ".nousfx/project.toml"
CHECK_TIMEOUT = 1800
CHECK_LOG = "claude-review-check.log"
STAMP_FILE = "claude-review-check-pass"  # in the git dir, written only by `run-check --stamp` (NFX-97)
PROOF_STAMP_FILE = "claude-proof-pass"  # in the git dir, written only by prove.py (NFX-105); the gate never reads it
TESTFAIL_STAMP_FILE = "claude-testfail-pass"  # in the git dir, written only by testfail.py (NFX-190); the gate never reads it
STAMP_KEY = "claude-review-stamp-key"
GIT_ENV_VARS = ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR")

BRANCH_KEY = r"[A-Z][A-Z0-9]+-\d+"
PREFIX_VALID = re.compile(r"[a-z0-9][a-z0-9-]*")  # fullmatch; the rule sync enforces (nousfx_prefix.VALID)
MCP_PR_CREATE = re.compile(r"create_pull_request", re.I)
GIT_REPO_VARS = re.compile(r"\bGIT_(?:DIR|WORK_TREE)\b", re.I)

TIER_TOO_LOW = """\
Nothing recorded: --tier {tier} is below the computed Tier {computed} ({why}).
Record the computed tier or a higher one. A lower tier is the user's call: ask the user. Do not record an
override yourself."""

BLOCK = """\
Blocked: no review recorded for this code. Before opening a PR:
- Run the review now by invoking the `review-loop` skill (Skill tool); do not ask the user to type
  it. In unattended or /goal runs, do the same steps by hand: /simplify, then the reviewer agent and round cap
  that `review-loop` names for the tier (give it the ticket and the scope, no builder summary), fixing real high findings and real med findings at confidence 60 or more and showing test results.
- If the change touches auth, migrations, concurrency, or a public API, offer the
  `reviewer-deep` agent (ask first).
- When done, record it: python3 "{script}" --mark --findings <open high count + open med at 60 or more> --tier <0-3> --reasons "<tier reasons>"
  The mark refuses a --tier below what tier.py computes. A lower tier is the user's call: ask the user.
- Skipping is the user's call: ask the user. Do not record a skip yourself.
Editing code after the review invalidates the marker; re-run on the final diff."""

FINDINGS_BLOCK = """\
Blocked: the recorded review has {count} open high or med (confidence 60+) finding(s).
- Fix them and run the `review-loop` skill again. When none are open, it records: python3 "{script}" --mark --findings 0
- Skipping is the user's call: ask the user. Do not record a skip yourself.
"""

NO_CHECK = """\
Nothing recorded: this repo has no check command, so the gate cannot run the tests itself.
- Add it to {file} and commit it to the default branch:
    [check]
    command = "<your test command, for example ./gradlew test, flutter test or npm test>"
  (the `project-setup` skill can propose one). The command is read from the default branch, so the PR that adds it is marked with the working-tree copy and later PRs with the merged one.
- Skipping is the user's call: ask the user. Do not record a skip yourself.
"""

CHECK_FAILED = """\
Nothing recorded: the check command `{command}` {why}. Log: {log}
Fix the cause and run --mark again. Last lines:
{tail}
"""

MARK_BRANCH_BLOCK = """\
Blocked: the review mark was recorded on branch "{marked}", not "{branch}". A mark covers only the branch
it was recorded on, even when the code is the same (a new branch cut from a merged one). Commit this
branch's change and run the `review-loop` skill here so it records a new mark (also after a rename).
On a push, the local and the remote branch names must be the same.
"""

DETACHED_BLOCK = """\
Blocked: HEAD is detached, and a review mark covers only the branch it was recorded on.
Check out the branch, run the `review-loop` skill there if it has no mark yet, then try again.
"""

MARK_NO_BRANCH_BLOCK = """\
Blocked: the review mark has no branch (it was recorded before the gate stored one), so it cannot show
which branch was reviewed. Run the `review-loop` skill again so it records a new mark.
"""

CHECK_MISSING_BLOCK = """\
Blocked: the recorded review has no passing check result (it was recorded before the gate ran checks, or
the check did not pass). Run the `review-loop` skill again so it records the mark with the check.
"""

GIT_VARS_BLOCK = """\
Blocked: this PR create sets GIT_DIR or GIT_WORK_TREE, which can point gh at another repo than the one the
gate checked. Run `gh pr create` from the repo, without those variables.
"""

MCP_OUTSIDE_BLOCK = """\
Blocked: a create-PR tool was called from a folder that is not a git repo, so the gate cannot check any
review. Open the repo as the workspace and try again.
"""

CD_BLOCK = """\
Blocked: `gh pr create` runs after a `cd` whose target cannot be worked out from the command,
so the gate cannot tell which repo to check. Run it from the repo, or `cd` to a literal path.
"""

ERROR_BLOCK = """\
Blocked: the review gate could not check this repo: {error}
Fix the problem and try again.
- Skipping is the user's call: ask the user. Do not record a skip yourself.
"""

PAYLOAD_BLOCK = """\
Blocked: the review gate could not read this tool call ({error}), and the tool can open a PR.
Run the command again as a plain string.
"""

API_BLOCK = """\
Blocked: this command creates a PR through the GitHub API (`gh api`, `curl` or `wget` to
`repos/<owner>/<repo>/pulls`, or a `createPullRequest` mutation). The gate cannot check a PR made that way.
- Open it with `gh pr create --body-file FILE`, with the lines `review-gate.py attest` prints in the body.
- Only reading? `gh api` sends -f/-F fields as a POST: add `--method GET`. For curl or wget, drop the data flags.
"""

DEFAULT_BUDGET = 25  # seconds, when the hook command has no --budget: an old hook config allows 30
TIMED_OUT = "gate timed out; retry or review at Tier 3"
DEADLINE = None  # time.monotonic() by which a hook run must answer; None outside one (no budget)
TREES = None  # during evaluate(): each folder's worktree_tree and head_tree, computed once


class GateTimeout(Exception):
    """The gate ran out of its budget. Not a RuntimeError, so no caller reads it as git's answer."""


def budget(argv):
    """Seconds from `--budget N`, or DEFAULT_BUDGET when it is missing or not a positive number."""
    try:
        value = float(option(argv, "--budget"))
    except (TypeError, ValueError):
        return DEFAULT_BUDGET
    return value if 0 < value < float("inf") else DEFAULT_BUDGET


def start_budget(seconds):
    """From now on, every git call (here and in the parser) must finish within seconds in total."""
    global DEADLINE
    DEADLINE = time.monotonic() + seconds
    if pr_create_parser is not None:
        pr_create_parser.DEADLINE = DEADLINE


def once(fn, cwd):
    """fn(cwd) (worktree_tree or head_tree), computed once per evaluate(): hashing a big tree is slow."""
    if TREES is None:
        return fn(cwd)
    key = (fn, os.path.realpath(cwd))
    if key not in TREES:
        TREES[key] = fn(cwd)
    return TREES[key]

PARSER_BLOCK = """\
Blocked: the review gate cannot load pr_create_parser.py next to {script}: {error}
Until it loads, every command mentioning `gh` and `pr` is blocked, and --mark --skip does not help.
Reinstall the gate and its parser together (re-run the sync: ./install.sh, or scripts/nousfx_sync.py).
"""

BRANCH_BLOCK = """\
Blocked: branch "{branch}" is not named {prefix}/<JIRA-KEY> (for example {prefix}/MOB-23).
- Create or find the Jira ticket, then rename the branch: git branch -m {prefix}/<KEY>
  (rename only an unpushed branch, or ask the user first). A rename leaves the review mark on the old name,
  so run the `review-loop` skill again after it.
- Another name for this PR is the user's call: ask the user. Do not record an exception yourself.
"""


def git(args, cwd, env=None, strip=True, data=None):
    """git's stdout (stripped unless strip=False, for `-z` output whose first path may start with a space).
    data: bytes for stdin; stdout then comes back as unstripped bytes, so no path is decoded.
    RuntimeError when git fails, GateTimeout when it does not answer in time."""
    timeout = 30
    if DEADLINE is not None:
        timeout = min(30, DEADLINE - time.monotonic())
        if timeout <= 0:
            raise GateTimeout(TIMED_OUT)
    try:
        r = subprocess.run(["git", *args], cwd=cwd, env=env, capture_output=True,
                           text=data is None, input=data, timeout=timeout)
    except subprocess.TimeoutExpired:
        raise GateTimeout(TIMED_OUT) from None
    if r.returncode != 0:
        raise RuntimeError((r.stderr if data is None else r.stderr.decode("utf-8", "replace")).strip())
    if data is not None:
        return r.stdout
    return r.stdout.strip() if strip else r.stdout


def git_path(name, cwd):
    return os.path.abspath(os.path.join(cwd, git(["rev-parse", "--git-path", name], cwd)))


def marker_hash(cwd):
    """`marker` (NFX-155): print the marker's sha256 or `absent`. Read-only: never writes, touches or removes it."""
    try:
        path = git_path("claude-review-ok", cwd)
    except (RuntimeError, OSError):
        print("marker: not inside a git repository.", file=sys.stderr)
        return 2
    try:
        with open(path, "rb") as f:
            print(hashlib.sha256(f.read()).hexdigest())
    except FileNotFoundError:
        print("absent")
    except OSError as e:
        print(f"marker: cannot read {path} ({type(e).__name__}).", file=sys.stderr)
        return 2
    return 0


def current_branch(cwd):
    """The checked-out branch name, exactly as the pre-push hook names it (refs/heads/ stripped, never the
    `heads/x` form rev-parse gives when a tag shares the name). "HEAD" when detached. Works on an unborn branch."""
    try:
        ref = git(["symbolic-ref", "-q", "HEAD"], cwd)
    except RuntimeError as e:
        if str(e):
            raise  # a real git failure, not a detached HEAD
        return "HEAD"  # -q: exit 1 with no message means detached
    return ref[len("refs/heads/"):] if ref.startswith("refs/heads/") else "HEAD"


def worktree_tree(cwd):
    """Tree hash of the working tree from a fresh temporary index (real one untouched). A copy of the real index
    keeps its stat data, and a same-size edit right after a commit can look unchanged there (NFX-198). So the
    temporary index gets the real index's entries (path, mode, blob, stage) without stat data, and add -A hashes
    every file again. Tracked stays what the real index says: files that match .gitignore, `git add -f` and
    `git rm --cached` count as staged, on an unborn branch too. The one copy (NFX-207): testfail.py, prove.py and
    Via's via_run.py load this file and call it, so every recorded tree is the one the gate computes."""
    folder = tempfile.mkdtemp(prefix="review-gate-index-")  # private (0700): nobody can plant an index in it
    try:
        env = {**os.environ, "GIT_INDEX_FILE": os.path.join(folder, "index")}
        top = git(["rev-parse", "--show-toplevel"], cwd)  # ls-files in a subfolder lists only that folder
        # each record: "<tag> <mode> <blob> <stage>\t<path>"; the tag is S for skip-worktree, lowercase for
        # assume-unchanged. --index-info drops both bits, and without them add -A would take the local edits they
        # keep out of every commit, so they are set again.
        records = [r for r in git(["ls-files", "--stage", "-v", "-z"], top, data=b"").split(b"\0") if r]
        git(["update-index", "-z", "--index-info"], top, env, data=b"".join(r[2:] + b"\0" for r in records))
        hidden = {"--skip-worktree": [], "--assume-unchanged": []}
        for r in records:
            path = r.split(b"\t", 1)[1]
            if r[:1].upper() == b"S":
                hidden["--skip-worktree"].append(path)
            if r[:1].islower():
                hidden["--assume-unchanged"].append(path)
        for flag, paths in hidden.items():
            if paths:
                git(["update-index", "-z", flag, "--stdin"], top, env, data=b"\0".join(paths) + b"\0")
        git(["add", "-A"], top, env)
        return git(["write-tree"], top, env)
    finally:
        shutil.rmtree(folder, ignore_errors=True)  # with the lock git leaves when the budget kills it mid-add


def head_tree(cwd):
    try:
        return git(["rev-parse", "HEAD^{tree}"], cwd)
    except RuntimeError:
        return None


def parse_check(text):
    """The `[check]` table of a project.toml text as {command, timeout}, or None when there is no command."""
    if tomllib is None:
        raise RuntimeError("Python 3.11+ is needed to read " + CHECK_FILE)
    table = tomllib.loads(text).get("check")
    if not isinstance(table, dict):
        return None
    command, timeout = table.get("command"), table.get("timeout", CHECK_TIMEOUT)
    if not isinstance(command, str) or not command.strip():
        return None
    if isinstance(timeout, bool) or not isinstance(timeout, int) or timeout <= 0:
        raise ValueError("[check] timeout must be a positive number of seconds")
    return {"command": command.strip(), "timeout": timeout}


def exists_at(cwd, ref, path):
    """True when `path` exists in the commit `ref`. Any other git failure raises, so it cannot read as 'absent'."""
    if ref.startswith("-"):
        raise RuntimeError(f"not a ref: {ref}")
    try:
        git(["cat-file", "-e", f"{ref}:{path}"], cwd, {**os.environ, "LC_ALL": "C"})
        return True
    except RuntimeError as e:
        if "does not exist" in str(e) or "exists on disk, but not in" in str(e) or "Not a valid object name" in str(e):
            return False
        raise


def load_check(cwd, ref=None):
    """The check from CHECK_FILE at `ref`, or from the working tree when ref is None. None when absent."""
    if ref:
        if ref.startswith("-"):
            raise RuntimeError(f"not a ref: {ref}")
        try:
            text = git(["show", f"{ref}:{CHECK_FILE}"], cwd)
        except RuntimeError:
            return None
    else:
        try:
            with open(os.path.join(git(["rev-parse", "--show-toplevel"], cwd), CHECK_FILE), encoding="utf-8") as f:
                text = f.read()
        except FileNotFoundError:
            return None
    check = parse_check(text)
    if check:
        check["source"] = ref or "working tree"
    return check


TASKKILL_FAILED = ("; taskkill failed or is missing, so only the shell was stopped and its child processes "
                   "may still run")


def stop_tree(proc, posix):
    """Stop a timed-out check and its children, not just the shell (NFX-115). POSIX kills the process group;
    Windows runs `taskkill /T /F`. Returns a note for the failure message: "" or TASKKILL_FAILED when only
    the shell could be killed."""
    if posix:
        try:
            os.killpg(proc.pid, 9)
        except OSError:
            proc.kill()
        return ""
    try:
        done = subprocess.run(["taskkill", "/T", "/F", "/PID", str(proc.pid)], stdin=subprocess.DEVNULL,
                              capture_output=True, timeout=30)
        if done.returncode == 0:
            return ""
    except (OSError, subprocess.SubprocessError):
        pass
    proc.kill()
    return TASKKILL_FAILED


def suite_slot_hold():
    """The suite slot from the review-loop skill next to this gate (NFX-217), else no limit with a note (CI and the
    cloud copy have no skill folder). Loaded only here, so the hook path never runs it (see trusted_check)."""
    for me in dict.fromkeys((os.path.abspath(__file__), os.path.realpath(__file__))):
        path = os.path.join(os.path.dirname(me), "..", "skills", "review-loop", "scripts", "suite_slot.py")
        if not os.path.isfile(path):
            continue
        try:
            import importlib.util
            spec = importlib.util.spec_from_file_location("suite_slot_for_gate", path)
            module = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(module)
            return module.hold()
        except Exception as e:
            print(f"note: no suite slot limit: cannot load {os.path.normpath(path)} ({e})", file=sys.stderr)
            return contextlib.nullcontext()
    print("note: no suite slot limit: no review-loop skill folder next to this gate", file=sys.stderr)
    return contextlib.nullcontext()


def run_check(cwd, check, log_path=None):
    """Run the check command at the repo top level. Returns (ok, why). Output goes to log_path, or to our own
    stdout and stderr when there is none. It first takes a machine-wide suite slot (NFX-217), so the timeout counts the
    run, not the wait for a slot."""
    root = git(["rev-parse", "--show-toplevel"], cwd)
    with suite_slot_hold():  # before the env copy, so the check inherits the slot marker and takes no second slot
        env = {k: v for k, v in os.environ.items() if k not in GIT_ENV_VARS}
        env["PYTHONDONTWRITEBYTECODE"] = "1"
        posix = os.name == "posix"

        with open(log_path, "wb") if log_path else contextlib.nullcontext() as out:  # no log: show it (CI job log)
            proc = subprocess.Popen(check["command"], shell=True, cwd=root, env=env, stdin=subprocess.DEVNULL,
                                    stdout=out, stderr=subprocess.STDOUT if out else None, start_new_session=posix)
            try:
                code = proc.wait(timeout=check["timeout"])
            except subprocess.TimeoutExpired:
                note = stop_tree(proc, posix)
                proc.wait(timeout=30)
                return False, f"did not finish within {check['timeout']} seconds{note}"
            if posix:  # background children must not keep editing files after the tree hash is compared
                try:
                    os.killpg(proc.pid, 9)
                except OSError:
                    pass
    return (True, "") if code == 0 else (False, f"exited with {code}")


def load_git_refs():
    """git_refs.py from this file's folder. Imported here, not at load: the hook and `check` (the agy adapter hashes
    only the gate and the parser) must never run a file nothing verified. Only --mark, run-check and attest's
    carry-over get here (NFX-108, NFX-302)."""
    try:
        import git_refs
    except Exception as e:
        raise RuntimeError(f"cannot load git_refs.py next to {SCRIPT}: {e}. Re-run the NousFX sync (in a cloud session: merge the review-gate hook from project-setup's assets/settings.json again).")
    return git_refs


def trusted_check(cwd):
    """(check, ref) for a local run: the default branch's CHECK_FILE whenever it exists, even without a usable
    [check] (then check is None). Only when that branch has no such file (the PR that adds it) or there is no
    default branch at all does the working-tree copy count. CI always reads the base branch."""
    ref = load_git_refs().default_ref(git, cwd)
    trusted = bool(ref) and exists_at(cwd, ref, CHECK_FILE)
    return load_check(cwd, ref if trusted else None), ref


def stamp_key(cwd):
    """The stamp's HMAC key, created (mode 0600) on first use. It stops a stamp written by hand or by a test, not
    a user who reads the key on purpose: the mark itself is a plain file too, and CI re-runs the check."""
    path = git_path(STAMP_KEY, cwd)
    try:
        fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    except FileExistsError:
        pass
    else:
        with os.fdopen(fd, "wb") as f:
            f.write(secrets.token_hex(32).encode())
    with open(path, "rb") as f:
        key = f.read()
    if len(key) < 32:
        raise RuntimeError(f"stamp key {path} is too short; delete it and run again")
    return key


def stamp_fields(tree, branch, check):
    """The fields a stamp must match for --mark to skip the run, from the tree, branch and trusted check."""
    return {"tree": tree, "branch": branch, "command": check["command"], "source": check["source"],
            "timeout": check["timeout"]}


def run_verified(cwd, check, tree, log_path=None):
    """run_check, then refuse a pass that changed the working tree. Returns (ok, why)."""
    ok, why = run_check(cwd, check, log_path)
    if ok and worktree_tree(cwd) != tree:
        ok, why = False, "changed files in the working tree (a check must not edit files)"
    return ok, why


def stamp_mac(key, fields):
    body = json.dumps(fields, sort_keys=True, separators=(",", ":")).encode()
    return hmac.new(key, body, hashlib.sha256).hexdigest()


def remove_stamp(cwd, name=STAMP_FILE):
    with contextlib.suppress(FileNotFoundError):
        os.remove(git_path(name, cwd))


def write_stamp(cwd, fields, key, name=STAMP_FILE):
    stamp = {**fields, "mac": stamp_mac(key, fields)}
    with open(git_path(name, cwd), "w", encoding="utf-8") as f:
        json.dump(stamp, f)


def valid_stamp(cwd, expected, name=STAMP_FILE):
    """The stamp's fields when its MAC is right and it matches every key of `expected` (stamp_fields), else None.
    A missing, unreadable or forged stamp is None, so the caller runs the check. `name` picks another stamp file
    in the git dir (prove.py's proof stamp, NFX-105)."""
    try:
        with open(git_path(name, cwd), encoding="utf-8") as f:
            stamp = json.load(f)
        mac = stamp.pop("mac")
        if not isinstance(mac, str) or not hmac.compare_digest(mac, stamp_mac(stamp_key(cwd), stamp)):
            return None
    except (OSError, ValueError, KeyError, AttributeError, TypeError, RuntimeError):
        return None
    if stamp.get("exit") != 0 or any(stamp.get(k) != v for k, v in expected.items()):
        return None
    return stamp


def run_or_stamp(cwd, check, tree, branch, log):
    """(ok, why, stamp) for the trusted check on tree: a valid `run-check --stamp` stands in for the run (stamp is its
    fields), else run_verified runs it. The stamp is used once either way."""
    stamp = valid_stamp(cwd, stamp_fields(tree, branch, check))
    remove_stamp(cwd)  # one mark per stamp
    if stamp:
        return True, "", stamp
    ok, why = run_verified(cwd, check, tree, log)
    remove_stamp(cwd)  # the command is branch code: it may have written a stamp for the next mark
    return ok, why, None


def log_tail(path, lines=40):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return "".join(collections.deque(f, maxlen=lines)).rstrip() or "(no output)"
    except OSError:
        return "(no log)"


def tier_args(argv):
    """(tier, reasons, override) from `--tier 0-3 [--reasons TEXT] [--tier-override TEXT]`; Nones without --tier.
    ValueError on bad input: a tier outside 0-3, a missing value, or --reasons / --tier-override without --tier."""
    tier = reasons = override = None
    if "--tier" in argv:
        tier = argv[argv.index("--tier") + 1]
        if tier not in ("0", "1", "2", "3"):
            raise ValueError
        tier = int(tier)
    if "--reasons" in argv:
        reasons = argv[argv.index("--reasons") + 1]
        if tier is None or reasons.startswith("--"):
            raise ValueError
        reasons = " ".join(reasons.split()) or None
    if "--tier-override" in argv:
        override = argv[argv.index("--tier-override") + 1]
        override = " ".join(override.split())
        if tier is None or not override or override.startswith("--"):
            raise ValueError
    return tier, reasons, override


def tier_result(data):
    """(tier, reasons) from tier.py's JSON object. ValueError unless the tier is an int 0-3."""
    tier = data.get("tier") if isinstance(data, dict) else None
    if isinstance(tier, bool) or tier not in (0, 1, 2, 3):
        raise ValueError(f"unexpected tier.py output (tier {tier!r})")
    why = data.get("reasons")
    return tier, [str(x) for x in why] if isinstance(why, list) else []


TIER_PY = os.path.join("..", "skills", "review-loop", "scripts", "tier.py")  # relative to this file's folder
TIER_TIMEOUT = 60


def computed_tier(cwd):
    """(tier, why, note) from tier.py in the folder next to this hook's own. The tier is Tier 2 when tier.py is
    missing, fails, times out or prints something odd: the same floor tier.py and the review loop use."""
    path = os.path.normpath(os.path.join(os.path.dirname(SCRIPT), TIER_PY))
    if not os.path.isfile(path):
        return 2, "", f"tier.py not found at {path}; counted as Tier 2 (re-run the sync)"
    try:
        r = subprocess.run([sys.executable, "-B", path, "--cwd", cwd], capture_output=True, text=True,
                           stdin=subprocess.DEVNULL, timeout=TIER_TIMEOUT)
        if r.returncode != 0:
            raise ValueError(f"exit {r.returncode}")
        tier, why = tier_result(json.loads(r.stdout))
        return tier, " ".join(why), ""
    except Exception as e:
        return 2, "", f"tier.py failed ({type(e).__name__}: {e}); counted as Tier 2"


def mark(argv):
    try:
        tier, reasons, override = tier_args(argv)
        if override and "--skip" in argv:
            raise ValueError
    except (IndexError, ValueError):
        print("Nothing recorded. --tier takes 0, 1, 2 or 3; --reasons \"...\" and --tier-override \"...\" need --tier "
              "and no --skip.", file=sys.stderr)
        return 2
    findings, skip = None, None
    try:
        if "--findings" in argv:
            findings = int(argv[argv.index("--findings") + 1])
            if findings < 0:
                raise ValueError
        if "--skip" in argv:
            skip = argv[argv.index("--skip") + 1]
            if not skip.strip() or skip.startswith("--"):
                raise ValueError
    except (IndexError, ValueError):
        findings, skip = None, None
    if findings is None and skip is None:
        print("Nothing recorded. Use --mark --findings <open high count + open med at 60 or more>. "
              "Skipping is the user's call: ask the user.",
              file=sys.stderr)
        return 2
    cwd = os.getcwd()
    marker_path = git_path("claude-review-ok", cwd)
    if os.path.exists(marker_path):
        os.remove(marker_path)  # a refused mark must not leave an older good one behind
    try:
        branch = current_branch(cwd)
    except RuntimeError as e:
        print(f"Nothing recorded: cannot read the checked-out branch: {e}", file=sys.stderr)
        return 2
    if branch == "HEAD":
        print("Nothing recorded: HEAD is detached, and a mark covers only the branch it was recorded on. "
              "Check out the branch, then run --mark again.", file=sys.stderr)
        return 2
    tree = worktree_tree(cwd)
    marker = {"tree": tree, "branch": branch,
              "time": time.strftime("%Y-%m-%dT%H:%M:%S"), "findings_open": findings, "skipped": skip}
    if head_tree(cwd) == tree:  # the reviewed commit, where `attest` starts a carry-over (NFX-302)
        marker["head"] = git(["rev-parse", "HEAD"], cwd)
    base_fields, base_note = {}, ""
    base_given = any(a == "--base" or a.startswith("--base=") for a in argv)
    if not skip:
        try:
            base = option(list(argv), "--base")
            if base_given and not base:
                raise NoCarry("write it as --base BRANCH")
            base_fields = review_base(cwd, base)
        except NoCarry as e:
            if base_given:
                print(f"Nothing recorded: --base: {e}", file=sys.stderr)
                return 2
            base_note = str(e)
    if tier is not None and not skip:  # a skip ran no review, so it has no tier
        computed, why, note = computed_tier(cwd)
        if note:
            print(f"Note: {note}", file=sys.stderr)
        marker["tier"], marker["tier_reasons"] = tier, reasons
        if tier < computed:
            if not override:
                print(TIER_TOO_LOW.format(tier=tier, computed=computed, why=why or "no reasons",
                                          script=SCRIPT), file=sys.stderr)
                return 2
            marker["tier_computed"], marker["tier_override"] = computed, override
    if not skip:
        try:
            check, ref = trusted_check(cwd)
        except Exception as e:
            print(f"Nothing recorded: cannot read the check command from {CHECK_FILE}: {e}", file=sys.stderr)
            return 2
        if not check:
            print(NO_CHECK.format(file=CHECK_FILE, script=SCRIPT), file=sys.stderr)
            return 2
        log = git_path(CHECK_LOG, cwd)
        ok, why, stamp = run_or_stamp(cwd, check, tree, branch, log)
        if stamp:
            print(f"check passed for tree {tree[:10]} at {stamp.get('time')} (run-check --stamp); not run again")
        if not ok:
            if os.path.exists(marker_path):
                os.remove(marker_path)  # the command is branch code: it may have written a mark itself
            print(CHECK_FAILED.format(command=check["command"], why=why, log=log, tail=log_tail(log)),
                  file=sys.stderr)
            return 2
        marker["check"] = {"command": check["command"], "exit": 0, "source": check["source"]}
        marker.update(base_fields)
        if base_fields:
            print(f"base branch recorded: {base_fields['base']} (`--base BRANCH` names another)")
        if base_note:
            print(f"note: no base branch recorded, so `attest` cannot carry this mark over a merge: {base_note}")
        if check["source"] == "working tree":
            print(f"note: {CHECK_FILE} is not on the default branch{'' if ref else ' (none found)'}; "
                  "used the working-tree copy. CI reads the base branch.")
    with open(marker_path, "w", encoding="utf-8") as f:
        json.dump(marker, f)
    print(f"review recorded for tree {tree[:10]}" + (f" (skipped: {skip})" if skip else ""))
    return 0


def user_home():
    """Home from the user record, not the HOME variable, as nousfx_sync.user_home finds it."""
    try:
        import pwd
        return pwd.getpwuid(os.getuid()).pw_dir
    except ImportError:  # Windows has no pwd
        return os.environ.get("USERPROFILE") or os.path.expanduser("~")


def local_toml():
    """The local.toml sync reads at its default state home (<home>/.config/nousfx)."""
    return os.path.join(user_home(), ".config", "nousfx", "local.toml")


def branch_prefix():
    """`[branch] prefix` from local.toml, or None when it is unset, unreadable, invalid or tomllib is missing."""
    if tomllib is None:
        return None
    try:
        with open(local_toml(), encoding="utf-8") as f:
            value = tomllib.loads(f.read()).get("branch", {}).get("prefix")
    except Exception:  # any failure means no prefix (bad TOML, no passwd entry, deep nesting): never block
        return None
    return value if isinstance(value, str) and PREFIX_VALID.fullmatch(value) else None


def branch_ok(branch, prefix):
    """True when branch is <prefix>/<KEY>, or of that shape with any valid prefix when prefix is None."""
    head = re.escape(prefix) if prefix else "[a-z0-9-]+"  # no prefix: any, for CI, cloud and fresh installs
    return bool(re.fullmatch(rf"{head}/{BRANCH_KEY}", branch))


def check_branch(argv):
    """`check-branch NAME` (CI): the shape only, since CI cannot know whose prefix it is. 0 fits, 1 does not."""
    if len(argv) != 3:
        print("usage: review-gate.py check-branch NAME", file=sys.stderr)
        return 1
    if branch_ok(argv[2], None):
        print(f'Branch "{argv[2]}" fits <prefix>/<JIRA-KEY>.')
        return 0
    print(f'Branch "{argv[2]}" is not named <prefix>/<JIRA-KEY>: a lowercase prefix (letters, digits, dashes), '
          'a slash and a Jira key, for example ana/MOB-23. Rename the branch, or ask the repo owner for the '
          '`branch-exception` label.', file=sys.stderr)
    return 1


LEADING_KEYS = re.compile(rf"({BRANCH_KEY}(?:,[ \t]*{BRANCH_KEY})*):")
GENERATED_SUBJECT = re.compile(r"(?:Merge |Revert \"|fixup! |squash! |amend! )")  # git writes these, not the author


def branch_key(branch):
    """The Jira key of a `<prefix>/<KEY>` branch, or None."""
    m = re.fullmatch(rf"[a-z0-9][a-z0-9-]*/({BRANCH_KEY})", branch)
    return m.group(1) if m else None


def commit_key_problem(subject, branch):
    """NFX-86: why this commit subject does not name the branch's key, or None when it does or is not judged.
    The subject must start with `KEY:` or `KEY, KEY:` and the branch key must be one of them. Not judged: a
    branch with no key (the branch rule covers it) and subjects git generates (merge, revert, fixup)."""
    key = branch_key(branch)
    if key is None or GENERATED_SUBJECT.match(subject):
        return None
    m = LEADING_KEYS.match(subject)
    if m is None:
        return f'The subject "{subject}" does not start with a Jira key. Branch {branch} needs "{key}: ...".'
    keys = re.findall(BRANCH_KEY, m.group(1))
    if key in keys:
        return None
    return (f'The subject "{subject}" names {", ".join(keys)}, but branch {branch} is {key}. '
            "Another session may have switched this checkout: check the branch, then amend or switch back.")


def check_commits(argv):
    """`check-commits BRANCH --base REF [--cwd DIR]` (CI, NFX-86): every non-merge commit in REF..HEAD must name the
    branch's key in its subject. 0 when they do, 1 with one line per bad commit (or a usage or git error)."""
    cwd = option(argv, "--cwd") or os.getcwd()
    base = option(argv, "--base")
    if len(argv) < 3 or argv[2].startswith("--") or not base:
        print("usage: review-gate.py check-commits BRANCH --base REF [--cwd DIR]", file=sys.stderr)
        return 1
    branch = argv[2]
    if branch_key(branch) is None:
        print(f'Branch "{branch}" has no Jira key, so the commit subjects cannot be checked.', file=sys.stderr)
        return 1
    try:
        log = git(["log", "--no-merges", "--format=%h%x09%s", f"{base}..HEAD", "--"], cwd)
    except (RuntimeError, GateTimeout) as e:
        print(f"Cannot list the commits after {base}: {e}", file=sys.stderr)
        return 1
    bad = []
    for line in log.splitlines():
        sha, _, subject = line.partition("\t")
        why = commit_key_problem(subject, branch)
        if why:
            bad.append(f"{sha} {why}")
    if bad:
        print("\n".join(bad), file=sys.stderr)
        print(f"{len(bad)} commit(s) do not name the key of {branch}. Amend or reword them (git rebase -i), "
              "or ask the repo owner for the `branch-exception` label.", file=sys.stderr)
        return 1
    print("Commit keys checked.")
    return 0


SHORT_VALUE_FLAGS = "FCcStu"  # `git commit` short flags that take the rest of the word (or the next one) as a value
COMMIT_OPT_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--exec-path", "--namespace"}  # git options before `commit`
HEREDOC_SUBJECT = re.compile(r"<<-?[ \t]*(['\"]?)\w+\1[ \t]*\n[ \t]*(\S[^\n]*)")


def commit_subject(command, ps=False):
    """The literal subject of the one `git commit -m ...` in command, or None when there is none, there are
    several, or it cannot be read (-F, an editor, a message built at run time, a cd before it)."""
    if pr_create_parser is None or "commit" not in command or CD_MENTION.search(command):
        return None  # the substring test keeps the parser off nearly every Bash call
    found = []
    for event in pr_create_parser.parse(command, ps):
        if not isinstance(event, list) or pr_create_parser.command_name(event[0].text) != "git":
            continue
        args, i = event[1:], 0
        while i < len(args) and args[i].text.startswith("-"):  # git's own options, before the subcommand
            if args[i].text.split("=")[0] in COMMIT_OPT_VALUE:
                return None  # another repo (`-C dir`, `--git-dir=x`): not this branch
            i += 1
        if i >= len(args) or args[i].text != "commit":
            continue
        found.append(args[i + 1:])
    if len(found) != 1:
        return None
    args = found[0]
    for i, w in enumerate(args):
        t = w.text
        if t == "--":
            break
        value = None
        if t.startswith("--"):
            if t == "--message" and i + 1 < len(args):
                w, value = args[i + 1], args[i + 1].text
            elif t.startswith("--message="):
                value = t[len("--message="):]
        elif t.startswith("-"):
            for j, ch in enumerate(t[1:], 1):  # a short cluster: -am MSG, -amMSG, -Fmsg.txt (F takes the rest)
                if ch == "m":
                    value = t[j + 1:] or (args[i + 1].text if i + 1 < len(args) else None)
                    if not t[j + 1:] and i + 1 < len(args):
                        w = args[i + 1]
                    break
                if ch in SHORT_VALUE_FLAGS:
                    break
        if value is None:
            continue
        if w.dynamic:
            m = HEREDOC_SUBJECT.search(value)
            return m.group(2).strip() if m and "$" not in value.replace("$(", "") else None
        return value.strip().splitlines()[0] if value.strip() else None
    return None


def hook_warning_json(text):
    return json.dumps({"systemMessage": text,
                       "hookSpecificOutput": {"hookEventName": "PreToolUse", "additionalContext": text}})


def commit_warning_text(command, cwd, ps=False):
    """Advisory warning text for a commit whose subject names another key than the branch's, or None."""
    try:
        subject = commit_subject(command, ps)
        if subject is None or not in_repo(cwd):
            return None
        why = commit_key_problem(subject, current_branch(cwd))
    except Exception:
        return None
    return f"Commit key check (warning): {why}" if why else None


def commit_warning(command, cwd, ps=False):
    """The hook JSON that warns about a commit whose subject names another key than the branch's, or None.
    Advisory (NFX-86): it never blocks, and any failure means no warning."""
    text = commit_warning_text(command, cwd, ps)
    return hook_warning_json(text) if text else None


ZSH_VAR_WORD = re.compile(r"\$(?:([A-Za-z_]\w*)|\{([A-Za-z_]\w*)\})")
ZSH_ASSIGN = re.compile(r"([A-Za-z_]\w*)(\+?=)(.*)", re.S)
ZSH_LEADING_WORDS = {"if", "then", "elif", "else", "do", "while", "until", "!", "{",
                     "time", "noglob", "nocorrect", "exec", "command", "builtin"}
ZSH_ASSIGN_BUILTINS = {"export", "local", "typeset", "readonly", "declare"}


def zsh_assign(word, safe):
    """Record a NAME=value word: a value with no whitespace is safe to run as `$NAME args`. False if not one."""
    m = ZSH_ASSIGN.fullmatch(word.text)
    if not m:
        return False
    name, op, value = m.groups()
    if any(ch.isspace() for ch in value) or (op == "+=" and name not in safe):
        safe.discard(name)
    else:
        safe.add(name)
    return True


def without_arithmetic(command):
    """command with each `$((...))` replaced by 0, since parse() reads it as a subshell of commands.
    ValueError if one is unbalanced."""
    out, i = [], 0
    while (j := command.find("$((", i)) >= 0:
        out.append(command[i:j] + "0")
        i = pr_create_parser.close_paren(command, j + 2) + 1
    return "".join(out) + command[i:]


def skip_array_elements(events, k):
    """Index after the `( ... )` group at events[k], which holds the elements of `NAME=(a b)`, not commands."""
    depth, k = 1, k + 1
    while k < len(events) and depth:
        depth += {"(": 1, ")": -1}.get(events[k], 0) if isinstance(events[k], str) else 0
        k += 1
    return k


def zsh_var_command_warning(command, shell=None):
    """Advisory text when a zsh command starts with an unquoted `$NAME` or `${NAME}` plus arguments (NFX-247),
    or None, also on any failure. zsh does not word-split it, so `P="python3 x.py"; $P --flag` exits 127.
    Skipped when NAME was assigned a value with no spaces, or an array, earlier in the same command."""
    try:
        sh = os.environ.get("SHELL", "") if shell is None else shell
        if pr_create_parser is None or "$" not in command or os.path.basename(sh.strip()).lower() != "zsh":
            return None
        events = pr_create_parser.parse(without_arithmetic(command))
        safe, flagged, k = set(), [], 0
        while k < len(events):
            words, k = events[k], k + 1
            if not isinstance(words, list):
                continue
            i = 0
            while i < len(words) and ((words[i].text in ZSH_LEADING_WORDS and not words[i].quoted)
                                      or zsh_assign(words[i], safe)):
                i += 1
            rest = words[i:]
            if not rest:
                last = ZSH_ASSIGN.fullmatch(words[-1].text)
                if last and not last.group(3) and events[k:k + 1] == ["("]:
                    safe.add(last.group(1))
                    k = skip_array_elements(events, k)
                continue
            if not rest[0].quoted and rest[0].text in ZSH_ASSIGN_BUILTINS:
                for w in rest[1:]:
                    zsh_assign(w, safe)
                continue
            first = rest[0]
            m = len(rest) > 1 and first.dynamic and not first.quoted and ZSH_VAR_WORD.fullmatch(first.text)
            if m:
                name = m.group(1) or m.group(2)
                if name not in safe and name not in flagged:
                    flagged.append(name)
        return "\n".join(f"zsh does not word-split `${n}`; use a shell function, an array (`${{={n}}}`), "
                         "or write the command out" for n in flagged) or None
    except Exception:
        return None


def allow_branch(argv):
    cwd = os.getcwd()
    branch = current_branch(cwd)
    reason = argv[argv.index("--allow-branch") + 1] if len(argv) > argv.index("--allow-branch") + 1 else ""
    with open(git_path("claude-branch-ok", cwd), "w", encoding="utf-8") as f:
        json.dump({"branch": branch, "reason": reason}, f)
    print(f"branch name exception recorded for {branch}")
    return 0


def branch_blocked(cwd, branch=None):
    """Message to print when the branch (default: the current one) breaks the naming rule, else None."""
    branch = branch or current_branch(cwd)
    prefix = branch_prefix()
    if branch == "HEAD" or branch_ok(branch, prefix):  # detached HEAD: nothing to judge
        return None
    try:
        with open(git_path("claude-branch-ok", cwd), encoding="utf-8") as f:
            if json.load(f)["branch"] == branch:
                return None
    except (OSError, KeyError, ValueError):
        pass
    return BRANCH_BLOCK.format(branch=branch, prefix=prefix or "<prefix>", script=SCRIPT)


def in_repo(cwd):
    """False when cwd is no folder, git is missing, or git says it is not a repo: nothing to judge.
    Any other git failure raises."""
    try:
        git(["rev-parse", "--git-dir"], cwd, {**os.environ, "LC_ALL": "C"})
        return True
    except OSError:
        return False
    except RuntimeError as e:
        if "not a git repository" in str(e):
            return False
        raise


def check_repo(cwd, tree=None, branch=None):
    """Exit code for a create running in cwd. With tree and branch, judge that tree and branch
    instead of the working tree and the checked-out branch (the pre-push hook does this per ref)."""
    script = SCRIPT
    if cwd is None:
        print(CD_BLOCK, file=sys.stderr)
        return 2
    try:
        if not in_repo(cwd):
            return 0
        branch = branch or current_branch(cwd)
        msg = branch_blocked(cwd, branch)
        if msg:
            print(msg, file=sys.stderr)
            return 2
        try:
            with open(git_path("claude-review-ok", cwd), encoding="utf-8") as f:
                marker = json.load(f)
            ok = marker["tree"]
        except (OSError, KeyError, ValueError):
            ok = None
        if ok and (ok == tree if tree else covers(cwd, ok)):
            marked = marker.get("branch")
            if not isinstance(marked, str) or not marked:
                print(MARK_NO_BRANCH_BLOCK, file=sys.stderr)
                return 2
            if branch == "HEAD":
                print(DETACHED_BLOCK, file=sys.stderr)
                return 2
            if marked != branch:
                print(MARK_BRANCH_BLOCK.format(marked=marked, branch=branch), file=sys.stderr)
                return 2
            if marker.get("skipped"):
                return 0
            count = marker.get("findings_open")
            if count == 0:
                if has_check_pass(marker):
                    return 0
                print(CHECK_MISSING_BLOCK, file=sys.stderr)
                return 2
            if count is not None:
                print(FINDINGS_BLOCK.format(count=count, script=script), file=sys.stderr)
                return 2
        print(BLOCK.format(script=script), file=sys.stderr)
        return 2
    except Exception as e:  # this is a create, so an unverifiable repo must not let it through
        print(ERROR_BLOCK.format(error=e, script=script), file=sys.stderr)
        return 2


def has_check_pass(marker):
    result = marker.get("check")
    return isinstance(result, dict) and result.get("exit") == 0


def covers(cwd, tree):
    """True when tree is HEAD's tree or the working tree. Both are always computed on purpose: a git
    failure on either one must block, so no short-circuit when HEAD already matches."""
    return tree in {once(worktree_tree, cwd), once(head_tree, cwd)}


def option(argv, name):
    i = argv.index(name) + 1 if name in argv else len(argv)
    return argv[i] if i < len(argv) and not argv[i].startswith("--") else None


def check(argv):
    """Plain entry for tools without Claude hooks: `check --cwd DIR --command "..." [--tool Bash|PowerShell|<mcp tool name>] [--body-file F] [--allow-non-repo] [--budget SECONDS]`.

    Same allow (0) and block (2) codes as the hook. Unlike the hook, bad input blocks: a missing
    option, a missing folder or a folder that is not a git repo all exit 2.
    """
    cwd = option(argv, "--cwd")
    command = argv[argv.index("--command") + 1] if "--command" in argv[:-1] else None  # may start with dashes
    if not cwd or not command:
        print('Blocked: usage: review-gate.py check --cwd DIR --command "gh pr create"', file=sys.stderr)
        return 2
    tree, branch, tool = option(argv, "--tree"), option(argv, "--branch"), option(argv, "--tool") or "Bash"
    if option(argv, "--budget"):  # an adapter's hook (agy) passes the time it has left
        start_budget(budget(argv))
    body_file = option(argv, "--body-file")  # a create-PR MCP tool's PR body, written to a file by the adapter
    # --allow-non-repo (agy sends no per-command folder): a workspace that is not a repo is judged by the
    # command alone, so a create that cd's into a repo is still checked there. Only for git's own answer
    # "not a git repository": a missing git, a missing folder or a pushed commit (--tree) still block.
    lenient = "--allow-non-repo" in argv and os.path.isdir(cwd) and not (tree or branch)
    try:
        git(["rev-parse", "--git-dir"], cwd, {**os.environ, "LC_ALL": "C"})
    except (OSError, RuntimeError, GateTimeout) as e:
        if not (lenient and isinstance(e, RuntimeError) and "not a git repository" in str(e)):
            print(ERROR_BLOCK.format(error=e, script=SCRIPT), file=sys.stderr)
            return 2
        if MCP_PR_CREATE.search(tool):  # a command can cd into a repo; a create-PR tool has no such thing to judge
            print(MCP_OUTSIDE_BLOCK, file=sys.stderr)
            return 2
    if tree or branch:  # judge a pushed commit: the pre-push hook passes both
        if not (tree and re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", tree)) or not branch:
            print("Blocked: --tree needs a tree hash and --branch a branch name, together.", file=sys.stderr)
            return 2
        return check_repo(cwd, tree, branch)
    body = None
    if body_file:
        try:
            with open(body_file, encoding="utf-8", errors="replace") as f:
                body = f.read()
        except OSError as e:
            print(f"Blocked: cannot read --body-file {body_file}: {e}", file=sys.stderr)
            return 2
    return evaluate(tool, command, cwd, body)


ATTEST_LINE = re.compile(r"^[ \t]*Review-Gate:[ \t]+([0-9a-f]{40}|[0-9a-f]{64})(?:[ \t]+skipped:[ \t]*(.*?))?[ \t]*$",
                         re.I | re.M)


NO_ATTESTATION = (OSError, KeyError, ValueError, RuntimeError)  # what attestation() raises when there is none


class Dirty(ValueError):
    """The working tree differs from HEAD, so no line for HEAD's tree can be attested yet."""

    def __init__(self, head):
        super().__init__("the working tree differs from HEAD (CI compares HEAD^{tree} only): commit or clean "
                         f"first. HEAD tree: {head}")


def attested_trees(text):
    """The tree hashes of every `Review-Gate:` line in text, lowercase, in order. CRLF counts as a line end,
    as it does in CI, which reads the body from a file in text mode."""
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    return [m.group(1).lower() for m in ATTEST_LINE.finditer(text)]


class NoCarry(ValueError):
    """The mark cannot be carried to HEAD's tree (NFX-302); the message says which rule failed."""


MAX_FIRST_PARENT_WALK = 500
OID = re.compile(r"[0-9a-f]{40}|[0-9a-f]{64}")


def review_base(cwd, base):
    """{"base": ref, "base_mb": merge base of ref and HEAD}: the base the review's diff starts from, recorded by
    --mark so a carry-over checks against facts fixed at review time, not ones the branch can pick later.
    ref is origin/<base> when given, else the default branch. NoCarry when there is none."""
    ref = carry_base(cwd, base)
    if ref.casefold() == ("refs/remotes/origin/" + current_branch(cwd)).casefold():
        raise NoCarry(f"{ref} is this PR's own branch, not its base")
    try:
        return {"base": ref, "base_mb": git(["merge-base", ref, "HEAD"], cwd)}
    except RuntimeError as e:
        raise NoCarry(f"no merge base with {ref} ({e})") from None


def carry_base(cwd, base):
    """The base ref: origin/<base> when given, else the default branch."""
    try:
        git_refs = load_git_refs()
        ref = git_refs.branch_ref(git, cwd, base, (GateTimeout,)) if base else git_refs.default_ref(
            git, cwd, (GateTimeout,))
    except (ValueError, RuntimeError) as e:
        raise NoCarry(str(e)) from None
    if not ref:
        raise NoCarry("no base branch found (origin/HEAD, origin/main or origin/master); pass --mark --base <branch>")
    return ref


def pr_diff_hash(cwd, mb, commit):
    """Hash of the PR's diff at commit: from its merge base mb with the base branch to commit. NoCarry when it is empty.

    Two diffs get the same hash only when they differ in nothing but hunk positions and text files' blob ids. It hashes
    git's own bytes because `git patch-id` skips parts of some diffs. The format is pinned, so the user's git config
    and environment cannot weaken it. Content lines never start with "diff --git ", "@@ " or "index ": git prefixes
    text lines, and binary patch lines hold no space past a "literal" or "delta" header."""
    env = {k: v for k, v in os.environ.items() if k != "GIT_DIFF_OPTS"}
    diff = git(["-c", "diff.suppressBlankEmpty=false", "diff-tree", "-r", "-p", "-U3", "--inter-hunk-context=0",
                "--diff-algorithm=myers", "--binary", "--full-index", "--no-renames", "--no-relative",
                "--submodule=short", "--ignore-submodules=none", "--src-prefix=a/", "--dst-prefix=b/", "--no-color",
                "--no-ext-diff", "--no-textconv", mb, commit], cwd, env=env, data=b"")
    if not diff:
        raise NoCarry("the PR diff is empty")
    digest = hashlib.sha256()
    for section in re.split(rb"(?m)^(?=diff --git )", diff):
        lines = section.split(b"\n")
        binary = b"GIT binary patch" in lines
        for line in lines:
            if line.startswith(b"@@ "):
                line = b"@@"
            elif line.startswith(b"index ") and not binary:
                line = b"index " + b" ".join(line.split(b" ")[2:])
            digest.update(line + b"\n")
    return digest.hexdigest()


def carried_commits(cwd, marker, base):
    """The reviewed commit, after checking that every first-parent commit since it is a clean merge of base.

    A merge counts when it has two parents, its second parent is on base, and its tree is exactly the tree
    `git merge-tree --write-tree` builds from its parents: no conflict resolution, no edit of its own."""
    tree, head = marker["tree"], marker.get("head")
    if head is not None and not (isinstance(head, str) and OID.fullmatch(head)):
        raise NoCarry("the mark's head is not a commit hash")
    log = git(["log", "--first-parent", f"-n{MAX_FIRST_PARENT_WALK}", "--format=%H %T %P", "HEAD"], cwd)
    for i, line in enumerate(log.splitlines()):
        commit, ctree, *parents = line.split()
        if (commit == head) if head else (ctree == tree):
            if ctree != tree:
                raise NoCarry("the mark's head commit does not have the reviewed tree")
            if i == 0:
                raise NoCarry("HEAD is the reviewed commit")
            return commit
        if len(parents) != 2:
            raise NoCarry(f"commit {commit[:10]} after the review is not a merge of the base branch")
        try:
            git(["merge-base", "--is-ancestor", parents[1], base], cwd)
        except RuntimeError:
            raise NoCarry(f"merge {commit[:10]} brings in commits that are not on {base} (was it rewritten? "
                          "`git fetch` first)") from None
        try:
            clean = git(["merge-tree", "--write-tree", parents[0], parents[1]], cwd).split()[0]
        except (RuntimeError, IndexError):
            raise NoCarry(f"merge {commit[:10]} had conflicts, or this git has no `merge-tree --write-tree` "
                          "(git 2.38 or newer)") from None
        if clean != ctree:
            raise NoCarry(f"merge {commit[:10]} has changes of its own (a conflict resolution or an edit)")
    raise NoCarry(f"the reviewed commit is not among the last {MAX_FIRST_PARENT_WALK} first-parent commits of HEAD")


def carry_over(cwd, marker, head):
    """The marker carried to HEAD's tree `head` (NFX-302), written to disk. NoCarry with the reason otherwise.

    Valid only for a clean review (no skip) on this branch, when carried_commits holds against the base --mark
    recorded, that base still holds the review's merge base, the PR diff has the same pr_diff_hash as the reviewed
    diff, and the trusted check passes on the new tree. A failure leaves the marker as it was, even one the
    check command (branch code) rewrote."""
    branch = current_branch(cwd)
    if marker.get("skipped"):
        raise NoCarry("a skip mark never carries: no review ran")
    if marker.get("branch") != branch or marker.get("findings_open") != 0 or not has_check_pass(marker):
        raise NoCarry("the mark is not a clean review on this branch")
    ref, old_mb = marker.get("base"), marker.get("base_mb")
    if not (isinstance(ref, str) and ref.startswith("refs/remotes/") and isinstance(old_mb, str)
            and OID.fullmatch(old_mb)):
        raise NoCarry("the mark records no base branch (made before NFX-302, or with no origin)")
    try:
        reviewed = carried_commits(cwd, marker, ref)
        new_mb = git(["merge-base", ref, "HEAD"], cwd)
    except RuntimeError as e:
        raise NoCarry(f"git could not compare the histories ({e})") from None
    for later in (ref, reviewed, new_mb):
        try:
            git(["merge-base", "--is-ancestor", old_mb, later], cwd)
        except RuntimeError:
            raise NoCarry(f"the review's merge base {old_mb[:10]} is not under {later} ({ref} rewritten under the "
                          "PR? `git fetch` first)") from None
    try:
        same = pr_diff_hash(cwd, old_mb, reviewed) == pr_diff_hash(cwd, new_mb, "HEAD")
    except RuntimeError as e:
        raise NoCarry(f"git could not compare the diffs ({e})") from None
    if not same:
        raise NoCarry("the PR diff changed since the review")
    try:
        check, _ = trusted_check(cwd)
    except Exception as e:
        raise NoCarry(f"cannot read the check command from {CHECK_FILE}: {e}") from None
    if not check:
        raise NoCarry(f"no check command in {CHECK_FILE}")
    log, path = git_path(CHECK_LOG, cwd), git_path("claude-review-ok", cwd)
    try:
        ok, why, _ = run_or_stamp(cwd, check, head, branch, log)
        if not ok:
            raise NoCarry(f"the check command {why} on the merged tree; see {log}:\n{log_tail(log)}")
        carried = {**marker, "tree": head, "head": git(["rev-parse", "HEAD"], cwd), "carried_from": marker["tree"],
                   "base_mb": new_mb,
                   "reviewed_tree": marker.get("reviewed_tree") or marker["tree"],
                   "time": time.strftime("%Y-%m-%dT%H:%M:%S"),
                   "check": {"command": check["command"], "exit": 0, "source": check["source"]}}
        carry_via(cwd, marker["tree"], head)
        write_json(path, carried)
    except BaseException:
        remove_stamp(cwd)
        restore_marker(path, marker)
        raise
    print(f"review mark carried from tree {marker['tree'][:10]} to {head[:10]}: only clean merges of {ref} since "
          "the review, same PR diff, check passed", file=sys.stderr)
    return carried


def write_json(path, data):
    with open(path + ".tmp", "w", encoding="utf-8") as f:
        json.dump(data, f)
    os.replace(path + ".tmp", path)


def restore_marker(path, marker):
    """Put marker back at path. The old file goes first, so a mark the check command forged is gone even when the
    write fails, and the write needs no temp file, which that command could block."""
    with contextlib.suppress(FileNotFoundError):
        os.remove(path)
    with open(path, "w", encoding="utf-8") as f:
        json.dump(marker, f)


def carry_via(cwd, old, new):
    """Move a Via pass recorded for the reviewed tree `old` to `new`, under the proof carry_over just made. A Via
    skip never moves: it is the user's call for one tree. via_pass still judges the moved record as usual. It moves
    before the marker, so a failed write leaves the old marker and the next `attest` tries again."""
    path = git_path(VIA_OK_FILE, cwd)
    try:
        rec = read_record(path)
    except ValueError:
        return
    if rec and rec.get("tree") == old:
        write_json(path, {**rec, "tree": new, "carried_from": old})
        print(f"Via pass carried from tree {old[:10]} to {new[:10]}", file=sys.stderr)


def attestation(cwd, clean=True):
    """The lines `attest` prints, as a list. ValueError (or OSError, KeyError, RuntimeError) when there is none.

    Same validity rule as check_repo, plus a clean tree (NFX-85): the working tree equals HEAD and the mark's
    tree is that tree, it was recorded on the checked-out branch, and the review is clean (0 open findings)
    or skipped with a reason. clean=False drops only the working-tree rule: the lines for a reviewed HEAD
    while, say, an untracked body file sits in the tree.
    """
    with open(git_path("claude-review-ok", cwd), encoding="utf-8") as f:
        marker = json.load(f)
    tree = marker["tree"]
    head = once(head_tree, cwd)
    if not head:
        raise ValueError("HEAD has no commit")
    dirty = once(worktree_tree, cwd) != head
    if dirty and (clean or tree != head):
        raise Dirty(head)
    if tree != head:
        raise ValueError("the review mark is for other code")
    branch = current_branch(cwd)
    if branch == "HEAD":
        raise ValueError("HEAD is detached; check out the branch the mark was recorded on")
    if not marker.get("branch") or marker.get("branch") != branch:
        raise ValueError("the review mark was recorded on another branch, or names none")
    skipped = " ".join(str(marker.get("skipped") or "").split())
    if not skipped and marker.get("findings_open") != 0:
        raise ValueError("the review has open findings or none was recorded")
    if not skipped and not has_check_pass(marker):
        raise ValueError("the mark has no passing check result")
    lines = [f"Review-Gate: {tree}" + (f" skipped: {skipped}" if skipped else "")]
    tier = marker.get("tier")
    if isinstance(tier, int) and not isinstance(tier, bool) and 0 <= tier <= 3:
        reasons = " ".join(str(marker.get("tier_reasons") or "").split())
        line = f"Review-Tier: {tier}" + (f" ({reasons})" if reasons else "")
        override = " ".join(str(marker.get("tier_override") or "").split())
        computed = marker.get("tier_computed")
        if override and isinstance(computed, int) and not isinstance(computed, bool) and computed > tier:
            line += f" override: computed {computed}, {override}"
        lines.append(line)
    via = via_line(cwd, tree)  # NFX-20: a UI diff also needs a valid Via pass or skip
    if via:
        lines.append(via)
    return lines


def try_carry(cwd):
    """Carry the mark to HEAD's tree when it is for older code and the tree is clean (carry_over). Returns why it
    did not carry, or "" when there was nothing to carry, it carried, or the marker is unreadable (attestation then
    names the problem). Never raises. Only `attest` calls it, never the hook."""
    try:
        with open(git_path("claude-review-ok", cwd), encoding="utf-8") as f:
            marker = json.load(f)
        tree, head = marker["tree"], head_tree(cwd)
    except (OSError, ValueError, KeyError, TypeError, RuntimeError, GateTimeout):
        return ""
    try:
        if not head or tree == head or worktree_tree(cwd) != head:
            return ""
        carry_over(cwd, marker, head)
    except NoCarry as e:
        return str(e)
    except (OSError, KeyError, TypeError, ValueError, RuntimeError, GateTimeout) as e:
        return f"{type(e).__name__}: {e}"
    return ""


def attest(cwd):
    """Print the `attestation` lines and exit 0, else exit 2 with nothing on stdout. First it carries a mark for
    older code over clean merges of the base branch, when it can (try_carry). When that fails there is no line, and
    the marker is not read again: the check command (branch code) ran and may have rewritten it."""
    carry_note = try_carry(cwd)
    try:
        if carry_note:
            raise ValueError(f"the review mark is for other code, and it cannot carry over: {carry_note}")
        lines = attestation(cwd)
    except NO_ATTESTATION as e:
        hint = ("" if isinstance(e, Dirty) else " Run `/via check` first." if isinstance(e, ViaMissing)
                else " The gate cannot tell whether the diff touches UI: fix tier.py or the base branch (`git remote "
                     "set-head origin -a`), or record `--via-skip`." if isinstance(e, ViaUnknown)
                else " Run the review loop first.")
        print(f"No attestation: no valid review for the current code ({e}).{hint}", file=sys.stderr)
        return 2
    print("\n".join(lines))
    return 0


def verify_attestation(argv):
    """`verify-attestation --tree HASH --text-file F [--text-file G ...]`: exit 0 if any file
    holds a line `Review-Gate: HASH`. Prints `skipped: <reason>` for a skip attestation."""
    tree = option(argv, "--tree")
    files = [argv[i + 1] for i, a in enumerate(argv[:-1]) if a == "--text-file"]
    if not tree or not files:
        print("Blocked: usage: review-gate.py verify-attestation --tree HASH --text-file FILE",
              file=sys.stderr)
        return 2
    for path in files:
        try:
            with open(path, encoding="utf-8", errors="replace") as f:
                text = f.read()
        except OSError as e:
            print(f"Blocked: cannot read {path}: {e}", file=sys.stderr)
            return 2
        for m in ATTEST_LINE.finditer(text):
            if m.group(1).lower() == tree.strip().lower():  # the skip reason needs the match, not attested_trees
                if m.group(2):
                    print(f"skipped: {m.group(2)}")
                print(f"Review attestation found for tree {tree}.")
                return 0
    print(f"Blocked: no `Review-Gate: {tree}` line in the PR description or last commit message. "
          "Run `review-gate.py attest` on the final code and paste its line into the PR body.",
          file=sys.stderr)
    return 2


TIER_FALLBACK = "Tier 2: could not"  # tier.py's reason when it could not read the diff (pinned by a test)
TIER_REASON = re.compile(r"Tier ([0-3]):")
TIER_LINE = re.compile(r"^[ \t]*Review-Tier:(.*)$", re.I | re.M)
TIER_VALUE = re.compile(r"[ \t]+([0-3])(?=[ \t]|$)(.*)$")
OVERRIDE_ASSOCIATIONS = ("OWNER", "MEMBER")  # PR authors whose override CI honors (NFX-95)
TIER_OVERRIDE = re.compile(r"[ \t]override:[ \t]+computed[ \t]+([0-3]),[ \t]*(\S.*?)[ \t]*$")


def body_tiers(text):
    """[(line, tier, override_computed, override_reason)] for each `Review-Tier:` line. ValueError on a bad one."""
    found = []
    for m in TIER_LINE.finditer(text):
        line = "Review-Tier:" + m.group(1).rstrip()
        v = TIER_VALUE.match(m.group(1))
        if not v:
            raise ValueError(f"cannot read `{line}`: the tier must be 0, 1, 2 or 3")
        o = TIER_OVERRIDE.search(v.group(2))  # the first one; its reason runs to the end of the line
        found.append((line, int(v.group(1)), int(o.group(1)) if o else None, o.group(2) if o else None))
    return found


def verify_tier(argv):
    """`verify-tier --tier-json FILE --text-file F --author-association A` (CI, NFX-70): exit 2 when a
    `Review-Tier:` line in F is below the tier in FILE (tier.py's JSON for the PR diff). An attested override passes
    when the tier it names as computed is at least the CI tier and A (the PR author's `author_association`) is OWNER
    or MEMBER (NFX-95); a missing A honors no override. It stays self-asserted. No tier line passes (a known hole).
    A tier.py result that could not read the diff fails unless every line claims Tier 3 (NFX-94): a diff too big or
    slow to read is the Tier 3 case. When only `[review] risk_paths` could not be read, the measured tier is compared."""
    tier_json, text_file = option(argv, "--tier-json"), option(argv, "--text-file")
    association = option(argv, "--author-association") or ""  # empty or missing: no override is honored
    if not tier_json or not text_file:
        print("Blocked: usage: review-gate.py verify-tier --tier-json FILE --text-file FILE "
              "[--author-association A]", file=sys.stderr)
        return 2
    try:
        with open(tier_json, encoding="utf-8") as f:
            computed, reasons = tier_result(json.load(f))
        with open(text_file, encoding="utf-8", errors="replace") as f:
            claims = body_tiers(f.read())
    except (OSError, ValueError) as e:
        print(f"Blocked: cannot check the review tier: {e}", file=sys.stderr)
        return 2
    why = "; ".join(reasons) or "no reasons given"
    if not claims:
        print("No Review-Tier line in the PR description; the tier is not checked (known hole, docs/review-gate.md).")
        print("Review tier checked.")
        return 0
    measured_nothing = False
    if any(r.startswith(TIER_FALLBACK) for r in reasons):
        # A "could not" Tier 2 is a floor, not a measurement. Compare against what the diff measured, if anything.
        measured = [int(m.group(1)) for m in (TIER_REASON.match(r) for r in reasons if not r.startswith(TIER_FALLBACK))
                    if m]
        # Nothing measured: tier.py never read the diff. Only Tier 3, the highest, is safe to accept (NFX-94).
        computed, measured_nothing = (max(measured), False) if measured else (3, True)
        if not measured and any(tier < 3 for _, tier, _, _ in claims):
            print(f"Blocked: tier.py could not measure this diff ({why}), so a Review-Tier below 3 cannot be "
                  "checked. Re-run the job; if it fails again, fix the cause or review at Tier 3.", file=sys.stderr)
            return 2
    for line, tier, over_computed, over_reason in claims:
        if tier >= computed:
            continue
        if over_computed is not None and over_computed >= computed:
            if association not in OVERRIDE_ASSOCIATIONS:
                print(f"Blocked: `{line}` overrides the computed Tier {computed}, but CI honors an override only "
                      f"from a PR author who is OWNER or MEMBER (this one: {association or 'unknown'}). Run the "
                      f"review at Tier {computed}, then attest again.", file=sys.stderr)
                return 2
            print(f"Override honored (self-asserted, not verified): Tier {tier} below the computed Tier {computed}, "
                  f"reason: {over_reason}")
            continue
        if over_computed is not None:
            print(f"Blocked: `{line}` overrides computed Tier {over_computed}, but CI computes Tier {computed} "
                  f"({why}). Run the review at Tier {computed}, then attest again.", file=sys.stderr)
        else:
            print(f"Blocked: `{line}` is below the computed Tier {computed} ({why}). Run the review at Tier "
                  f"{computed}, then attest again and paste the new lines.", file=sys.stderr)
        return 2
    if measured_nothing:
        print(f"Warning: tier.py could not measure the diff ({why}); every Review-Tier line claims Tier 3.")
    else:
        print(f"Review tier covers the computed Tier {computed}.")
    print("Review tier checked.")
    return 0


def run_check_stamp():
    """`run-check --stamp` (local): run the check --mark would run, show its output, and on a pass that leaves
    the tree unchanged write a signed stamp that lets the next --mark skip the run. 0 passes, 2 blocks."""
    cwd = os.getcwd()
    try:
        remove_stamp(cwd)  # a refused run must not leave an older stamp behind
        branch = current_branch(cwd)
        if branch == "HEAD":
            print("Blocked: HEAD is detached, and a stamp covers only the branch it was recorded on.",
                  file=sys.stderr)
            return 2
        tree = worktree_tree(cwd)
        check, _ = trusted_check(cwd)
        key = stamp_key(cwd)  # before the run, so a key the command replaces never signs the stamp
    except Exception as e:
        print(f"Blocked: cannot prepare the check: {e}", file=sys.stderr)
        return 2
    if not check:
        print(NO_CHECK.format(file=CHECK_FILE, script=SCRIPT), file=sys.stderr)
        return 2
    print(f"Running the check from {check['source']}: {check['command']}", flush=True)
    ok, why = run_verified(cwd, check, tree)
    remove_stamp(cwd)  # the command is branch code: it may have written one itself
    if not ok:
        print(f"Blocked: the check command {why}. No stamp recorded.", file=sys.stderr)
        return 2
    write_stamp(cwd, {**stamp_fields(tree, branch, check), "exit": 0, "time": time.strftime("%Y-%m-%dT%H:%M:%S")}, key)
    print(f"Check passed. Stamp recorded for tree {tree[:10]}: --mark will not run the check again until a file "
          "changes.")
    return 0


def run_check_ref(argv):
    """`run-check --ref REF` (CI): run the check command that REF holds, in this checkout. 0 passes, 2 blocks.
    `run-check --stamp` is the local variant (run_check_stamp)."""
    if "--stamp" in argv:
        if "--ref" in argv:
            print("Blocked: run-check takes --ref REF (CI) or --stamp (local), not both", file=sys.stderr)
            return 2
        return run_check_stamp()
    ref = option(argv, "--ref")
    if not ref:
        print("Blocked: usage: review-gate.py run-check --ref REF, or run-check --stamp", file=sys.stderr)
        return 2
    cwd = os.getcwd()
    try:
        check = load_check(cwd, ref)
    except Exception as e:
        print(f"Blocked: cannot read the check command from {ref}:{CHECK_FILE}: {e}", file=sys.stderr)
        return 2
    if not check:
        print(f"Blocked: {ref} has no [check] command in {CHECK_FILE}. The PR that adds it cannot be verified; "
              "merge it by hand as the repo owner.", file=sys.stderr)
        return 2
    print(f"Running the check from {ref}: {check['command']}", flush=True)
    ok, why = run_check(cwd, check)
    if not ok:
        print(f"Blocked: the check command {why}.", file=sys.stderr)
        return 2
    print("Check passed.")
    return 0


VIA_OK_FILE = "via-check-ok"  # written by plugins/via/scripts/via_run.py `pass`
VIA_SKIP_FILE = "via-check-skip"  # written by `--via-skip`; its own file, so a later `pass` never erases it
# `Via-Check: <tree>` or `Via-Check: <tree> skipped: <reason>`. A skip names its tree like `Review-Gate:` does, so a
# later push makes it stale in CI even though the via-skip label stays on the PR.
VIA_LINE = re.compile(r"^[ \t]*Via-Check:[ \t]+([0-9a-f]{40}|[0-9a-f]{64})(?:[ \t]+skipped:[ \t]*(\S.*?))?[ \t]*$",
                      re.I | re.M)
# Same pattern as via_run.py SECRET_RE (a test pins the two together): a skip reason is written to the PR body.
SECRET_RE = re.compile(
    r"(AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|AQ\.[0-9A-Za-z_-]{20,}|gh[pousr]_[0-9A-Za-z]{36}"
    r"|github_pat_[0-9A-Za-z_]{20,}|glpat-[0-9A-Za-z_-]{20,}|(^|[^0-9A-Za-z_-])sk-[0-9A-Za-z_-]{20,}"
    r"|[sr]k_live_[0-9A-Za-z]{10,}|xox[baprs]-[0-9A-Za-z-]{10,}"
    r"|eyJ[0-9A-Za-z_-]{10,}\.eyJ[0-9A-Za-z_-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY)"
)

VIA_BLOCK = """\
Blocked: this diff touches UI, and {why}.
- Run `/via check` (invoke the `via` skill) on the final code, then fix or route what it finds.
- Skipping the check is the user's call: ask the user. Only then run `review-gate.py --via-skip "<reason>"`.
  Do not record a skip yourself.
"""

VIA_ERROR_BLOCK = """\
Blocked: the gate cannot tell whether this diff touches UI, or whether `/via check` passed: {error}
A diff it cannot classify is treated as UI. Fix the cause (is tier.py next to {script}? does the branch have an
origin/main to diff against?) and run the PR create again.
- If this diff is not UI and the gate still cannot classify it, the user can record a skip:
  `review-gate.py --via-skip "<reason>"`. Skipping is the user's call: ask the user. Do not record a skip yourself.
"""

VIA_BODY_BLOCK = """\
Blocked: this diff touches UI, and the PR body has no `Via-Check: <HEAD tree>` line on a line of its own.
CI compares that line with HEAD's tree, so a PR opened without it fails there.
Put the lines `review-gate.py attest` prints in the PR body (it prints a `Via-Check:` line once `/via check` passed).
"""

VIA_DIRTY_BLOCK = """\
Blocked: this diff touches UI, and the Via record is for uncommitted code, not for HEAD, which is what the PR carries.
Commit the checked changes (the record then covers HEAD), or run `/via check` again on the committed code.
"""


class ViaUnknown(ValueError):
    """tier.py could not say whether the diff touches UI. ValueError, so `attest` reads it as no attestation."""


class ViaMissing(ValueError):
    """The diff touches UI and there is no valid Via pass or skip for the current code."""


def via_ui(cwd):
    """True when the diff of the repo at cwd touches UI, False when it does not (tier.py's `ui` flag). ViaUnknown when
    tier.py is missing, fails, times out, prints something odd, or reports that it could not read the diff."""
    path = os.path.normpath(os.path.join(os.path.dirname(SCRIPT), TIER_PY))
    if not os.path.isfile(path):
        raise ViaUnknown(f"tier.py not found at {path} (re-run the sync)")
    timeout = TIER_TIMEOUT
    if DEADLINE is not None:
        timeout = min(TIER_TIMEOUT, DEADLINE - time.monotonic())
        if timeout <= 0:
            raise GateTimeout(TIMED_OUT)
    try:
        r = subprocess.run([sys.executable, "-B", path, "--cwd", cwd], capture_output=True, text=True,
                           stdin=subprocess.DEVNULL, timeout=timeout)
    except subprocess.TimeoutExpired:
        raise ViaUnknown("tier.py timed out") from None
    if r.returncode != 0:
        detail = " ".join(r.stderr.split())[:200]
        raise ViaUnknown(f"tier.py exit {r.returncode}" + (f": {detail}" if detail else ""))
    try:
        data = json.loads(r.stdout)
    except ValueError:
        raise ViaUnknown("tier.py printed something that is not JSON") from None
    return via_flag(data)


def via_flag(data):
    """The `ui` bool of tier.py's JSON object. ViaUnknown for a fallback result or a missing or odd `ui` or
    `fallback`. A result with no boolean `fallback` comes from a tier.py older than this gate (its "could not read the
    diff" result says `ui: false` too), so it cannot be trusted to mean "no UI"."""
    if not isinstance(data, dict) or not isinstance(data.get("ui"), bool):
        raise ViaUnknown("tier.py printed no boolean `ui`")
    if not isinstance(data.get("fallback"), bool):
        raise ViaUnknown("tier.py printed no boolean `fallback`: it is older than this gate (re-run the sync)")
    if data["fallback"]:
        why = "; ".join(str(x) for x in data.get("reasons") or [] if isinstance(x, str))
        raise ViaUnknown("tier.py could not read the diff" + (f" ({why})" if why else ""))
    return data["ui"]


def read_record(path):
    """The JSON object in a Via record file, or None when the file is missing. ValueError when it is unreadable."""
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    except FileNotFoundError:
        return None
    except (OSError, ValueError) as e:
        raise ValueError(f"cannot read {os.path.basename(path)} ({e})") from None
    if not isinstance(data, dict):
        raise ValueError(f"{os.path.basename(path)} is not a JSON object")
    return data


def valid_skip(cwd):
    """(reason, tree) of a skip that covers the current code on this branch, else None."""
    try:
        skip = read_record(git_path(VIA_SKIP_FILE, cwd))
    except ValueError:
        return None
    reason = " ".join(str(skip.get("reason") or "").split()) if skip else ""
    if (reason and isinstance(skip.get("tree"), str) and covers(cwd, skip["tree"])
            and skip.get("branch") == current_branch(cwd)):
        return reason, skip["tree"]
    return None


def via_status(cwd):
    """(kind, text, tree) for a diff that touches UI. kind "pass" (text: a note, maybe empty), "skip" (text: the
    reason) or "block" (text: why, to finish `this diff touches UI, and ...`). tree: the tree the pass or skip was
    recorded for (None for a block). Strict: a record counts only for the working tree or HEAD it was written for,
    so any later change makes it stale."""
    got = via_pass(cwd)
    if got[0] != "block":  # a real pass wins over a skip, as it does in verify-via
        return got
    skip = valid_skip(cwd)
    return ("skip", skip[0], skip[1]) if skip else got


def via_pass(cwd):
    """via_status for the pass record alone: ("pass", note, tree) or ("block", why, None)."""
    try:
        rec = read_record(git_path(VIA_OK_FILE, cwd))
    except ValueError as e:
        return "block", f"its Via record is unreadable: {e}", None
    if rec is None:
        return "block", "no `/via check` pass is recorded for it", None
    tree = rec.get("tree")
    if not isinstance(tree, str) or not covers(cwd, tree):
        now = once(worktree_tree, cwd)
        return "block", (f"the code changed after the Via pass (pass tree {str(tree)[:10]}, now {now[:10]}): "
                         "the check has to run again"), None
    open_findings = rec.get("findings_open")
    if type(open_findings) is not int or open_findings != 0:
        return "block", f"the Via pass has open findings ({open_findings!r}) or does not say", None
    pending = rec.get("pending_human")
    if pending is not None and (type(pending) is not int or pending < 0):
        return "block", f"the Via pass has an unreadable pending_human ({pending!r})", None
    if type(pending) is int and pending > 0:
        ids = ", ".join(str(x) for x in rec.get("pending_ids") or [])
        return "pass", f"Via check passed with {pending} finding(s) waiting for a human ({ids}). Not blocking.", tree
    return "pass", "", tree


def via_touches_ui(cwd):
    """True when the diff touches UI. A diff tier.py cannot classify counts as UI when a skip covers this code (the
    user's way out, e.g. a repo with no origin/main); otherwise ViaUnknown."""
    try:
        return once(via_ui, cwd)
    except ViaUnknown:
        if valid_skip(cwd):
            return True
        raise


def via_blocked(cwd):
    """(message, note). message: why a PR create from cwd is blocked on the Via rule, else None. note: text to show
    when it is allowed. Any error blocks: a diff the gate cannot classify is treated as UI."""
    try:  # in_repo too: it re-raises a git error or timeout, and an escaped exception would let the create through
        if not in_repo(cwd) or not via_touches_ui(cwd):
            return None, ""
        kind, text, _ = via_status(cwd)
    except Exception as e:
        return VIA_ERROR_BLOCK.format(error=f"{type(e).__name__}: {e}", script=SCRIPT), ""
    if kind == "block":
        return VIA_BLOCK.format(why=text), ""
    return None, text


def via_body_blocked(cwd, source):
    """Message when this diff touches UI and the PR body has no `Via-Check:` line for HEAD's tree, or the Via record
    behind it is for uncommitted code (the PR carries HEAD only; the review mark has the same rule)."""
    if not in_repo(cwd) or not via_touches_ui(cwd):
        return None
    text, _ = body_text(source, cwd)
    if text is None:
        return None  # the review body check already blocks a body it cannot read
    head = once(head_tree, cwd)
    kind, _, tree = via_status(cwd)
    lines = [m for m in VIA_LINE.finditer(text.replace("\r\n", "\n").replace("\r", "\n"))
             if head and m.group(1).lower() == head]
    # The line must say what is recorded: a body with a plain line for a recorded skip would reach CI as a pass,
    # and CI would never ask for the via-skip label.
    if not any(bool(m.group(2)) == (kind == "skip") for m in lines):
        return VIA_BODY_BLOCK
    return VIA_DIRTY_BLOCK if kind != "block" and tree != head else None


def via_line(cwd, head):
    """The `Via-Check:` line `attest` prints for HEAD's tree: None when the diff is not UI, ViaMissing when it is UI
    and has no valid pass or skip. ViaUnknown when tier.py cannot tell."""
    if not via_touches_ui(cwd):
        return None
    kind, text, tree = via_status(cwd)
    if kind == "block":
        raise ViaMissing(f"this diff touches UI, and {text}")
    if tree != head:
        raise ViaMissing("this diff touches UI, and the Via record is for uncommitted code, not HEAD: commit it, "
                         "or run `/via check` again on the committed code")
    return f"Via-Check: {head}" if kind == "pass" else f"Via-Check: {head} skipped: {text}"


def unattended():
    return os.environ.get("VIA_UNATTENDED", "").strip().lower() in ("1", "true", "yes")


def via_skip(argv):
    """`--via-skip "<reason>"`: record a skip of the Via check for the current working tree and branch. The user's
    call, never an unattended run's. Refuses an empty, flag-like or secret-shaped reason."""
    i = argv.index("--via-skip") + 1
    reason = " ".join(argv[i].split()) if i < len(argv) else ""
    if not reason or reason.startswith("--"):
        print('Blocked: --via-skip needs a reason: review-gate.py --via-skip "<why>". Nothing recorded.',
              file=sys.stderr)
        return 2
    if SECRET_RE.search(reason):
        print("Blocked: the skip reason looks like a secret, and it goes into the PR body. Nothing recorded.",
              file=sys.stderr)
        return 2
    if unattended():
        print("Blocked: an unattended run (VIA_UNATTENDED) cannot skip the Via check; only the user can. "
              "Nothing recorded.", file=sys.stderr)
        return 2
    cwd = os.getcwd()
    try:
        branch = current_branch(cwd)
        if branch == "HEAD":
            print("Blocked: HEAD is detached, and a skip covers only the branch it was recorded on.", file=sys.stderr)
            return 2
        record = {"tree": worktree_tree(cwd), "branch": branch, "reason": reason,
                  "time": time.strftime("%Y-%m-%dT%H:%M:%S")}
        path = git_path(VIA_SKIP_FILE, cwd)
        with open(path, "w", encoding="utf-8") as f:
            json.dump(record, f)
    except (OSError, RuntimeError, GateTimeout) as e:
        print(f"Blocked: could not record the skip: {e}", file=sys.stderr)
        return 2
    print(f"Via check skipped for this code: {reason}. `review-gate.py attest` now prints the `Via-Check: <tree> "
          "skipped: ...` line for the PR body; CI then needs the via-skip label from the repo owner.")
    return 0


def verify_via(argv):
    """`verify-via --tier-json FILE --text-file F [--text-file G ...] --tree HASH` (CI, NFX-20): exit 0 when tier.py's
    JSON for the PR diff says no UI, or a `Via-Check: HASH` line is in a file. A `Via-Check: HASH skipped: <reason>`
    line prints `Via check skipped: <reason>` (CI then needs the via-skip label). Only the line for HASH counts, so
    a later push makes a skip stale. The outcome is always the first line printed, so CI can compare it exactly: a
    reason is free text and must never decide the outcome. A fallback result, unreadable JSON, or a UI diff without
    a line exits 2. A skip line for HASH wins over a plain line for it, in any file (NFX-145)."""
    tier_json, tree = option(argv, "--tier-json"), option(argv, "--tree")
    files = [argv[i + 1] for i, a in enumerate(argv[:-1]) if a == "--text-file"]
    if not tier_json or not tree or not files:
        print("Blocked: usage: review-gate.py verify-via --tier-json FILE --text-file FILE --tree HASH",
              file=sys.stderr)
        return 2
    try:
        with open(tier_json, encoding="utf-8") as f:
            ui = via_flag(json.load(f))
    except (OSError, ValueError) as e:  # ViaUnknown is a ValueError
        print(f"Blocked: cannot check the Via rule: {e}. Re-run the job; CI cannot tell whether this PR touches UI.",
              file=sys.stderr)
        return 2
    if not ui:
        print("Via check not needed.")
        return 0
    skipped = passed = None
    for path in files:
        try:
            with open(path, encoding="utf-8", errors="replace") as f:
                text = f.read().replace("\r\n", "\n").replace("\r", "\n")
        except OSError as e:
            print(f"Blocked: cannot read {path}: {e}", file=sys.stderr)
            return 2
        for m in VIA_LINE.finditer(text):
            if m.group(1).lower() != tree.strip().lower():
                continue
            if m.group(2):
                skipped = skipped or m.group(2)
            else:
                passed = True
    if skipped:  # NFX-145: a skip line wins over a plain line, in any file, so the label check always sees it
        print(f"Via check skipped: {skipped}")
        return 0
    if passed:
        print("Via check verified.")
        return 0
    print(f"Blocked: this PR touches UI and has no `Via-Check: {tree}` line in the PR description or last commit "
          "message. Run `/via check`, then `review-gate.py attest` on the final code and paste its lines.",
          file=sys.stderr)
    return 2


def can_create(tool):
    """Whether a tool of this name can open a PR (the hook matcher sends only these, plus look-alikes)."""
    return tool.lower() in ("bash", "powershell") or bool(MCP_PR_CREATE.search(tool))


COPY_BLOCK = """\
Blocked: the gate copy differs from main: {path} is not the review gate the default branch has.
A branch could edit its own gate to pass, so a PR is not opened from here. Restore it (git checkout <the default branch's origin ref> -- .claude/hooks)
or, if the change is intended, merge it to main first. CI is the real check.
"""


def copy_differs(path):
    """True when the gate or the parser next to `path` is not byte for byte this one. Anything but a regular file of
    the same size (a missing file, a FIFO that would hang the read, a link to /dev/zero) counts as different."""
    here = os.path.dirname(SCRIPT)
    for ours, theirs in ((SCRIPT, path), (os.path.join(here, "pr_create_parser.py"),
                                          os.path.join(os.path.dirname(path), "pr_create_parser.py"))):
        try:
            info = os.stat(theirs)
            if not stat.S_ISREG(info.st_mode):
                return True
            with open(ours, "rb") as a:
                want = a.read()
            if info.st_size != len(want):
                return True
            with open(theirs, "rb") as b:
                if b.read(len(want) + 1) != want:
                    return True
        except Exception:
            return True
    return False


def gate(argv):
    """Claude PreToolUse hook: parse the payload, then ask evaluate(). A hook that times out lets the call
    through, so the gate keeps to the budget the hook command passes (`--budget N`, below its timeout)."""
    start_budget(budget(argv))
    tool = None
    try:
        payload = json.loads(sys.stdin.buffer.read().decode("utf-8-sig"))
        tool = payload.get("tool_name")
        tool_input = payload.get("tool_input") or {}
        command = tool_input.get("command", "")
        body = tool_input.get("body")  # a create-PR MCP tool's PR body
        cwd = payload.get("cwd") or os.getcwd()
        if not all(isinstance(x, str) for x in (tool, command, cwd)):
            raise TypeError("tool_name, cwd and tool_input.command must be strings")
    except Exception as e:
        if isinstance(tool, str) and not can_create(tool):
            return 0  # a tool that cannot open a PR: never break unrelated work
        print(PAYLOAD_BLOCK.format(error=f"{type(e).__name__}: {e}"), file=sys.stderr)
        return 2
    code = evaluate(tool, command, cwd, body, option(argv, "--repo-copy"))
    if code == 0 and tool.lower() in ("bash", "powershell"):
        warnings = []
        commit_w = commit_warning_text(command, cwd, tool.lower() == "powershell")  # NFX-86: advisory, never blocks
        if commit_w:
            warnings.append(commit_w)
        if tool.lower() == "bash":
            zsh_w = zsh_var_command_warning(command)  # NFX-247: advisory, never blocks
            if zsh_w:
                warnings.append(zsh_w)
        if warnings:
            print(hook_warning_json("\n".join(warnings)))
    return code


BODY_BLOCK = """\
Blocked: {why}
CI compares that line with HEAD's tree, so a PR opened without it fails there. {fix}
"""

BODY_FIX = """Put these lines in the PR body, each on its own line (output of `review-gate.py attest`):
{lines}
Then pass the body with --body "..." or --body-file FILE (a heredoc inside --body "$(cat <<'EOF' ... EOF)" works too)."""

BODY_NO_LINES = """The gate cannot print the lines to paste: {error}
Fix that, run python3 "{script}" attest, and put its lines in the PR body."""

# NFX-135: where a repo keeps its PR template, first match wins. The gate runs in every repo, so the message
# names the file that exists there, never a fixed path.
PR_TEMPLATES = (".github/pull_request_template.md", "claude/templates/pull_request_template.md")


def pr_template(cwd):
    """Repo-relative path of the first PR template that exists at the repo root, else None. A git failure or an
    unreadable folder gives None; GateTimeout still propagates."""
    try:
        root = git(["rev-parse", "--show-toplevel"], cwd)
    except RuntimeError:
        return None
    return next((p for p in PR_TEMPLATES if os.path.isfile(os.path.join(root, *p.split("/")))), None)


BODY_WHY = {
    "none": "this PR create passes no PR body, so it has no `Review-Gate: <HEAD tree>` line.",
    "missing": "the PR body has no `Review-Gate: <HEAD tree>` line on a line of its own.",
    "dynamic": "the PR body has no literal `Review-Gate: <HEAD tree>` line (the body is built at run time, "
               "so the gate reads only its literal text).",
    "fill": "this PR create uses --fill with no --body or --body-file; the gate reads only an explicit body, "
            "so it has no `Review-Gate: <HEAD tree>` line.",
    "interactive": "this PR create can change its body after the gate has read it (--web, --editor or "
                   "--recover). Pass the body with --body or --body-file and drop that flag.",
    "written": "this command also writes or reads the body file the create uses, but the gate reads it before "
               "the command runs. Write the body file in a separate call, then run the create.",
    "stdin": "this PR create reads its body from stdin (--body-file -), which the gate cannot read.",
    "unknown": "the gate cannot read this PR create's body (it runs through a variable, a pipe into a shell or "
               "an argument built at run time).",
}


def _heredoc_body(command, path_text):
    """If command writes path_text via one literal `cat` heredoc before `gh pr create` (with no other
    writes to path_text), return the heredoc body text; else None."""
    esc = re.escape(path_text)
    qpath = rf"(?:['\"]?{esc}['\"]?)"
    pat = re.compile(
        r"(?:^|[;&|\n])\s*cat\s+(?:"
        + rf"(?<!>)>\s*{qpath}\s*<<(-?)\s*(?:(['\"])(\w+)\2|\\(\w+)|(\w+))"
        + r"|"
        + rf"<<(-?)\s*(?:(['\"])(\w+)\7|\\(\w+)|(\w+))\s*(?<!>)>\s*{qpath}"
        + r")[ \t]*\r?\n",
    )
    matches = list(pat.finditer(command))
    if len(matches) != 1:
        return None
    m = matches[0]
    strip_tabs = bool(m.group(1) or m.group(6))
    quoted = bool(m.group(2) or m.group(4) or m.group(7) or m.group(9))
    delim = m.group(3) or m.group(4) or m.group(5) or m.group(8) or m.group(9) or m.group(10)
    close_pat = re.compile(r"^" + (r"\t*" if strip_tabs else "") + re.escape(delim) + r"\r?$", re.M)
    close = close_pat.search(command, m.end())
    if not close:
        return None
    body = command[m.end():close.start()]
    if not quoted and ("$" in body or "`" in body):
        return None
    outside = command[:m.start()] + "\n" + command[close.end():]
    tok = re.compile(r"(?<![\w./~-])" + esc + r"(?![\w./-])")
    rem = list(tok.finditer(outside))
    if not rem or rem[0].start() < m.start():
        return None
    if len(rem) == 1:
        return body
    if len(rem) == 2 and _is_trailing_rm(outside, rem[1].start()):
        return body
    return None


def _is_trailing_rm(command, use_pos):
    """True when the path mention at use_pos is a trailing `rm` cleanup after `gh pr create`."""
    before = command[:use_pos]
    return bool(re.search(r"\bgh\b.*\bpr\b.*\bcreate\b.*(?:&&|;|\|\||\n)\s*rm\s+(?:-[a-zA-Z]+\s+)*['\"]?$",
                          before, re.S))


def written(source, command):
    """source, or its literal heredoc body when written via one `cat` heredoc in the same command,
    or kind "written" when the command otherwise mutates the body file before `gh pr create` runs."""
    word = source.get("value")
    if source["kind"] != "file" or not word or not word.text:
        return source
    esc = re.escape(word.text)
    uses = list(re.finditer(r"(?<![\w./~-])" + esc + r"(?![\w./-])", command))
    if len(uses) <= 1:
        return source
    if len(uses) == 2 and _is_trailing_rm(command, uses[1].start()):
        return source
    if pr_create_parser is not None:
        body = _heredoc_body(command, word.text)
        if body is not None:
            return {"kind": "text", "value": pr_create_parser.Word(body, False)}
    return {"kind": "written"}


def body_text(source, cwd):
    """(text, why): the PR body text and the reason to give when it has no line for HEAD, or (None, reason)
    when the gate cannot read a body."""
    kind, word = source["kind"], source.get("value")
    if kind == "mcp":
        return (word, BODY_WHY["missing"]) if isinstance(word, str) else (None, BODY_WHY["none"])
    if kind == "text":
        return word.text, BODY_WHY["dynamic" if word.dynamic else "missing"]
    if kind == "file":
        if word.dynamic:
            return None, f"the gate cannot read the body file `{word.text}`: its path is built at run time."
        path = os.path.join(cwd, os.path.expanduser(word.text))
        try:
            if not os.path.isfile(path):  # a FIFO or a device would hang the hook
                raise OSError(f"not a regular file: {path}")
            with open(path, encoding="utf-8", errors="replace") as f:
                return f.read(), BODY_WHY["missing"]
        except OSError as e:
            return None, (f"the gate cannot read the body file {word.text} ({e.strerror or e}). "
                          "Write it before the PR create runs.")
    return None, BODY_WHY.get(kind, BODY_WHY["unknown"])


def marked_tree(cwd):
    """The tree the review mark was recorded for, or None."""
    try:
        with open(git_path("claude-review-ok", cwd), encoding="utf-8") as f:
            tree = json.load(f).get("tree")
    except (OSError, ValueError, AttributeError):
        return None
    return tree if isinstance(tree, str) else None


def body_blocked(cwd, source):
    """Message when the PR body has no `Review-Gate:` line for HEAD's tree, else None. Runs after check_repo,
    so outside a repo (where check_repo allows) there is nothing to judge either."""
    if not in_repo(cwd):
        return None
    text, why = body_text(source, cwd)
    if text is not None:
        hashes, head = attested_trees(text), once(head_tree, cwd)
        if head and head in hashes:
            if marked_tree(cwd) == head:
                return None
            why = ("the PR body names HEAD's tree, but the review mark is for other code (the uncommitted "
                   "working tree): HEAD itself was not reviewed. Commit the reviewed changes, then attest again.")
        elif hashes:
            why = (f"the PR body's `Review-Gate:` line names tree {hashes[-1][:10]}, but HEAD's tree is "
                   f"{(head or 'unknown')[:10]}: the code changed after the attest.")
    try:
        fix = BODY_FIX.format(lines="\n".join("    " + x for x in attestation(cwd, clean=False)))
        if once(worktree_tree, cwd) != once(head_tree, cwd):
            fix += ("\nThe working tree differs from HEAD; that is fine for the PR (CI checks HEAD), but "
                    "`review-gate.py attest` itself wants it clean: commit or clean first.")
    except NO_ATTESTATION as e:
        fix = BODY_NO_LINES.format(error=e, script=SCRIPT)
    template = pr_template(cwd)
    if template:
        fix += "\nPR template: " + template
    return BODY_BLOCK.format(why=why, fix=fix)


def evaluate(tool, command, cwd, body=None, repo_copy=None):
    """Exit code for one tool call. The single decision path for the hook and for `check`.
    body: the PR body of a create-PR MCP tool (shell commands carry theirs in the command).
    repo_copy: the repo's own copy of this gate (--repo-copy), which a PR create must match (NFX-107)."""
    global TREES
    TREES = {}
    try:
        return decide(tool, command, cwd, body, repo_copy)
    finally:
        TREES = None


def decide(tool, command, cwd, body, repo_copy=None):
    if MCP_PR_CREATE.search(tool):
        calls = [(cwd, {"kind": "mcp", "value": body})]
    elif PARSER_ERROR:
        if not re.search(r"\bgh\b.*\bpr\b", re.sub(r"[\"'\\`]", "", str(command)), re.S | re.I):
            return 0  # quotes are dropped first, so `g""h "pr" cre'ate'` is still caught
        print(PARSER_BLOCK.format(error=PARSER_ERROR, script=SCRIPT), file=sys.stderr)
        return 2
    else:
        try:
            found = create_calls(command, cwd, tool.lower() == "powershell")
            if any(args == API for _, args in found):  # names its repo itself: blocks in any folder
                print(API_BLOCK, file=sys.stderr)
                return 2
            # Every create gets the review check. Shell code the parser cannot read (`eval "$X"`) may hide
            # another create, so its body counts as unreadable. An unknown program (`"$EDITOR" x`) is suspected
            # only from the raw text, which a readable create in the same command explains: its body is
            # judged only when there is no readable create to judge instead.
            # A readable create explains a mention only one for one: `$R` next to a `--dry-run` create may be
            # the real one.
            readable = sum(args not in (None, HIDDEN) for _, args in found)
            explained = readable >= count_creates(command)
            calls = [(d, None if args is None and explained else {"kind": "unknown"} if args in (None, HIDDEN)
                      else written(pr_body(args), command)) for d, args in found]
        except Exception:
            if isinstance(command, str) and mentions_api_create(command):
                print(API_BLOCK, file=sys.stderr)
                return 2
            if not (isinstance(command, str) and mentions_create(command)):
                return 0
            calls = [(None if CD_MENTION.search(command) else cwd, {"kind": "unknown"})]  # the parse lost any cd
    if calls and repo_copy and copy_differs(repo_copy):
        print(COPY_BLOCK.format(path=repo_copy), file=sys.stderr)
        return 2
    if calls and not MCP_PR_CREATE.search(tool) and isinstance(command, str) and GIT_REPO_VARS.search(command):
        print(GIT_VARS_BLOCK, file=sys.stderr)
        return 2
    for d in dict.fromkeys(d for d, _ in calls):
        code = check_repo(d)
        if code:
            return code
    notes = []
    for d in dict.fromkeys(d for d, _ in calls):  # NFX-20: a UI diff also needs a Via pass or skip
        msg, note = via_blocked(d)
        if msg:
            print(msg, file=sys.stderr)
            return 2
        if note:
            notes.append(note)
    for d, source in calls:  # every repo has a valid review: now each create's body must attest HEAD
        if source is None:
            continue
        try:
            msg = body_blocked(d, source) or via_body_blocked(d, source)
        except Exception as e:  # this is a create, so a body the gate cannot check must not let it through
            msg = ERROR_BLOCK.format(error=e, script=SCRIPT)
        if msg:
            print(msg, file=sys.stderr)
            return 2
    for note in dict.fromkeys(notes):
        print(note)
    return 0


if __name__ == "__main__":
    if sys.argv[1:2] == ["check"]:
        sys.exit(check(sys.argv))
    if sys.argv[1:2] == ["marker"]:
        if sys.argv[2:]:
            print("Usage: review-gate.py marker (no other arguments).", file=sys.stderr)
            sys.exit(2)
        sys.exit(marker_hash(os.getcwd()))
    if sys.argv[1:2] == ["attest"]:
        if sys.argv[2:]:
            print("Usage: review-gate.py attest (no options; `--mark --base BRANCH` names a non-default base).",
                  file=sys.stderr)
            sys.exit(2)
        sys.exit(attest(os.getcwd()))
    if sys.argv[1:2] == ["run-check"]:
        sys.exit(run_check_ref(sys.argv))
    if sys.argv[1:2] == ["verify-attestation"]:
        sys.exit(verify_attestation(sys.argv))
    if sys.argv[1:2] == ["verify-tier"]:
        sys.exit(verify_tier(sys.argv))
    if sys.argv[1:2] == ["check-branch"]:
        sys.exit(check_branch(sys.argv))
    if sys.argv[1:2] == ["check-commits"]:
        sys.exit(check_commits(sys.argv))
    if sys.argv[1:2] == ["verify-via"]:
        sys.exit(verify_via(sys.argv))
    if "--allow-branch" in sys.argv:
        sys.exit(allow_branch(sys.argv))
    if "--via-skip" in sys.argv:
        sys.exit(via_skip(sys.argv))
    sys.exit(mark(sys.argv) if "--mark" in sys.argv else gate(sys.argv))
