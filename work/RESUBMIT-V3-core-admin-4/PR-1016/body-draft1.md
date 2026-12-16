When the clockvm accepts a time request and never answers, dom0 waits for it forever. Each qube's call stays open until the qube gives up, its `qrexec-client` stays in dom0, and `qvm-sync-clock` never finishes. The cause is that `qubes.GetDate` and `qvm-sync-clock` wait for the client they start with no time limit.

Both scripts now kill the client after 20 seconds and exit 1. The 20 seconds leave room for the 10-second connection timeout of `qrexec-client`.

`qvm-sync-clock` now waits for the client before it reads the date, because the read has no time limit. This changes one behaviour. A clockvm that sends more than a pipe buffer after its date is now rejected after 20 seconds, where the date used to be set. The clockvm's own `qubes.GetDate` prints only one line.

The limit bounds how long each call lasts, not how many calls dom0 holds at once. So this PR is related to QubesOS/qubes-issues#11373 but doesn't close it.

Qubes OS 4.3 is affected too. The fix commit cherry-picks onto release4.3 without a conflict.

<details><summary><strong>Testing and verification</strong></summary>

The live test ran on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53, stock, rebuilt with this change, and stock again, with a test clockvm that answers normally, never answers, or sends a date and stalls. With a silent clockvm the stock package kept every call and its `qrexec-client` in dom0 and `qvm-sync-clock` was still running after 45 seconds, and with the change each call and `qvm-sync-clock` ended after 20 seconds with nothing left in dom0. Normal answers, `qvm-sync-clock` with an answering clockvm, and an unset, halted or paused clockvm gave the same results on both packages, and in bursts of 24 calls on a bare-metal Qubes OS 4.3.2 the change answered 20 to 24 calls where stock answered 18 to 24. The two new unit tests fail without the fix and pass with it, and CI's commands on main and on each commit gave the same failing tests as main. A real suspend and resume wasn't tested, and the logs are on the [proof page](PROOF_URL).

</details>

<details><summary>Stock 4.3.53: six calls from a qube and qvm-sync-clock while the clockvm doesn't answer</summary>

```text
--- 5. the same, 6 calls at once; processes in dom0 after 30 s
    qrexec-client processes in dom0 for test-clock after 30 s: 6
      90039 ms:  rc=124
--- 6. the same, qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=124 after 45020 ms (124 = still running after 45 s and stopped by the test)
```

</details>

<details><summary>With this change: the same two cases</summary>

```text
--- 5. the same, 6 calls at once; processes in dom0 after 30 s
    qrexec-client processes in dom0 for test-clock after 30 s: 0
      20176 ms:  rc=1
--- 6. the same, qvm-sync-clock in dom0
    $ qvm-sync-clock -> rc=1 after 20080 ms (124 = still running after 45 s and stopped by the test) ClockVM test-clock timed out, aborting!
```

</details>

<details><summary>Unit tests in qubes/tests/rpc_getdate.py</summary>

```text
main's scripts with the final tests:
2 failed, 1 warning in 60.18s (0:01:00)
the final tree:
2 passed, 1 warning in 0.33s
the final tree with the fix commit reverted:
2 failed, 1 warning in 60.23s (0:01:00)
```

</details>

Related to QubesOS/qubes-issues#11373
