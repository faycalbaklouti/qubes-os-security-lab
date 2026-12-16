# QubesOS/qubes-issues#11391: held, not queued

Reason: round 3 (the last, council.py MAX_ROUND = 3) still reports blocking points, all from the reader of title.txt: points 2 and 3 ("who is affected", "what the change does") are "not stated". A title can't carry those (D3.3: the title states the symptom, never the fix). The body reader in round 3 had 0 open points, and style-check has 0 FAIL.

Second reason, for the orchestrator: the brief says to keep the [kind:priority] tag, but this body opens with security grounds. SEC-KIND-XFAM/final/QubesOS-qubes-issues-11391.json confirmed [sec:high] (held only because the issue was closed; it is open again since fepitre's 15 Dec comment), and the maintainers' labels are `security` and `P: major`. D4.1a says never to tag below a maintainer's security label without a reason, so the body is written for [sec:high]. title.txt proposes "The ISO builder caches template RPMs without a valid Qubes signature [sec:high]" (no component prefix). The fix is fepitre's QubesOS/qubes-builderv2#275, which supersedes our #273, so the body points only to #275.

Ready: body.md (round-3 cut text with one restoration: "I reproduced this in Fedora 41 and 44 containers", the 'what was shown' ground), title.txt, FACTS.md, PLAN.md, style-check.txt, council record COUNCIL/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391/.
What unblocks it: the orchestrator decides the tag ([sec:high] retitle, or keep [bug:mid], in which case the grounds paragraph goes, D4.9) and either accepts the title-reader points as structural or runs one council round on body.md alone.
