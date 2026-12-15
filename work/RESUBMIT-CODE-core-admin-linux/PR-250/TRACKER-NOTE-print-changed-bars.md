# vmupdate: each progress update prints every bar (tracker note, not submitted)

Taken out of QubesOS/qubes-core-admin-linux#250 on 15 Dec 2026. Performance only, found by reading the code, and no
user has reported it: it stays in the tracker (marmarek on qubes-devel, msg06016; the user's stop on new
non-security submissions, 14 Dec). #250 cited QubesOS/qubes-issues#10473 for it, but that out-of-memory crash comes
from the updater GUI's details text view and was fixed in qubes-desktop-linux-manager 571655e and c2981c3.

What happens: with `--just-print-progress` (the updater GUI and qubes-dom0-update use it), each progress update of
any qube makes `TerminalMultiBar` print the line of every bar twice, once for the description and once for the
progress. The agent reports up to 10000 progress values per qube, so the line count grows with the square of the
number of qubes.

How to see it: in the live run of 15 Dec (bare-metal Qubes OS 4.3.2, two throwaway templates whose agents print
25/50/75/100), qubes-vm-update from main 2532b67 printed 36 lines, and 12 with the change below (run log on
perf2bm, `/var/tmp/rcal250/logs/t250r.log`, regression section; copied to this lane as `PR-250/proof/logs/`).

The change: `e07aaa143f22` "vmupdate: print only the progress bar that changed", on top of the first commit of #250
(`PR-250/patches/0002-vmupdate-print-only-the-progress-bar-that-changed.patch`; 2 files, 113+/44-): each bar prints
only its own line, and only when its status or its whole percent changes; `TerminalMultiBar` and its test mock go.

Test results (aws3, the CI image, `work/logs/ci-checks-2.log`): black, pylint 10.00/10 and mypy clean; `run-tests.sh`
50 passed with both commits (main: 45); its three new tests fail on main's code.

Open points from the council (round 2) if it is ever sent: the GUI recomputes its total bar only on "updating" lines,
so a finished qube shows in the total one whole percent later; the new tests should use the conftest fixtures and two
qubes instead of six; a measured cost a user notices (GUI CPU time with 6-8 qubes) is not known.
