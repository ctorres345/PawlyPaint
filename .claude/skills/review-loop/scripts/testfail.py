#!/usr/bin/env python3
"""Check that the tests a change adds fail without the change, and stamp the verdict (NFX-190).

Python 3.11+, standard library only; runs the same on macOS and Windows.

    python3 -B testfail.py run [--base HASH]
    python3 -B testfail.py attest [--base HASH]
    python3 -B testfail.py delta --tree1 TREE

`run` splits the diff against the base (default: the merge base review-loop uses) into test files and production files,
copies the working tree into a temporary git clone outside the repo, and runs the project's check command there twice:
with the change (it must pass), then with every changed file that is not a test restored to the base (docs too;
files the change added are deleted), so only the changed tests differ from the base. A name the passing run also
printed does not count. With a valid `run-check --stamp` stamp for the same tree, branch and check (matched as
--mark matches it, and left for --mark), the restored run goes first: a pass is `no` after one run; a failure still
runs the with-change half after it. A `  with change:` line says which happened (NFX-209). It prints
    Tests-Fail-Without: <verdict> <tree> base:<hash>
and, for `yes`, one `  failing: <name>` line per failing test. Verdicts:
    yes            the restored run failed and named a failing test, or could not import  exit 0
                   an added production module (`failing: import <path>`)
    no             the restored run passed: the tests do not cover the change             exit 1
    build          the restored run failed and named nothing (build or import error)      exit 1
    baseline-fail  the check fails with the change, so nothing can be concluded            exit 1
    n/a            no production file or no test file changed                              exit 0
                   (comments only) after base:<hash> when both changed but `comment_check.py verify` (next to
                   this file) finds only comments and leaves no file to the suite; nothing runs (NFX-251). A
                   missing or crashing comment_check.py, or a file it leaves to the suite, runs as above
Exit 2 prints a reason to stderr and nothing to stdout (timeout, detached HEAD, no check command, tree changed).
NFX-222: a Python import error naming a .py file the change added splits by who else names that module. When a file
that is not a test (docs count) names it, it is production, and the verdict is `yes`. When only tests name it, it is a
helper: a note says to list it in `[check] tests`. A `build` also lists `  suite: <name>` for each failing suite the
log names. These notes go in the stamp, so `attest` prints them too.
The check, its timeout and its three optional keys come from `[check]` in .nousfx/project.toml, read where the gate
reads it (the default branch's copy when it has one):
    tests = ["glob", ...]       test files; default is test_*, *_test.*, a tests/ folder, a Gradle test source set
                                (src/test*/, src/androidTest*/, src/*Test/), or a *Test.* / *Tests.* name outside
                                src/main/, src/*Main/ and src/testFixtures/
    failure_pattern = "regex"   matched per line against the restored run's output; group 1 (or the whole match) is a
                                failing test's name; default covers unittest, pytest, go, cargo,
                                Gradle and Flutter
    setup = "command"           installs the gitignored dependencies the check needs (`npm ci`, `flutter pub get`);
                                run in the clone, never in the real tree (NFX-296, install_dependencies)

A finished run writes a signed stamp in the git dir (claude-testfail-pass) binding tree, branch, base, check and
config. `attest` never runs anything: it prints the same line, with run's exit code, for a stamp that matches the
current tree, else exits 2.
Both clone runs hold one machine-wide suite slot, taken after the clone (NFX-217; rules in suite_slot.py).
`delta` (NFX-242) is `run` for review-loop's delta round: the base is the snapshot tree the last reviewer saw, the head
is the working tree. It prints `Delta-Tests: <verdict> <tree> base:<tree1>`, with two differences: a production change
with no changed test file is `no` (nothing runs), and the wait for a suite slot is limited to the check's timeout. It
neither writes nor removes the stamp, which belongs to the whole diff.
The gate is the one --mark runs, never a project's own .claude/hooks or .gemini/... copy (NFX-214, NFX-316; gate_paths).
The real working tree and index are never written; a run that finds the tree changed refuses. Same trust limits as
prove.py: see docs/review-gate.md.
"""
import argparse
import collections
import contextlib
import fnmatch
import hashlib
import importlib.util
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
KIND = "testfail"
LABEL = "Tests-Fail-Without"
DELTA_LABEL = "Delta-Tests"
NEAREST_CASE = "not shown: a test of the nearest case a check must still refuse or keep (references/testfail.md)"
COMMENTS_ONLY = "comments only"
NO_TEST_CHANGED = "no failing test: no test file changed"
MAX_NAMED = 20
TAIL_LINES = 20
RESTORE_BATCH = 100  # paths per git command, so the command line stays short on Windows
CLONE_PARENT_PREFIX = "testfail-"
CLONE_DIR = "repo"
FLUTTER_CLONE_PATH = r"(?=/|[A-Za-z]:[\\/])(?:.*[\\/]" + CLONE_PARENT_PREFIX + r"[^\\/]+[\\/]" + CLONE_DIR + r"[\\/])?"
FLUTTER_NOT_A_LOAD_FAILURE = r"(?!loading .*_test\.dart(?: |$))"
FLUTTER_TEST = FLUTTER_CLONE_PATH + r"(.*?_test\.dart: " + FLUTTER_NOT_A_LOAD_FAILURE + r".+?)"
# The summary lists 4 tests when more than 5 fail, and [E] lines have no path when one file runs, so both are read.
FLUTTER_PROGRESS_FAILURE = r"^\d+:\d\d \+\d+(?: ~\d+)?(?: -\d+)?: " + FLUTTER_TEST + r"(?<! - did not complete) \[E\]$"
FLUTTER_SUMMARY_FAILURE = r"^  " + FLUTTER_TEST + r"(?<! \(did not complete\))$"
DEFAULT_PATTERN = "|".join([
    r"^(?:FAIL|ERROR): (\S+ \((?!unittest\.loader)[^)]*\))",  # unittest; _FailedTest is an import error, not a test
    r"^FAILED (\S+::\S+)",                                    # pytest (not unittest's "FAILED (errors=1)")
    r"^--- FAIL: (\S+)",                                       # go
    r"^test (\S+) \.\.\. FAILED$",                             # cargo
    r"^(\S.* > \S.*) FAILED$",                                 # Gradle
    FLUTTER_PROGRESS_FAILURE,
    FLUTTER_SUMMARY_FAILURE,
])
# Python's import errors, found anywhere in a line (pytest prefixes them with "E   "): the missing module, or the name
# a `from pkg import n` could not find, read as the module pkg.n (NFX-222).
IMPORT_ERROR = re.compile(r"ModuleNotFoundError: No module named '([\w.]+)'"
                          r"|ImportError: cannot import name '(\w+)' from '([\w.]+)'")
TEST_SOURCE_SET = re.compile(r"(?:test|androidTest)(?:[A-Z]\w*)?$")
RUN_CHECKS_SUITE_FAILED =r"^FAIL (\S+) \(\d+s\)$"
UNITTEST_MODULE_UNLOADABLE = r"^ERROR: \S+ \(unittest\.loader\._FailedTest\.(\S+)\)$"
PYTEST_COLLECTION_ERROR = r"ERROR collecting (\S+)"
SUITE_LINE = re.compile("|".join([RUN_CHECKS_SUITE_FAILED, UNITTEST_MODULE_UNLOADABLE, PYTEST_COLLECTION_ERROR]), re.M)
DEPENDENCY_FILES = ("package.json", "package-lock.json", "npm-shrinkwrap.json", "yarn.lock", "pnpm-lock.yaml",
                    "pubspec.yaml", "pubspec.lock", "requirements*.txt", "pyproject.toml", "poetry.lock", "uv.lock",
                    "Pipfile", "Pipfile.lock", "setup.py", "setup.cfg", "environment.yml", "bun.lock", "bun.lockb",
                    "Gemfile", "Gemfile.lock", "composer.json", "composer.lock")
DEPENDENCY_FOLDER_FILE = re.compile(r"(?:^|/)requirements/[^/]+\.txt$")
ACTIVE_ENVIRONMENTS = ("VIRTUAL_ENV", "CONDA_PREFIX")
GIT_ENV_VARS = ("GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR")  # as the gate's run_check drops them
RUNNING_MARKER = "claude-testfail-running"  # read by claude/hooks/testfail-running.py (NFX-271)
VERDICT_EXIT = {"yes": 0, "n/a": 0, "no": 1, "build": 1, "baseline-fail": 1}
WITH_CHANGE_SOURCE = {  # the `with change:` line run and attest print (NFX-209)
    "stamp": "run-check --stamp pass for this tree; not run again",
    "fallback": "run in the clone after the restored run failed (a run-check stamp stands in only for a no)",
    "clone": "run in the clone",
}


class Refused(Exception):
    """A reason to stop with exit 2."""


def fail(message):
    print(f"Blocked: {message}", file=sys.stderr)
    return 2


@contextlib.contextmanager
def refusing(what):
    """Turn any error but a Refused into one that starts with `what`."""
    try:
        yield
    except Refused:
        raise
    except Exception as e:
        raise Refused(f"{what}: {e}") from None


def home_dir():
    """The home from the user record, not $HOME: a repo's committed settings `env` block can set HOME (NFX-214).
    Windows has no pwd, so there it is USERPROFILE, which that block can also set; so can PYTHONPATH, on every OS,
    for a script run as `python3 -B` (a stated limit in docs/review-gate.md). "" when unknown: never the cwd."""
    try:
        import pwd
        home = pwd.getpwuid(os.getuid()).pw_dir
    except ImportError:
        home = os.environ.get("USERPROFILE") or os.path.expanduser("~")
    return os.path.realpath(home) if home and os.path.isabs(home) else ""


def gate_paths(cwd):
    """Where the review gate may come from, reader first (NFX-214; the rule via_run.py follows, NFX-207), as
    (path, kind) pairs, plus the trusted paths a refusal names. The gate --mark runs comes first:
      installed  <home>/.claude/hooks/review-gate.py
      agy        <home>/.gemini/config/plugins/nousfx/hooks/review-gate.py, hash-checked against hooks.json (NFX-316)
      cloud      <git-dir>/nousfx-gate/current/hooks/review-gate.py, the default branch's copy the project hook
                 extracts when there is no ~/.claude. git runs with every GIT_* variable dropped: a committed
                 settings `env` block could point GIT_DIR at a fake git dir in the repo.
      checkout   only in a NousFX checkout: the gate next to the skills folder, abspath then realpath. A project copy
                 sits in .claude/skills/review-loop/scripts, and its sibling .claude/hooks/review-gate.py is a repo
                 file the branch under review can edit, so it is never a candidate. The checkout is told by the
                 invoked path: the folder holding skills/ and hooks/ is named `claude` (NousFX's source layout) for
                 both the abspath and the realpath. Projects, ~/.claude and anything else are `.claude` or another
                 name; a committed link from .claude/skills into a claude/ folder still has a `.claude` abspath."""
    home = home_dir()
    installed = os.path.join(home or "<home>", ".claude", "hooks", "review-gate.py")
    agy = os.path.join(home or "<home>", ".gemini", "config", "plugins", "nousfx", "hooks", "review-gate.py")
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    # A committed folder that looks like a bare repo is not a git dir: --show-toplevel fails inside any git dir,
    # and safe.bareRepository=explicit (git 2.38+) refuses bare discovery as a second layer.
    try:
        r = subprocess.run(["git", "-c", "safe.bareRepository=explicit", "rev-parse", "--absolute-git-dir",
                            "--show-toplevel"], cwd=cwd, env=env, capture_output=True, text=True,
                           stdin=subprocess.DEVNULL, timeout=30)
        git_dir = (r.stdout.splitlines() + [""])[0] if r.returncode == 0 else ""
    except (OSError, subprocess.SubprocessError):
        git_dir = ""  # not a repo, or no git: no cloud copy to find
    cloud = os.path.join(git_dir or "<git-dir>", "nousfx-gate", "current", "hooks", "review-gate.py")
    paths = ([(installed, "installed"), (agy, "agy")] if home else []) + ([(cloud, "cloud")] if git_dir else [])
    roots = [os.path.normpath(os.path.join(os.path.dirname(me), "..", "..", ".."))
             for me in (os.path.abspath(__file__), os.path.realpath(__file__))]
    if all(os.path.basename(root) == "claude" for root in roots):
        # normpath, so the `..` steps are taken in the path as written: the OS would walk them through a symlink
        paths += [(os.path.join(root, "hooks", "review-gate.py"), "checkout") for root in roots]
    return paths, (installed, agy, cloud)


def find_gate(cwd):
    """The first gate in gate_paths() that exists, as (path, kind). None found: refuse, naming the trusted paths."""
    paths, (installed, agy, cloud) = gate_paths(cwd)
    found = next(((p, kind) for p, kind in paths if os.path.isfile(p)), None)
    if found is None:
        raise Refused(f"no trusted review gate: looked for {installed}, {agy} and {cloud}. The repo's own "
                      ".claude/hooks/review-gate.py and .gemini/... copies are never loaded: they are code under "
                      "review. Re-run the NousFX sync (in a cloud session, any Bash call lets the project hook "
                      "extract the default branch's gate)")
    return found


def verify_agy_gate(path):
    """Refuse the agy plugin gate unless hooks.json names its sha256 (and pr_create_parser.py's) in --expect
    (NFX-316). agy file tools are not hooked yet, so a model could edit the plugin gate; hooks.json is guarded."""
    hooks_dir = os.path.dirname(path)
    hooks_json = os.path.join(os.path.dirname(hooks_dir), "hooks.json")
    sync_hint = "Run `python3 -B scripts/nousfx_sync.py --tools agy` to refresh it."
    try:
        with open(hooks_json, encoding="utf-8") as f:
            command = json.load(f)["nousfx-review-gate"]["PreToolUse"][0]["hooks"][0]["command"]
        if not isinstance(command, str):
            raise TypeError("hook command is not a string")
        argv = [a.strip('"') for a in shlex.split(command, posix=os.name != "nt")]
    except (OSError, ValueError, KeyError, IndexError, TypeError) as e:
        raise Refused(f"cannot verify agy review gate {path}: {hooks_json} is missing or malformed ({e}). "
                      f"{sync_hint}") from None
    expect = None
    for i, arg in enumerate(argv):
        if arg == "--expect" and i + 1 < len(argv):
            expect = argv[i + 1]
            break
        if arg.startswith("--expect="):
            expect = arg.split("=", 1)[1]
            break
    want = expect.lower().split(",") if expect else []
    if len(want) < 3 or any(len(h) != 64 or any(c not in "0123456789abcdef" for c in h) for h in want[1:3]):
        raise Refused(f"cannot verify agy review gate {path}: {hooks_json} has a missing or malformed --expect "
                      f"hash list. {sync_hint}")
    for target, expected in ((path, want[1]), (os.path.join(hooks_dir, "pr_create_parser.py"), want[2])):
        try:
            with open(target, "rb") as f:
                actual = hashlib.sha256(f.read()).hexdigest()
        except OSError as e:
            raise Refused(f"cannot verify agy review gate {target} against {hooks_json}: {e}. {sync_hint}") from None
        if actual != expected:
            raise Refused(f"agy review gate {target} does not match the hash in {hooks_json} "
                          f"(the plugin file may have been edited). {sync_hint}")
    for shadow in ("pr_create_parser", "__pycache__"):
        shadow_path = os.path.join(hooks_dir, shadow)
        if os.path.exists(shadow_path):
            raise Refused(f"agy review gate refused: unexpected {shadow_path} could shadow a verified plugin "
                          f"module. {sync_hint}")


def too_old_hint(kind):
    if kind == "cloud":
        return "the default branch's gate is older than this script; merge the gate change first"
    return "re-run the sync"


def load_gate(cwd=None):
    """The trusted review gate module (gate_paths), from the real repo, never the clone. A gate that exists but cannot
    load, or lacks a name this script needs, refuses: the next candidate is never tried. The gate puts its own folder
    first on sys.path when it loads, and its `import git_refs` runs later, so sys.path is not restored."""
    path, kind = find_gate(cwd or os.getcwd())
    if kind == "agy":
        verify_agy_gate(path)
    spec = importlib.util.spec_from_file_location("review_gate_for_testfail", path)
    module = importlib.util.module_from_spec(spec)
    with refusing(f"cannot load {path}"):
        spec.loader.exec_module(module)
    for name in ("trusted_check", "run_check", "write_stamp", "valid_stamp", "TESTFAIL_STAMP_FILE", "worktree_tree"):
        if not hasattr(module, name):
            raise Refused(f"{path} is too old for testfail.py ({name} missing); {too_old_hint(kind)}")
    return module


def load_tier():
    if HERE not in sys.path:
        sys.path.insert(0, HERE)
    with refusing("cannot load tier.py next to testfail.py"):
        import tier
    return tier


@contextlib.contextmanager
def index_of_tree(s):
    """GIT_INDEX_FILE set to a temporary index that holds s.tree, for comment_check.py's own git calls: with it a file
    that is untracked in the real index compares with the base instead of counting as added. main() has already dropped
    any inherited GIT_INDEX_FILE."""
    with tempfile.TemporaryDirectory(prefix="testfail-index-") as folder:
        index = os.path.join(folder, "index")
        git(["read-tree", s.tree], s.top, {"GIT_INDEX_FILE": index})
        os.environ["GIT_INDEX_FILE"] = index
        try:
            yield
        finally:
            del os.environ["GIT_INDEX_FILE"]


def comments_only(s, only=None):
    """True when comment_check.py verify finds no difference since the base and leaves no file to the suite (NFX-251),
    in the whole change or in the paths `only`.
    Loaded by path, never from sys.path. Missing or crashing: a note, and False, so the check runs."""
    try:
        spec = importlib.util.spec_from_file_location("comment_check_for_testfail",
                                                      os.path.join(HERE, "comment_check.py"))
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        with index_of_tree(s):
            found, unchecked = module.differences(s.top, s.base, only)
    except Exception as e:
        print(f"note: running the check: comment_check.py verify did not finish ({e})", file=sys.stderr)
        return False
    return not found and not unchecked


def suite_slot_hold(limit=None):
    """The machine-wide suite slot (NFX-217), or no limit with a note when suite_slot.py is not next to this file.
    `limit` is the longest wait for one, in seconds."""
    if HERE not in sys.path:
        sys.path.insert(0, HERE)
    try:
        import suite_slot
    except Exception as e:
        print(f"note: no suite slot limit: cannot load suite_slot.py next to testfail.py ({e})", file=sys.stderr)
        return contextlib.nullcontext()
    return suite_slot.hold(limit=limit)


def git(args, cwd, extra=None, ok=(0,)):
    """git's stdout, run in `cwd` with `extra` added to the environment; an exit code outside `ok` refuses. GIT_DIR and the like are dropped, so a
    command meant for the clone never reaches the real repo. GIT_OPTIONAL_LOCKS=0 keeps `git diff` and friends from
    refreshing (writing) the real index, and GIT_LITERAL_PATHSPECS=1 keeps `a[b].py` from matching `ab.py`."""
    env = {k: v for k, v in os.environ.items() if k not in GIT_ENV_VARS}
    env.update(extra or {}, GIT_OPTIONAL_LOCKS="0", GIT_LITERAL_PATHSPECS="1")
    r = subprocess.run(["git", *args], cwd=cwd, env=env, capture_output=True, text=True, stdin=subprocess.DEVNULL)
    if r.returncode not in ok:
        raise Refused(f"git {' '.join(args[:2])} failed: {r.stderr.strip() or r.stdout.strip()}")
    return r.stdout


def paths_z(text):
    return [p for p in text.split("\0") if p]


def read_config(gate, top, check):
    """(test globs or None, compiled failure pattern, setup command or None) from the [check] table the command came
    from."""
    with refusing(f"cannot read [check] in {gate.CHECK_FILE}"):
        if check["source"] == "working tree":
            with open(os.path.join(top, gate.CHECK_FILE), encoding="utf-8") as f:
                text = f.read()
        else:
            text = git(["show", f"{check['source']}:{gate.CHECK_FILE}"], top)
        table = gate.tomllib.loads(text).get("check", {})
    globs = table.get("tests")
    if globs is not None and not (isinstance(globs, list) and globs and all(isinstance(g, str) for g in globs)):
        raise Refused("[check] tests must be a non-empty list of glob strings")
    pattern = table.get("failure_pattern", DEFAULT_PATTERN)
    if not isinstance(pattern, str) or not pattern:
        raise Refused("[check] failure_pattern must be a regular expression string")
    try:
        compiled = re.compile(pattern, re.M)
    except re.error as e:
        raise Refused(f"[check] failure_pattern is not a valid regular expression: {e}") from None
    setup_command = table.get("setup")
    if setup_command is not None and not (isinstance(setup_command, str) and setup_command.strip()):
        raise Refused("[check] setup must be a command string")
    return globs, compiled, setup_command


def is_jvm_test(parts):
    """Gradle layout (NFX-266): the source set under src/ decides (test, androidTest, testDebug, commonTest: test;
    main, commonMain, testFixtures: production); with no src/<set>, a FooTest.* or FooTests.* name does."""
    for i, part in enumerate(parts[:-2]):
        if part == "src":
            source_set = parts[i + 1]
            if source_set == "main" or source_set.endswith("Main") or source_set.startswith("testFixtures"):
                return False
            if TEST_SOURCE_SET.match(source_set) or source_set.endswith("Test"):
                return True
    name = parts[-1]
    return fnmatch.fnmatchcase(name, "?*Test.*") or fnmatch.fnmatchcase(name, "?*Tests.*")


def is_test(path, globs):
    p = path.replace("\\", "/")
    parts = p.split("/")
    name = parts[-1]
    if globs:
        return any(fnmatch.fnmatch(p, g) or fnmatch.fnmatch(name, g) for g in globs)
    return (name.startswith("test_") or fnmatch.fnmatch(name, "*_test.*") or "tests" in parts[:-1]
            or is_jvm_test(parts))


def snapshot_tree(top):
    """The working tree hashed as review-loop writes its snapshots: from HEAD, not from the real index as the gate does.
    The two differ for a file that is ignored and staged, or ignored and untracked by the branch. A delta compares this
    one with tree1, so its files are those of the reviewer's `git diff <tree1> <tree2>`."""
    with tempfile.TemporaryDirectory(prefix="testfail-index-") as folder:
        env = {"GIT_INDEX_FILE": os.path.join(folder, "index")}
        git(["read-tree", "HEAD"], top, env)
        git(["add", "-A"], top, env)
        return git(["write-tree"], top, env).strip()


def not_compared(s, snapshot):
    """A note for each file only the gate's tree holds: a delta says nothing about it."""
    names = paths_z(git(["diff-tree", "-r", "--name-only", "--no-renames", "--diff-filter=A", "-z", snapshot, s.tree], s.top))
    return [f"not compared, since the snapshot trees cannot hold it: {n}" for n in names]


def split(tier, top, base, tree, globs):
    """(tests, production, restore). tests: changed test files that still exist. production: changed code files
    (docs and generated files are neither); they decide n/a. restore: every changed file that is not a test, docs and
    generated files included, so the second run is exactly the base plus the changed tests. Changed means different
    between the base and `tree`, the working tree's hash. Never read from the index: review-loop does not commit, so a
    file new on the branch is untracked, also when a delta's base already holds it unchanged."""
    files = sorted(paths_z(git(["diff-tree", "-r", "--name-only", "--no-renames", "-z", base, tree], top)))
    test_like = {p for p in files if is_test(p, globs) and not tier.is_doc(p) and not tier.is_ignored(p)}
    tests = [p for p in files if p in test_like and os.path.lexists(os.path.join(top, p))]
    production = [p for p in files if p not in test_like and not tier.is_doc(p) and not tier.is_ignored(p)]
    restore = [p for p in files if p not in test_like]
    return tests, production, restore


Setup = collections.namedtuple("Setup", "top check globs pattern base branch tree fields setup_command",
                               defaults=(None,))


def resolve_base(tier, top, base):
    try:
        return git(["rev-parse", "--verify", "--quiet", f"{base or tier.merge_base(top)}^{{commit}}"], top).strip()
    except Exception:  # a Refused from git too: the hint below is the useful part
        raise Refused(f"cannot find the base commit {base or '(merge base)'}; pass --base <hash>") from None


def resolve_tree1(tree1, top):
    try:
        return git(["rev-parse", "--verify", "--quiet", f"{tree1}^{{tree}}"], top).strip()
    except Refused:
        raise Refused(f"cannot find tree1 {tree1!r}; pass the hash `git write-tree` printed for the snapshot") from None


def setup(gate, base, tree1=None):
    """What run, attest and delta share. `fields` are the stamp fields run and attest must agree on. The base is a
    commit, or for delta the tree `tree1`."""
    tier = load_tier()
    with refusing("cannot read the repo here"):
        top = git(["rev-parse", "--show-toplevel"], os.getcwd()).strip()
    with refusing("cannot read the check command"):
        check, _ = gate.trusted_check(top)
    if not check:
        raise Refused(f"no [check] command in {gate.CHECK_FILE}; the test-fail check runs the project's check")
    globs, pattern, setup_command = read_config(gate, top, check)
    base = resolve_tree1(tree1, top) if tree1 is not None else resolve_base(tier, top, base)
    with refusing("cannot read the repo here"):
        branch = gate.current_branch(top)
        if branch == "HEAD":
            raise Refused("HEAD is detached, and a test-fail stamp covers only the branch it was recorded on")
        tree = gate.worktree_tree(top)  # the gate's own hash (NFX-207), so the gate can reproduce the stamp tree
    config = json.dumps([check["command"], check["timeout"], globs, pattern.pattern, setup_command], sort_keys=True)
    fields = {"kind": KIND, "tree": tree, "branch": branch, "base": base, "command": check["command"],
              "source": check["source"], "timeout": check["timeout"],
              "config_sha": hashlib.sha256(config.encode("utf-8")).hexdigest()}
    return tier, Setup(top, check, globs, pattern, base, branch, tree, fields, setup_command)


def tail(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return "".join(collections.deque(f, maxlen=TAIL_LINES))
    except OSError:
        return ""


def failing_names(output, pattern, limit=MAX_NAMED):
    """Up to `limit` distinct names the pattern finds in the log text: the first group that matched, else the match."""
    named = {}
    for m in pattern.finditer(output):
        name = next((g for g in m.groups() if g), None) if m.groups() else m.group(0)
        if name:
            named[name] = None
            if len(named) == limit:
                break
    return list(named)


def read_log(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def unique(items):
    return list(dict.fromkeys(items))


def new_in(restored, passing):
    """The restored run's names that the passing run did not also print: those are noise, not what the restore broke."""
    noise = set(passing)
    return [n for n in restored if n not in noise]


def missing_modules(text):
    """The modules the log's import errors name, in log order."""
    return unique(m.group(1) or f"{m.group(3)}.{m.group(2)}" for m in IMPORT_ERROR.finditer(text))


def added_files_for(module, added):
    """The added .py files that are `module`: a/b.py or a/b/__init__.py for a.b, or any file under a/b/, since Python
    names an added package by its first missing part. By name only: no match means no claim."""
    rel = "/" + module.replace(".", "/")
    hits = []
    for p in added:
        q = "/" + p.replace("\\", "/")
        if q.endswith(".py") and (q.endswith(rel + ".py") or q.endswith(rel + "/__init__.py") or rel + "/" in q):
            hits.append(p)
    return hits


def mentioned_outside_tests(tier, s, module, matched):
    """True when a tracked or untracked file that is not a test, not generated and not one of the `matched` added
    files names the last part of `module` (the name the import error gave) as a word. Docs count. git grep skips
    binary and ignored files."""
    word = module.rsplit(".", 1)[-1]
    hits = git(["grep", "--untracked", "-I", "-l", "-z", "-w", "-F", "-e", word, "--"], s.top, ok=(0, 1))
    return any(p not in matched and not is_test(p, s.globs) and not tier.is_ignored(p) for p in paths_z(hits))


def import_causes(s, added, passing, restored):
    """(production, helpers): the added files the restored run could not import, split by whether anything but the
    tests names the module the import error gave (NFX-222). The files one module matches go together: a submodule of an
    added package is production when the package is."""
    groups = {m: added_files_for(m, added) for m in new_in(missing_modules(restored), missing_modules(passing))}
    matched = set(p for group in groups.values() for p in group)
    if not matched:
        return [], []
    tier = load_tier()
    production = unique(p for m, group in groups.items() if group and mentioned_outside_tests(tier, s, m, matched)
                        for p in group)
    return production, unique(p for group in groups.values() for p in group if p not in production)


def failing_suites(passing, restored):
    """Up to MAX_NAMED failing suites or test modules the restored log names and the passing log does not."""
    def suites(text):
        return unique(next(g for g in m.groups() if g) for m in SUITE_LINE.finditer(text))
    return new_in(suites(restored), suites(passing))[:MAX_NAMED]


def verdict_from_logs(s, added, log1, log2):
    """(verdict, named, notes) for a restored run that failed: `yes` when it named a failing test or could not import
    an added production module, else `build`. notes name added helpers the run could not import (with the
    [check] tests fix) and, for `build`, the failing suites."""
    passing, restored = read_log(log1), read_log(log2)
    tests = new_in(failing_names(restored, s.pattern, limit=None), failing_names(passing, s.pattern, limit=None))
    production, helpers = import_causes(s, added, passing, restored)
    named = [f"import {p}" for p in production] + tests
    notes = [f"added helper {p} could not be imported: it is not a test file, so the restored run removed it. "
             f"List it in [check] tests of .nousfx/project.toml (or name it like a test)" for p in helpers]
    if not named:
        notes += [f"suite: {n}" for n in failing_suites(passing, restored)]
    return ("yes" if named else "build"), named, notes


def check_stamp(gate, s):
    """The pass time of a `run-check --stamp` stamp for this tree, branch and check (NFX-209), else None. Checked the
    way --mark checks it (signed, same gate tree hash) and left in place: the next --mark still uses it. A gate without
    stamp_fields, or a stamp it cannot read, is None."""
    if not hasattr(gate, "stamp_fields"):
        return None
    try:
        stamp = gate.valid_stamp(s.top, gate.stamp_fields(s.tree, s.branch, s.check))
    except Exception:
        return None
    return (stamp.get("time") or "an unknown time") if stamp else None


def run_with_change(gate, s, copy, log1, suffix=""):
    """None when the check passes with the change in the clone, else the baseline-fail result. A timeout refuses."""
    ok, why = gate.run_check(copy, s.check, log1)
    if not ok:
        if why.startswith("did not finish"):
            raise Refused(f"the check with the change {why}; a timeout is never a pass. No stamp recorded.")
        return "baseline-fail", [], tail(log1), []
    refuse_if_tree_changed(gate, s, suffix)
    return None


def reset_clone(copy, tree, quiet):
    """Put the clone back at `tree` with nothing the last run wrote left in it, ignored files included."""
    git(["clean", "-ffdxq"], copy, quiet)
    git(["read-tree", "--reset", "-u", tree], copy, quiet)


def project_roots(top):
    """The folders of every work tree of this repo, as git prints them: the main checkout holds dependencies too."""
    lines = git(["worktree", "list", "--porcelain"], top).splitlines()
    return unique([top] + [n[len("worktree "):] for n in lines if n.startswith("worktree ")])


def names_a_root(value, roots):
    """True when the text holds a path at or under a root, as written or, for a path, after following symlinks.
    Case is ignored: macOS and Windows open the same folder under another case."""
    text = value + "\0" + (os.path.realpath(value) if os.path.isabs(value) else "")
    return any(re.search(r"(?<![\w.~@+-])" + re.escape(root) + r"(?![^\s\\/:;,\"'\0])", text, re.I) for root in roots)


@contextlib.contextmanager
def without_project_paths(top):
    """os.environ without what points into the real project: an active virtualenv's VIRTUAL_ENV, or a
    node_modules/.bin on PATH, would send an install or a tool in the clone to the real dependency folder. A *PATH
    variable loses only those entries. An active environment outside the project is dropped the same way, also when a
    variable only names it (conda, pyenv-virtualenv): pip would install into it. Its condabin stays, when outside the
    project: with conda's base active, that folder is the only way to `conda`. HOME stays, also when the repo is the
    home folder, and so do the suite slot variables: without them the check would wait for the slot this process
    holds."""
    active = [os.environ[n] for n in ACTIVE_ENVIRONMENTS if os.path.isabs(os.environ.get(n, ""))]
    project, active = (unique(p for root in roots for p in (root, os.path.realpath(root)))
                       for roots in (project_roots(top), active))
    roots = unique(project + active)
    launchers = [p for p in (os.path.join(a, "condabin") for a in active) if not names_a_root(p, project)]
    before = dict(os.environ)
    by_name = ["CONDA_DEFAULT_ENV"] + ["PYENV_VERSION"] * ("PYENV_VIRTUAL_ENV" in before)
    try:
        for name in by_name:
            os.environ.pop(name, None)
        for name, value in dict(os.environ).items():
            if name.upper() in ("HOME", "USERPROFILE") or name.startswith("NOUSFX_SUITE_SLOT"):
                continue
            if name.upper().endswith("PATH"):
                kept = [p for p in value.split(os.pathsep) if p in launchers or not names_a_root(p, roots)]
                if not kept:
                    del os.environ[name]
                elif len(kept) < len(value.split(os.pathsep)):
                    os.environ[name] = os.pathsep.join(kept)
            elif names_a_root(value, roots):
                del os.environ[name]
        yield
    finally:
        os.environ.clear()
        os.environ.update(before)


def install_dependencies(gate, s, copy, log):
    """Run `[check] setup` in the clone, which has no gitignored file (NFX-296). The real folders are never linked or
    copied: a check that writes to a linked one changes the project, and links inside a copied one can lead back to the
    unrestored source. Call it with the clone at s.tree, so both halves run with the dependencies of the change."""
    if not s.setup_command:
        return
    ok, why = gate.run_check(copy, {**s.check, "command": s.setup_command}, log)
    if not ok:
        reason = f"the [check] setup command {why}, so there is no verdict: {s.setup_command}"
        raise Refused(f"{reason}\n{tail(log)}".rstrip())


def dependency_note(s, restore):
    """The note a verdict needs when the change touches a dependency file: the restored half put the file back but kept
    what the change's version of it installed."""
    changed = [p for p in restore if DEPENDENCY_FOLDER_FILE.search(p)
               or any(fnmatch.fnmatchcase(os.path.basename(p), f) for f in DEPENDENCY_FILES)]
    if not s.setup_command or not changed:
        return []
    return [f"{', '.join(changed)} changed, but both halves ran with the new dependencies: a `no` says nothing "
            "about a bump, and a `yes` can come from a package the change removed or bumped"]


def run_in_copy(gate, s, restore, slot_limit=None):
    """(verdict, named, log tail, notes, source) from the runs in a temporary clone, which is always removed.
    A matching run-check stamp (NFX-209) puts the restored run first. When it passes, the verdict is `no` and the
    with-change run is skipped: source is "stamp". When it fails, the with-change run still runs, after it (source
    "fallback"): the stamp's pass was in the working tree and left no log, and that run is both the clone's
    baseline-fail check and the passing log the names are filtered against. Without a stamp, source is "clone"."""
    scratch = tempfile.mkdtemp(prefix=CLONE_PARENT_PREFIX)
    copy = os.path.join(scratch, CLONE_DIR)
    log1, log2 = os.path.join(scratch, "with-change.log"), os.path.join(scratch, "restored.log")
    setup_log = os.path.join(scratch, "setup.log")
    nohooks = os.path.join(scratch, "no-hooks")
    os.mkdir(nohooks)
    # The user's global core.hooksPath would run its hooks on the clone's checkout; point it at an empty folder.
    quiet = {"GIT_CONFIG_COUNT": "1", "GIT_CONFIG_KEY_0": "core.hooksPath", "GIT_CONFIG_VALUE_0": nohooks}
    slot = contextlib.ExitStack()
    try:
        head = git(["rev-parse", "HEAD"], s.top).strip()
        git(["clone", "-q", "--shared", "--no-checkout", s.top, copy], scratch, quiet)
        git(["checkout", "-q", "-B", s.branch, head], copy, quiet)
        git(["read-tree", "--reset", "-u", s.tree], copy, quiet)
        slot.enter_context(suite_slot_hold(slot_limit))  # one slot for both runs, so a verdict never queues twice
        write_marker(gate, s)  # NFX-271: time queued for the slot is not run time, so expires starts again
        refuse_if_tree_changed(gate, s)
        stamped = check_stamp(gate, s)
        if s.setup_command:
            slot.enter_context(without_project_paths(s.top))
        install_dependencies(gate, s, copy, setup_log)
        if not stamped:
            baseline = run_with_change(gate, s, copy, log1, " Stopped after the first half.")
            if baseline:
                return (*baseline, "clone")
        in_base = set(paths_z(git(["ls-tree", "-r", "-z", "--name-only", s.base], copy)))
        # Remove the added files first, then check out the base ones: safe for a file turned into a folder (or back)
        # and for a case-only rename on a case-insensitive disk.
        added = [p for p in restore if p not in in_base]
        for i in range(0, len(added), RESTORE_BATCH):
            git(["rm", "-f", "-q", "--ignore-unmatch", "--", *added[i:i + RESTORE_BATCH]], copy, quiet)
        back = [p for p in restore if p in in_base]
        for i in range(0, len(back), RESTORE_BATCH):
            git(["checkout", s.base, "--", *back[i:i + RESTORE_BATCH]], copy, quiet)
        if s.setup_command:
            for pubspec in (p for p in back if os.path.basename(p) == "pubspec.yaml"):
                # NFX-296: `flutter test` runs `pub get` itself when pubspec.yaml is newer than the install
                os.utime(os.path.join(copy, pubspec), (0, 0))
        ok, why = gate.run_check(copy, s.check, log2)
        if ok:
            return "no", [], "", dependency_note(s, restore), ("stamp" if stamped else "clone")
        if why.startswith("did not finish"):
            raise Refused(f"the restored check {why}; a timeout is never a pass. No stamp recorded.")
        if stamped:
            refuse_if_tree_changed(gate, s)
            reset_clone(copy, s.tree, quiet)
            install_dependencies(gate, s, copy, setup_log)
            baseline = run_with_change(gate, s, copy, log1)
            if baseline:
                return (*baseline, "fallback")
        verdict, named, notes = verdict_from_logs(s, added, log1, log2)
        notes += dependency_note(s, restore)
        return verdict, named, ("" if verdict == "yes" else tail(log2)), notes, ("fallback" if stamped else "clone")
    finally:
        slot.close()
        shutil.rmtree(scratch, ignore_errors=True)


def refuse_if_tree_changed(gate, s, suffix=""):
    """Refuse when the real working tree no longer hashes to s.tree."""
    with refusing("cannot hash the working tree"):
        after = gate.worktree_tree(s.top)
        if after == s.tree:
            return
        moved = git(["diff-tree", "-r", "--name-only", s.tree, after], s.top).split()
    raise Refused(f"the working tree changed during the run ({', '.join(moved[:5]) or 'unknown'}); "
                  f"nothing was recorded. Run again.{suffix}")


def write_marker(gate, s):
    """Tell the Edit/Write hook a run is testing s.tree (NFX-271). Atomic, so the hook never reads half a file; a
    failure is a note, never a stop."""
    try:
        path = gate.git_path(RUNNING_MARKER, s.top)
        start = time.time()
        halves, commands_per_half = 2, 2 if s.setup_command else 1
        body = {"tree": s.tree, "pid": os.getpid(), "start": start,
                "expires": start + halves * commands_per_half * s.check["timeout"] + 600}
        fd, tmp = tempfile.mkstemp(prefix=RUNNING_MARKER + "-", dir=os.path.dirname(path))
        try:
            with os.fdopen(fd, "w", encoding="utf-8") as f:
                json.dump(body, f)
            os.replace(tmp, path)
        except BaseException:
            with contextlib.suppress(OSError):
                os.remove(tmp)
            raise
    except Exception as e:
        print(f"note: could not write the running marker ({e}); the edit warning is off", file=sys.stderr)


def remove_marker(gate, top):
    """Best effort: remove the marker only when this process wrote it, so a second run in the same work tree keeps
    its warning; an OSError, bad JSON or git failing leaves it be."""
    with contextlib.suppress(Exception):
        with open(gate.git_path(RUNNING_MARKER, top), encoding="utf-8") as f:
            if json.load(f).get("pid") == os.getpid():
                gate.remove_stamp(top, RUNNING_MARKER)


def line(verdict, tree, base, why="", label=LABEL):
    return f"{label}: {verdict} {tree} base:{base}" + (f" ({why})" if why else "")


def report(verdict, tree, base, named, notes, why="", source="", label=LABEL):
    """What run, attest and delta print: the verdict line, then the failing names, the notes (NFX-222) and where the
    with-change pass came from (NFX-209)."""
    print(line(verdict, tree, base, why, label))
    for name in named:
        print(f"  failing: {name}")
    for note in notes:
        print(f"  {note}")
    if source:
        print(f"  with change: {source}")


Result = collections.namedtuple("Result", "verdict named detail notes why source production")


def judge(gate, tier, s, delta=False):
    """The verdict for the change since s.base, with the running marker up while it works. In a delta, a production
    change with no changed test file is `no`, docs and tests beside a comments-only change do not count, every failing
    test is named (each check fix is matched to one), and the wait for a suite slot is limited."""
    write_marker(gate, s)
    try:
        snapshot = snapshot_tree(s.top) if delta else s.tree
        tests, production, restore = split(tier, s.top, s.base, snapshot, s.globs)
        verdict, named, detail, notes, why, source = "n/a", [], "", [], "", ""
        if production and (tests or delta) and comments_only(s, production if delta else None):
            why = COMMENTS_ONLY
        elif tests and production:
            with refusing("the test-fail run stopped; nothing was recorded"):
                verdict, named, detail, notes, used = run_in_copy(gate, s, restore,
                                                                  s.check["timeout"] if delta else None)
            source = "" if verdict == "baseline-fail" else WITH_CHANGE_SOURCE[used]
            if delta and verdict == "no":
                why = "no failing test: the changed tests pass on tree1 too"
        elif production and delta:
            verdict, why = "no", NO_TEST_CHANGED
        if delta:
            notes = notes + not_compared(s, snapshot)
        refuse_if_tree_changed(gate, s)
    finally:
        remove_marker(gate, s.top)
    return Result(verdict, named if delta else named[:MAX_NAMED], detail, notes, why, source, production)


def explain(r):
    """The lines under a report that say why nothing ran, then the log tail on stderr."""
    if r.why == COMMENTS_ONLY:
        print("  comment_check.py verify: only comments changed, so no run")
    elif r.why == NO_TEST_CHANGED or (r.verdict == "n/a" and r.production):
        print("  production files changed, but no changed file matched a test glob; if the tests are named another "
              "way, list them in [check] tests = [...]")
    elif r.verdict == "n/a":
        print("  no production file changed")
    if r.detail:
        print(r.detail.rstrip(), file=sys.stderr)


def run(args):
    gate = load_gate()
    with refusing("cannot prepare the test-fail check"):
        gate.remove_stamp(os.getcwd(), gate.TESTFAIL_STAMP_FILE)  # first: no refusal may leave an older stamp behind
    tier, s = setup(gate, args.base)
    with refusing("cannot read the stamp key"):
        key = gate.stamp_key(s.top)
    r = judge(gate, tier, s)
    with refusing("cannot write the test-fail stamp"):
        gate.write_stamp(s.top, {**s.fields, "verdict": r.verdict, "why": r.why, "named": r.named, "notes": r.notes,
                                 "with_change": r.source, "exit": 0, "time": time.strftime("%Y-%m-%dT%H:%M:%S")}, key, gate.TESTFAIL_STAMP_FILE)
    report(r.verdict, s.tree, s.base, r.named, r.notes, r.why, r.source)
    explain(r)
    return VERDICT_EXIT[r.verdict]


def delta(args):
    gate = load_gate()
    tier, s = setup(gate, None, tree1=args.tree1)
    r = judge(gate, tier, s, delta=True)
    report(r.verdict, s.tree, s.base, r.named, r.notes, r.why, r.source, DELTA_LABEL)
    if r.verdict == "yes":
        print(f"  one verdict for every fix in: {', '.join(r.production)}")
        print(f"  {NEAREST_CASE}")
    explain(r)
    return VERDICT_EXIT[r.verdict]


def attest(args):
    gate = load_gate()
    _, s = setup(gate, args.base)
    stamp = gate.valid_stamp(s.top, s.fields, gate.TESTFAIL_STAMP_FILE)
    if not stamp or stamp.get("verdict") not in VERDICT_EXIT:
        raise Refused("no valid test-fail stamp for this tree, branch, base and check; run `testfail.py run` again")
    report(stamp["verdict"], s.tree, s.base, stamp.get("named", []), stamp.get("notes", []), stamp.get("why", ""),
           stamp.get("with_change", ""))
    return VERDICT_EXIT[stamp["verdict"]]


def main(argv=None):
    parser = argparse.ArgumentParser(prog="testfail.py", description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="cmd", required=True)
    for name, fn, helptext in (("run", run, "run the check with and without the change, print the verdict"),
                               ("attest", attest, "print the verdict line for a valid stamp")):
        p = sub.add_parser(name, help=helptext)
        p.add_argument("--base", help="base commit (default: the merge base with the default branch)")
        p.set_defaults(fn=fn)
    p = sub.add_parser("delta", help="run for the delta round: compare the working tree with a snapshot tree")
    p.add_argument("--tree1", required=True, help="the snapshot tree the last reviewer saw")
    p.set_defaults(fn=delta)
    args = parser.parse_args(argv)
    for name in GIT_ENV_VARS:  # the gate's helpers read os.environ too: all git calls find the repo from the folder
        os.environ.pop(name, None)
    try:
        return args.fn(args)
    except Refused as e:
        return fail(e)


if __name__ == "__main__":
    sys.exit(main())
