Read this before each reviewer call that reviews the whole diff: every round, a fresh call after a bare `NO FINDINGS`, and the `reviewer-deep` final pass (NFX-328). One script prints the evidence the other references tell you to give the reviewer, so no part is left out by hand.

## Run it
After the test-fail check, the failure-mode check, the comment check and the ADR step have run, run from the repo:

`python3 -B <this skill's folder>/scripts/brief_evidence.py --base <base hash> --jira <KEY> --table <draft> --comments <file>` (`python` on Windows)

- `--jira <KEY>` is the key in the branch name, and `--table` the draft `failure_modes.py check` takes (`references/failure-modes.md`). When that check needed the file form (not macOS, no token, offline), pass `--ticket <ticket file>` in place of `--jira <KEY>`, never both. With no ticket, leave out all three: the part then says so.
- `--comments` is a scratch file outside the repo, or the word `none` when you kept no flag and deleted no comment. It has two lines per comment:

```
kept: src/a.py:12 comment the flag line as comment_check.py printed it
reason: why it stays
deleted: src/b.py: the text of the comment
reason: Tautology, Stale or the change that replaced it
```

Paste the block into the brief as printed. It has four parts: the test-fail verdict, the `Failure-Modes:` line with its table rows, the comment flags with the deleted comments and the keep list, and the accepted ADRs. The flags are only the flags left after Step 0, each with its reason (NFX-310).

| Exit | What you do |
|---|---|
| 0 | send it. A part that says `did not run: <reason>` goes too, as it is |
| 1 | not ready: stderr names each flag with no reason and each `kept` entry that matches no flag now, or says that the deleted comments are not stated. Fix or justify the flag (`references/comments.md`), change a `kept` entry you deleted since to `deleted`, complete the file and run it again |
| 2 | bad input: fix it and run it again |

- Never write a part by hand, and never drop one that did not run. When you can fix the reason (a file you did not pass, a check you did not run, a Jira fetch that failed: save the ticket text and use `--ticket`), do that first.
- The test-fail part reads the last `testfail.py run` and never starts one. After a round's fixes the tree is new, so it says `did not run` with that reason. That is fine: no extra run is needed for a later round.
- If the script itself is missing or crashes, tell the reviewer "evidence block did not run: <reason>" and send the four parts as their references say.
- The block is evidence, not rules. Add the rules of "What the reviewer gets" in `references/comments.md` and `references/adr.md`, and ask for the judgment that `references/failure-modes.md` and `references/testfail.md` describe.
- The delta round does not use it: `references/findings.md` lists what that call gets.

## Why the call has a budget
Step 2 asks for a report within 15 tool calls and leaves the test suite to you: reviewers stop at 20 turns, and one that runs the suite can stop with no report.
