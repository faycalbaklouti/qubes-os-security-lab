# Plan: rewrite 26 proof READMEs of the audit tracker

Item DOCS-PROOFS-01, repository `faycalbaklouti/qubes-os-security-lab` (our own tracker, base commit `9ea40829`). Author: Claude Fable 5.2. The files are the 26 `proofs/<owner>__<repo>__<topic>/README.md` pages listed in FILES.txt. Nothing is sent to another project; the patch goes through the tracker's publisher.

## Problem

Issues, PRs and mails link these pages, mostly at a fixed commit, so a reader arrives wanting to check one claim fast. Today the pages read as lab notes. The lead is often one paragraph with ten or more code tokens, each page has its own structure, 9 tables are wider than the desktop view and 38 scroll sideways at phone width (390 px), four pages only list file names with byte counts, and none says what happened upstream since (one PR merged, one closed, one rebased to two lines).

## Options

A. Light edit. Keep each page's structure; fix sentences and the overflowing tables only.

B. One page shape for all 26:
1. Title: what the page shows, in plain words, with the upstream item.
2. Lead, two to four short sentences: what breaks or what was shown, on what kind of system (the evidence tier: harness, container, nested Qubes OS, bare metal), and the result without and with the fix.
3. One status line: the upstream issue or PR, its state and the date it was checked. Only states verified from `docs/submissions.md`, the GitHub snapshot or the API.
4. `## Result`: a narrow table (case, before, after) with the verdict in plain words. The exact strings follow in a `text` block copied from the raw log, with that log linked.
5. `## What was tested`: commits and versions in a two-column table or a short list. Package hashes go into one folded code block.
6. `## Commands`: the commands as run, verbatim.
7. `## Not covered`.
8. `## Files`: every raw log linked, with one line on what it shows.

C. B, plus more embedded screenshots and long log excerpts in folds.

## Trade-offs

- A has the smallest diff and the least risk of changing a fact. It leaves the two things a reader meets first: the dense lead and the tables that don't fit.
- B has a large diff, so a fact could change by accident. Two scripts guard that: every fenced block of the old file must be byte-identical in the new one, and every hash, commit id, version and number of the old file must still be in the new one (each exception named in SUMMARY.md). The gain is that a reader finds the result, the versions and the logs at the same place on every page.
- C makes pages heavy and repeats logs that are one click away. A copy in the README can drift from the log.

## Decisions for the critics

1. Status line with a date. It goes stale, but a reader who comes from a fixed-commit link can't tell otherwise that the PR was merged or closed. The 6-hourly refresh lane keeps it current. Alternative: no status at all.
2. Full SHA-256 values leave the tables (they force sideways scrolling) and go into a folded `text` block, complete.
3. Lab qube names (`u15-kick`, `e2e-l5-olc`) and boot ids stay only where the verbatim commands and logs use them. The prose names the qube by role and says once which name the logs use. Alternative: leave them in every environment line as now.
4. Titles such as "End-to-End Proof: X" become a plain statement of what was shown. No page links a heading anchor in these 26 files (checked in the tracker and in the snapshot of our upstream posts), and file names don't change.
5. The four short pages behind issues (`quBSD` issue 13, `open-link-confirmation` issue 5, `systemcheck` issue 7, `tor-control-panel` issue 6) get a lead that says what the logs show and a table with one line per log. The byte counts stay as a narrow column, because the brief says to keep every number. Alternative: drop the byte counts.
6. Terms follow the Qubes glossary in new prose (qube, app qube, template, disposable, net qube, standalone); identifiers and verbatim text keep their spelling.
7. A stale statement is corrected only from a named source, and each correction is listed in SUMMARY.md. Known so far: `James333666999/qubes-core-wg#2` merged on 14 Dec, `Kicksecure/privleap#12` closed unmerged on 14 Dec in favour of the maintainer's own commit, `BawdyAnarchist/quBSD#14` rebased to a two-line fix (so the first record describes a superseded head), three `Files` entries that name files the folders don't contain.

## Which option the owner would prefer

B. The owner's request is "better prose and visual design for clarity of the rendered markdown", and the brief asks to "lead with what was shown and where the raw logs are", for tables "narrow enough for a phone", and for folds whose summary says what is inside. CLARITY-RULES asks whether the few verbatim lines that prove the claim are visible. The Qubes documentation norms point the same way: "The user facing material should be at the head" (unman, qubes-posts#146), and reviewers prefer a list or prose where a table renders badly on mobile (qubes-doc#1589, qubes-doc#1677). C fails the clarity rule that nothing is included just to have it.

## Choice

B, as revised after council round 1 (three critics, 14 blocking points, all answered in `round-1/RESPONSES.md`):

- A shared reading order, not a fixed set of sections: observation first, then the upstream link and state, the result, what was tested, limits, files. Screenshots stay where they are embedded. A page with several topics keeps one section per topic. A Commands section exists only where the page already has a block.
- Final upstream states are dated events ("merged on", "closed without merging on"). Open items get the link and "open on 14 December 2026".
- Tables stay only if they fit at 390 px. Full commit ids, SHA-256 values, boot ids and the host UUID go into one folded block per page.
- Prose uses role names and has no lab names, internal paths or lane names. The 16 existing fenced blocks stay byte for byte; a checker finding inside one is listed in SUMMARY.md.
- Guards: block bodies identical, every number and inline-code span of the old page still present or a named exception, every new excerpt line a byte substring of a log in the folder, each result row read against its log, `render_md.py --check`, a file-name check against the folder, a 390 px table measurement and `style-check --kind issue` on every page.
- Each page ends with a `Models used:` line taken from records.
- Corrections: 8 tables in 7 files are wider than the desktop view (not 9), and the manifest is FILES.all.
- Spelling stays British, as in the rest of the tracker (rejected point, see RESPONSES.md).
