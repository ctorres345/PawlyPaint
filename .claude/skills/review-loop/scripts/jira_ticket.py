#!/usr/bin/env python3
"""Read a ticket's description from Jira, for `--jira KEY` in prove.py and failure_modes.py (NFX-284).

Standard library only, a module and no command. macOS only: elsewhere it refuses, and the caller's file form is used.

The credential is one keychain item, made by the user and never by a script (docs/RUNBOOK.md, Jira token for --jira):
service `nousfx-jira`, account = the Atlassian email, password = an API token whose only scope is `read:jira-work`.

`/usr/bin/security` reads it and `/usr/bin/curl` sends it, in a header curl reads from stdin, so the token is never in
a process list, a URL or a file. Both get a bare environment: a repo's committed settings `env` block could otherwise
set a proxy or a CA bundle. curl reads no ~/.curlrc, speaks https to one host and follows no redirect. No message
holds the token, the email, a reply body or a program's stderr.

Jira's REST API returns the description as ADF (a JSON tree). `markdown` writes it as the Atlassian connector does
(`*` bullets, `\\[ \\]`), so both parsers read the same text from a key as from a saved file.
"""
import base64
import itertools
import json
import re
import subprocess
import sys

from failure_modes import FENCE, HEADING, NOTE

SERVICE = "nousfx-jira"
CLOUD_ID = "3b0b1388-2d20-4fda-afae-c83d656697f9"
URL = "https://api.atlassian.com/ex/jira/%s/rest/api/3/issue/%s?fields=description"
KEY = re.compile(r"[A-Z][A-Z0-9_]{1,9}-[1-9][0-9]{0,9}")
SECURITY, CURL = "/usr/bin/security", "/usr/bin/curl"
SECONDS = 20
CURL_CAUSES = {6: "cannot reach Jira (no DNS answer; offline?)", 7: "cannot reach Jira (connection failed)",
               28: "Jira timed out", 35: "cannot reach Jira (TLS failed)", 60: "Jira's certificate is not trusted"}

BLOCK_START = re.compile(r"^(\s*)(#{1,6}(?=\s|$)|[-+*](?=\s|$)|>|```|~~~|\|)")
NUMBER_START = re.compile(r"^(\s*\d{1,9})([.)])(?=\s|$)")
LINE_BREAK = re.compile(r"\r\n|[\n\r\x0b\x0c\x1c-\x1e\x85\u2028\u2029]")
WRAP = {"strong": "**", "em": "*", "strike": "~~"}


class JiraError(Exception):
    """Why the ticket could not be read. The callers turn it into their exit 2."""


def refuse(cause):
    return JiraError(f"{cause}. Or save the ticket text to a file and pass that file instead of --jira.")


def run(argv, stdin=""):
    """The one place a program starts, so a test can replace it."""
    return subprocess.run(argv, input=stdin, capture_output=True, text=True, encoding="utf-8", timeout=SECONDS + 10,
                          env={"PATH": "/usr/bin:/bin", "LC_ALL": "en_US.UTF-8"})


def start(argv, stdin=""):
    """`run`, or a refusal that names only the program: the exception's own text can hold its input or output."""
    try:
        return run(argv, stdin)
    except (OSError, ValueError, subprocess.SubprocessError) as e:
        raise refuse(f"cannot run {argv[0]} ({type(e).__name__})") from None


def keychain(*flags):
    r = start([SECURITY, "find-generic-password", "-s", SERVICE, *flags])
    if r.returncode == 44:
        raise refuse(f"no Jira token in the keychain (item `{SERVICE}`); the user adds it, see docs/RUNBOOK.md")
    if r.returncode != 0:
        raise refuse(f"the keychain did not give the Jira token (security exit {r.returncode})")
    return r.stdout


def basic_auth():
    """The Basic credential from the keychain item: its account is the email, its password the token."""
    account = re.search(r'^\s*"acct"<blob>="([^"\\]+)"\s*$', keychain(), re.M)
    token = keychain("-w").strip()
    if not account or not token:
        raise refuse(f"the keychain item `{SERVICE}` has no account (the Atlassian email) or no password")
    return base64.b64encode(f"{account.group(1)}:{token}".encode("utf-8")).decode("ascii")


def fetch(key):
    """The description of `key` as an ADF document."""
    config = f'header = "Authorization: Basic {basic_auth()}"\nheader = "Accept: application/json"\n'
    r = start([CURL, "-q", "--silent", "--proto", "=https", "--noproxy", "*", "--max-time", str(SECONDS),
               "--config", "-", "--write-out", "\n%{http_code}", URL % (CLOUD_ID, key)], config)
    if r.returncode != 0:
        raise refuse(CURL_CAUSES.get(r.returncode, f"cannot reach Jira (curl exit {r.returncode})"))
    body, _, status = r.stdout.rpartition("\n")
    if status == "404":
        raise refuse(f"Jira has no {key}, or the token's account cannot see it")
    if status in ("401", "403"):
        raise refuse(f"Jira refused the token (HTTP {status}): it is wrong, expired, or lacks the read:jira-work scope")
    if status != "200":
        raise refuse(f"Jira answered HTTP {status}")
    try:
        adf = json.loads(body)["fields"]["description"]
    except (ValueError, KeyError, TypeError):
        raise refuse("Jira's reply is not a ticket") from None
    if adf is not None and not (isinstance(adf, dict) and adf.get("type") == "doc"):
        raise refuse("Jira's reply is not a ticket")
    return adf


def description(key):
    """The ticket's description as the connector's markdown, or JiraError. Never an empty text."""
    if not KEY.fullmatch(key):
        raise refuse(f"{key!r} is not a Jira key such as NFX-14")
    if sys.platform != "darwin":
        raise refuse("--jira reads its token from the macOS keychain, so it works on macOS only")
    adf = fetch(key)
    try:
        text = markdown(adf or {})
    except (AttributeError, LookupError, TypeError, ValueError, RecursionError):
        raise refuse(f"{key}'s description has a shape this script cannot read") from None
    if not text.strip():
        raise refuse(f"{key} has no description")
    return text


def acceptance_criteria(text):
    """The "Acceptance criteria" section, heading included (it is line 1), up to the next heading of the same or a
    higher level. Headings in code fences do not count (failure_modes.py reads its section the same way)."""
    lines, level, sections, opener = [], 0, 0, None
    for line in text.splitlines():
        fence = FENCE.match(line)
        heading = None if opener or fence else HEADING.match(line)
        if opener is None:
            opener = fence.group(1) if fence else None
        elif fence and fence.group(1).startswith(opener) and not fence.group(2).strip():
            opener = None
        if heading:
            depth = len(heading.group(1))
            if level and depth <= level:
                level = 0
            if not level and NOTE.sub("", heading.group(2)).rstrip(":").strip().lower() == "acceptance criteria":
                level, sections = depth, sections + 1
        if level:
            lines.append(line)
    if sections != 1 or not any(ln.strip() for ln in lines[1:]):
        raise refuse('the ticket needs one "Acceptance criteria" heading with text under it '
                     f"(found {sections} heading(s))")
    return "\n".join(lines).rstrip("\n") + "\n"


def markdown(adf):
    """An ADF document as the connector's markdown."""
    text = blocks(adf.get("content") or [])
    return text + "\n" if text else ""


def blocks(nodes, gap="\n\n"):
    return gap.join(t for t in map(block, nodes) if t)


def indent(text, first, rest):
    lines = text.split("\n")
    return "\n".join([first + lines[0]] + [rest + ln if ln else ln for ln in lines[1:]])


def block(node):
    """One ADF block. A type with no rule here (panel, expand, a later one) keeps its text, or its name if it has none."""
    kind, content, attrs = node["type"], node.get("content") or [], node.get("attrs") or {}
    if kind == "heading":
        return "#" * attrs.get("level", 1) + " " + " ".join(inline(content).split())
    if kind == "paragraph":
        return escaped(content)
    if kind == "codeBlock":
        code = LINE_BREAK.sub("\n", "".join(n.get("text", "") for n in content))
        fence = "`" * max([3] + [len(run_) + 1 for run_ in re.findall(r"`{3,}", code)])
        return f"{fence}{attrs.get('language') or ''}\n{code}\n{fence}"
    if kind in ("bulletList", "orderedList", "taskList", "decisionList"):
        return "\n".join(item(n, kind, i) for i, n in enumerate(content, attrs.get("order") or 1))
    if kind == "blockquote":
        return "\n".join(("> " + ln).rstrip() for ln in blocks(content).split("\n"))
    if kind == "rule":
        return "---"
    if kind == "table":
        return table(content)
    if content:
        return mixed(content)
    return f"[{kind}]"


def mixed(content, gap="\n\n"):
    """The text of a node that can hold blocks or inline nodes. Next to text, a node of an unknown type counts as a
    block only when it has content, so neither its text nor its neighbours' is dropped."""
    if not any(n["type"] in INLINE for n in content):
        return blocks(content, gap)
    runs = itertools.groupby(content, lambda n: bool(n.get("content")))
    return gap.join(blocks(run_, gap) if is_block else escaped(run_) for is_block, run_ in runs)


def escaped(nodes):
    """Inline nodes as text in which no line reads as a heading, a list item, a quote, a fence or a table row."""
    return "\n".join(NUMBER_START.sub(r"\1\\\2", BLOCK_START.sub(r"\1\\\2", ln)) for ln in inline(nodes).split("\n"))


def item(node, parent, number):
    """One list item. ADF nests a taskList directly in a taskList, so an item can be a list itself."""
    content = node.get("content") or []
    if node["type"] == parent:
        return indent(block(node), "  ", "  ")
    marker = f"{number}. " if parent == "orderedList" else "* "
    rest = " " * len(marker)
    if parent == "taskList":
        marker += "[x] " if (node.get("attrs") or {}).get("state") == "DONE" else "[ ] "
    return indent(mixed(content, "\n"), marker, rest)


def table(rows):
    lines = []
    for row in rows:
        cells = [" ".join(blocks(c.get("content") or []).split()).replace("|", "\\|") for c in row.get("content") or []]
        lines.append("| " + " | ".join(cells) + " |")
        if len(lines) == 1:
            lines.append("|" + " --- |" * len(cells))
    return "\n".join(lines)


INLINE = {"text": None, "hardBreak": None, "mention": "text", "emoji": "text", "status": "text", "date": "timestamp",
          "inlineCard": "url"}


def inline(nodes):
    """Inline nodes as text. Neighbours that both carry the code mark are one code span, whatever else they carry."""
    out, code = [], []
    for node in [*nodes, None]:
        marks = {m["type"]: m.get("attrs") or {} for m in (node or {}).get("marks") or []}
        if "code" in marks:
            code.append(node["text"])
            continue
        if code:
            out.append(code_span(flat("".join(code))))
            code = []
        if node is None:
            break
        if node["type"] == "text":
            out.append(styled(node["text"], marks))
        elif node["type"] == "hardBreak":
            out.append("  \n")
        else:
            attrs = node.get("attrs") or {}
            out.append(flat(str(attrs.get(INLINE.get(node["type"]) or "text") or f"[{node['type']}]")))
    return "".join(out)


def flat(text):
    """`text` on one line, for every character str.splitlines breaks at: the parsers read the result with it."""
    return LINE_BREAK.sub(" ", text)


def code_span(code):
    ticks = "`" * (max([0] + [len(t) for t in re.findall(r"`+", code)]) + 1)
    return f"{ticks} {code} {ticks}" if len(ticks) > 1 else f"`{code}`"


def styled(text, marks):
    text = flat(text).replace("[", "\\[").replace("]", "\\]")
    core = text.strip()
    if not core:
        return text
    before, after = text[:len(text) - len(text.lstrip())], text[len(text.rstrip()):]
    for mark, sign in WRAP.items():
        if mark in marks:
            core = f"{sign}{core}{sign}"
    if "link" in marks:
        core = f"[{core}]({marks['link'].get('href', '')})"
    return before + core + after
