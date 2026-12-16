# FINDINGS-EXP-U64, round 1 (prose): responses

Author: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). Critic for the cut pass and the reader test: GPT 6.3 Astra. Result: clean (the reader restated what the pages are about). The artifact was `docs-prose.patch`, the Markdown part of `docs.patch`; the 172 raw log and script files were left out of the council input because they are data, not prose.

## Cuts

All 53 cuts were applied to the seven pages (`apply_cuts.py`; one cut matched three pages, all others one). Changes after the cuts:

| Cut | Outcome | Reason |
|---|---|---|
| "The default line, which leaves out the firmware PCRs, is:" to "The default is:" | applied, then reworded to "The default line has no firmware PCR:" | the self-check has to tell the reader what to look for in the line |
| "...the listing had these two lines among the others:" to "...showed:" | applied, then reworded to "listed these files, among others:" | the listing has 17 entries; "showed" read as if these were all of them |
| "Some claims of the first run have no output in its logs..." to "The first run's logs show neither..." | applied, then reworded to "The first run reported ... but its logs show neither." | the cut dropped that these were claims of the first run, which is the point of the correction |
| SeaBIOS proof lead merged into one sentence with `img/...` | applied, then split again so the first sentence names no code | D2.1 / style-check lead rule: sentence 1 names no file or identifier |
| Dasharo edk2 proof lead "Dasharo's edk2 library `DasharoVariablesLib.c` measures..." | applied, then restored "The audit made three claims about ..." | the next sentence ("refuted one ... the other two") lost its antecedent, and sentence 1 named code |
| "Every setting it guards is measured when it changes." | rewritten | see reader point 3 |
| DELETE "The audit ran twice, with different models." | applied | the model line at the end carries the models; a leading space left by the deletion was removed |
| Other deletions that left a leading space or a double space | applied, whitespace cleaned | layout only |
| All other cuts | applied as given | they shorten without changing a claim |

## Reader, question 5 (what a maintainer would check)

1. Why the payload under verified boot went unnoticed although the advisory needs CBFS verification off: fixed. The audit page table now has a separate row ("SeaBIOS payload added with CBFS verification on, which also rewrites the bootblock | no, because the coreboot bug hides the bootblock"), and the Anti Evil Maid README says under its table that cbfstool probably also rewrote the bootblock in series B, as it did in the second run, and that the coreboot bug kept that change out of PCR 2.
2. A known physical board with that flash protection: none is known; the advisory now says "No board with that combination is known to this audit, which didn't survey hardware." (the verifier's summary: no Qubes setup found, hardware not surveyed).
3. What supports "every setting it guards is measured": fixed with the source. The library measures every variable under the Dasharo feature-settings GUID except four platform-state variables (`mUnmeasuredVariables`, `DasharoVariablesLib.c` lines 43 to 53, read at `32ed9700`), and every change in the table moved PCR 1, Secure Boot PCR 7. The audit page now says "the Dasharo settings it guards are measured when they change".
4. "Secure Boot on" while the driver read `SecureBoot` as 0: fixed. The table cell says "also with Secure Boot enabled in the settings"; the capsule section keeps that the OS read `SecureBoot` as 1 before and after, and that the driver read 0 while it ran.
5. Vendor payloads: fixed. "A payload that isn't in the image you or your vendor built is a sign that someone changed the flash."

## Reader, question 6 (sentences the reader would skim)

Kept, because each holds something the brief or a standing rule requires:

- "Where the two runs differ, the second run stands." and the four rating corrections: the brief requires that where the verifier corrected the finder, the page says so.
- "The first run also counted a fourth bad input ...": the brief requires downgraded and refuted claims with the reason; this explains why the pages say three.
- "KSM merges identical memory pages, which can change timing and memory figures but not PCR values.": every proof states the KSM state (AGENTS.md section 1), and this sentence says why it doesn't matter here.
- "Host names and internal paths in the logs were replaced ..." and "The logs are otherwise unchanged.": readers of the raw logs need to know which strings were scrubbed.
- The model lines and "Written with AI assistance.": they always stay.

## Reader, question 7

No "Testing and verification" fold: these are tracker pages, not PR descriptions, so the rule doesn't apply.

## After the round

`style-check --kind issue` and `render_md.py --check` give 0 failures, 0 warnings and 0 errors on all seven pages. Because the repairs above added text the round didn't see, round 2 runs on the final text.
