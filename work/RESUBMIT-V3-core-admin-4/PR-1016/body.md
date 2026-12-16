When the clockvm accepts a time request and never answers, dom0 waits for it forever. Each qube's call stays open until the qube gives up, its `qrexec-client` stays in dom0, and `qvm-sync-clock` never finishes. `qubes.GetDate` and `qvm-sync-clock` wait indefinitely for the client they start.

Both scripts now kill the client after 20 seconds and exit 1. This allows for the 10-second connection timeout of `qrexec-client`.

`qvm-sync-clock` now waits for the client before reading the date because the read has no timeout. If the clockvm sends more than a pipe buffer after its date, `qvm-sync-clock` now times out after 20 seconds instead of setting the date. The clockvm's own `qubes.GetDate` prints only one line.

The timeout limits call duration, not how many calls dom0 holds at once, so it doesn't close QubesOS/qubes-issues#11373.

Qubes OS 4.3 is affected too. The fix commit cherry-picks cleanly onto release4.3.

<details><summary><strong>Testing and verification</strong></summary>

The live test ran on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53, stock, rebuilt with this change, and stock again, with a test clockvm that answers normally, never answers, or sends a date and stalls. With a silent clockvm the stock package kept every call and its `qrexec-client` in dom0 and `qvm-sync-clock` was still running after 45 seconds, and with the change each call and `qvm-sync-clock` ended after 20 seconds with nothing left in dom0. Normal answers, `qvm-sync-clock` with an answering clockvm, and an unset, halted or paused clockvm gave the same results on both packages, and in bursts of 24 calls on a bare-metal Qubes OS 4.3.2 the change answered 20 to 24 calls where stock answered 18 to 24. The two new unit tests fail without the fix and pass with it, and CI's commands found the same failing tests on main and each commit. A real suspend and resume wasn't tested, and the logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1016-r2/README.md).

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

Written with AI assistance: AI models found the bug in a code audit, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
