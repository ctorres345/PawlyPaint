#!/usr/bin/env python3
"""session-report: log each decision while you work, then render one report for Cesar.

Usage:
  session_report.py decide KEY --decision T --why T --rejected T --evidence POINTER --result T
                    [--supersedes ID] [--lesson T] [--held REASON] [--unverified T] [--term "word: meaning"]
                    [--adr TITLE] [--name N [--new]] [--date YYYY-MM-DD]
  session_report.py finding KEY --round N --kind full|delta --reviewer AGENT --id ID --severity high|med|low
                    --confidence 0-100|none --class SLUG --problem T
                    --outcome fixed|rejected|follow-up|note|open [--reason T]
  session_report.py finding KEY --round N --kind full|delta --reviewer AGENT --none
  session_report.py findings-table KEY
  session_report.py render [--name N] [--date YYYY-MM-DD] [--prs FILE] [--proofs FILE]
  session_report.py watch add --slug S --ticket KEY --evidence POINTER --note T [--harness | --project] [--new]
                    [--date YYYY-MM-DD]
  session_report.py watch add --merge OLD --into NEW
  session_report.py watch list [--min N]

`decide` appends one line to <root>/<project>/reports/<date>-<name>/decisions.jsonl. `render` writes report.md
beside it: what shipped, decisions, one-way doors held for Cesar, what could not be verified, what to learn.
<root> is $NOUSFX_REPORT_ROOT or ~/Releases; <name> defaults to the ticket key; `decide` refuses a --name that
matches no report folder unless --new is passed (prevents stray folders). Files never go inside a git
checkout, and a value that looks like a secret is refused before anything is written. `render` redacts one that
a hand edit put in the log.

The log is append-only (idea from pstack's show-me-your-work skill, MIT, github.com/cursor/plugins).
`decide` never edits or deletes: each entry gets the next id, and a wrong one is corrected by a new entry with
--supersedes ID, which `render` shows beside the old one. A correction keeps the old entry's --held reason
unless it gives its own: only Cesar releases a held door. --evidence is a pointer, never prose: a commit SHA,
#PR, file or file:line, or an https URL. --result says where it stands (tests green, reverted, open,
INCONCLUSIVE). --adr TITLE flags a decision that meets the ADR bar (the delete-comments skill states it); the
review loop's ADR step turns it into docs/adr/NNNN-<slug>.md. A held entry, or a correction of one, gets no --adr.
A refused `decide` names every bad field and the key at once, with one example line.
`decide` refuses a SHA or path that does not resolve (NFX-202): a file must exist (from the repo root, absolute or
~), and a SHA must be a commit on a remote branch when the repo has a remote, since an unpushed one is gone after an
amend. PRs and URLs are not checked. `render` checks again: it still writes the report, names each dead pointer on
stderr and exits 3, unless a later entry supersedes that one.

`finding` appends what became of one review finding to findings.jsonl in the ticket's report folder, or with --none
a round that found nothing (NFX-344), so rounds can be judged from records. --reason is needed unless the outcome is
fixed; it and --problem are your own words and never quote code. --class is the kind of mistake, a kebab slug. IDs are
kept as reported and entries are never merged. `render` does not read it.

`findings-table` prints that log as the Markdown table for the PR body (NFX-202), so a retro needs no transcript: one
row per finding, with a `Correction:` entry in place of the one it corrects. It writes no file.

`watch` keeps the watch-item ledger (NFX-272), so a retro counts a mistake across tickets and projects. Rows go
to <root>/<project>/watch.jsonl (--project) or the literal <root>/NousFX/watch.jsonl (--harness: the fix belongs
in NousFX, a script, skill, hook, rule, the sync or an agent habit); inside NousFX (scripts/nousfx_sync.py exists) every row is a harness row. A new slug needs
--new and the refusal lists the existing ones; a slug lives in one ledger; a repeat ticket is refused. --merge
appends a merge row, never a rewrite. `list` prints each slug with its distinct ticket@project count, most first,
and its first note as its meaning; 2 or more is a `class`, harness slugs counting across all projects.

--prs FILE is a JSON list of {number, url, title, state}; without it `render` asks `gh pr list`.
--proofs FILE is pasted into the report as is (for example the proof table).

Exit 0 done, 1 other error, 2 refused input (nothing written), 3 report written but evidence does not resolve.
"""
import argparse
import datetime
import json
import os
import re
import subprocess
import sys

KEY_RE = re.compile(r"^[A-Z][A-Z0-9]{0,9}-[1-9][0-9]{0,6}$")
NAME_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$")
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")

# Each script ships alone, so every copy of this pattern stays: add a key pattern to all of them
# (`git grep -lF 'AKIA[0-9A-Z]{16}|AIza' -- '*.py'` lists them).
SECRET_RE = re.compile(
    r"(AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|AQ\.[0-9A-Za-z_-]{20,}|gh[pousr]_[0-9A-Za-z]{36}"
    r"|github_pat_[0-9A-Za-z_]{20,}|glpat-[0-9A-Za-z_-]{20,}|(^|[^0-9A-Za-z_-])sk-[0-9A-Za-z_-]{20,}"
    r"|[sr]k_live_[0-9A-Za-z]{10,}|xox[baprs]-[0-9A-Za-z-]{10,}"
    r"|eyJ[0-9A-Za-z_-]{10,}\.eyJ[0-9A-Za-z_-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY)"
)

FIELDS = ("decision", "why", "rejected", "evidence", "result", "lesson", "held", "unverified", "term", "adr")
REDACTED = "[redacted: looks like a secret]"
REQUIRED = ("decision", "why", "rejected", "evidence", "result")
SHA_RE = re.compile(r"^[0-9a-f]{7,40}$")
PR_RE = re.compile(r"^#[1-9][0-9]*$")
URL_RE = re.compile(r"^https?://\S+$")
EXAMPLE = ('session_report.py decide NFX-191 --decision "Use JSONL" --why "Appending is crash safe" '
           '--rejected "One JSON file" --evidence "#37" --result "tests green"')


def die(message, code=1):
    print("Stopped: %s" % message, file=sys.stderr)
    sys.exit(code)


def has_secret(value):
    return bool(SECRET_RE.search(str(value)))


def repo_paths():
    """(work tree top, common git dir) of the checkout in the current folder, or ("", "") outside one.
    One git call; the common dir is shared by all worktrees, so its parent names the project."""
    try:
        r = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--show-toplevel", "--git-common-dir"],
                           capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.TimeoutExpired) as e:
        die("git did not answer: %s" % e)
    lines = r.stdout.splitlines() if r.returncode == 0 else []
    return (lines[0], lines[1]) if len(lines) == 2 else ("", "")


def branch_key():
    """The ticket key from a `<prefix>/<KEY>` branch, or None."""
    try:
        r = subprocess.run(["git", "branch", "--show-current"], capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.TimeoutExpired):
        return None
    last = r.stdout.strip().rsplit("/", 1)[-1] if r.returncode == 0 else ""
    return last if KEY_RE.match(last) else None


def dated_folders(parent, name):
    """The <date>-<name> folders in parent, oldest first."""
    pattern = r"^\d{4}-\d{2}-\d{2}-%s$" % re.escape(name)
    return sorted(d for d in os.listdir(parent) if re.match(pattern, d)) if os.path.isdir(parent) else []


def report_root():
    return os.path.realpath(os.path.expanduser(os.environ.get("NOUSFX_REPORT_ROOT") or "~/Releases"))


def project_name(repo):
    """The project's folder name: the parent of the common git dir, right from any worktree."""
    common = repo[1]
    return os.path.basename(os.path.dirname(common.rstrip("/"))) if common else os.path.basename(os.getcwd())


def refuse_inside_checkout(folder, repo, what="report folder"):
    top, common = repo
    target = os.path.realpath(folder)  # where files go, which a root that holds the checkout would put inside it
    for path in (top, common, os.path.dirname(common.rstrip("/")) if common else ""):  # last: the main checkout
        if path:
            path = os.path.realpath(path)
            if target == path or target.startswith(path + os.sep):
                die("the %s %s is inside a git checkout. Set NOUSFX_REPORT_ROOT outside it." % (what, target), 2)


def evidence_problem(evidence):
    """The refusal line for an --evidence that is prose rather than a pointer, or None."""
    if evidence and (len(evidence) > 300 or re.search(r"[\s`]", evidence)):
        return ("--evidence is a pointer, not prose: a commit SHA, #PR, file:line or URL, "
                "with no spaces or backticks, at most 300 characters.")
    return None


def append_line(path, line):
    """Append one JSON line with one O_APPEND write, so two sessions appending at once never interleave
    (Mac and Linux, a line under 4 KB). A torn last line gets a newline first, so ours starts fresh."""
    data = (line + "\n").encode("utf-8")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fd = os.open(path, os.O_WRONLY | os.O_APPEND | os.O_CREAT | getattr(os, "O_BINARY", 0), 0o644)
    try:
        if os.fstat(fd).st_size:
            with open(path, "rb") as f:  # not os.pread: Windows has none, and `decide` runs there
                f.seek(-1, os.SEEK_END)
                if f.read(1) != b"\n":
                    data = b"\n" + data
        os.write(fd, data)
    finally:
        os.close(fd)


def findings_only(folder):
    names = set(os.listdir(folder)) if os.path.isdir(folder) else set()
    return "findings.jsonl" in names and not names & {"decisions.jsonl", "report.md"}


def report_dir(args, repo, key=None, guess=None, refuse_unknown=False):
    parent = os.path.join(report_root(), project_name(repo) or "project", "reports")
    refuse_inside_checkout(parent, repo)
    name = args.name or key
    if not args.date:  # a name keeps one folder across days: the newest one made for it
        for candidate in (name, guess):  # guess: render's ticket key from the branch, tried only with no name
            same = dated_folders(parent, candidate) if candidate else []
            if not name:
                same = [d for d in same if not findings_only(os.path.join(parent, d))]
            if same:
                return os.path.join(parent, same[-1])
            if name:
                break
    date = args.date or datetime.date.today().isoformat()
    if not DATE_RE.match(date):
        die("--date must look like 2026-11-19.", 2)
    if not name:  # render: take the one report of that date
        found = sorted(d for d in os.listdir(parent) if d.startswith(date + "-")
                       and not findings_only(os.path.join(parent, d))) if os.path.isdir(parent) else []
        if len(found) != 1:
            die("%d reports for %s; pass --name." % (len(found), date), 2)
        name = found[0][len(date) + 1:]
    if not NAME_RE.match(name):
        die("--name may hold letters, digits, dots, hyphens and underscores only.", 2)
    if refuse_unknown and not dated_folders(parent, name):
        have = dated_folders(parent, key)
        die("--name %s matches no report folder. %s Drop --name to log under %s, or pass --new to start a "
            "report named %s on purpose (a wave report, for example)."
            % (name, "Report folders for %s: %s." % (key, ", ".join(have)) if have
               else "No report folders exist for %s." % key, key, name), 2)
    return os.path.join(parent, "%s-%s" % (date, name))


def cmd_decide(args):
    entry = {"key": args.key, "time": datetime.datetime.now().astimezone().isoformat(timespec="seconds")}
    for field in FIELDS:
        entry[field] = (getattr(args, field) or "").strip()
    problems = [] if KEY_RE.match(args.key) else [
        "%s is not a ticket key like NFX-191." % ("the key" if has_secret(args.key) else repr(args.key))]
    problems += ["--%s is empty." % field for field in REQUIRED if not entry[field]]
    if args.adr is not None and not entry["adr"]:
        problems.append("--adr is empty: give the ADR's title, or leave the flag out.")
    if entry["held"] and entry["adr"]:
        problems.append("--held with --adr: a held door is not decided yet, so it gets no ADR.")
    prose = evidence_problem(entry["evidence"])
    problems += [prose] if prose else []
    repo = repo_paths()
    if any(has_secret(v) for v in list(entry.values()) + [args.name or ""]):
        problems.append("a value looks like a secret. Nothing was written.")
    elif entry["evidence"] and not prose:
        dead = unresolved(entry["evidence"], repo[0] or os.getcwd(), pushed=True)
        if dead:
            problems.append("--evidence %s does not resolve: %s. Use a file:line from the repo root, an absolute path, "
                            "#PR, a URL or a pushed commit." % (entry["evidence"], dead))
    if problems:
        die("\n".join(problems + ["A decision needs what, why, the alternative you rejected, evidence and a result.",
                                  "Example: " + EXAMPLE]), 2)
    directory = report_dir(args, repo, args.key,
                           refuse_unknown=bool(args.name and args.name != args.key and not args.new))
    existing, lines, _bad = read_log(directory)
    ids = {e["id"] for e in existing}
    entry["id"] = max(ids | {lines}) + 1  # past every line, so a bad line's place is never reused
    if args.supersedes is not None:
        if args.supersedes not in ids:
            die("--supersedes %d: there is no such entry in the log." % args.supersedes, 2)
        later = [e["id"] for e in existing if e.get("supersedes") == args.supersedes]
        if later:  # one chain per decision, so the newest entry is the only current one
            die("entry %d already corrects entry %d: supersede entry %d (or the newest in its chain)."
                % (later[-1], args.supersedes, later[-1]), 2)
        entry["supersedes"] = args.supersedes
        old = next(e for e in existing if e["id"] == args.supersedes)
        if old.get("held") and not entry["held"]:  # a correction never releases a held door by leaving it out
            entry["held"] = old["held"]
            if has_secret(entry["held"]):
                die("the held reason carried from entry %d looks like a secret. Nothing was written."
                    % args.supersedes, 2)
    if entry["held"] and entry["adr"]:
        die("entry %d is held, so its correction keeps the held reason: a held door gets no ADR. "
            "Nothing was written." % args.supersedes, 2)
    path = os.path.join(directory, "decisions.jsonl")
    append_line(path, json.dumps(entry, ensure_ascii=False))
    print(path)
    return 0


KINDS = ("full", "delta")
SEVERITIES = ("high", "med", "low")
OUTCOMES = ("fixed", "rejected", "follow-up", "note", "open")
NONE_REFUSES = ("id", "severity", "confidence", "class", "problem", "outcome", "reason")
FINDING_EXAMPLE = ('session_report.py finding NFX-344 --round 2 --kind full --reviewer reviewer-high --id=\'H1\' '
                   '--severity high --confidence 85 --class missing-guard --problem=\'An empty list crashes the parser\' '
                   '--outcome rejected --reason=\'The caller already checks it\'')


def finding_problems(key, values, none):
    """The refusal line for each bad field. A value is never echoed: it may be a secret."""
    problems = []
    if not KEY_RE.match(key):
        problems.append("KEY is not a ticket key like NFX-344.")
    if not re.fullmatch(r"[1-9][0-9]?", values["round"]):
        problems.append("--round is a whole number from 1 to 99.")
    if values["kind"] not in KINDS:
        problems.append("--kind is one of: %s." % ", ".join(KINDS))
    if not SLUG_RE.match(values["reviewer"]) or len(values["reviewer"]) > 64:
        problems.append("--reviewer is the agent's name in kebab case, at most 64 characters.")
    if none:
        problems += ["--none logs a round with no findings, so it takes no --%s." % f for f in NONE_REFUSES if values[f]]
        return problems
    if not re.fullmatch(r"[^\s`]{1,128}", values["id"]) or not values["id"].isprintable():
        problems.append("--id is the finding's ID as reported: at most 128 characters, no spaces or backticks.")
    if values["severity"] not in SEVERITIES:
        problems.append("--severity is one of: %s." % ", ".join(SEVERITIES))
    if not re.fullmatch(r"[0-9]{1,2}|100|none", values["confidence"]):
        problems.append("--confidence is a whole number from 0 to 100, or none when the source gives none.")
    if not SLUG_RE.match(values["class"]) or len(values["class"]) > 64:
        problems.append("--class is the kind of mistake in kebab case, at most 64 characters.")
    if not values["problem"]:
        problems.append("--problem is empty: say in one line what is wrong.")
    if values["outcome"] not in OUTCOMES:
        problems.append("--outcome is one of: %s." % ", ".join(OUTCOMES))
    reason = values["reason"]
    if not reason and values["outcome"] != "fixed":
        problems.append("--reason is empty: every outcome but fixed needs one.")
    for field in ("problem", "reason"):
        if len(values[field]) > 300 or "`" in values[field] or not values[field].isprintable():
            problems.append("--%s is one printable line of at most 300 characters, with no backticks: never quote code."
                            % field)
    return problems


def cmd_finding(args):
    key = (args.key or "").strip()
    values = {f: (getattr(args, f) or "").strip() for f in ("round", "kind", "reviewer") + NONE_REFUSES}
    problems = finding_problems(key, values, args.none)
    if any(has_secret(v) for v in [key] + list(values.values())):
        problems.append("a value looks like a secret. Nothing was written.")
    refuse(problems, "Example: " + FINDING_EXAMPLE)
    entry = dict(key=key, time=datetime.datetime.now().astimezone().isoformat(timespec="seconds"),
                 round=int(values["round"]), kind=values["kind"], reviewer=values["reviewer"],
                 id=values["id"] or None, severity=values["severity"] or None,
                 confidence=int(values["confidence"]) if values["confidence"].isdigit() else None,
                 **{"class": values["class"] or None}, problem=values["problem"],
                 outcome=values["outcome"] or "none", reason=values["reason"])
    try:
        path = os.path.join(report_dir(args, repo_paths(), key), "findings.jsonl")
        append_line(path, json.dumps(entry, ensure_ascii=False))
    except OSError as e:
        die("the finding was not logged: %s" % e)
    print(path)
    return 0


def final_findings(rows):
    """The finding entries in log order, each `Correction:` in the place of the newest one it matches: with the same
    problem if there is one, since two bugs can share an ID."""
    def same(row):
        return tuple(row.get(f) for f in ("round", "kind", "reviewer", "id"))
    out = []
    for row in rows:
        at = [i for i, old in enumerate(out) if same(old) == same(row)]
        at = [i for i in at if out[i].get("problem") == row.get("problem")] or at
        if at and str(row.get("reason")).startswith("Correction:"):
            out[at[-1]] = row
        else:
            out.append(row)
    return out


def table_cell(value, code=False):
    """One cell of the PR table. `code` is for free text: in a code span nothing pings, links or closes an issue.
    A backslash is literal there, so cell()'s doubling would show; one right before a pipe would undo its escape."""
    text = re.sub(r"\s+", " ", str(value or "")).strip()
    if has_secret(text):
        text = REDACTED
    text = text.replace("`", "'").replace("\\|", "\\ |").replace("|", "\\|")
    return "`%s`" % text if code and text else text or "-"


def cmd_findings_table(args):
    if not KEY_RE.match(args.key):
        die("KEY is not a ticket key like NFX-344.", 2)
    path = os.path.join(report_dir(args, repo_paths(), args.key), "findings.jsonl")
    rows = list(read_jsonl(path))
    if not rows:
        die("no findings log for %s (%s)." % (args.key, path))
    good = [r for r in rows if isinstance(r, dict) and r.get("outcome")]
    found = final_findings([r for r in good if r["outcome"] != "none"])
    out = ["## Review findings"]
    if found:
        out += ["| ID | severity | class | problem | disposition |", "| --- | --- | --- | --- | --- |"]
        out += ["| %s | %s | %s | %s | %s |" % (
            table_cell(r.get("id"), code=True), table_cell(r.get("severity")), table_cell(r.get("class")),
            table_cell(r.get("problem"), code=True), table_cell(r["outcome"])) for r in found]
    elif good:
        out.append("No findings in %d logged reviewer call%s." % (len(good), "" if len(good) == 1 else "s"))
    bad = len(rows) - len(good)
    if bad:
        out += ["", "%d unreadable log line%s skipped: this table may miss findings."
                % (bad, " was" if bad == 1 else "s were")]
    sys.stdout.reconfigure(encoding="utf-8")
    print("\n".join(out))
    return 0


def read_log(directory):
    """(entries, lines, bad): the readable entries, the count of non-blank lines, and of lines that are not an
    entry (a torn write, a hand edit). A bad line is skipped, never fatal, so the log stays appendable."""
    path = os.path.join(directory, "decisions.jsonl")
    if not os.path.isfile(path):
        return [], 0, 0
    entries, lines, bad = [], 0, 0
    for entry in read_jsonl(path):
        lines += 1
        if isinstance(entry, dict) and all(isinstance(entry.get(k), str) for k in ("key",) + REQUIRED) \
                and all(isinstance(entry.get(k, ""), str) for k in FIELDS) \
                and all(type(entry.get(k, 1)) is int for k in ("id", "supersedes")) and "id" in entry:
            entries.append(entry)
        else:
            bad += 1
    return entries, lines, bad


def read_jsonl(path):
    """Each non-blank line of a JSONL file, parsed, or None for a line that is not JSON (a torn write, a hand
    edit). Nothing for a missing file."""
    if not os.path.isfile(path):
        return
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            if line.strip():
                try:
                    yield json.loads(line)
                except ValueError:
                    yield None


def current_entries(entries):
    """The entries no later entry supersedes: the newest in each --supersedes chain."""
    replaced = {e["supersedes"] for e in entries if e.get("supersedes")}
    return [e for e in entries if e["id"] not in replaced]


def unresolved(evidence, top, pushed=False):
    """Why the SHA or path named by `evidence` is not there, or None. PRs and URLs are not checked. With `pushed`, a
    commit must also be on a remote branch, if the repo has a remote."""
    if PR_RE.match(evidence) or URL_RE.match(evidence):
        return None
    if not SHA_RE.match(evidence):
        path = os.path.expanduser(re.sub(r":\d+(-\d+)?$", "", evidence))
        return None if path and os.path.exists(os.path.join(top, path)) else "no such file"

    def git(*args):
        r = subprocess.run(["git", *args], cwd=top, capture_output=True, text=True, timeout=60)
        return r.stdout.strip() if r.returncode == 0 else ""
    try:
        if not git("rev-parse", "--verify", "--quiet", evidence + "^{commit}"):
            kind = git("cat-file", "-t", evidence)
            return "it is a %s, not a commit (a review gate stamp is a tree)" % kind if kind else "no such commit"
        if pushed and git("remote") and not git("branch", "-r", "--contains", evidence):
            return "no remote branch this clone tracks has the commit (push it, or name the #PR)"
    except (OSError, subprocess.TimeoutExpired):
        return "git did not answer"
    return None


def cell(text):
    """One table cell: one line, the backslash and `|` escaped (as via_run.py's cell)."""
    return re.sub(r"\s+", " ", text or "").replace("\\", "\\\\").replace("|", "\\|")


def pr_list(args, keys):
    if args.prs:
        try:
            with open(args.prs, encoding="utf-8") as f:
                prs = json.load(f)
        except (OSError, ValueError) as e:
            die("cannot read --prs %s: %s" % (args.prs, e))
        if not isinstance(prs, list) or not all(isinstance(p, dict) for p in prs):
            die("--prs must be a JSON list of {number, url, title, state} objects.", 2)
        if has_secret(json.dumps(prs)):
            die("--prs holds a secret-shaped value. Nothing was written.", 2)
        return prs, None
    if not keys:
        return [], None
    prs = {}
    for key in sorted(keys):
        try:
            r = subprocess.run(["gh", "pr", "list", "--state", "all", "--search", key, "--limit", "200",
                                "--json", "number,url,title,state,headRefName"], capture_output=True, text=True,
                               timeout=120)
            found = json.loads(r.stdout or "[]") if r.returncode == 0 else None
        except (OSError, subprocess.TimeoutExpired, ValueError):
            found = None
        if not isinstance(found, list):
            return [], "PR list unavailable (`gh pr list` failed)."
        for pr in found:
            if any(re.search(r"(?<![A-Za-z0-9-])%s(?![0-9])" % re.escape(key), pr.get(f) or "")
                   for f in ("title", "headRefName")):
                if has_secret(json.dumps(pr)):
                    die("PR #%s from `gh` holds a secret-shaped value. Nothing was written." % pr.get("number"), 2)
                prs[pr["number"]] = pr
    return sorted(prs.values(), key=lambda p: p["number"]), None


def redact_entry(entry):
    """The entry with each secret-shaped value replaced whole (some patterns match only a secret's start) and named
    on stderr by entry id and field, never by value."""
    clean = dict(entry)
    for field in ("key",) + FIELDS:
        value = entry.get(field, "")
        if has_secret(value) or has_secret(cell(value)):
            print("Warning: entry %d `%s` looks like a secret; redacted in the report." % (entry["id"], field),
                  file=sys.stderr)
            clean[field] = REDACTED
    return clean


def cmd_render(args):
    repo = repo_paths()
    top = repo[0] or os.getcwd()
    directory = report_dir(args, repo, guess=None if args.name else branch_key())
    entries, _lines, bad = read_log(directory)
    if bad:
        print("Warning: %d unreadable log lines skipped in %s" % (bad, directory), file=sys.stderr)
    entries = [redact_entry(e) for e in entries]
    keys = {e["key"] for e in entries} - {REDACTED}
    replaced = {e["supersedes"]: e["id"] for e in entries if e.get("supersedes")}
    prs, pr_problem = pr_list(args, keys)
    out = ["# Session report: %s" % os.path.basename(directory), "", "## What shipped"]
    if pr_problem:
        out.append(pr_problem)
    elif not prs:
        out.append("No pull requests found.")
    else:
        out += ["| PR | title | state |", "| --- | --- | --- |"]
        out += ["| [#%s](%s) | %s | %s |" % (p.get("number"), p.get("url"), cell(p.get("title")), cell(p.get("state")))
                for p in prs]
    dead_ends = 0
    out += ["", "## Decisions"]
    if bad:
        out += ["%d unreadable log lines were skipped; the report may be missing decisions." % bad, ""]
    if not entries:
        out.append("No decisions logged. The log is missing or empty, so this report is not a full account.")
        print("Warning: no decisions logged in %s" % directory, file=sys.stderr)
    else:
        out += ["| id | ticket | decision | why | rejected alternative | evidence | result | lesson |",
                "| --- | --- | --- | --- | --- | --- | --- | --- |"]
        for e in entries:
            dead = None if e["evidence"] == REDACTED else unresolved(e["evidence"], top)
            if dead and e["id"] not in replaced:
                dead_ends += 1
                repeat = " ".join("--" + f for f in ("lesson", "unverified", "term", "adr") if e.get(f))
                print("Error: entry %s evidence does not resolve: %s (%s)%s" % (
                    e["id"], e["evidence"], dead, ". Its correction must repeat %s" % repeat if repeat else ""),
                    file=sys.stderr)
            ident = str(e["id"]) + (" (replaces %s)" % e["supersedes"] if e.get("supersedes") else "")
            result = cell(e["result"]) + (" (superseded by %s)" % replaced[e["id"]] if e["id"] in replaced else "")
            out.append("| %s | %s | %s | %s | %s | `%s`%s | %s | %s |" % (
                ident, e["key"], cell(e["decision"]), cell(e["why"]), cell(e["rejected"]), cell(e["evidence"]),
                " (unresolved)" if dead else "", result, cell(e.get("lesson"))))
    current = current_entries(entries)  # a replaced entry stays only in the table
    out += ["", "## Held for Cesar (one-way doors)"]
    held = [e for e in current if e.get("held")]
    out += ["- %s: %s. Held because: %s" % (e["key"], cell(e["decision"]), cell(e["held"])) for e in held] or ["None."]
    out += ["", "## Not verified"]
    out += ["- %s: %s" % (e["key"], cell(e["unverified"])) for e in current if e.get("unverified")] or ["None."]
    if args.proofs:
        try:
            with open(args.proofs, encoding="utf-8") as f:
                proofs = f.read().strip()
        except OSError as e:
            die("cannot read --proofs %s: %s" % (args.proofs, e))
        if has_secret(proofs):
            die("--proofs holds a secret-shaped value. Nothing was written.", 2)
        out += ["", "## Proofs", proofs]
    out += ["", "## What to learn"]
    learn = ["- %s: %s" % (e["key"], cell(e["lesson"])) for e in current if e.get("lesson")]
    learn += ["- %s" % cell(e["term"]) for e in current if e.get("term")]
    out += learn or ["None."]
    os.makedirs(directory, exist_ok=True)
    path = os.path.join(directory, "report.md")
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")
    print(path)
    if dead_ends:
        print("Correct each one: `decide` the same decision again with --supersedes <entry> and evidence that resolves. "
              "Only --held carries over: a flag you leave out is gone from the report.", file=sys.stderr)
        return 3
    return 0


SLUG_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
HARNESS_LEDGER_DIR = "NousFX"
ROW_FIELDS = ("project", "slug", "ticket", "evidence", "note", "date")
MERGE_FIELDS = ("project", "merge", "into", "date")
WATCH_EXAMPLE = ('session_report.py watch add --slug testfail-voided-by-edit --ticket NFX-214 --evidence #37 '
                 '--note "an edit during the run voided testfail" --harness')
WATCH_VERSION = 1
CHOICE = ("pass exactly one of --harness (the fix belongs in NousFX: a script, skill, hook, rule, the sync or an "
          "agent habit) or --project (the fix belongs in this project's own code).")


def is_nousfx(top):
    """True in a NousFX checkout. Each script ships alone, so this copies comment_check.is_nousfx."""
    return bool(top) and os.path.isfile(os.path.join(top, "scripts", "nousfx_sync.py"))


class Ledger:
    """One watch.jsonl: rows, merges folded into `into` (OLD -> NEW), and counts of unreadable lines and of rows
    a newer copy of this script wrote. The first merge of a slug wins, and a merge that would close a loop (two
    sessions merging A into B and B into A at once) is skipped and counted as unreadable; a repeat of a merge is not."""

    def __init__(self, kind, path):
        self.kind, self.path, self.rows, self.into, self.bad, self.newer = kind, path, [], {}, 0, 0
        for item in read_jsonl(path):
            if isinstance(item, dict) and item.get("v", WATCH_VERSION) != WATCH_VERSION:
                self.newer += 1
            elif isinstance(item, dict) and all(isinstance(item.get(k), str) for k in ROW_FIELDS):
                self.rows.append(item)
            elif isinstance(item, dict) and all(isinstance(item.get(k), str) for k in MERGE_FIELDS) \
                    and (self.into.get(item["merge"]) == item["into"]
                         or item["merge"] not in self.into and self.canonical(item["into"]) != item["merge"]):
                self.into[item["merge"]] = item["into"]
            else:
                self.bad += 1

    def canonical(self, slug):
        seen = {slug}
        while slug in self.into and self.into[slug] not in seen:
            slug = self.into[slug]
            seen.add(slug)
        return slug

    def slugs(self):
        """Every slug name the ledger knows, merged-away ones included (a row under one counts under its NEW)."""
        return {r["slug"] for r in self.rows} | set(self.into) | set(self.into.values())

    def live_slugs(self):
        return self.slugs() - set(self.into)

    def definitions(self):
        """{canonical slug: its first note}: from the first row under the slug's own name, else the first row merged
        into it, so later notes and merges cannot drift what the slug means."""
        out = {}
        for own in (True, False):
            for r in self.rows:
                slug = self.canonical(r["slug"])
                if (r["slug"] == slug) == own:
                    out.setdefault(slug, r["note"])
        return out

    def groups(self):
        """{canonical slug: (sorted ticket@project list, last date)}, distinct by ticket and project."""
        out = {}
        for r in self.rows:
            tickets, last = out.setdefault(self.canonical(r["slug"]), (set(), ""))
            tickets.add("%s@%s" % (r["ticket"], r["project"]))
            out[self.canonical(r["slug"])] = (tickets, max(last, r["date"]))
        return {slug: (sorted(t), last) for slug, (t, last) in out.items()}


def load_ledgers(repo):
    """The ledgers this checkout reads, project first. Inside NousFX, or when the project ledger is the harness
    file, only the harness ledger: one file is never read twice."""
    root = report_root()
    harness = os.path.join(root, HARNESS_LEDGER_DIR, "watch.jsonl")
    project = os.path.join(root, project_name(repo) or "project", "watch.jsonl")
    paths = [("harness", harness)]
    if not is_nousfx(repo[0]) and os.path.realpath(project) != os.path.realpath(harness):
        paths.insert(0, ("project", project))
    for kind, path in paths:
        refuse_inside_checkout(os.path.dirname(path), repo, "%s ledger folder" % kind)
    return [Ledger(kind, path) for kind, path in paths]


def other_project_owner(slug, ledgers):
    """The project whose ledger (one this checkout does not read) holds `slug` live, or None. A harness slug must
    not take a name a project already uses, or that project could add it to neither ledger."""
    read = {os.path.realpath(led.path) for led in ledgers}
    root = report_root()
    for name in sorted(os.listdir(root)) if os.path.isdir(root) else []:
        path = os.path.join(root, name, "watch.jsonl")
        if name != HARNESS_LEDGER_DIR and os.path.isfile(path) and os.path.realpath(path) not in read \
                and slug in Ledger("project", path).live_slugs():
            return name
    return None


def ledger_for(kind, ledgers):
    """The ledger a `kind` row goes to, or None for no kind. A "project" row goes to the harness ledger when this
    checkout has no project ledger of its own (see load_ledgers)."""
    by_kind = {led.kind: led for led in ledgers}
    return by_kind.get(kind) or (by_kind["harness"] if kind else None)


def existing_slugs(ledgers):
    lines = []
    for led in ledgers:
        notes = led.definitions()
        for slug in sorted(led.slugs()):
            lines.append("  %s%s: %s" % ("[harness] " if led.kind == "harness" else "", slug,
                                         notes.get(slug) if slug in led.live_slugs() and slug in notes
                                         else "merged into %s" % led.canonical(slug)))
    return lines or ["  (no slugs yet)"]


def refuse(problems, *trailer):
    if problems:
        die("\n".join(problems + list(trailer)), 2)


def cmd_watch_add(args):
    repo = repo_paths()
    project = project_name(repo)
    date = args.date or datetime.date.today().isoformat()
    problems = [] if DATE_RE.match(date) else ["--date must look like 2026-11-19."]
    if not NAME_RE.match(project or ""):
        problems.append("this checkout's folder name cannot name a ledger (letters, digits, dots, hyphens, "
                        "underscores only).")
    ledgers = load_ledgers(repo)
    if args.merge is not None or args.into is not None:
        return watch_merge(args, ledgers, project, date, problems)
    values = {f: (getattr(args, f) or "").strip() for f in ("slug", "ticket", "evidence", "note")}
    slug, ticket = values["slug"], values["ticket"]
    problems += ["--%s is empty." % f for f, v in values.items() if not v]
    slug_ok = bool(SLUG_RE.match(slug)) and len(slug) <= 64
    if slug and not slug_ok:
        problems.append("--slug is kebab case: lower-case letters and digits joined by hyphens, at most 64.")
    if ticket and not KEY_RE.match(ticket):
        problems.append("--ticket is not a ticket key like NFX-214.")
    problems += [p for p in [evidence_problem(values["evidence"])] if p]
    if len(values["note"]) > 300 or re.search(r"[\x00-\x1f\x7f]", values["note"]):
        problems.append("--note is one line of at most 300 characters, with no control characters.")
    if re.search(r"[\x00-\x1f\x7f]", values["evidence"]):
        problems.append("--evidence has a control character.")
    if any(has_secret(v) for v in list(values.values()) + [date]):
        problems.append("a value looks like a secret. Nothing was written.")
    kind = None
    if is_nousfx(repo[0]):
        kind = "harness"
        if args.project:
            kind = None
            problems.append("--project: inside NousFX every row is a harness row; drop --project.")
    elif args.harness != args.project:
        kind = "harness" if args.harness else "project"
    else:
        problems.append("--harness or --project: " + CHOICE)
    target = ledger_for(kind, ledgers)
    if target and slug_ok:
        others = [led for led in ledgers if led is not target and slug in led.live_slugs()]
        owner = (other_project_owner(slug, ledgers)
                 if target.kind == "harness" and not others and slug not in target.slugs() else None)
        if others or owner:
            problems.append("--slug %s is already a %s slug: a slug lives in one ledger. Add the row there, or pick "
                            "another slug." % (slug, others[0].kind if others else "project slug in " + owner))
        elif slug not in target.slugs() and not args.new:
            problems.append("--slug %s is new. Reuse an existing slug when it is the same mistake:\n%s\nPass --new to "
                            "start %s on purpose." % (slug, "\n".join(existing_slugs(ledgers)), slug))
        if ticket and any(target.canonical(r["slug"]) == target.canonical(slug) and r["ticket"] == ticket
                          for r in target.rows):
            problems.append("--ticket %s is already counted under %s: a repeat. Nothing was written."
                            % (ticket, target.canonical(slug)))
    refuse(problems, "A watch row needs a kebab slug, a ticket key, a pointer as evidence and a one-line note.",
           "Example: " + WATCH_EXAMPLE)
    row = dict(v=WATCH_VERSION, project=project, slug=slug, ticket=ticket, evidence=values["evidence"], note=values["note"], date=date)
    append_line(target.path, json.dumps(row, ensure_ascii=False))
    print(target.path)
    return 0


def merge_problem(old, new, ledgers):
    """(problem or None, the ledger holding both slugs)."""
    home = {s: next((led for led in ledgers if s in led.slugs()), None) for s in (old, new)}
    missing = [s for s in (old, new) if home[s] is None]
    if missing:
        return "no ledger has %s.\n%s" % (" or ".join(missing), "\n".join(existing_slugs(ledgers))), None
    if home[old] is not home[new]:
        return ("%s is a %s slug and %s a %s slug: a merge across the two ledgers is refused."
                % (old, home[old].kind, new, home[new].kind)), None
    led = home[old]
    if old in led.into:
        return "%s is already merged into %s." % (old, led.into[old]), None
    if led.canonical(new) == old:
        return "%s already folds into %s: that merge would loop." % (new, old), None
    return None, led


def watch_merge(args, ledgers, project, date, problems):
    old, new = (args.merge or "").strip(), (args.into or "").strip()
    problems += ["%s needs an existing kebab slug." % flag for flag, v in (("--merge", old), ("--into", new))
                 if not SLUG_RE.match(v)]
    if any(getattr(args, f) for f in ("slug", "ticket", "evidence", "note", "harness", "project", "new")):
        problems.append("--merge OLD --into NEW takes nothing else: the ledger is the one holding both slugs.")
    if old and old == new:
        problems.append("--merge and --into name the same slug.")
    refuse(problems)
    problem, led = merge_problem(old, new, ledgers)
    refuse([problem] if problem else [])
    append_line(led.path, json.dumps(dict(v=WATCH_VERSION, project=project, merge=old, into=new, date=date), ensure_ascii=False))
    print(led.path)
    return 0


def cmd_watch_list(args):
    ledgers = load_ledgers(repo_paths())
    if not any(os.path.isfile(led.path) for led in ledgers):
        print("no ledger yet (%s)" % ", ".join(led.path for led in ledgers))
        return 0
    shown = []
    for led in ledgers:
        if led.bad:
            print("Warning: %d unreadable lines skipped in %s" % (led.bad, led.path), file=sys.stderr)
        if led.newer:
            print("Warning: %d rows in %s need a newer session_report.py; counts leave them out"
                  % (led.newer, led.path), file=sys.stderr)
        notes = led.definitions()
        shown += [(len(t), led.kind, slug, t, last, notes[slug]) for slug, (t, last) in led.groups().items()
                  if len(t) >= args.min]
    for n, kind, slug, tickets, last, note in sorted(shown, key=lambda x: (-x[0],) + x[1:3]):
        print("%s%s | %d ticket%s%s | %s | last %s | %s" % ("[harness] " if kind == "harness" else "", slug, n,
                                                           "" if n == 1 else "s", ", class" if n >= 2 else "",
                                                           " ".join(tickets), last, note))
    if not shown:
        print("no slug has %d or more tickets" % args.min)
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    sub = ap.add_subparsers(dest="command", required=True)
    d = sub.add_parser("decide", formatter_class=argparse.RawDescriptionHelpFormatter, description=(
        "Append one decision to the log.\n\n"
        "Required: --decision, --why, --rejected, --evidence, --result (a blank value counts as missing).\n"
        "--evidence is a pointer, never prose: a commit SHA, #PR, file or file:line, or a URL;\n"
        "no spaces or backticks, at most 300 characters. A refusal names every bad field at once.\n\n"
        "Example:\n  " + EXAMPLE))
    d.add_argument("key")
    d.add_argument("--supersedes", type=int)
    d.add_argument("--new", action="store_true",
                   help="start a report under --name when no folder has that name (a wave report, for example)")
    for field in FIELDS:
        d.add_argument("--" + field)
    d.set_defaults(func=cmd_decide)
    f = sub.add_parser("finding", formatter_class=argparse.RawDescriptionHelpFormatter, description=(
        "Append what became of one review finding, or with --none a round that found nothing.\n"
        "A refusal names every bad field at once and writes nothing.\n\nExample:\n  " + FINDING_EXAMPLE))
    f.add_argument("key", nargs="?")  # and no choices or types below: argparse stops at the first bad field
    for field in ("round", "kind", "reviewer") + NONE_REFUSES:
        f.add_argument("--" + field, nargs="?")
    f.add_argument("--none", action="store_true", help="the round had no findings")
    f.set_defaults(func=cmd_finding, name=None, date=None)
    t = sub.add_parser("findings-table", description="Print the ticket's findings log as the table for the PR body.")
    t.add_argument("key")
    t.set_defaults(func=cmd_findings_table, name=None, date=None)
    r = sub.add_parser("render")
    r.set_defaults(func=cmd_render)
    r.add_argument("--prs")
    r.add_argument("--proofs")
    for p in (d, r):
        p.add_argument("--name")
        p.add_argument("--date")
    w = sub.add_parser("watch", description="The watch-item ledger: a retro counts a mistake across tickets.")
    wsub = w.add_subparsers(dest="action", required=True)
    wa = wsub.add_parser("add", formatter_class=argparse.RawDescriptionHelpFormatter, description=(
        "Append one watch row, or a merge row with --merge OLD --into NEW.\n\n"
        "Outside NousFX, " + CHOICE + "\nA new slug needs --new; a refusal lists the existing slugs.\n\n"
        "Example:\n  " + WATCH_EXAMPLE))
    for field in ("slug", "ticket", "evidence", "note", "date", "merge", "into"):
        wa.add_argument("--" + field)
    for flag in ("harness", "project", "new"):
        wa.add_argument("--" + flag, action="store_true")
    wa.set_defaults(func=cmd_watch_add)
    wl = wsub.add_parser("list", description="Slugs by distinct tickets; 2 or more is a class.")
    wl.add_argument("--min", type=int, default=1)
    wl.set_defaults(func=cmd_watch_list)
    args = ap.parse_args()
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
