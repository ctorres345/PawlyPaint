Read this in Step 0 (NFX-196, NFX-310). It lists the comments the diff adds: you clear them before round 1, and the reviewer judges whether each one left earns its place.

## Step 0: clear the flags
After the other cleanups and before the tests are re-run:
1. Run `python3 -B <this skill's folder>/scripts/comment_check.py <base hash>` (`python` on Windows). It prints one line per flag (`file:line kind text`) and a count line per kind. Show the count line: this is the count before. Only lines the diff adds count; old comments never do.
2. Fix each flag, or keep it with a one-line reason. Use the same keep list (`--keep-list`) and fix rules as Severity, and only a reason Severity allows. Do not edit a flag in a synced file or outside the loop's scope: keep it with that as the reason.
3. Run it again and show the count after. Every flag left has a reason. List each comment you deleted: its text, and Tautology, Stale or the change that replaced it. A comment this branch added and Step 0 deleted is not in the diff, so nobody can check the deletion without that list.

After every later edit, run it again and do the same for new flags: before round 1 if the tests, `testfail.py`, the failure modes or an ADR led to one, after each round's fixes before the suite run, and after any fix made once the loop has ended, before the delta round's `<tree2>`. The delta round's reviewer gets the new flags left and the new deletions. A reason given earlier carries over: match by file and comment text, since line numbers move.

Exit 2 is not a pass: report "comment check did not run" with its stderr and go on.

## Severity
A flag the reviewer judges real is a `med` finding at confidence 60 (NFX-233), so it is `fix-now`; one still unfixed when the loop ends is open. The fix is the change the finding names: a rename, extract or type change, a test or check, or an ADR, after which the comment it replaces goes; or, for kind `ticket` or `suppression`, the reason added to the same line, which keeps it under `ticket-why` or `suppression-why`. Otherwise delete a comment only when it is a Tautology or Stale. Besides "quote not found" (step 4) and "not an added comment" (an old line, or text the parser misread), the loop rejects a comment finding only with a reason that names the keep-list item it fits, names the external cause of a vendor or platform quirk, or says why the named fix cannot be made (a public or external name, no practical test, an ADR below the bar); the comment then stays. A finding that a deleted comment should come back is rejected only with a reason that says why it is a Tautology or Stale, or which change covers it; it then stays deleted. Check its quote against the list of deleted comments, not the file or diff: "quote not found" does not apply to text in that list. A flag in a synced file or outside the loop's scope is rejected with that reason. The script itself never blocks, and old comments never fail a PR.

## What the reviewer gets
Give the reviewer only the flags left after Step 0, each with its reason, plus any that later rounds add, as evidence, and the list of deleted comments. If the check did not run, say so instead. Add the keep list as `scripts/comment_check.py --keep-list` prints it (the list lives only in that script's `KEEP`; never copy it here) and these rules:
- A reason is the author's claim to judge, not a verdict.
- A deleted comment that fits the keep list, or whose replacement does not cover it, is a finding: `med` at confidence 60. The fix completes the replacement, or puts the comment back when it fits the keep list or no replacement can cover it; the flag it then gets is kept with that finding as its reason.
- A flag in a synced file or outside the loop's scope is not a finding.
- Judge each flag plainly. If no keep-list item clearly applies, it is a finding: `med` at confidence 60.
- A comment that explains a surprise in our own code: the finding names the rename, extract or type change that removes the need for it.
- A "do not remove" or "do not change" comment (kind `guard`): the finding names the test or check that encodes it; the loop adds it and deletes the comment.
- A vendor or platform quirk stays only if the comment names the external cause.
- A bare ticket key (kind `ticket-tag`) is Stale: git log holds the history. A key with too short a reason (kind `ticket`) is not a reason either: the line must also say why.
- A section divider (kind `banner`) is a Tautology.
- A docstring on a test method (kind `test-docstring`) is a finding when it only repeats the test name.
- A lint suppression (kind `suppression`) needs its reason on the same line.

## In the final report
Comment check: the flag count before and after Step 0, each kept flag with its reason and each deleted comment (later rounds' included), and how many the reviewer judged real.
