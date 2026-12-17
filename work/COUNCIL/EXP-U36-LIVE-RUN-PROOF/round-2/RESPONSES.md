# Responses to round 2 (cut and reader by GPT 6.3 Astra), proof README

Round 2 reviews one corrected sentence: the helper fix that ran (v1) drops every line that names the watcher, so "ignores only that process" overstated it (review of the fix, COUNCIL/EXP-U36-LIVE-RUN-KITFIX round 1). RESULT was clean (0 open reader points). I took `cut-README.md` as the text.

## Cuts

Eleven of the 14 cuts are kept as they are. Three removed things this page has to keep, and I restored only those words:

- "The timing measurements used shared bare metal with KSM off." (cut 9). The decision rule of item 03 says to name the KSM state next to every timing, and without the word "timing" the KSM row of the environment table fails `style-check` ("KSM outside a timing or memory claim").
- "The verdict also notes that" (cut 10, as in round 1): without it, the judging model's reading of the 31-byte lines reads as the runner's own claim, and the page says the runner judged nothing.
- "The model reported two observations only." (cut 11): the same attribution for item 05, where the model gave no verdict and the two observations are its own.

I also removed the leading space that cut 11 left at the start of a paragraph.

## Reader, answer 6 (sentences the reader would skim)

- "R4.4: not run." in four item sections: deleted; the summary table and the sentence below it say that no R4.4 part ran.
- The Files section (three sentences): deleted; every item links its own folder, and the verdict files are linked where the page uses them.
- "Each verdict follows its test plan rule.": kept; it holds the only link to the decision rules that define each verdict, which the reader asks about in answer 5.
- The three helper-fix sentences: kept; they are the only place the page says that the code that ran differs from the plan's kit, which a proof page has to state.

## Reader, other answers

- Answer 5, why the third part of item 04 is "absent" with the 120-second reading missing: that is the judging model's verdict and its own qualification; the page reports it as given.
- Answer 5, whether the five files that differ from `release4.3` affect the conclusions: the page reports the comparison; judging it is outside this page, which applies the plan's rules only.
