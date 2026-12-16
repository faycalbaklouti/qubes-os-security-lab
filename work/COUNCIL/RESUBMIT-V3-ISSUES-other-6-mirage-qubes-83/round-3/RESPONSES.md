# RESPONSES round 3 (prose), RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83

Why this round: the pre-judge held the item on 16 Dec 04:54 UTC because the round-2 lead ("On `main` (9196ab92), 1 and 2 affect normal use.") pointed at list numbers before the list and named no symptom (D6 row 3). PLAN.md has a "Round 3 addendum" with the options for the new lead (option B chosen), passed to this round as context. This is the last round the skill allows, so the plan change went into this prose round instead of a separate plan round.

Result: clean (cut pass and reader by openai/gpt-6.3-astra, on body.md and title.txt). Final title = cut-title.txt (no cuts, same as round 2). Final body = cut-body.md with one whitespace fix.

## After the cut
- Removed the trailing space that the DELETE left at the end of item 2. No word changed and no fact restored.

## Cuts
- Lead split into two sentences with the receiver as subject: accepted. It still says what breaks for a unikernel author (empty reads after the first line, every dom0 paste rejected), which was the hold's point.
- "malformed QubesDB, GUI or qrexec message" -> "malformed messages": accepted. Items 3 and 4 name the protocols.
- Deleted "Every paste from dom0 into a unikernel using the GUI protocol is lost.": accepted. The lead now carries it.

## Reader (body)
- Answer 1 and 2 restate the lead correctly: two normal-use bugs, two exceptions on malformed input.
- Answer 3/4 (exact changes and why this form are not stated): #84 carries them (maintainers' steer: the PR carries the explanation). No change.
- Answer 5 (do the #85 decisions affect #84): #84's fixes don't depend on them. #85 asks only about limits and checks that #84 leaves out. No change.
- Answer 6 skimmed "There is no workaround." and the disclosure sentence. Kept: the workaround is a required fact and the disclosure always stays.
- Answer 7: the fold is where the reader looked, as intended. No change.

## Reader (title)
- Answer 2 (the title names code, not symptoms): not blocking. The title was clean in round 2, it names the four places a maintainer greps for, and a symptom title for four unrelated bugs would not fit the length budget. The body's first sentence now carries the symptoms. No change.
