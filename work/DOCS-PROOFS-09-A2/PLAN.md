# DOCS-PROOFS-09-A2 plan: rewrite 26 proof READMEs

Item: the proof READMEs of qubes-mgmt-salt, qubes-notification-proxy, qubes-release-anaconda, qubes-video-companion (2), the stubdomain kernel audit, qubes-vmm-xen (5), qubes-windows-utils, qvm-create-windows-qube, rust-vmm, Rudd-O (4), TrenchBoot (3) and Whonix (5) in faycalbaklouti/qubes-os-security-lab, listed in FILES.txt. Base: tracker main at the commit in BASE.txt. Writer: Claude Opus 5.5 (the writer gate fell back from Fable 5.2). The predecessor DOCS-PROOFS-09 left no folder on the lab host, so nothing was reused.

## Who reads these pages

Someone who followed a link from an upstream issue, PR or review and wants to check one claim: what was shown, on which system, and where the raw log is. Several issues link these pages directly (qubes-issues#11412, #11392, #11355, #11380, #11381, rust-vmm#221, Whonix-Installer#4, kloak#59, grub#49, landing-zone#78), often at a fixed commit.

## Options

1. Copy-edit only: cheap, but the pages keep their mixed shapes (title-case report headings, five-column tables, bare file lists with byte counts) and their stale statuses ("PR planned", open PRs that were merged or withdrawn).
2. The page shape of the published DOCS-PROOFS-03-A2 pages (chosen): an H1 that says what the record shows, a lead (what breaks, what was shown, when, where the log is), a dated status paragraph (PR state, newer records), then Result, How it was tested or Environment, Not covered and Files, with the pipeline's models section unchanged and the page's own model line and disclosure last.
3. Merge each first-version record into its newer record. Rejected: it changes what fixed-commit links show and moves facts between files.

Option 2 keeps the tracker consistent with the pages a maintainer already read, and the first screen answers the question they came with.

## Rules for every page

- Every fenced block and every pipeline models section is copied byte for byte by a script from the base page; prose around them is rewritten.
- Every fact stays: numbers, versions, dates, verdicts, commands, link targets. Out-of-date statements are corrected from docs/submissions.md, the GitHub snapshot, the JUDGE-QUEUE notes, git fetches of the PR heads and upstream branches, and a few anonymous API calls.
- No lab host names, lab qube names or internal IDs in the prose; log file names that contain them stay, because files can't be renamed.
- Tables narrow enough for a 390 px phone, measured on the rendered page; no bold-labelled bullets, no em dashes, no semicolon chains.
- File-list pages say what each log shows, from the logs themselves.

## Checks before the council

render_md.py screenshots and `--check`; a phone-width table measurement; style-check `--kind issue` with each FAIL placed in prose, block or models section; a script check that every block, models section and link of the base page is in the new page.

## Council

Prose rounds on the combined docs.patch, at most three, one critic of another family per round. Every cut is answered in RESPONSES.md.
