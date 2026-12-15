# PLAN: docs/pr-999-duplication-root-cause.md (tracker page, new file)

Problem: the tracker has no public account of why QubesOS/qubes-core-admin#999 carried the duplication Marek flagged, who (which model, which step) wrote and checked it, and what rules changed. The user approved publishing the 14 Dec study ("post it yes", 15 Dec ~10:02 UTC).

Reader: Qubes maintainers (Marek first) and outside readers. They need, in the first screen: what was duplicated, the main cause, what changed, and where #999 stands now.

Options considered
1. Publish REPORT.md nearly as is (28 KB, 9-column tables, internal lane IDs, session titles). Rejected: tables scroll on phones, internal vocabulary, written for the orchestrator.
2. A short page (lead, causes, rule changes) linking nothing else. Rejected: the data and the provenance are the point; maintainers asked "why", and the numbers must stay verifiable on the page.
3. (chosen) Lead with five short paragraphs (the 30-second version), then sections: what Marek flagged (his words), what is duplicated (two narrow tables), who wrote and checked each version (3-column table, every step in a fold), the seven ranked causes (numbered, the cause in its own line), the forgotten-instructions question, the comparison with maintainer PRs, the rule changes with links to the published rule text, what was proposed but not adopted, where #999 stands, limits. Long material (per-step list, per-PR table, case table) folded.

Decisions
- Model names stay visible where they are the fact (lead, provenance table, review paragraph, causes 5 and 7). The brief asks for honest provenance; the checker's model-name rule is for upstream issue and PR text. Recorded as an exception, 24 FAILs, nothing else fails.
- Internal process names (shape review, lane note, break review, judge) replaced by plain words; lab hosts, lane IDs, session IDs and session titles removed.
- The unposted #999 revision is mentioned in one sentence, without numbers (no public page shows them yet).
- README: no methodology table exists, so no link is added (avoids conflict with the front-page lane).
- One correction to the study: step 12 (the rewrite) ran on Claude Opus 5.5 until 12:08, then Claude Fable 5.2 (rewrite lane's own model record).
