# Round 3 responses (DOCS-PROOFS-12-A2)

Round 3: GPT 6.3 Astra, cut pass (41 edits) and reader test, RESULT clean. This was the last round, so the pages changed afterwards only by its cut text: 35 cuts were applied exactly as written and 6 were rejected, which keeps text the earlier rounds reviewed. `checks/verify_r3.py` applies the 35 cuts to the docs.patch that round 3 reviewed and finds the result identical to the final docs.patch.

## Rejected cuts

| # | Cut | Reason |
|---|---|---|
| 3 | gh: "Fedora 42 used rpm 4.20.1, ..." | the table headers are bare numbers (42, 43, 44); the kept sentence says they are Fedora releases |
| 6 | git-qrexec-stdin: "Without the `cat`, the logging line records only the request ..." | the lead has to say what the fix does; the kept sentence starts "The fix drops the `cat` from the logging line" |
| 7 | git-qrexec-stdin: "Reverting left no refs ... The 30-clone loop ran twice ..." | "The 30-clone loop" no longer says which arm's loop ran twice; the kept "Its" refers to the reverted arm |
| 18 | staging: "All nine tests failed on stock Xen ..." | the RMRR test ran the stock code in a userspace ASan harness, not on Xen; round 2 asked for exactly this distinction |
| 23 | xenstored: "The live test ran Xen and xenstored under ASan ..." | it reads as if Xen itself ran under ASan; only xenstored did |
| 31 | libxl: heading "Live regression checks on arm 2" | the proof rules ask for a "must keep working" list by that name, and judges look for it |

All other cuts (1, 2, 4, 5, 8 to 17, 19 to 22, 24 to 30, 32 to 41) were applied as written.

## Reader, question 5

- PoD speedups with host KSM on: not repeated with KSM off. The page states it in the environment list: absolute timings reflect nested KVM overhead, and the before/after ratios were measured in the same environment on both builds. The ratios match the page's numbers (51.003 / 0.076 = 671, 7.570 / 0.031 = 244, 296.748 / 0.700 = 424). No change after the last round.
- xenstored `lifecycle` "passes with no ASan": every variant was built with ASan (environment list), so it means no ASan report. The wording dates from `main` ("pass, no ASan") and was reviewed in rounds 1 to 3; no edit may follow the last round, so it is listed in SUMMARY.md as a follow-up.
- hvm-s3 "confirmed independently": by code verification and patched builds, and the page says none of the bugs was triggered on unpatched Xen. Same handling: listed as a follow-up.
- Links, revisions and dated statuses: checked against the sources listed in SUMMARY.md.

## Reader, question 6

The sentences it would skim were kept: the `/work` note and the qube-name suffixes explain what a reader sees in the logs, the KSM sentence is required by the publication rules, the XSA placeholder sentence is the dated check that explained the timing of the libxl report, the selftest line is a regression result, and the model line and disclosure always stay.
