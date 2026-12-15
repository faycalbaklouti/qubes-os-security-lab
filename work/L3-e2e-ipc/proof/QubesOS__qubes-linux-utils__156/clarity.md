# QubesOS/qubes-linux-utils#156 (head 97b92690)

Verdict: needs changes

This is a clean perf PR. The opener says what gets faster and why, the benchmark table has run counts and min-max ranges, and the Tested paragraph gives the bare-metal CPU ranges. Problems:
1. The opener says the change helps "`dom0` updates", but the proof README says dom0 file copies (`qvm-copy-to-vm` from dom0, dom0 updates) were not run live. That untested scope needs to be in the body.
2. The mixed-version results support the "wire-compatible, receiver benefits even with an unpatched sender" claim in commit 2, but they're only in a fold. One visible line is enough. A table of all 12 runs would bury the point.
3. Three folds won't get opened. The test script is in the README. "Versions and test files" has hash fragments with no context. The CI fold repeats GitHub's checks box.

## Edits

replace: `against 1.76-1.91 s and 1.76-1.92 s between two stock qubes (3 runs each). Copies between patched and stock qubes in both directions arrived intact,`
with: `against 1.76-1.91 s and 1.76-1.92 s between two stock qubes (3 runs each). With only one side patched, the patched side's CPU drops the same way: a patched receiver used 1.28-1.36 s with a stock sender, and a patched sender used 0.93-1.02 s with a stock receiver. Wall time is noisy at this size (1.77-2.76 s patched vs 2.59-2.90 s stock). Copies between patched and stock qubes in both directions arrived intact,`

replace: `and directory copies, `qvm-move-to-vm` and an interrupted copy behaved as with stock. Commands and raw log:`
with: `and directory copies, `qvm-move-to-vm` and an interrupted copy behaved as with stock. dom0 file copies (from dom0, dom0 updates) were not run; they use the same `qrexec-lib` code. Commands and raw log:`

remove fold: `Test script (dom0)`

remove fold: `Versions and test files`

remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Kept unchanged: the `perf(qrexec-lib):` title, the constant-time note (#7546), the process-level benchmark table, the 4.3/overlap line, the 512 MiB copy and regression folds, and `Written with AI assistance.` as the last line.
