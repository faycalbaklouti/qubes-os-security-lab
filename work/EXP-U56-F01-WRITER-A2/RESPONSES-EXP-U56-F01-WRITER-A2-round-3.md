# Responses to council EXP-U56-F01-WRITER-A2, round 3 (mail)

Round 3 was clean (3 valid critiques, 0 blocking points; Gemini 4 Carbon "ready", GPT 6.3 Astra and Gemini 4 Neon "ready after the non-blocking changes"). Two precision points were applied, so the revised text goes to round 4; the others are answered below without a change. Text judged here: sha256 86433d7a7808bbb9f914228d0e089d436495ffdb9a590de96168e99483a99416 (1,563 words). Revised text: sha256 de38f03e9e148e43890a1dc26ad0363b4b38cdf2dc3a1ab2b9d95857469ddc6d (1,568 words).

## GPT 6.3 Astra

- N1 ("With control of the kernel of a PV guest or of a stub domain" allows a reading in which control of the stub domain alone suffices): not changed. The phrase names the kernel of either domain, and, as the critic notes, the sentences after it close that reading. A rewrite would reopen a sentence the other two critics accepted.
- N2 ("each faulting return disclosed one event-data value" can read as if every fault leaked another domain's data): fixed: "each faulting return gave the guest one event-data value, usually its own." In the stock dom0 test, 249,988 of the 250,000 values were zero, the guest's own event data.
- N3 (label the table as the verification runs, since the first set's two-domU run gave 272): not changed. The mail no longer names the two run sets (Gemini 4 Carbon, round 5 N3). The proof page says beside its own table that these are the results of the second set and links each log, so naming the sets here would bring back the narration removed in round 5.
- N4 to N8 (keep the modality fixes, the qualifications, the table and fix-check paragraph, the format and the disclosure): kept, no change.

## Gemini 4 Neon

- N1 ("The handle_eretu_event() in that build" puts an article before a bare function name): not changed. The article came in with round 2 to remove a possessive on "build" (Gemini 4 Carbon, round 2 N2). Dropping it would start the sentence with a lowercase identifier, and "the function" would add a second noun for the same thing.
- N2 ("the path" before the code path is introduced; tighten the Qubes paragraph): not changed. The first paragraph introduces the faulting return that "the path" refers to, and the Qubes scope stays in the opening lines before the code location (lane brief; plan decision 6). Gemini 4 Carbon found the paragraph accurate in this round.
- N3 (step 5 calls the same thing "that address" and "that value"): not changed. handle_PF() receives the event data as its fault address (traps.c:2358, handle_PF(regs, fi->edata)). "That address" is the address it tries to map and "that value" the number it injects as %cr2, so the two words name the same number in its two roles.

## Gemini 4 Carbon

- N1 (optional: "it" in "can reach it through LDT support"): not changed, as the critic allows; the trailing phrase makes the referent clear.
- N2 to N5 (the round-2 changes, the channel and format, the placement of facts, the D0 checks): no change needed.

## Consistency change from the proof page's round 3 (GPT 6.3 Astra N1 there)

- "addresses of dom0 on a FRED machine" became "addresses of dom0 when Xen uses FRED". A FRED machine runs Xen with FRED only by default on AMD; on Intel FRED stays off unless fred=1.

Checks on the revised text: style-check --kind mail --repo xen-project/xen: 0 failures, 1 warning (S6 on the one-line Models used line). Lines over 72 columns: the Subject header, two verbatim log lines and the Models used line; no line starts with "#"; no diff, corrected line, Signed-off-by, lab name, lane ID or lab path.
