# Responses, prose round 2 (author Claude Opus 5.5)

Result clean. The body that ships is `cut-body.md` of this round, byte for byte, and the title is `cut-title.txt` (unchanged). The only later changes allowed are the pipeline's placeholder fills: PROOF_URL (proof_step.py) and STUBDOM_PR_URL, twice (links_step.py, from item RESUBMIT-V3-core-admin-1029-stubdom-pr).

## Cuts

All 10 taken. Checked against the required facts:
- "showed both failures on Qubes OS 4.3.2": keeps what was shown (the switch and the none case of the sentence before it); the security grounds stay in the first paragraph (style-check security-grounds: pass).
- The merged "With this patch alone, changing net qubes cuts off the emulated NIC until the qube restarts if the stubdomain is running the old image": keeps both cases of the two sentences it replaced (patch without the stubdomain change, and an HVM still running the old image); both are the old image. Run 2's libxl-only arm: 0 and 0 packets, HTTP 000.
- "Please review rollback in `nic_add_undo()`" dropped "untested": the spoiler still lists "a failed stubdomain add" under Not tested, so the fact a reviewer needs stays visible.
- Deleted libxl log quote: the proof page keeps it.
- "the repeat stock run delivered 20 packets to net-a": matches the run-2 fold (21:13:23, `hvm=20`).

## Reader

- Answer 5 (rollback scope, cleanup failure, upgrade plan, MiniOS, the companion URL): the rollback is untested and the body asks for review of it; the upgrade case (old image until restart) and MiniOS (not tested) are stated; STUBDOM_PR_URL is filled by links_step.py before a judge reads it (orchestrator decision 2026-12-16 21:45Z (a)).
- Answer 6 (skimmed sentences): kept. The #6829 reference is the user report the security grounds rest on; the marmarek sentence says why the PR exists; the 600-band sentence is the upstream status the maintainer needs; the disclosure always stays.
- Answer 7: the spoiler covers traffic counts, the libxl-only arm and the untested rollback.

## Title

No cuts. The reader's question about the security boundary is answered in the body's first paragraph; the title follows the repository's style with the [sec:mid] tag.
