# QubesOS/qubes-core-admin-linux#250: decision (lane RESUBMIT-V3-core-admin-linux, Claude Opus 5.5, 16 Dec 2026)

Decision: rewrite by removal, then split. #250 keeps only its first change, "vmupdate: accept only progress values
from 0 to 100", now two commits on main 3cddca7: the fix (ad22ef6, tree 53f6a748) and its test (756308e, tree
336b6cd9). The second change of the posted PR, "vmupdate: print only the progress bar that changed", leaves the PR
and stays a tracker note. Title tag changes from [perf:low] to [bug:low].

## Why

- The posted head (c8d3742 on a2ff2c3) breaks the 15 Dec standards: each commit mixes code and tests, both carry a
  `Co-authored-by: sisyphus-dev-ai` trailer, and the base is behind main.
- The second commit is a performance change found by code analysis, with no user report and no measured cost that a
  user notices. Its issue line pointed at QubesOS/qubes-issues#10473, an out-of-memory crash in the updater GUI's
  details view that qubes-desktop-linux-manager 571655e and c2981c3 fixed. The council of 15 Dec
  (COUNCIL/RESUBMIT-CODE-core-admin-linux-250 round 2) left all three of its blocking points on that commit; this
  lane's plan critic (round 1) agreed with removing it. Its tracker note is
  RESUBMIT-CODE-core-admin-linux/PR-250/TRACKER-NOTE-print-changed-bars.md.
- The first change validates a qube's output where it enters dom0, in the function that owns it
  (`QubeConnection._collect_stderr()`), as the repository guide's "Input from qubes" norm asks. A broken or
  compromised template can stop the terminal run of qubes-vm-update (nan), make the GUI's line handler raise (inf), or
  get its update reported as an error (a line of only spaces); all were shown live.
- Basis for keeping #250 open: the user's rule of 16 Dec for already-submitted PRs ("we want all already submitted
  brought to the same standard, no pacing on that"). Closing #250 (option C) remains the judge's alternative.

## Owner note (C1.2)

1. Owner: `QubeConnection._collect_stderr()`, the only place where a qube's stderr becomes progress.
2. Existing helpers: `_limited_lines()` and `ProcessResult.sanitize_output()` run before it; no parsing helper exists.
   The posted `_parse_progress()` had one caller and is gone (C3.2).
3. Siblings: `_collect_stdout()` takes no progress; `--no-progress` runs don't use `_collect_stderr()`.
4. Places changed: the one `try` block. `FormatedLine(self.qube.name, "err", line)`: 2 on main, 2 on the branch
   (`same-stmt` counts 3 and 3 with the stdout form).

## Who wrote the code

This lane wrote both commits (Claude Opus 5.5). The code of lane RESUBMIT-CODE-core-admin-linux (a6a034e) was not
reused as code, because that lane's transcript is not on aws2. The result is byte for byte the same file
(`vmupdate/qube_connection.py` blob 0533158, sha256 58f756d6156d4aa0), so that lane's live run of 15 Dec on bare-metal
Qubes OS 4.3.2 (written and run by Claude Opus 5.5 per its NOTES.md) tests exactly this code, and it is reused. The
test was written again with one change (qube name `template` instead of `untrusted`).

## Size

`git diff --shortstat` against the base: posted head, 4 files, 177 insertions, 54 deletions (on a2ff2c3); this branch,
2 files, 49 insertions, 9 deletions (on 3cddca7). 17 changed non-test lines, 23 test code lines.

## Evidence

- CI jobs in the CI image (`ci-run.log`): black, pylint 10.00/10 and mypy clean on main, the fix commit and the test
  commit; ./run-tests.sh: main 59, fix 59, test commit 61 passed; the new test on main's code: 2 failed, 59 passed;
  test commit with the fix reverted: 2 failed, 59 passed.
- Live run: proof-for-publish/QubesOS__qubes-core-admin-linux__250-progress-values/README.md.
- Council RESUBMIT-V3-core-admin-linux-PR-250: round 1 plan (blocking, answered), round 2 patch (clean), round 3
  shape (ship, tree 336b6cd9). Critic: GPT 6.3 Astra in all three.
