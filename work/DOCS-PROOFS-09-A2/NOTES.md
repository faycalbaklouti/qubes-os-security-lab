# DOCS-PROOFS-09-A2 notes

skills loaded: clear-human-communication qubes-description-quality qubes-code-quality qubes-submission-council 2026-12-18T04:22Z

- Host: qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. Writer model: anthropic/claude-opus-5-5 (writer gate fallback from Fable 5.2, family.note).
- Base: tracker main e9d24e088dae5c7a588b0c212a88f7514d0ff755 (the lab checkout's origin/main at the start; its local `main` branch was a stale bbe1f1c0). Tracker main at delivery: 12c7407696d9, with no commit touching the 26 files; docs.patch applies to both.
- Predecessor DOCS-PROOFS-09: no folder on the lab host.
- Method: each page was written as a draft with placeholders for its fenced blocks and pipeline models sections; a script filled them from the base page byte for byte, then checked blocks, models sections, links and number tokens against the base page.
- Phone widths were measured with Playwright on the rendered page.html at a 390 px viewport (324 px column), with the minimum width of each table cell.
- No context compaction in this lane, so the skills were loaded once.
- Nothing was pushed, posted, mailed or published from this lane, and no subagent was started. council.py and render_md.py were the only multi-model and render tools used.
