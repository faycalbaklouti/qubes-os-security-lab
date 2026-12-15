# Responses to council round 4: EXP-U43-ver-qubes-mcp-menu-items-issue

Writer: Claude Opus 5.5 (after the model switch at 18:47 UTC), revising Claude Fable 5.2's text. Critics of round 4: openai/gpt-6.3-astra (1 blocking), ai-gateway/gemini/gemini-4-neon (2 blocking), ai-gateway/gemini/gemini-4-carbon (0 blocking, ready after non-blocking changes). anthropic/claude-fable-5-2 returned no review in round 4 (it answered with an introduction only), so the model line doesn't name it as a reviewer. Round 4 was the last regular round, so the revised text goes to one arbiter round (round 5).

## openai/gpt-6.3-astra

Blocking
1. The copy of `default-menu-items` is conditional. Fixed with your wording, in the issue and on the proof page: "Qubes copies `default-menu-items` from the template into a new qube that has no `menu-items` of its own."

Non-blocking
1. Title, priority, opening. Kept.
2. The relative clause on who can set the feature. Fixed: "The hub and every lead can set `menu-items` on a qube they operate, and a path in that value is enough."
3. Two verification statements. Fixed: one reproduction sentence names both runs.
4. Reproduction and evidence. Kept, three folds.
5. Cause and related work. Kept.
6. The full name grammar in the issue. Fixed: it is on the proof page; the issue keeps the difference from #84, the combined build and the test changes.
7. The tests sentence. Fixed with your wording: "The prototype also changed three tests that use dummy feature values."
8. Filing format and the question. Kept.
9. Proof link and disclosure. As `POSTING.md`.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. "both calls" had no visible antecedent. Fixed: after the visible result, "The same call from the hub, with the absolute path `/home/user/picture.desktop` in the value, recoloured a test PNG in the home directory of the dom0 user (first fold)." Paragraph 1 also names both runs.
2. The proof page title and index row were stale, and the model lines incomplete. Fixed: both read "The hub or a lead can make dom0 recolour the dom0 user's PNG files"; every page names Claude Fable 5.2 and Claude Opus 5.5 as writers and lists the critics that delivered reviews.

Non-blocking
1. Tense, repetition, pronoun. Fixed: paragraph 1 states the effect in the present tense and the runs in one past-tense sentence; "they operate" matches "The hub and every lead".
2. The dense paragraph 4. Fixed: split into the check and the prototype, the untested key, and the question.
3. The lead introduced with "The", and the input channel. Fixed: "A lead had a worker"; "with this input on standard input".
4. "checks the length". Fixed: "checks the type and length of the value but not the entries in it."
5. The proof page wording. Fixed: both keys are named, and the copy rule is stated with its condition.
6. Third fold. Kept, one fold per run.

## ai-gateway/gemini/gemini-4-carbon

1. The model line. Fixed: Gemini 4 Carbon is in the review list.
2. "both keys" at the start of the paragraph. Fixed: "The service could check both menu features."
3. The garden-path clause. Fixed: "the PNG files that the dom0 user can write".
4. Spaces inside one code span. Fixed: the character list is only on the proof page.
5. Repeated narration and density. Fixed, as Neon 1 and 2.
6. Scope of the copy. Fixed, as Astra 1.
7. `TRACKER_SHA`. As `POSTING.md`.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line.
