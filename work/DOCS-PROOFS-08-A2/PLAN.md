# DOCS-PROOFS-08-A2: plan

Problem: 26 proof READMEs in the tracker are hard to check quickly. Thirteen are only a file table under one line of
setup, several have stale states (merged, closed or revised PRs, a filed issue described as unposted, an unsent patch
described as ready), and a few have tables too wide for a phone or bold-labelled bullet lists.

Base: tracker `main` at 759bdc74 (2026-12-18 03:43 UTC). The predecessor lane DOCS-PROOFS-08 left nothing on the lab
host, so all work starts from this base.

## Options

A. Light edit: keep each page's structure, add a status line, fix stale facts. Cheap, but the 13 file-table pages would
   still not say what the runs showed.
B. Rewrite each page to the shape the published sibling pages use (DOCS-PROOFS-01-A2, 02-A2, 07): a lead that says what
   was shown, where it ran and where the logs are; the current state of the issue or PR with its date; a phone-width
   result table; the few decisive verbatim lines; then setup, not covered, files.
C. Merge the old harness pages into the newer records of the same issues. Shorter tree, but it moves content and breaks
   the permalinks that issues and PRs use.

Choice: B. It is what the maintainers' readers already see on the sibling pages, and it keeps every file and anchor.

## Rules for every page

- Every fenced block of the base page stays byte for byte; added blocks are copied from a log in the same folder.
- Every code span, number and link of the base page stays, or gets a reasoned entry in `checks/exceptions/<page>.tsv`.
- The "Models used for each step" sections (11391, btrfs, linux-utils 156, fw-apply-ok) stay byte for byte.
- Heading `A fix, and what was tested of it` on the btrfs page stays: four tracker pages link its anchor.
- States are dated 18 December 2026 and come from docs/submissions.md (02:01 UTC), the GitHub snapshot (03:36 UTC),
  the judge queue notes, upstream git and a few anonymous API calls.
- No lab host names or lane IDs in new prose; qube names stay where the logs use them.
- Security items (11386, 11387, 11391, 11392, 11413) open with the grounds as the issue states them.
- Screenshots are embedded only after looking at them: 484 paste pair, 10433 dialog pair, 10996 crash pair.
- Closing line: `Written with AI assistance: ...` naming who rewrote the page and who reviewed the rewrite.

## Checks

guard.py (from DOCS-PROOFS-07), render_md.py --check and screenshots, measure_tables.py at 390 and 1280 px,
style-check --kind issue, then council prose rounds (one critic per round, at most three).
