# Responses, round 1 (reply), TIGHTEN-COMMENTS-r20

Round 1: RESULT blocking (3 valid critiques: GPT 6.3 Astra, Claude Fable 5.2, and Gemini 4 Carbon, which answered for
Gemini 4 Neon; Neon's session ended without an answer, so it counts as not done). 9 blocking points, all accepted.
Revision by Claude Opus 5.5 (session fallback; from 18:38 UTC the same model through the ai-gateway route); round 2
runs with --author anthropic/claude-opus-5-5.

| Critic, point | Answer |
|---|---|
| GPT B1 the table implies one qube throughout | Accepted: rows 2 and 3 now say "a newly created disposable template", as the logs show (dvm-a and dvm-b were made with `qvm-prefs`). |
| GPT B2, Fable B1, Carbon B2 the fold joins excerpts without marking cuts and drops the before-states | Accepted: the fold is cut from the posted logs line for line, with `[...]` at every cut (the start of each version, the `qvm-create` lines, the end), and it keeps both "widget state after creating ... (never started)" lines with `in templates=True`, so the drop and the stale entry show against their before-states. |
| GPT B3, Fable B2 the qubesd event observation left the visible text | Accepted: sentence 2 is "Each time, the Devices widget received `property-set:template_for_dispvms` from qubesd and listed the new disposable template right away." It answers rustybird's lost-events question. |
| Carbon B1 the two other symptoms aren't both "in this report" | Accepted: "The list keeps a removed disposable template, as described in the comments above. It also drops a disposable template after you start it once and shut it down (#10618)." |
| Carbon B3 the pointer-input menu check and the in-process script are two different evidence tiers | Accepted: "A script ran the widget's code with a live connection to qubesd and printed the lists its menu is built from, which are in the fold below. The screenshots in [the test record] show the real menu, opened with pointer input." (record, "How it was tested"). |
| Carbon B4 the disclosure omits Gemini 4 Carbon | Accepted: "text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Fable 5.2". |
| Fable N4 "audit lead by" | Accepted: "code audit by Gemini 4 Carbon" (lane EXP-U14). |
| Fable N1 misplaced modifier, "in every run" before any run | Accepted: "The symptom in the title didn't happen in my runs, with qubes-desktop-linux-manager 4.3.24, the version reported above, or with 4.3.26." |
| GPT N2, Fable N2 scope and announcement of the two other symptoms | Accepted (see Carbon B1). |
| GPT N3, Carbon N5 passive, ", OK" | Accepted: "Create a qube and tick 'Disposable template' in its Qube Settings"; "after you start it once and shut it down". |
| GPT N4, Carbon N4 "its commit is in 4.3.25 and later" | Accepted: "#293 fixed both and was first released in 4.3.25." |
| Fable N3 summary and evidence tier of the fold | Accepted: "The lists the widget's menu is built from, after each step (test qubes renamed by role ...; [...] marks cut lines)". |
| GPT N1 "Devices Widget" capitalisation | Not applied: the posted comment and the record say "Devices widget". |
| Carbon N1, N2 prose repeats the table; past tense | The opening now carries only the title symptom and the event, and the table carries the three steps; past tense reports the runs. |
| GPT N5-N7; Fable N5-N10 | Kept as they ask. |
