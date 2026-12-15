# DOCS-PROOFS-05: plan for rewriting 26 proof READMEs of the audit tracker

## Problem

The 26 proof READMEs under `proofs/QubesOS__qubes-core-{agent-linux,agent-windows,qrexec,qubesdb}__*/` are what upstream PRs, issues and mails link to, usually at a fixed commit. A reader arrives to check one claim fast, but the pages open with build details or bold-label bullet lists, use lab qube names, carry stale status lines, and several have tables that scroll sideways.

## Options for the page

A. Light edit: keep each page's structure, fix sentences and stale lines only.
B. One common shape for all 26: a title that names the upstream item and what was tested; a lead of one to three plain sentences with the result; the before/after table; one line saying where the raw logs are; then short sections "How it was tested", "Versions and builds", "Not covered", "Files".
C. Shape B, plus folding every setup and version section into `<details>`.

## Trade-offs

- A keeps diffs small and risks nothing, but leaves the pages that open with five bullet lines of commit hashes before any result (the two qrexec tracker records, the #9582 record, #712).
- B puts the claim and the raw-log links in the first screen on a phone. It costs a larger diff, so every fact has to be carried over and checked mechanically.
- C hides versions from page search and from a reader who wants to see which package was tested. Folds earn their place only for long secondary material: the seven per-run tables of the forwarding record.

## Choice: B, with folds only for long secondary tables

Evidence for the readers' preference: Marek, 14 Dec, "unfiltered LLM output"; ben on qubes-core-admin#905, AI "tends to generate very verbose descriptions"; the proof rules ask for the head tested, versions, exact commands, a 2-4 row before/after table, the regression result and what was not covered. Documentation style follows qubes-doc (short sections, plain headings).

## Decisions

1. Facts stay exact: numbers, versions, hashes, dates, commands, link targets. Fenced blocks stay byte for byte. A script compares every fenced block and every number, hash and backticked token of the old page with the new one.
2. Stale statements are corrected from the tracker's `docs/submissions.md`, the hourly GitHub snapshot and the held and done notes of the posting queue. Known so far: #706 was closed by us on 12 Dec after this test; the IPv6 `meta l4proto` fix is open as qubes-core-agent-linux#714; the `.desktop` fix is open as #715; the file-sender record became qubes-issues#11405; the RemoteVM fix is open as qubes-core-qrexec#263; the #9582 patch, the ValidateParser patch and the forwarding fix were not sent, and the first two need rework for reasons a later review found; on #21 the maintainer proposed a further design on 14 Dec.
3. Qubes are named by role (client, NetVM under test, upstream qube). The raw logs keep the lab's own names, so each page says once how to recognise the roles in the logs. Commands in tables show the qube as `<target>` or `<caller>`, the way several pages already do.
4. KSM state stays on every page, in one sentence that says why it does or doesn't matter for the result (a timing or memory figure, or a pass/fail observation).
5. "Nested lab" becomes "Qubes OS 4.3.2 nested under KVM"; the provider name of the host is left out.
6. Tables have at most four columns and no long unbreakable strings, so they fit a phone; hashes move to short lists.
7. Upstream references become explicit links, because GitHub does not auto-link `owner/repo#N` in a repository file.
8. Each page ends with a `Models used:` line (the checker requires it for `--kind issue`, and the newer proof pages in the tracker carry one): the model that ran the tests where the run's record names it, "a model the run's record doesn't name" otherwise, the text by Claude Fable 5.2, and the council's critics as review.
9. No file is renamed, moved or deleted, and headings keep plain names. No other page links to an anchor in these files (checked with grep; upstream links are commit permalinks without anchors).
10. Checks per file: `render_md.py --check`, screenshots at desktop and phone width in light and dark, `style-check --kind issue`, then council prose rounds on the combined diff.


## Revision after council round 1 (all three critics chose option B and raised 11 blocking points; answers in round-1/RESPONSES.md)

- Shape per page: title; lead with the result and the status of the upstream item; security grounds first on the two `sec` records (712, RemoteVM); the result table as the record has it, with the reverted run and the regression rows where they exist; where the raw logs are; how it was tested; environment with the recorded KSM state; not covered; the model line and `Written with AI assistance.`. Sections a record already has (Must keep working, Alternatives, Limits, Rerun it, Design note) stay.
- Anchors: the forwarding page keeps "What is tested" and "Versions"; its sibling `startup-shutdown-counts.md` links both.
- Names: glossary terms (qube, app qube, net qube, template, disposable, interface qube). Roles instead of lab qube names; the logs are matched by name suffix. Hand-written command sketches (qrexec 257, 262) take `<ALL_CAPS>` placeholders; verbatim log excerpts keep their inside byte for byte; fences get language tags.
- File names that match the checker's patterns and can't be renamed (712 logs, the part-B log, the sequence folder): link the folder or `traces.md` and describe the file.
- Per-file corrections and intended substitutions go into CHANGES.md, which the prose council sees with the diff. The comparison script checks fences, table rows cell by cell, numbers, hashes, backticked tokens and URLs, and every difference must be in CHANGES.md.
- Screenshots: before/after pairs of agent-windows 20 and 21 embedded after a visual check; others linked.
- Model line: steps from the run records; text review from the completed council rounds.
- Scope: the 26 files of the brief. Upstream bodies keep their commit permalinks and are not edited.
- Evidence for the shape: unman, "The user facing material should be at the head" (https://github.com/QubesOS/qubes-posts/pull/146); lists or prose where a table renders badly on mobile (https://github.com/QubesOS/qubes-doc/pull/1589, https://github.com/QubesOS/qubes-doc/pull/1677); ben on verbose AI descriptions (https://github.com/QubesOS/qubes-core-admin/pull/905).

Choice: B, adapted to each record.
