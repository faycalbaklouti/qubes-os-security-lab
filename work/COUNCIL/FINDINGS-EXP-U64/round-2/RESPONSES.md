# FINDINGS-EXP-U64, round 2 (prose): responses

Author: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). Critic for the cut pass and the reader test: GPT 6.3 Astra. Result: clean (the reader restated what the pages are about).

## Cuts

45 of 46 cuts were applied to the seven pages with `apply_cuts.py`, to every occurrence. The council's own run had replaced only the first one, so the reader saw two forms of the KSM and scrub sentences. The cut on the "secret shown" sentence had escaped quotes and matched nothing, here as in the council's run, so that sentence stays as reviewed. These cuts were changed or reverted afterwards:

| Cut | Outcome | Reason |
|---|---|---|
| Dasharo edk2 lead, "Dasharo's `DasharoVariablesLib.c` measures Setup settings into PCR 1." | reverted to the reviewed round-2 text | it removed the three claims that the next sentence refers to ("refuted one ... the other two"), and sentence 1 named code (style-check lead WARN) |
| SeaBIOS proof lead, "SeaBIOS can run `img/...` files from CBFS ..." | reverted to the reviewed text | sentence 1 named code (style-check lead WARN) |
| "[variants.sh] made only the changes below ..." | reverted to the reviewed text | the claim changed: the script also made B-bbmod and C-bbmod, which this page doesn't list; "The images differ only as listed below" is the checked claim |
| "... still used that lookup at `crtm.c` line 87." | reworded to "at line 87 of the same file" | style-check W11, three identifiers in one sentence |
| "Only the source confirms this; ..." | split at the semicolon | style-check S6 |
| "... left status `0x8000000000000006` in `Capsule0000` and `Capsule0001`." | split as in the reviewed text | style-check W11 |
| "... but the logs contain only the PCR values for each bank ..." | "these logs hold the PCR values of each bank and not the replay output" | the claim changed: the logs hold the whole boot output, not only PCR values |
| "... for d21-D1b's logged SHA-384 PCR 2 ..." | "for the SHA-384 PCR 2 in d21-D1b" | W12, a possessive on a log name |
| "Only host names and internal paths were replaced in the logs, for example with `kvm-host` and `/lab`." | rewritten per folder from what `build_proofs.py` replaced in each | the sentence was wrong in detail. The Dasharo checks folder had no replacement, the coreboot folder had one host name and one run name, the Anti Evil Maid folder had only paths, and run names were also replaced in the SeaBIOS folder. My own round-2 text ("The logs are otherwise unchanged.") had the same gap. |

All other cuts were applied as given.

## Reader, question 5

1. The checklist doesn't require an unchanged bootblock, although the security argument does: fixed. Item 3 of "Am I affected?" now reads "The board keeps the bootblock from changing, for example with a write-protected range that covers it, but an attacker can write the rest of the flash.", which matches the precondition in the advisory's first paragraph.
2. Is the bootblock rewrite recorded for the first run's series B image: no. The first run's serial logs of B1 and B5 have no bootblock digest or CBFS metadata line (checked: no match for metadata, anchor or verification lines), because the coreboot bug skips that measurement. So the Anti Evil Maid page keeps "probably". The audit table row states the general behaviour, which the coreboot Kconfig help documents ("cbfstool will automatically update the hash embedded in the bootblock whenever it modifies the CBFS") and the second run observed (B `6dbc3312` became `96dc6a9c`).
3. "Each setting change in the table moved PCR 1" also covered the Secure Boot and password rows: this was my own error from round 1, now fixed to "Each change to a Dasharo feature setting in the table moved PCR 1, and enabling Secure Boot moved PCR 7". These are the network boot, USB mass storage, PS/2 and option ROM rows, which are D2 to D5 in the first run's records.

## Reader, question 6

Kept, with the reason:

- "The audit covered SeaBIOS at commit ..." and "Its first run used SeaBIOS 1.17.0 ...": the versions audited are the scope of the advisory, and the tracker's other advisories in this folder state them the same way.
- "Where the two runs differ, the second run stands.": the brief requires that a page say so where the verifier corrected the finder.
- The KSM sentences, now one form on every page: every proof states the KSM state (AGENTS.md section 1), and this sentence says why it doesn't matter for PCR values.
- "The audit notes list all findings." and "... the other findings.": the only link from each proof page to the audit notes page with the verdict table.
- "The logs are otherwise unchanged.": replaced by an exact per-folder scrub note (see above).
- "Written with AI assistance.": always stays.

## Reader, question 7

No "Testing and verification" fold: these are tracker pages, not PR descriptions.

## Other change

- The update-mode excerpt now says that the warning counted down from 30 seconds, and that the quoted lines are one frame of it. The frame says "in 3 seconds", and the countdown in the log goes from 30 to 1 (lines 955 to 1671).

## After the round

`style-check --kind issue` and `render_md.py --check`: 0 failures, 0 warnings and 0 errors on all seven pages. The changes above add text that round 2 didn't see, so round 3, the last one, runs on the final text.
