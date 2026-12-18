# DOCS-PROOFS-03-A2 plan: rewrite 26 proof READMEs

Item: the proof READMEs of qubes-core-admin-client (8), qubes-core-admin-linux (12) and qubes-core-admin (6) in
faycalbaklouti/qubes-os-security-lab, listed in FILES.txt. Base: tracker main at the commit in BASE.txt.
Writer: Claude Opus 5.5 (the writer gate fell back from Fable 5.2). Successor of DOCS-PROOFS-03, whose drafts were
read but not reused, because they were based on older page versions and never passed a council round.

## Who reads these pages

Someone who followed a link from an upstream issue, PR, review or mail and wants to check one claim: what was shown,
on which system, and where the raw log is. Many links point at a fixed commit, so a reader may also see an older
version; the new text must not change file names or the anchors that other texts link to.

## Options

1. Copy-edit only: fix sentences, keep each page's own structure. Cheap, but the pages stay inconsistent (some open
   with environment details, some with the PR history) and the important result is often below the fold.
2. One page shape for all 26 (chosen): an H1 that says what the record shows, then a lead paragraph (what breaks,
   for whom, what was shown, when, where the log is), a dated status paragraph (PR state, newer records), then
   Result, How it was tested, Not covered, Files, and the pipeline's models section unchanged. Long traces in
   `<details>` with a summary line that says what the lines prove.
3. Split long pages (254, 255-uki, 7000) into several files. Rejected: it changes file names and breaks links.

Option 2 is what a maintainer reading many of these pages in a row would prefer: the same places hold the same
information, and the first screen answers the question they came with.

## Rules for every page

- Every verbatim block (trace, log, diff) stays byte for byte; blocks may be folded or moved, never edited.
- Every fact stays: numbers, versions, dates, verdicts, commands, link targets, permalinks. Statements that went out
  of date are corrected from the tracker's docs/submissions.md, the hourly GitHub snapshot, the JUDGE-QUEUE done and
  held notes and the upstream API, and each correction is listed in SUMMARY.md with its source.
- No lab host names, instance IDs, IP addresses or internal lane names in the prose. Log file names that contain a
  lab qube name stay, because the files can't be renamed.
- Tables narrow enough for a 390 px phone (checked by measuring the rendered page), no bold-labelled bullets, no em
  dashes, no emoji, short sentences.
- Pages with a "Models used for each step" section keep it byte for byte. Each page ends with a one-line record of
  who wrote its text and who reviewed it, and "Written with AI assistance."

## Checks before the council

- render_md.py screenshots (desktop and phone, light and dark, folds closed and open) and `--check`.
- style-check `--kind issue` on each page; every FAIL fixed or shown to be in a verbatim block, a log file name or
  the pipeline's models section.
- A script check that every fenced block of the old page is in the new page unchanged, and that every line of a new
  excerpt exists in the log it cites.

## Council

Prose rounds on the combined docs.patch, at most three, one critic of another family per round. Every cut is
answered in RESPONSES.md: taken into the pages when it keeps every fact, refused with a reason when it would remove
a fact, a trace line or the disclosure.
