# QubesOS/qubes-issues#11330: held, not queued

Reason: round 3 (the last, council.py MAX_ROUND = 3) still reports blocking points, all from the reader of title.txt: points 2 and 3 ("who is affected", "what the change does") are "not stated", which a title can't carry (D3.3). The body reader had 0 open points in rounds 2 and 3, and style-check has 0 FAIL.

Ready: body.md (round-3 cut text with one restoration: "The daemon exits before it shows any window of the qube" instead of the cut's "None of the qube's windows appear", because the run used an unused domain ID and shows the abort only), title.txt ("qubes-guid aborts on a -p cardinal list with an empty element or a long list [bug:low]", same tag, no component prefix), FACTS.md, PLAN.md, style-check.txt, council record COUNCIL/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330/. The body links PROOF_URL = proof-for-publish/QubesOS__qubes-issues__11330__stock-4.3.20/ (README.md and run.txt; check-ignore clean).
What unblocks it: accept the title-reader points as structural, or drop the title change and run one council round on body.md alone.
