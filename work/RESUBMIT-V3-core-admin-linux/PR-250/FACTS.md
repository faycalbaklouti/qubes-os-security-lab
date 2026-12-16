# FACTS: QubesOS/qubes-core-admin-linux#250 (two commits on main 3cddca7: fix 93c3df3, test 31671ae; tree 336b6cd9)

Title: `vmupdate: accept only progress values from 0 to 100 [bug:low]`
Kind bug, not sec: malformed progress output from a qube can interrupt the updater; no isolation breach was shown
(denial of service only). Low: it needs a broken or compromised template or standalone qube; the update agent itself
prints 0.00 to 100.00.

## Symptom (visible)
- A qube whose update agent prints "nan" as progress makes the terminal run of qubes-vm-update stop with
  `ValueError: cannot convert float NaN to integer` (raised in tqdm), and the template it started stays running.
- With `--just-print-progress`, which the updater GUI reads, an "inf" reaches the GUI as `<qube> updating inf`, and
  the GUI's line handler raises `OverflowError` on that line.
- A line of only spaces makes qubes-vm-update report that qube's update as an error (exit code 26).

## Cause (visible, one sentence)
qubes-vm-update takes the last word of each stderr line of the agent as progress if float() accepts it, so nan, inf
and numbers outside 0 to 100 count too; a line of only spaces raises IndexError in the stderr reader.

## Change (visible)
Only a number from 0 to 100 at the end of a line counts as progress; any other line is passed on as text, like other
non-progress lines. Normal progress (0.00 to 100.00) is unchanged. The test is in its own commit.

## Testing and verification (bold fold, 3-5 sentences)
- Ran on bare-metal Qubes OS 4.3.2 with vmupdate from RPMs built from main and from the fix, in three arms: main,
  the fix, main again. Two test templates: one whose agent prints odd values, one printing 25/50/75/100.
- main: terminal run exit 1 with the ValueError and the template left running; `updating nan` / `updating inf`
  lines; a line of spaces gives `done error`, exit 26. Fix: exit 0, progress 0, 20, 40, 100, `done no_updates`.
  main again: same failures as main.
- Normal-use check: with both templates printing 25/50/75/100, all three arms print the same 36 lines.
- The GUI's line handler (installed qubes-desktop-linux-manager 4.3.26) was fed each arm's output: OverflowError on
  both `updating inf` lines from main, none from the fix. The GUI window itself and the dom0 update path
  (`qubes-dom0-update --just-print-progress`) were not run.
- CI jobs in the CI image: black, pylint 10.00/10 and mypy clean on each commit; ./run-tests.sh: main 59 passed, fix
  commit 59 passed, test commit 61 passed; the new test fails in both cases on main's code and with the fix reverted.
- Proof page with full logs: PROOF_URL

## Decisive lines (plain folds)
main (odd values, terminal bars):
```
exit code 1
ValueError: cannot convert float NaN to integer
when qubes-vm-update returned: test-upd-odd Running
```
main (a line of only spaces, --just-print-progress): `exit code 26`, `test-upd-odd done error`
fix (same runs): `exit code 0`, `test-upd-odd updating 20.0`, `test-upd-odd updating 40.0`,
`test-upd-odd updating 100.0`, `test-upd-odd done no_updates`
GUI handler on main's output: `raises OverflowError: cannot convert float infinity to integer  <- test-upd-odd updating inf`
Tests: arm-base `2 failed, 59 passed`; c2 `61 passed`; arm-revert `2 failed, 59 passed`.
(Qube names test-upd-odd / test-upd-normal are role names in a private lab run.)

## Leave out
- The former second commit (print only changed bars) and QubesOS/qubes-issues#10473: no issue line.
- Performance numbers, the PR's history, how the bug was found.

## Trailer (added by the lane, not the writer)
`Written with AI assistance: ...` sentence; the proof page lists the model per step.
