# RESPONSES, RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389-r2, round 1 (--kind issue)

Change asked by the orchestrator (ORCHESTRATOR-DECISIONS.md, 2026-12-16T10:16Z): drop the sentence saying #101 "also gives `!` instead of the hash of `123456` for an empty field", because the revision of QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 (queue item RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101, final.diff +2 -2, quoting only) no longer does that; nothing else changes.

What was done: a deletion, not a regeneration. The live body (read 2026-12-16 via the anonymous API: updated_at 2026-12-16T07:21:33Z, 0 comments, open) is saved as live-body.md; body.md differs from it in one line only (diff live-body.md body.md). The remaining sentence "QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 quotes the hash." reads as a paragraph on its own, so prose_writer.py was not run.

Reader: clean, 0 open points.

Cuts (4 applied by GPT 6.3 Astra in cut-body.md), all rejected, because the orchestrator asked for this one change and nothing else, and the rest of the text already passed council rounds 1 to 3 and the judge (verdict 06:31Z):
1. "renders fine" -> "renders": rejected, wording only, outside the asked change.
2. "binds a test file ... so Salt never reads the real file and no account changes" -> "mounts ... Salt never reads the real file or changes accounts": rejected; it is a bind mount, and the new sentence says Salt doesn't change accounts, which is a different claim from "no account changes".
3. "The pillar fails to render with" -> "Salt reports": rejected, wording only, outside the asked change.
4. "On bare-metal 4.3.2 dom0" -> "On bare-metal dom0": rejected, it removes the release the observation was made on.
