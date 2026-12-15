# PLAN: docs/pr-999-duplication-root-cause.md (tracker page, new file)

Problem: the tracker has no public account of why QubesOS/qubes-core-admin#999 carried the duplication Marek flagged, who (which model, which step) wrote and checked it, and what rules changed. The user approved publishing the 14 Dec study ("post it yes", 15 Dec ~10:02 UTC).

Reader: Qubes maintainers (Marek first) and outside readers. They need, in the first screen: what was duplicated, the main cause, what changed, and where #999 stands now.

Options considered
1. Publish REPORT.md nearly as is (28 KB, 9-column tables, internal lane IDs, session titles). Rejected: tables scroll on phones, internal vocabulary, written for the orchestrator.
2. A short page (lead, causes, rule changes) linking nothing else. Rejected: the data and the provenance are the point; maintainers asked "why", and the numbers must stay verifiable on the page.
3. (chosen) Lead with five short paragraphs (the 30-second version), then sections: what Marek flagged (his words), what is duplicated (two narrow tables), who wrote and checked each version (2-column table, every step in a fold), the seven ranked causes (numbered, the cause in its own line), the forgotten-instructions question, the comparison with maintainer PRs, the rule changes with links to the published rule text, what was proposed but not adopted, limits. Long material (per-step list, per-PR table, case table) folded.

Decisions
- Model names stay visible where they are the fact (lead, provenance table, review paragraph, cause 7, the rule that Gemini models no longer write what we send). The brief asks for honest provenance with models named; the checker's model-name rule is written for upstream issue and PR text. Recorded as an exception: 27 FAILs, all model-name, 0 WARNs, nothing else fails. Later steps that only tested behaviour or edited prose carry their models in the step fold only.
- Internal process names (shape review, lane note, break review, judge) replaced by plain words; lab hosts, lane IDs, session IDs and session titles removed.
- README: no link added. Its index (section 3) is a bullet list, and there is no docs or methodology table where the page clearly fits; this also avoids a conflict with the front-page lane.
- One correction to the study: step 12 (the rewrite) ran on Claude Opus 5.5 until 12:08, then Claude Fable 5.2 (rewrite lane's own model record).

Resumed run (15 Dec, from 13:20 UTC)
- v8 was pushed to #999 at 13:26 UTC (queue record and GitHub API, see CONTEXT-FACTS.md). The lead now says so with the public numbers (+111/-14 against +589/-26) and links the reply; "the current version" became "v7, the version on GitHub until 15 December"; the provenance table and the step fold gained a v8 entry from the public model line and the review record; Limits says the study ended before v8 and none of its numbers describe v8. No new measurements of v8 were made.
- The provenance table went from 3 to 2 columns, because the third column wrapped to one word per line at phone width.
- Lead sentence 1 no longer names code; the two possessives in one sentence and five heavy subjects were rewritten.
- Base commit moved to dc221b98 (current tracker head); the page is a new file, so the patch applies on later heads too.
- Question for the council: keep the model names visible or move them into folds with roles in the visible text.

Choice after council round 1 (15 Dec, 14:31 UTC)
- GPT 6.3 Astra, the one valid critic, chose roles in the visible text and one clearly labelled fold with the model of every step, citing Marek's request for disclosure of what AI did (desktop-linux-manager#338) and Ben's objection to repetitive text (core-admin#905); neither asks for model names repeated through a page, and the fold keeps all of them on it while meeting the standing rule that nothing is published with a checker FAIL. Applied: the provenance fold opens with a who-and-model table; the rule about Gemini models is a verbatim quote of the published rule; the model line stays. style-check: 0 failures, 0 warnings.
- Its other blocking points (review counts given with their scope, v8 attribution and design stated from the public PR, comparison and detector wording, rules stated as requirements) are answered in COUNCIL round-1/RESPONSES.md.
- The two Gemini critics failed on gateway errors (ECONNRESET) once their context passed about 1.8 MB; round 2 sends two small screenshots and no study-INSTRUCTIONS.md.
