# Round 2 responses (DOCS-PROOFS-12-A2)

Round 2: GPT 6.3 Astra, cut pass (35 edits) and reader test, RESULT clean. Applied by hand as below.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | gh: "Table B repeats both steps..." | applied as a deletion instead: the reader skipped the shortened sentence too, and section B says which releases it covers |
| 2 | gh: rpm versions above table B | applied with a change: "The columns are Fedora 42 (rpm 4.20.1), 43 and 44 (rpm 6.0.2), and ok means that gh 2.107.0 installed." (keeps that the columns are Fedora releases) |
| 3 | gh: `/work` sentence | applied |
| 4 | gh: "Both formulas get the same `gh.asc` and `gpgkey` change..." | applied |
| 5 | git-qrexec-stdin: qube-name sentence | applied |
| 6 | git-qrexec-stdin: earlier version | applied with a change: "The PR's first version of the fix, tested there, gave ..." (keeps that it was the PR's version) |
| 7 | git-repo-argument: "The 3-line patch ... requires" | applied |
| 8 | git-repo-argument: "This server patch doesn't fix the client issue." | applied |
| 9 | v4l2loopback: lead first sentence | applied |
| 10 | v4l2loopback: "Each module was built and installed in the guest with" | applied |
| 11 | Devuan: build sentence | applied with a change: "... and the templates ran on bare-metal Qubes OS 4.3.2." (the suggested "the templates run" reads as present tense) |
| 12 | Devuan: "The test corrects two claims in the mail and finds a bug in patch 1/2:" | applied |
| 13 | Devuan: "fixed this in the tests below" | applied |
| 14 | Devuan: `/home` flags sentences merged | applied (answers round 1 cut 16 too: the facts stay, in one sentence) |
| 15 | Devuan: "The three builds are listed under Template RPMs." | applied as a deletion: the reader skipped the pointer, and the table lists the builds |
| 16 | staging: first sentence | applied with a change: "Each of nine Xen patches was tested against the stock code without it: the stock code failed every test and the patched code passed." ("the same build" did not fit the ASan-only RMRR test; reader point below) |
| 17 | staging: DELETE "By 18 Dec the nine patches stood like this:" | applied (the table header says it) |
| 18 | xenstored: real-host sentence | applied with a change: "On a real Xen host, real libxl issued XS_SET_TARGET, XS_RELEASE and XS_INTRODUCE, with a real Linux stubdomain." (keeps that libxl was not scripted) |
| 19 | xenstored: verdict sentence | applied with a change: "The test confirms everything the sent mail says, and it found one more effect of bug 1 ...: the guest's poweroff after the soft reset is never noticed" (the reader skipped the verdict twice, so it now names the effect) |
| 20 | xenstored: evidence tier as fragments | applied with a change: two sentences, "This is a live test: ... It did not run on Qubes OS or without ASan." |
| 21 | xenstored: single patches | applied with a change: "Each patch alone passed `write`. Patch 1 alone also gave no `read-destroy` report and cleaned the guest up after its poweroff. Patch 2 alone did neither." |
| 22 | hpet: DELETE "Only the `CONFIG_DEBUG=y` build was run." | applied; the release-build paragraph now says "The release build was not run." (reader point below) |
| 23 | hvm-s3: status paragraph | applied |
| 24 | hvm-s3: "Logs:" fragment | applied with a change: "..., with logs in ... and ..." |
| 25 | ioreq: results lead-in | applied |
| 26 | ioreq, libxl, stime2tsc: "acknowledged it privately that day. No advisory..." | applied on all three pages |
| 27 | libxl: status line with a semicolon | applied with a change: "Arms 1 and 3 print ..., and arm 2 prints ..." |
| 28 | libxl: reachability check | applied with a change: "The check that default Qubes OS 4.3.2 can't reach the path used `nm -D ...` and a reading of the `qubesd` source." (the suggested wording left "and by reading" without a verb) |
| 29 | PoD: console output sentence | applied |
| 30 | stime2tsc: "Two other records show the host CPU effect:" | applied |
| 31 | stime2tsc: DELETE the pinned-timer sentence | applied (item 4 of the list says it) |
| 32 | viridian: "Both ran live on nested Xen `staging` and completed with the patch." | applied |
| 33 | viridian: test 5 | applied |
| 34 | xenvif: evidence sentence | applied with a change: one sentence that keeps "extracted verbatim" and "without loading `xenvif.sys` in a Windows guest", plus "That the queued segment goes on to NDIS comes from the code." (reader point below) |
| 35 | xenvif: DELETE "LRO on is the default." | applied (the lead says it) |

## Reader, question 5

- Staging: the opening still said "the same build". Applied: cut 16 with the change above.
- xenstored: `control` was listed with the scripted-target cases, but the results say it runs with no stub and no target. The test kit settles it: `test-kit/run.sh` runs only `xl create guest.cfg` for `control`, and `raw/stock-asan-control/run.log` and `raw/patched-asan-control/run.log` show no stub domain. The list on `main` had the same error. Applied: `control` now has its own item in "What was real and what was scripted".
- hpet: the release-build claim. It comes from the code, as the sent mail says ("from reading the code"); only `CONFIG_DEBUG=y` ran. Applied: "From the code, the race then only affects ... The release build was not run."
- xenvif: the title said the driver hands unwritten memory to NDIS. The harness shows the driver queueing the packets; that they go on to NDIS is from the code. Applied: the title now says the driver queues packets with unwritten bytes, and the evidence sentence says where NDIS comes from.
- PoD: the ratios are the page's own measurements: 51.003 / 0.076 = 671, 7.570 / 0.031 = 244, 296.748 / 0.700 = 424. Both builds ran in the same nested environment, as the KSM line says, and the cycle conversions now match 2.7 GHz (820,883,052 / 2.7e9 = 304.0 ms, 304,216,450 / 2.7e9 = 112.7 ms). No change.
- Statuses, links, hashes and tree equivalences: checked against the sources listed in SUMMARY.md. No change.

## Reader, question 6

- "Table B repeats both steps ...": deleted (cut 1).
- "The wrappers call the test host's scratch directory `/work`.": kept; it explains a path in the logs.
- "The three builds are listed under Template RPMs.": deleted (cut 15).
- "The test contradicted nothing in the mail ...": rewritten to carry the extra effect (cut 19).
- "Those runs are not included.": kept; it discloses the excluded early vPIC runs.
- "The patch balances both paths.": deleted; the next sentence now starts "With the patch, ...".
- "No result here depends on timing or memory.": kept; the publication rules require the KSM state with its relevance, and the checker accepts it only with that clause.
- "The archive shows no reply on 18 Dec 2026.": kept; it is the upstream state a reader looks for.
- The model line and "Written with AI assistance.": kept; the disclosure always stays.
