# DOCS-PROOFS-04-A2 plan: 26 proof READMEs in the public tracker

Problem: these pages are where upstream issues, PRs and mails send a reviewer to check one claim. Many open with
a bold "Result:" line, carry 6-8 column tables that scroll sideways on a phone, mix environment detail into the
lead, use lab qube names (`e2e-l4-*`), lab words (nested lab, lane dir, EXP-U5) and are out of date about the PR
they test (newer records, closed or withdrawn PRs). The writing skills' checker fails most of them.

## Options

1. Light edit: fix stale facts and checker FAILs only, keep each page's structure.
   Cheap, low risk to facts; the pages stay hard to read on a phone and the leads stay buried.
2. Same skeleton for every page (house style of the docs lanes already merged: 6bf3647f, c9796cdaa, 7f9fa27d2):
   title "repo#N: plain claim"; a lead of one to three sentences (what was shown, on what, links to the logs);
   a status paragraph when the PR moved on (state on 18 Dec, which newer record the PR now links); Result
   table of three or four short columns; What was tested; Not covered; Files with links; the pipeline's
   per-step model table byte for byte; one "Models used:" line and "Written with AI assistance." last.
   More work and more risk to facts, so every fact is carried over line by line and checked afterwards.
3. Rewrite the pages that are already in the house style too (999, created-by-removed-qube, dom0-home-chown,
   paranoid-restore-policy, 703). They were written by Fable 5.2 on 14-16 Dec and reviewed in four rounds;
   rewriting them again adds risk and little clarity.

Choice: option 2 for the 21 older pages, light edits (status line, trailer order, fence languages, models line)
for the five pages already in the house style. Evidence for the readers' preference: the user's request ("better
prose and visual design for clarity of the rendered markdown"); the brief (lead with what was shown and where the
raw logs are, traces exact, no lab names); the merged docs-lane rewrites, which use this skeleton; marmarek's 15 Dec
steer that texts are for the package maintainer, not a newcomer.

## Rules for every page

- Verbatim blocks (fences, quoted log lines, error messages, commands, policy lines) stay byte for byte; only a
  missing fence language is added. File names, folder names and the two headings other notes link to stay.
- Lab qube names become role names, with one sentence saying the logs use names that begin with `e2e-`, except
  where the name is inside a quoted command, policy line or log line.
- No "lab", "AWS", lane IDs or tool names in new text; KSM is stated with whether timing or memory mattered.
- Every fact of the old page is kept or deliberately moved; facts corrected from submissions.md, the 18 Dec
  01:29 GitHub snapshot, the queue records and the held CLOSE-11414 note are listed in SUMMARY.md with sources.
- Tables: at most four columns, short cells, no long hashes or links inside cells.

## Checks

render_md.py on each page (desktop and phone, light and dark, folds closed), `--check` clean; style-check
`--kind issue` with every FAIL fixed except those inside verbatim blocks and the pipeline's model tables; council
prose rounds on docs.patch (cut-only plus reader test), at most three.

## Decision record

Option 2 for the older pages and light edits for the five newer ones, as above.
