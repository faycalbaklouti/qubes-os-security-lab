# Facts for the closing comment on QubesOS/qubes-gui-daemon#197

Written by Claude Opus 5.5 (this lane) on 16 Dec 2026 from DECISION.md, PLAN.md and council rounds 1 and 2 (RESUBMIT-V3-gui-daemon-3-PR-197). The comment is posted once, then the PR is closed; nothing is pushed. Nobody has commented on or reviewed the PR. The reader is marmarek, the maintainer. Place: V visible, X leave out.

| # | Fact | Place |
|---|---|---|
| 1 | We're closing this PR. | V, first |
| 2 | Reason: we haven't shown a benefit that warrants changing how the GUI daemon sends messages to every qube. | V |
| 3 | What was measured, on Qubes OS 4.3.2 on real hardware with dom0 RPMs of `main` and of this PR: for 3000 pointer moves, `qubes-guid` took 3073, 3100 and 2997 event-channel interrupts with `main` and 0 in each of three rounds with the PR (about one fewer interrupt per pointer move). For 500 key presses it took 1060 and 113. | V, one sentence, counts may be rounded as "about 3000" only if the exact ones are on the linked page (they are) |
| 4 | We didn't measure CPU time, input latency or power consumption. | V |
| 5 | We haven't seen a user report about it. | V |
| 6 | Measurements: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7f9fa27d24f6b8d93aceab3694f6a41be06e14ad/proofs/QubesOS__qubes-gui-daemon__197/README.md | V, one link |
| 7 | The 455-line test model, the reduced revision, the closed-vchan behaviour change, council and lane names, the history of the PR, an offer to resend | X |

Tone: short and factual, like a maintainer closing their own PR. Two to four sentences plus the link. No apology, no thanks, no questions. The disclosure line is added by the lane afterwards, not by the writer.
