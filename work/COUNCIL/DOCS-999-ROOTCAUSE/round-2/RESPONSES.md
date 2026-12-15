# Round 2 responses (author: Claude Opus 5.5)

Round 2 had two valid critiques, GPT 6.3 Astra (4 blocking points) and Gemini 4 Neon (2 blocking points). Gemini 4 Carbon ran into the 900-second limit while it was still checking commit hashes against the study data (its transcript ends on a tool call), so it returned no verdict. Every point is answered below and applied in the page; style-check-round3.txt reports 0 failures and 0 warnings, render-check-round3.txt 0 errors and 0 warnings.

`git diff --shortstat` of the page against the base: before this round 389 insertions, after 392. The growth is the fold's row with v8's other steps and its source note.

## BLOCKING

1. Astra: "141 of our Qubes OS PRs" unsupported. The figure is in the study's data/README.md ("review_to_push_delays.json: For all 141 of our QubesOS PRs"), which the critics didn't have. It adds nothing a reader needs, so it's removed: "The study found 20 cases where a person reviewed or commented on one of our PRs and we later force-pushed." The three timing counts stay.
2. Neon: same point about 141. Fixed as above.
3. Astra: v8 provenance incomplete. Accepted: the fold has a new row, "v8, its other steps as its PR body lists them": finding by Gemini 4 Carbon; verification by Kimi K3, Claude Opus 5.5 and Claude Fable 5.2; text by Claude Opus 5.5; text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2 (verbatim from the posted body, CONTEXT-FACTS.md). A sentence under the table says which rows come from the PR body and the rewrite sessions' record and which from the study's transcripts. The unknown sweep model and the three unattributed test lines stay.
4. Astra: the detector conclusion contradicted the measurements. Accepted: "A clone detector would not have caught #999, and it would flag most maintainer PRs" is gone; the page now says "The detector found copied test code in #999 but missed the duplicated firewall logic Marek flagged, which such a tool can't see."
5. Astra: the quoted rule carried superseded writer assignments. Accepted: the quote now ends at the prohibition ("... but never code or prose that is submitted and never user-facing docs ..."), which also drops the internal word "lanes" Neon flagged; the introduction reads "One bars the model family that wrote v1 to v7 from writing what we submit or publish for users", which matches what the quote allows and forbids. The link to the full rule stays.
6. Neon: contradictory model-family statement about the 2 December review. Accepted, the point is right: the 2 December patch was written by Claude Opus 5.5, its finished review ran on Gemini 4 Carbon (another family) and the Fable review that failed was the author's own family. The study's own claim is narrower (study-REPORT.md section 3.3: every finished review came from Gemini models, and from 3 December on so did every version). Fixed in three places: the lead now says "Every review that finished ran on the two models that wrote v1 to v7. The two reviews routed to another model family ended in provider errors, so no version from 3 December on got a finished review from outside the family that wrote it."; the provenance paragraph says "Two of them ran on a different model family from the other six"; the section on forgotten rules says "Both reviews routed to another model family ended in provider errors".

## NON-BLOCKING (Astra)

1. First screen. Accepted in Neon's form (non-blocking 5 below): two sentences, no possessive on the component, and no claim that both copies called the save method.
2. "None of v1 to v7 was reviewed before it was pushed". Accepted: "None of the seven versions was reviewed in the exact form we pushed" (lead and cause 3).
3. "so this page describes both". Accepted, removed; the sentence ends at "the version on GitHub that day".
4. "13 times the size of his two commits". Accepted: "about 13 times as many added lines as his two commits".
5. Fold label and place. Accepted: the fold is now "Models and checks by step", directly under the table, and the intro says "Expand "Models and checks by step" below the table".
6. Provenance precision. Accepted: step 9 now "resumed work 17 minutes after a compaction and pushed v6 (+55 lines) at 19:30"; step 5 now ends "Only the signing bot checked it."
7. "So the process outweighs the model". Accepted: "For that reason the study gives the review process more weight than the model."
8. "those authors' largest changes, mostly features". Accepted: "among those authors' largest changes: features, test suites and build ports" (study-REPORT.md section 4), and Limits says "among the maintainers' largest changes".
9. C3.8 row. Accepted as parallel noun phrases: "has four possible outcomes: a fix in the code that owns the state, a new branch only for a failure reproduced on the built package, a separate tracker item when the flaw is also on `main`, or a rejection with a reason."
10. Model line. Accepted: it lists only the critics that returned a valid critique (GPT 6.3 Astra in rounds 1 and 2, Gemini 4 Neon in round 2); it will be updated if a later round adds one.

## NON-BLOCKING (Neon)

1. Outdated writer clause and "lanes" in the quote. Fixed with Astra blocking 5.
2. Study model and model line. Accepted: Limits now opens with "The study's records don't say which model ran the study itself."; the model line lists only critics with valid critiques.
3. 441-word median scope. Accepted: "The descriptions of our 15 have a median of 441 visible words, against 21 for the maintainers' 15."
4. Present tense for v7. Accepted: cause 1 "existed to answer", cause 4 "ran" and "used", the causes fold "20.5% of the test lines in v7 were copied blocks", the comparison "the 16.3% of v7".
5. Opening sentence. Accepted: "Marek Marczykowski-Górecki, the Qubes OS lead maintainer, found duplicated logic in our pull request ... when he reviewed it on 11 December. In that version, the timer that expires firewall rules held two copies of the code that drops expired rules, although the save method already skips them." (v5 lines 520-545: the file branch called `save()`, the other fired the event.)
6. Lead paragraph 5. Accepted: "Apart from v8 and the rule changes, the facts below come from a read-only study made on 14 December. The study used ... For comparison it also measured our other PRs and the maintainers' own."
7. Force-push wording and v6. Accepted: "v2 to v7 each replaced the one before. Marek reviewed v5, and v6 and v7 answered his two comments."
8. "written and reviewed under the new rules" against C6.3. Accepted: the lead now says only what v8 shows: "An implementation session wrote it, and reviewers who could only ask for removals checked the exact tree that was pushed."
9. Antecedents and gaps. Accepted: "v7 did so with +589/-26"; "nothing stopped orchestrating sessions from writing code themselves"; cause 1 now lists the seven defect-only briefs ("the four break reviews, the bulk review and the two that ended in errors"); cause 6 now links back to cause 2 ("which brought back the pre-check of cause 2, and v3 shipped it"); step 15 "Until 12:08 on 14 December"; cause 5 "loaded its maintainer-review and writing skills again at 19:29:08" (data/provenance.json, skill_loads: "12-11 19:29:08 both", that is qubes-maintainer-review and clear-human-communication); the forgotten-rules paragraph quotes the rule's wording ("do not fire instant replies minutes after a long human comment") and says "v7 and its reply came 6 minutes after a one-line comment".
10. The v5 hash in the link. Accepted: CONTEXT-FACTS.md now lists the 12-character hashes of all seven versions from data/pr999_heads.json (v5 303260767ba7, v7 cbb0d31331fb); both blob links return HTTP 200 on GitHub.

CHOICE: both critics chose the round 2 design (roles visible, one labelled provenance fold, the quoted rule). Kept.
