# Facts for the closing comment on QubesOS/qubes-gui-daemon#197 (D1 list)

Written by Claude Opus 5.5 from DECISION.md, PLAN.md and the council record (COUNCIL/RESUBMIT-gui-daemon-w2a-197). The prose step writes the comment from this list; nothing is pushed. Place: V visible, X leave out, P only behind a link if asked.

| # | Fact | Place |
|---|---|---|
| 1 | The PR is closed without a replacement; no code is pushed. | V |
| 2 | Why: it removes extra event-channel wakeups of dom0's `qubes-guid` (about 3000 per 3000 pointer moves before, 0 after), but no CPU, latency or power saving was measured, and no user-visible difference was seen. | V |
| 3 | For that it changes the main send path of every qube's GUI (a non-blocking flush, a new backend define in `gui-daemon/Makefile`, a different exit path when the agent has closed the vchan) and adds a 423-line test harness. | V, one sentence |
| 4 | Maintainers' words on gains of this kind: marmarek on our qubes-core-admin#999, "This looks like excessive micro-optimization" (https://github.com/QubesOS/qubes-core-admin/pull/999); marmarek on our qubes-vmm-xen#230, no minor pull requests (https://github.com/QubesOS/qubes-vmm-xen/pull/230). | V, one link at most |
| 5 | Measurements and raw logs, https://github.com/faycalbaklouti/qubes-os-performance-review/blob/73f5987b9bd2e11a07587b259fd349e13624f0d0/bare-metal/guid/RESULTS.md and https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65c9c2521fe68b5439146f058e47424251a701db/proofs/QubesOS__qubes-gui-daemon__197/README.md | P |
| 6 | The 113 interrupts for 500 key presses in the second run, against 0 in the first | X |

Not a security item: `[perf:low]`.

Disclosure for the comment's last line (models from the lane records): patch on the PR by Claude Opus 5.5 (attribution record), decision by Claude Opus 5.5, review by the council critics named in round-1/SUMMARY.md, text by the prose step's model. Form: `Written with AI assistance (<steps and models>).`
