# Responses to council round 7: EXP-U43-ver-qubes-mcp-menu-items-issue

Answered by Claude Fable 5.2 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points). openai/gpt-6.3-astra and anthropic/claude-opus-5-5: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-neon: ready. The round-7 text is kept as `issue-round-7.md`.

The round is clean, so I took only the points that correct or bound a claim, and declined the points that only reword a correct sentence. Three points were of the first kind: where the refresh runs (the GUI domain of the qube, which is dom0 only by default), a sentence on the proof page that read as a general rule, and a number in the issue that the linked page didn't state. With them I took one replacement sentence pair that states the real difference between the prototype and the Qubes PR. Round 8 confirms these changes.

## openai/gpt-6.3-astra

1. W3/S6, "with this input on standard input". Declined: the phrase occurs once in the visible text, and the sentence is correct as it stands.
2. Title, tag, opening, permission and file-access statements. Kept.
3. The split between tested `menu-items` and inferred `default-menu-items`. Kept.
4. One example, three folds, proof page, the combined prototype, the changed tests and the stricter rule. Kept.
5. The S6 warning on the `Models used:` line. Kept as the one-line disclosure the rules require. `TRACKER_SHA` is filled by the posting judge (POSTING.md item 1).

Choice (check both menu features, keep the direct question): kept.

## ai-gateway/gemini/gemini-4-neon

1. Release 1.2.0 only inside the folds. Declined: the visible text names the tested commit, which identifies the code exactly, and the proof link and the fold titles name the release.
2. T3, the comparison with the Qubes PR. Fixed with the two sentences of anthropic/claude-opus-5-5 (its point 4), which also remove the repeated subject.
3. T7 on the proof page, "So the effect is an existing PNG recoloured in place": that read as a rule for every value. Fixed: "So in both calls the effect is an existing PNG recoloured in place in the label colour of the AI qube." The repeated sentence in the next paragraph is removed.
4. W11 on the proof page sentence that lists the allowed characters. Declined: the sentence is unchanged since round 5 and gives the rule as one list, so that a reader can hold it against the check.

Choice (issue first, validate both keys): kept.

## anthropic/claude-opus-5-5

1. Paragraph 1 repeats its first sentence. Declined: "In both calls dom0 recoloured an existing PNG in place. Neither call demonstrated code execution." is the wording that settled the blocking points of round 6, and it states what the two calls showed, which sentence 1 (what an attacker can do) doesn't.
2. "a path in that value is enough". Declined: the sentence before it says what the path is enough for.
3. A connective before "The menu code trusts the value." Declined: the pair is the wording that settled a blocking point of round 6.
4. S6/W9, the sentence on the two-dots rule. Fixed with your two sentences: "The prototype refuses the whole value if a name has two dots in a row. The Qubes PR keeps such names and only ignores entries that are empty or contain a slash." Checked against the prototype diff: it refuses the call when any entry fails.
5. Drop the sentence on the three changed tests. Declined: openai/gpt-6.3-astra asks to keep it as a material limit of the prototype (its point 4), and it is one sentence.
6. "four other prototype changes" isn't on the linked page. Fixed on the proof page, in "The tested change": "The check ran in the first prototype build, which carried five changes. [README.md](README.md) says what the other four are."
7. The scope of "dom0". Fixed in the issue: "The refresh runs in [the GUI domain of the qube](…qubesappmenusext/__init__.py#L59-L74), which is dom0 by default. There it runs as the dom0 user ([`qubes.UpdateAppMenusFor`](…)), so it can recolour only PNGs that the dom0 user can write." Two sentences instead of your clause, so that each has one proposition. The proof page has the same fact as a new item under "Why it happens".
8. The S6 warning on the `Models used:` line. No change; the reason is in the lane note.

Choice (keep the direct question, lead with "check both menu features"): kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
