# RESPONSES, council EXP-U56-F01-WRITER round 2 (mail)

RESULT was incomplete: GPT 6.3 Astra answered (4 blocking points); Gemini 4 Neon and Gemini 4 Carbon timed out at 900 s with empty answers and count as not done. Round 3 runs again on the revised text with a shorter context file (`CONTEXT-texts-r3.md`), so the critics have less to read within the 900 s limit.

## GPT 6.3 Astra

| # | Point | Outcome |
|---|---|---|
| B1 | "Each faulting return hands it the event data of ... another PV vCPU" turns a conditional leak into a guarantee | Fixed: "Each faulting return hands it the event data of the last ring-3 event on that physical CPU. Usually that event is the guest's own, but when another PV vCPU ran in between, the guest gets that vCPU's event data." |
| B2 | "64 dom0 addresses" counts returns, the log shows `cr2!=0: 64 (32 distinct)` | Fixed in mail and README: "64 of 250,000 returns carried a non-zero value, and the 32 values the test recorded were all dom0 addresses" (checked in `verification/dom0v2.log`: 26 kernel direct-map, 2 in the ASLR range printed by `dom0-victim`, 4 in the fixed range; the probe records at most 32 distinct values). |
| B3 | "in a supported configuration" while the runs used an emulated Intel CPU (tech preview) | Fixed: the mail says the runs used an emulated Intel CPU with fred=1, that FRED is tech preview there and fully supported and on by default on AMD, that by the code the path is the same on AMD (no vendor check in `handle_eretu_event()` or `entry_from_pv()`), and that AMD wasn't tested. The security-issue sentence is scoped to AMD hosts with FRED and marked as my view ("I think"). |
| B4 | Wine/dosemu not tested | Fixed: examples dropped. The sentence now points at what was observed: the one-vCPU test's second phase, a valid LDT return that faults. |
| N1 | Opening sentence | Fixed: "Xen can give a 64-bit PV guest a stale page-fault address when FRED is in use and the return to that guest faults." |
| N2 | Shorter Qubes subject | Fixed: "A compromised PV guest or stub domain could therefore receive dom0's page-fault addresses on a FRED machine"; R4.3 and "installed Qubes OS system" kept apart from the development packages. |
| N3 | Name Intel and its support status | Fixed: "On Intel it is opt-in with fred=1 and documented as tech preview, not security supported." |
| N4 | "It came in with", "It also copies" | Fixed: "Commit 99edc6c2a0f5 ... introduced it", "The handler also copies". |
| N5 | Second-set sentence | Fixed: "The second set reproduced these failures with its own builds. The counts varied between runs, as they depend on timing." The two-vCPU numbers stay in the proof page only. |
| N6 | Verification sentence | Fixed: "I read the code at the commits above and ran the tests in Bochs, which emulates FRED. I didn't test FRED hardware or AMD's default configuration." |
| N7 | Table caption | Fixed: caption names Xen 4.22.0 and what the counts are; the one-vCPU test is called a functional check in the test list. |
| N8 | Shorter excerpt | Fixed: the summary line and three representative lines (ASLR, kernel, fixed), with the elided lines marked as such; the full output is in the proof folder. |
| N9 | "so that one change covers every reader" | Kept as code reading, now marked "By the code"; the test evidence is in the "To check a fix" paragraph (the swapped build passes every affected case and the regression tests). |
| N10 | Workaround earlier | Fixed: right after the affected versions. |
| N11 | Wrap the model line | Rejected: the mail checker accepts model names only on the disclosure line, as one physical line (style_check.py `model-name` FAIL otherwise; same reason recorded for MAIL-STEFANO-XEN, whose round 4 was clean with a 124-column line). |
| N12 | PROOF_URL pending substitution | No change: the judge publishes the proof folder first and puts the README commit permalink in its place (queue item note). |
| Choice | Self-contained patchless report, one comparison, short excerpt | Taken. |

## Gemini 4 Neon, Gemini 4 Carbon

Timed out at 900 s with empty answers. Not counted.
