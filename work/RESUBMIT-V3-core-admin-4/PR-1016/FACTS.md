# Facts for the description of QubesOS/qubes-core-admin#1016

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4) on 16 Dec 2026, after the shape round said `ship` for the final tree 8e99ab47 (two commits on main 54618967: the fix, then its tests). Sources: the final diff, the live run of 14 and 15 Dec on this code (raw logs on PROOF_URL) and this lane's runs of CI's commands (also on PROOF_URL).

Placement: V visible, T in the bold Testing and verification fold, F in a plain fold below it, X leave out.

Title (new; the old one says "add lock and timeout", and there is no lock now): `Stop waiting for a clockvm that never answers [bug:mid]`

Kind: `bug` (availability only, no security claim).

## What breaks and why (V)

1. When the clockvm accepts a time request and never answers, dom0 waits for it forever: each qube's call stays open until the qube gives up, its `qrexec-client` stays in dom0, and `qvm-sync-clock` never finishes.
2. Cause: `qubes.GetDate` and `qvm-sync-clock` wait for the client they start without a time limit.
3. Change: both scripts now kill the client after 20 seconds and exit 1. The 20-second limit leaves room for the 10-second connection timeout of `qrexec-client`.
4. `qvm-sync-clock` now waits for the client before it reads the date, because the read has no time limit. One behaviour changes with that: a clockvm that sends more than a pipe buffer after its date is rejected after 20 seconds, where the date used to be set. The clockvm's own `qubes.GetDate` prints one line.
5. The limit bounds how long each call lasts, not how many calls dom0 holds at once, so the PR is related to QubesOS/qubes-issues#11373 and doesn't close it.
6. Qubes OS 4.3 is affected: the fix commit cherry-picks onto release4.3 without a conflict.

## Testing and verification (T: these five short sentences, close to this wording; no semicolons)

7. The live test ran on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53, stock, rebuilt with this change, and stock again, with a test clockvm that answers normally, never answers, or sends a date and stalls.
8. With a silent clockvm the stock package kept every call and its `qrexec-client` in dom0 and `qvm-sync-clock` was still running after 45 seconds, and with the change each call and `qvm-sync-clock` ended after 20 seconds with nothing left in dom0.
9. Normal answers, `qvm-sync-clock` with an answering clockvm, and an unset, halted or paused clockvm gave the same results on both packages, and in bursts of 24 calls on a bare-metal Qubes OS 4.3.2 the change answered 20 to 24 calls where stock answered 18 to 24.
10. The two new unit tests fail without the fix and pass with it, and CI's commands on main and on each commit gave the same failing tests as main.
11. A real suspend and resume wasn't tested, and the logs are on the [proof page](PROOF_URL).

PROOF_URL stays as the literal word PROOF_URL; the publisher replaces it.

## Decisive lines (F: one plain fold each, the lines verbatim)

12. Fold "Stock 4.3.53: six calls from a qube and qvm-sync-clock while the clockvm doesn't answer":

```text
--- 5. the same, 6 calls at once; processes in dom0 after 30 s
    qrexec-client processes in dom0 for test-clock after 30 s: 6
      90039 ms:  rc=124
--- 6. the same, qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=124 after 45020 ms (124 = still running after 45 s and stopped by the test)
```

13. Fold "With this change: the same two cases":

```text
--- 5. the same, 6 calls at once; processes in dom0 after 30 s
    qrexec-client processes in dom0 for test-clock after 30 s: 0
      20176 ms:  rc=1
--- 6. the same, qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=1 after 20080 ms (124 = still running after 45 s and stopped by the test) ClockVM test-clock timed out, aborting!
```

14. Fold "Unit tests in qubes/tests/rpc_getdate.py":

```text
main's scripts with the final tests:
2 failed, 1 warning in 60.18s (0:01:00)
the final tree:
2 passed, 1 warning in 0.33s
the final tree with the fix commit reverted:
2 failed, 1 warning in 60.23s (0:01:00)
```

## Trailer (last lines, in this order)

15. `Related to QubesOS/qubes-issues#11373`
16. Don't write an AI disclosure or a model list; the disclosure sentence is added after the text is written.

## Leave out (X)

- The old lock design and the dom0-clockvm commit, the PR's history, the earlier body.
- The count of 29 held clients (it is on the proof page, with its log).
- Lab, host, lane and model names; that the test system was nested; KSM (no timing or memory claim).
