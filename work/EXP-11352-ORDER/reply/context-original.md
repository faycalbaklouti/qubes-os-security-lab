Our current comment 7695607994 on QubesOS/qubes-issues#11352 (posted 10:31Z, last edited 2026-12-14T11:39:46Z), to be replaced in place:

@ryrona2, with a client qube sending, nothing forbidden got through while its firewall qube shut down (10 runs) or started normally (2 runs). When we made `qubes-firewall.service` fail at start (broken Python import, 6 runs), every forbidden packet got through: `qubes-network.service` is ordered after it but doesn't require it. That's the fail-closed request #2248; no connected qube can cause that failure. [Per-run counts](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fbb956ee0e376111928daf8846df87b2138a1038/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/startup-shutdown-counts.md)

Written with AI assistance.


A multi-model review found it doesn't answer the question: the client qube kept running during those runs, so the order in which client qubes start and stop was never tested; the six failing runs were a firewall service failing on every start, not a single failure; and "no connected qube can cause that failure" was never shown.
