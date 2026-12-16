# PLAN: QubesOS/qubes-core-admin-linux#250 rework (lane RESUBMIT-V3-core-admin-linux)

## Problem
#250 (head c8d3742 on a2ff2c3, "[perf:low]") has two commits that each mix code and tests, a tool co-author trailer
on both, a base behind main, and a second commit whose issue line (QubesOS/qubes-issues#10473) points at an OOM that
qubes-desktop-linux-manager 571655e and c2981c3 fixed in the GUI's details view. Bring it to the 15 Dec standards.

## Options
A. Keep both commits, split tests out (fix1, fix2, tests). Smallest change to what was posted. But commit 2 is a
   performance change found by code analysis with no user report and no measured user-visible cost (marmarek,
   qubes-devel msg06016: user reports first), the council of 15 Dec (RESUBMIT-CODE-core-admin-linux-250 round 2)
   left 3 blocking points on it, and its tests add 85 test lines (ratio 3.9).
B. Cut to commit 1 only (validate a qube's progress value where it enters dom0), test in its own commit after the
   fix, rebased on main 3cddca7, title tag [bug:low]. Commit 2 stays a tracker note (already written by the earlier
   lane). Diff against main: about 8+/9- code in one function plus one parametrized test.
C. Close #250. Avoids maintainer time entirely, but the user asked on 16 Dec to bring every already-submitted PR
   to the current standard, and commit 1 fixes a real failure at the trust boundary (a template's stderr ends the
   terminal run of qubes-vm-update with ValueError, an "inf" makes the GUI's line handler raise OverflowError, a
   blank line reports the qube's update as an error; all seen live on 15 Dec, bare-metal Qubes OS 4.3.2).

## Code for option B
Owner: QubeConnection._collect_stderr() (vmupdate/qube_connection.py), the only place where a qube's stderr becomes
progress. Existing helpers: _limited_lines() and ProcessResult.sanitize_output() already run before it; no parsing
helper exists. Siblings: _collect_stdout() takes no progress. Places this patch changes: that one try block.
Change: one float(line.split()[-1]) with a 0..100 range check inside the same try, catching IndexError and
ValueError; drop the first float(line) attempt, which split()[-1] already covers. No new helper (the PR's
_parse_progress() had one caller). FormatedLine(... "err", line) count in the function: 2 on main, 2 on head.
Test: one parametrized pytest in vmupdate/tests/test_qube_connection.py (two cases: numbers, text), as its own
commit after the fix; it fails on main and passes with the fix.

## Commits (C4.7)
1. "vmupdate: accept only progress values from 0 to 100" (code only; ./run-tests.sh on 3cddca7 base: 59 passed)
2. "vmupdate: test which stderr lines count as progress" (test only; 61 passed; both new cases fail on main's code and with the fix reverted)

## Text
Body by prose_writer.py from FACTS.md; title "vmupdate: accept only progress values from 0 to 100 [bug:low]".
bug, not sec: a broken or compromised template can only disturb its own progress and the update run (DoS is not a
security issue under the Qubes policy). low: only a misbehaving template triggers it.

## Maintainers' preference
B. The guide's "Input from qubes" norm puts validation where qube output enters dom0; C3.2 (no one-caller helper);
C0.2/C0.4 and msg06016 keep commit 2 out. Basis for keeping #250 open: the user's 16 Dec rework rule; it is an
existing PR, not a new submission.

## Decision
Option B (council round 1, RESPONSES.md). Trees: main 3cddca7, fix 93c3df3 (tree 53f6a748), fix+test 31671ae
(tree 336b6cd9). Arms: the new test on main's code fails, passes on 31671ae, fails with the fix reverted.
End-to-end proof reused from lane RESUBMIT-CODE-core-admin-linux (15 Dec, perf2bm): same qube_connection.py blob
0533158 on an identical vmupdate/ base. Text placement as in RESPONSES.md point 3. Option C named for the judge.
