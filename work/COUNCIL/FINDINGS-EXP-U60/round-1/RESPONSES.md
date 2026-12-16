# FINDINGS-EXP-U60, round 1 responses (prose, author Claude Opus 5.5)

Result of the round: clean (reader restated the lead, 0 gaps). The cut pass proposed 48 edits; 34 are taken as proposed, 13 are taken with a change (4, 5, 10, 16, 17, 19, 22, 27, 34, 35, 36, 38, 44), 1 is rejected (11). The reader's questions in answer 5 led to three changes, and the sentences it skimmed (answer 6) are handled below. Size of the prose diff of the seven pages: 63,818 bytes before this round, 62,543 bytes after it (`git diff --shortstat`: 7 files changed, 690 insertions); the diff shrank.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | DELETE "This page records what the audit checked for R4.3 and R4.4." | taken (pages 80 and 81) |
| 2 | REPLACE the folder `02` sentence | taken (80, 81) |
| 3 | REPLACE the proof and notes sentences | taken (80, 81, 82) |
| 4 | REPLACE "When a qube moves pages ..." WITH "... both sets of page tables ..." | taken with a change: "both sets" named no sets, so the text says "its own page tables and those of the IOMMU, then flush what the IOMMU cached" |
| 5 | REPLACE "only qubes with a PCI device can use this ..." WITH "Only HVM qubes with a PCI device are exposed ..." | taken with a change: the qube is the attacker, not the exposed party, so "only HVM qubes with a PCI device can use this" |
| 6 | "Other HVM qubes with PCI devices count too." | taken |
| 7 | "`qvm-pci` lists PCI devices and the qubes using them." | taken |
| 8 | drop "There is none." (80) | taken |
| 9 | drop "There is none:" (81) | taken |
| 10 | "See [Qubes documentation on testing repositories]" | taken with "the" added (80, 81) |
| 11 | "Build IDs from the [binary check] of shipped packages:" | rejected: a sentence fragment before the table; the full sentence costs four words |
| 12 | "Only the R4.4 source, package and binary were checked." | taken (80, 81, 82) |
| 13 | nested paging sentence | taken; the next sentence now says "the nested page tables" so that it keeps its antecedent |
| 14 | Intel/EPT sentence | taken |
| 15 | grant table versions sentence | taken |
| 16 | v2 to v1 switch sentence | taken with a change: "retains access" became "can keep access to them", as the advisory says "it's possible for domains to keep access" |
| 17 | "Removing the option restores the version 1 limit ..." | taken with a change: its semicolon became a comma (S6) |
| 18 | DELETE "Three related questions were checked too." | taken |
| 19 | lead of the notes page | taken, and reworded for reader point 1: "Qubes OS lists two of them ... as affecting default systems" |
| 20 | binary check sentence (notes) | taken |
| 21 | read-only sentence (notes) | taken |
| 22 | independence sentence (notes) | taken with a change: the cut said the re-check "used a different model family for the first two parts", which reads as if the re-check had parts; now "ran on a different model family from the first two parts of the first pass, but on the same model as its last part" |
| 23 | DELETE "The model line at the end names the models of each step." | taken |
| 24 | "The binary check found the new code in 4.19.6-8 and 4.19.6-9." | taken |
| 25 | "Advisories [80] and [81] give system checks and fix status." | taken |
| 26 | XSA-540 sentence (notes) | taken |
| 27 | XSA-524/525 sentence (notes) | taken with a change: semicolon became ", and" (S6) |
| 28 | DELETE "None of the eight advisories has a patch for Linux." (clean list) | taken: the kernel section says it |
| 29 | DELETE the kernel bullet of the clean list | taken: row 8 and the kernel section say it |
| 30 | DELETE "The check confirms it." (kernel page) | taken |
| 31 | DELETE "So the kernels built from them lose nothing." | taken: the title says it |
| 32 | PR sentence (kernel page) | taken |
| 33 | table intro (kernel page) | taken |
| 34 | "The first pass ran `git apply --cached --check -R` on each tag" | taken with a change: the log doesn't show the exact command, so "The first pass applied each patch in reverse on each tag" |
| 35 | "The check verified the fixes' presence only. No runtime test ran." | taken, worded "The check shows only that the fixes are present. No runtime test ran." |
| 36 | lead of the proof README | taken with a change: "the R4.3 and R4.4 development packages" read as if R4.3 had development packages; now "the R4.3 packages and the R4.4 development packages lacked both fixes, in their source and in their hypervisor binaries", and the first sentence follows reader point 1 |
| 37 | SHA-256 sentence | taken |
| 38 | "No timing or memory figure is claimed." | taken in part: "KSM doesn't matter, because no timing or memory figure is claimed." keeps the KSM statement that the proof rules require |
| 39 | binary check instruction | taken |
| 40 | XSA-540 exception sentence | taken |
| 41 | DELETE "So the disassembly of each build shows whether a fix is in." | taken |
| 42 | "reproduced" sentences | taken |
| 43 | DELETE "The tables above use the corrected scope." | taken |
| 44 | proof of concept sentence | taken, with a comma and "The impact" |
| 45 | `bug:low` sentence (R4.4 page) | taken |
| 46 | DELETE "So this page doesn't rely on that sentence." | taken |
| 47 | conclusion sentence (R4.4 page) | taken |
| 48 | XSA-525 sentence (R4.4 page) | taken |

## Reader, answer 5

1. "Reconcile the categorical claim that XSA-538 affects default systems with QSB-130's uncertainty": fixed. The leads of the proof README and the notes page now say what the source says, "Qubes OS lists two of them ... as affecting default systems" (the Qubes XSA tracker marks XSA-538 "Yes | QSB-130"), and the XSA-538 row of the proof README's first table carries QSB-130's "not fully clear". The `sec:high` rating stays as the re-check rated it; page 81 says in its classification row that the rating predates QSB-130's wording, and its security grounds quote QSB-130.
2. "Total installed RAM versus the highest physical address": fixed. All pages now say "RAM above the 5 TiB boundary". Page 82 replaced the `total_memory` proxy with the exact check, the last usable range of the RAM map that Xen prints at boot (`xl dmesg | grep -A60 'RAM map:' | grep usable | tail -1`), tested read-only on the bare-metal host, whose output is quoted and logged in `dom0-commands.log`.
3. "Make clear that the fixed binaries were inspected but weren't booted": fixed. "The fixed packages 4.19.6-8 and 4.19.6-9 were inspected, not installed or booted." is in "What was not tested" of the proof README, pages 80 and 81, and "Not covered" of the notes page. The package state is dated on every page (16 December, 01:16 UTC).

## Reader, answer 6 (sentences skimmed)

- "That crosses the boundary between a qube and the rest of the system." Kept: it is the boundary ground of the security grounds.
- "The Xen Project found and published this bug, and Qubes OS covers it with QSB-130." Kept: it tells the reader that the page is about an upstream advisory with an official bulletin, not a finding of this audit.
- "This page records what the audit checked for R4.3 and R4.4." Deleted (cut 1).
- The proof record and audit notes sentences (two forms). Kept in the shorter form of cut 3: they are the only links from the advisories to the logs and to the findings table.
- "Nothing was sent upstream: Qubes OS applies Xen's advisory patches itself." Kept: it is the "where it went" fact that the tracker's advisory format asks for.
- "So they will probably reach Qubes OS with a later Xen update." Deleted (page 82).
- "The first pass ran on 15 December from 12:05 to 12:51 UTC." and "A re-check ran from 12:53 to 13:24 UTC." Kept: the times show that both ran before QSB-130 and the fixed packages existed, which the fix-state claims depend on.
- "The model that wrote these pages compared every statement with the raw logs." Deleted.
- "The log keeps the command output except that the lab host reads `build-host`." Kept: it discloses the only change made to that log.

## Reader, answer 7

There is no "Testing and verification" fold: these are tracker pages, not a PR body, and the proof README's sections "Results" and "What was not tested" carry that content, as the reader found.
