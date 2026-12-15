# EXP-U11-ver-file-sender-symlinks-issue: posted

https://github.com/QubesOS/qubes-issues/issues/11405 (GraphQL createIssue, "Minor bug report (Markdown template)";
response shows `P: minor` and type Bug). Title: `Qubes Windows Tools: file-sender.exe follows directory symlinks inside a copied folder [bug:low]`.
Duplicate search (file-sender symlink, reparse, junction, ProcessDirectory, windows tools symlink): none.
`qubes-core-agent-windows` main still `02d51a15`; FIXME at line 190 and `#if 0` block at 223-235 confirmed live.
Rendered page checked once.

## What I changed from the draft
- Plain-English summary first; numbered steps kept as tested.
- Narrowed "recurses until the path hits length limits" to what the log shows (still running after 15 s, stopped by the test).
- Added that only links created by file-receiver.exe were tested; user-created links/junctions not tested.
- Put the `#if 0` / FIXME block as an open design question, with the three options, and why no PR.
- One fold instead of two: dropped the interrupted no-links tail and the vchan noise line from the T5 fold, and the
  separate regression fold (it only checks the unsent test build; still in the linked proof). Fold summary says what
  "installed", "stock" and "patched" mean.
- `Written with AI assistance.` last.
