When the clockvm accepts a time request and never answers, dom0 waits for it forever. Each qube's call stays open until the qube gives up, its `qrexec-client` stays in dom0, and `qvm-sync-clock` never finishes. `qubes.GetDate` and `qvm-sync-clock` wait indefinitely for the client they start.

Both scripts now kill the client after 20 seconds and exit 1. This allows for the 10-second connection timeout of `qrexec-client`.

`qvm-sync-clock` now waits for the client before reading the date because the read has no timeout.  If the clockvm sends more than a pipe buffer after its date, `qvm-sync-clock` now times out after 20 seconds instead of setting the date. The clockvm's own `qubes.GetDate` prints only one line.

The timeout limits call duration, not how many calls dom0 holds at once, so it doesn't close QubesOS/qubes-issues#11373.

Qubes OS 4.3 is affected too. The fix commit cherry-picks cleanly onto release4.3.

[collapsed: Testing and verification]

[collapsed: Stock 4.3.53: six calls from a qube and qvm-sync-clock while the clockvm doesn't answer]

[collapsed: With this change: the same two cases]

[collapsed: Unit tests in qubes/tests/rpc_getdate.py]

Related to QubesOS/qubes-issues#11373

Written with AI assistance: AI models found the bug in a code audit, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
