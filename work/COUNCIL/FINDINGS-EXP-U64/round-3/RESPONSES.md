# FINDINGS-EXP-U64, round 3 (prose, last round): responses

Author: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). Critic for the cut pass and the reader test: GPT 6.3 Astra. Result: clean (the reader restated what the pages are about).

This is the last round, so nothing new was written after it. Each cut was accepted or rejected (a rejected cut keeps the text that round 3 received), and every sentence of the final pages is either in round 3's input or a cut of this round. `round3-accepted-cuts.txt` in the lane folder has the accepted cuts, applied with `apply_cuts.py`; each landed once.

## Accepted (18)

Cuts 1, 3, 5, 6, 7, 8, 11, 13, 14, 18, 19, 21, 22, 23, 24, 27, 28 and 30: they shorten without changing a claim.

## Rejected (12)

| Cut | Reason |
|---|---|
| 2, "the added payload ran before disk boot without changing any of the 24 SHA-256 PCRs" | the test compares two boots, and the earlier councils on this finding blocked "every PCR unchanged" wording; the kept text says the 24 PCRs matched the boot without the payload |
| 4, DELETE "Qubes OS Anti Evil Maid doesn't use these PCRs in its default setup." | part of the security grounds: how common the precondition is (description skill D4.1), and the limit a Qubes user needs first |
| 9, "independent upstream builds and scripts" | drops that the second run built current upstream code, and "upstream builds" reads as builds made by upstream |
| 10, "The first run's logs show neither ..." | the next sentence starts "It also counted ...", whose antecedent would become "logs" (W7) |
| 12, "... Both ran on QEMU q35 with swtpm." | "Both" can refer to the two issues or the two releases, and the cut drops which releases were booted |
| 15, "both rejected capsules returned `0x8000000000000006`" | the log shows the status recorded in the result variables, not a return value |
| 16, "Dasharo's edk2 library `DasharoVariablesLib.c` measures ..." | sentence 1 names code (style-check lead rule); the kept lead passes with no warning |
| 17, DELETE "The password variables are not among them." | it states the finding: "only the Dasharo feature settings and the APU settings" doesn't say that the password, which has its own GUID, is outside them |
| 20, "Without TXT, the virtual machine refused to seal by default." | `anti-evil-maid-seal` refused, not the virtual machine, and "as it should" carries the verdict that it fails closed |
| 25, "The first run reproduced this with coreboot `f7f284cf`." | the first run found the bug; the second run reproduced it |
| 26, "[variants.sh] made only the changes below ..." | inaccurate, as in round 2: the script also made B-bbmod and C-bbmod, which this page doesn't list |
| 29, "The first run used:" | a colon directly after the verb |

## Reader, question 5

1. A physical board with that combination: none is known. The advisory says "The audit found no such board but didn't survey hardware." and "No hardware flash protection was tested.", and each proof's "Not tested" list names real hardware. No change.
2. The bootblock rewrite in the first run's series B image: as answered in round 2, no record exists for that image. The Anti Evil Maid page says "probably". The audit table states the general behaviour that the coreboot Kconfig help documents and that the second run observed. No change.
3. Checking the Dasharo replay independently: not possible from these logs, and the page says so ("The logs contain each bank's PCR values but no replay output."). No change.

## Reader, question 6

Kept, with the reason:

- The two KSM sentences: every proof states the KSM state (AGENTS.md section 1), and this sentence says why it doesn't matter for PCR values. The SeaBIOS page keeps its earlier wording because no round-3 cut covered it.
- "The audit notes list the other findings." and "The audit notes list all findings.": the only link from each proof page to the verdict table.
- "Where the two runs differ, the second run stands.": required by the brief.
- "Each boot used the sealed Qubes OS system.": it says that the boots started from the sealed system, which the unseal results depend on. It is also the antecedent of "Its record" in the next sentence.
- "The logs are copied unchanged." and "Nothing else was changed.": they say what the scrub did, so a reader knows the logs are otherwise byte for byte.
- "Written with AI assistance.": always stays.

## Reader, question 7

No "Testing and verification" fold: these are tracker pages, not PR descriptions.

## Final checks on the final text

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures and 0 warnings on all seven pages. `render_md.py --check`: 0 errors and 0 warnings. No stray spaces in prose. `git apply --check` of the final `docs.patch` at the tracker base succeeds.
