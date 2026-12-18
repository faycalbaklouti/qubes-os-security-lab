# Round 1 responses (DOCS-PROOFS-12-A2)

Round 1: GPT 6.3 Astra, cut pass (41 edits) and reader test, RESULT clean. The cuts were applied by hand to the pages, not taken from the tool's `cut-docs.patch`, because several needed a change to keep a fact. Each answer below is applied, applied with a change, or rejected with the reason.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | gh: "both formulas stop when they install..." -> "dnf rejects the GitHub CLI package in both formulas with" | applied |
| 2 | gh: "Its head is the tested commit `8958e893`..." | applied |
| 3 | gh: "package-name problems unrelated to the key" | applied |
| 4 | gh: "Both PR files match GitHub's files byte for byte:" | applied |
| 5 | git-qrexec-stdin: Debian 13 sentence shortened | applied |
| 6 | git-qrexec-stdin: DELETE "The log keeps working." | applied with a change: merged into the next sentence as "The log still works: after 30 patched clones, ...", because the point of the check (the fix keeps the request log) needs saying |
| 7 | git-qrexec-stdin: anatomy sentence | applied with a change: the suggested "before they reached the server" says the lines reached the server; they never did, so the text keeps "which the server never got" |
| 8 | git-repo-argument: "Stock: ... Patched: ..." | applied with a change: "The rows in detail (stock: `logs/test-stock.log`, patched: `logs/test-patched.log`):" keeps a lead-in for the list |
| 9 | git-repo-argument: DELETE "The PR carries the same `qubes.Git`..." | applied (the opening paragraph gives the hash and the PR head) |
| 10 | git-repo-argument: "Row 4, in the client:" | applied with a change: "Row 4 ran this command in the client:" (a sentence, not a fragment) |
| 11 | v4l2loopback: "That record holds the patch tested here (SHA-256 ...)" | applied |
| 12 | v4l2loopback: "Boot F ran only the patched build (stock: n/a)." | applied |
| 13 | Devuan: lead sentence | applied with a change: "The two patches mailed to the Devuan template author on 12 Dec 2026 were tested afterwards." (the suggested "after mailing them" has no subject) |
| 14 | Devuan: "The two runs stopped the daemon differently." | applied |
| 15 | Devuan: "Values from the logs:" | applied |
| 16 | Devuan: DELETE "The `/home` flags were already present on the stock template." | rejected: the next sentence's "them" refers to it, and it explains why the patch's `/home` change shows no difference |
| 17 | Devuan: "Stock `/rw` lacks `nodev`." | applied with a change: "On `/rw`, the stock template lacks `nodev`." (drops the intensifier, keeps a full sentence) |
| 18 | Devuan: "No fix for this race was tested." | applied |
| 19 | staging: "Patch subjects, results and normal-use checks:" | applied |
| 20 | xenstored: DELETE "The rows in detail:" | applied |
| 21 | xenstored: "Each patch alone was tested only with the stand-in stub." | applied |
| 22 | xenstored: DELETE the same limitation in "Not covered" | rejected: the "Not covered" section is where readers look for limits, and the task keeps every caveat |
| 23 | hpet: shorter "not covered" | applied (the release-build effect stays in the lead) |
| 24 | hvm-s3: lead | applied with a change: "Code analysis found three bugs in the Xen hypervisor: ..., and the device-model call that injects events into a guest doesn't validate them." (no identifier in the first sentence) |
| 25 | hvm-s3: "The VMX/SVM exception switch ... also has a validation gap" | applied |
| 26 | hvm-s3: "The patch validates" | applied |
| 27 | ioreq and stime2tsc: status sentence | applied with a change: "On 16 Dec 2026 the bug went to the Xen security team as a report without the patch on this page, as the Xen Project asks when a contributor can't sign off a patch" (says plainly that this page's patch was not sent) |
| 28 | libxl: status sentence | applied with the same change ("without the patch series on this page") |
| 29 | ioreq: drop "Defensive verification only:" | applied |
| 30 | libxl: DELETE "Defensive verification only." | applied |
| 31 | libxl: "Arm 1: baseline. Arm 2: ..." | rejected: three fragments read worse than the one sentence, which is already short |
| 32 | PoD: "One such extent took" | applied |
| 33 | PoD: "At 2.7 GHz, that is about 304 ms and 113 ms ..." | applied |
| 34 | stime2tsc: evidence sentence without "This page shows" | applied |
| 35 | stime2tsc: DELETE "The checks in detail:" | applied |
| 36 | stime2tsc: drop "That was defensive scope:" | applied |
| 37 | viridian: DELETE "The tests in detail:" | applied |
| 38 | viridian: shorter "not covered" | applied (the Qubes default stays in the opening paragraph) |
| 39 | xenvif: DELETE "The scenarios in detail:" | applied |
| 40 | xenvif: "Both builds pass all 6 cases identically ..." | applied |
| 41 | xenvif: shorter scope paragraph | applied (the Qubes OS precondition stays in the lead) |

## Reader, question 5

- Staging: "every stock build failed" next to an ASan-only RMRR test. Applied: the lead now says eight stock failures came from running the built hypervisor or tools and the RMRR one from a userspace ASan run of the macro, and that every row has a normal-use check on the booted patched build.
- PoD: the release-build 51-59 ms came from dom0. Applied: the impact paragraph now says dom0's single extents took ~51 to 59 ms, that the stubdomain's release run recorded only its total time, and that the stubdomain runs the same loop, so it can hold a pCPU for about as long per extent.
- Devuan: "5 blocked packets" against S4's 0/3. The logs show S4 sends 3 to each port (`raw/devuan-stock.log` line 228, `devuan-patched.log` 231, `devuan-patched-v2.log` 251: `udp_send.py 9999 3`). Applied: the method sentence now says S0 to S3 send 5 and 3, and S4 sends 3 to each.
- sys-git: the clean rerun of the reverted loop. Applied: the table cell is now "1 ok, rerun 0 ok", and the text says why the loop ran twice.
- Statuses, later records and identical trees: checked against the sources listed in SUMMARY.md (snapshot, queue done and held notes, upstream status page, archives, the newer records' logs, `sha256sum`).
- Model attribution given twice on three pages. Applied: where a protected per-step table exists (shaker#37, #38, v4l2loopback#685), the closing line now points at it and names only this page's writer and reviewer.

## Reader, question 6 (sentences the reader would skip)

- "Table A has the live runs on Qubes OS 4.3.2." Deleted; the heading says it.
- "The wrapper scripts show the scratch folder of the test host as `/work`." Kept: the logs show `/work`, and a reader of the logs needs the explanation.
- "The log keeps working." Merged (cut 6).
- "The result was the same." Deleted; the numbers that follow say it.
- "All temporary VM disk images were deleted after the tests." Kept: a fact of the record.
- "The two xenstored RFC patches mailed on 12 Dec 2026 hold up on a real Xen host." Rewritten: the lead now starts with what stock does and what the patches change, and the real-host point is at the end of the paragraph.
- "Nothing in the sent mail is contradicted." Kept and merged with the next sentence: a reader from the mail wants this verdict.
- "The states come from this tracker's upstream status page." Kept: it is the source of the table above it.
- "The exact output:" Deleted on both pages.
- "Defensive verification only." Deleted (cut 30).
- The model-line sentences on the shaker#37 page: replaced by the shorter line above.

## Author edits after round 1 (for round 2 to review)

- First sentences without identifiers where the checker flagged them (`lead`): git-qrexec-stdin, v4l2loopback, hpet, ioreq, PoD, stime2tsc, xenvif, libxl, xenstored, hvm-s3. The facts moved to the next sentence.
- The fixes above for the reader's points (staging lead, PoD impact, Devuan S4, sys-git rerun, model lines).
