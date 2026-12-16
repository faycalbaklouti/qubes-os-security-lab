# Responses, RESUBMIT-V3-core-admin-4-PR-1016 round 1 (plan)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4). Critic: GPT 6.3 Astra. Diff before and after this round: 5 files changed, 118 insertions(+), 1 deletion(-) (unchanged; tree 8e99ab47).

## BLOCKING

1. Compatibility claim. Accepted, the plan was wrong. On main, `qvm-sync-clock` leaves the `with` block before it checks or sets the date, and `Popen.__exit__` waits for the client, so a clockvm that sends a date and stalls never gets its date set on main either (live log `raw/21-stock.log` case 7: still running after 45 s). The one real change is a clockvm that sends more than a pipe buffer after its date: on main `__exit__` closes the pipe first, the writer dies and the date is set (case 7b, rc=0 after 950 ms); with the commit the client can't exit while the pipe is full, so the call runs into the 20 s limit and the date is rejected (`raw/22-with-commit.log` case 7b, rc=1 after 20090 ms). FACTS.md says that.
2. Tests commit message. Accepted: it now reads "Use a sleeping subprocess in place of qrexec-client and check that both scripts kill it and exit 1" (commit 6fdc4cb8, same tree).
3. Folds. Accepted: bold `Testing and verification` fold first, then plain folds with the decisive lines for the silent clockvm (calls from a qube and `qvm-sync-clock`, stock and with the commit), normal use, and the unit arms; full logs on the new proof page.

## NON-BLOCKING

1. Limitation visible. Accepted: one sentence that the limit bounds how long each call lasts, not how many run at once.
2. Helper rule. Accepted the correction: under C3.7 the reason is that the two scripts are separate programs with no shared module (one reaps the client itself, the other through the context manager), and a shared helper would need a new module installed for both; C3.2 doesn't settle it.
3. Keep the 36-byte read and validation. Accepted; nothing there changes. A normal reply is one line of at most 36 bytes, far below a pipe buffer; the nanoseconds case passed live (case 1).
4. Commit order. Accepted as planned; arms recorded (2 failed, 2 passed, 2 failed).
5. Tests subject. Partly accepted: `tests: check that qubes.GetDate and qvm-sync-clock time out` (names both scripts and the behaviour).
6. `[bug:mid]`. Accepted.
7. "about 29 clients". Accepted: the visible text doesn't give a threshold; the proof page shows the measured count (29 at 10 s) with its log.
8. 10 s source. Accepted: "The 20-second limit leaves room for the 10-second connection timeout of qrexec-client"; the proof page shows that timeout live (case 10: the paused clockvm gives up at about 10.1 s on both packages).
9. Installed hashes. Accepted: the proof page shows the sha256 of both installed scripts (`raw/02-with-commit.log` lines 2-3) next to the final tree's files (equal), the package versions and dates.
10. `Related to QubesOS/qubes-issues#11373`, disclosure last, models on the proof page. Accepted.
