# QubesOS/qubes-core-qrexec#256 (head 0bc12b62)

Verdict: needs changes

The body works overall. The Tested paragraph is accurate against the proof README, and the 256-slot caveat is there. Three problems:
1. The first line says "Fixes two bugs" but not what a user sees. The live run shows it plainly: the caller hangs forever when a policy handler is killed.
2. The decisive lines (stock `exit=124 after 60 s` vs PR `Request refused` after 4 s, plus the two log lines for the unmatched ident) only appear inside folds.
3. Three of the five folds won't get opened. The 50-line test script is linked from the README. The package-swap log is RPM progress bars. The CI fold repeats GitHub's checks box.

The A and B before/after folds stay as they are.

## Edits

replace: `Fixes two `policy_pending` bugs in `qrexec-daemon` (QubesOS/qubes-issues#11331) and adds socket-daemon regression tests in `qrexec/tests/socket/daemon.py`.`
with: `When a qrexec policy handler is killed by a signal while a call waits for an `ask` answer, `qrexec-daemon` never answers the caller, which keeps waiting. With all 256 `policy_pending` slots in use, an unmatched `MSG_SERVICE_CONNECT` also makes it read past the array. This fixes both (QubesOS/qubes-issues#11331) and adds socket-daemon regression tests in `qrexec/tests/socket/daemon.py`.`

add visible lines after `Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/README.md`:
````
```text
# handler killed while the call waits for ask
stock: caller exit=124 after 60 s (124 = still waiting at 60 s)
PR:    caller exit=126 after 4 s
         out: Request refused
         qrexec-daemon.c:848:reap_children: Handler for connection SOCKET13 killed by signal 9
# MSG_SERVICE_CONNECT with unknown ident L3UNMATCHED
stock: Connection with ident SOCKET196 not requested or already handled
PR:    Connection with ident L3UNMATCHED not requested or already handled
```
````

remove fold: `Test script (dom0)`

remove fold: `dom0 package swap: PR qrexec-daemon for e2e-l3-s256p; stock restored`

remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Kept unchanged: the 256-slot caveat ("could not be reached live ... covered by the unit tests"), versions, the README link, and `Written with AI assistance.` as the last line.
