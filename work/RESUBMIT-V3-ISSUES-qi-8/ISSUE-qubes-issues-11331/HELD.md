# QubesOS/qubes-issues#11331: held, not queued

Reason: round 3 (the last, council.py MAX_ROUND = 3) still reports blocking points, all from the reader of title.txt: points 2 and 3 are "not stated", which a title can't carry (D3.3). The body reader had 0 open points in rounds 2 and 3, and style-check has 0 FAIL and 0 WARN.

Ready: body.md (round-3 cut text byte for byte), title.txt ("qrexec-daemon logs the wrong ident when no pending call matches [bug:low]", same tag, no component prefix), FACTS.md, PLAN.md, style-check.txt, council record COUNCIL/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11331/. The body drops the old "Split on 12 Dec" note (D3.8); HW42's and ryrona2's comments quote nothing from the body. The body links PROOF_URL = proof-for-publish/QubesOS__qubes-issues__11331__stock-4.3.15/ (README.md and run.txt; check-ignore clean).
What unblocks it: accept the title-reader points as structural, or drop the title change and run one council round on body.md alone.
