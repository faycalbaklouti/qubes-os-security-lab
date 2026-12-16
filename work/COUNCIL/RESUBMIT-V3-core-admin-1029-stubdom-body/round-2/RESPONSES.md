# Responses, prose round 2 (author Claude Opus 5.5)

Result clean. The body that ships is `cut-body.md` of this round, byte for byte, and the title is `cut-title.txt` (unchanged). The only later change allowed is the publisher's PROOF_URL fill.

This round folder is the only valid round 2. Two earlier attempts sit beside it and are not part of the record: `round-2.killed-20261216T2205Z` (the run was killed when its JS cell hit its time budget, so it has no SUMMARY), and `round-2.mixed-two-runs-20261216T2210Z` (two runs wrote into one folder by mistake, so its SUMMARY and cut-body.md came from different critic answers).

## Cuts

All 11 taken. Required facts checked:
- The boundary clause stays in the first sentence ("can bypass the user's choice of net qube"); style-check security-grounds passes.
- The dependency stays explicit: "The separate libxl patch in QubesOS/qubes-vmm-xen adds a stubdomain vif on each net qube change. Without it, the switch doesn't trigger the handler." No URL, as the orchestrator decided (2026-12-16 21:45Z (a)).
- Spoiler counts stay run 2 (stock 21 in net-a; both changes 0 and 21), matching the folds.
- "With a PV driver, the stubdomain drops the new vif at once and the net qube keeps routing through the guest's vif": same fact as the run-2 fold (state=-1, route on vif4359.0).

## Reader

- Answer 5 (unplugged NIC vs. initializing, repeated switches, attaching a net qube to a qube started without one, upgrade coordination): the proof page covers repeated switches (net-b, none, back to net-a) and the started-without-a-net-qube case (run 2); the upgrade case (old image until restart) is stated in the body; the Requires line and the separate-PR sentence tie the two packages together.
- Answer 6 (skimmed sentences): kept. The #6829 reference and the reproducer sentence carry the security grounds (user report, what was shown); the after-result sentence is the behaviour change; the disclosure always stays.
- Answer 7: Windows is listed under not tested; PV and PVH results are in the spoiler.

## Title

No cuts. The body's first paragraph answers the reader's question about the boundary.
