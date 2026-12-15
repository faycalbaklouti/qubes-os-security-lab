# QubesOS/qubes-core-qrexec#259 (head 5bd47686)

Verdict: needs changes

The point is clear in the first two lines: an idle agent wakes up every second, and why that timeout isn't needed. The Tested paragraph shows the decisive numbers in visible text (60/59/62 vs 0/0/0), so no extra trace block is needed. Problems:
1. The proof README's untested-scope line is missing: the trigger-request expiry path (`TRIGGER_CLIENT_TIMEOUT`) was not exercised live and is covered only by unit tests. That is the one timed path the change keeps, so a maintainer will ask.
2. Three folds won't get opened. The test script is in the README. The "Versions" fold repeats what the Tested paragraph says (4.3.15, Xen 4.19.6, the build tags). The CI fold repeats GitHub's checks box.
3. The Tested paragraph says the runs "behaved the same as stock". The 200-call timing differs slightly (74.4 s vs 77.8 s). That's within noise, but a perf PR shouldn't hide it; the regression fold shows it, so a short pointer is enough. No edit required beyond keeping that fold.

The nested-lab bullet stays. It adds the 200 refused calls and the hang caveat, which the bare-metal run didn't repeat.

## Edits

replace: `200 `qvm-run` calls, three SIGTERM restarts and shutdown behaved the same as stock. Commands and raw log:`
with: `200 `qvm-run` calls (74.4 s stock, 77.8 s with this change, no failures), three SIGTERM restarts and shutdown behaved the same as stock. The trigger-request expiry path (`TRIGGER_CLIENT_TIMEOUT`) was not exercised live; only the unit tests cover it. Commands and raw log:`

remove fold: `Test script (dom0, bare-metal Qubes OS 4.3.2)`

remove fold: `Versions`

remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Kept unchanged: the before/after and regression folds, the nested-lab and server-CPU evidence lines, the 4.3 and overlap notes, and `Written with AI assistance.` as the last line.
