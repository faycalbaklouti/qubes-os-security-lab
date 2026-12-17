# UPSTREAM-STATUS-20261217: summary

Checked 2026-12-17 02:36 UTC. Every one of the 98 findings of SUBMISSION-GAP-20261217/TABLE.md has one upstream state in STATUS-20261217.json and STATUS-20261217.md. Owed replies and corrections are in OWED.md.

| State | Findings |
|---|---:|
| Fixed upstream | 11 |
| Fix merged, not released | 3 |
| Fix under review | 19 |
| Maintainer reaction, no fix | 13 |
| No reaction yet | 36 |
| Not reported yet | 16 |
| Total | 98 |

## Published

- Tracker commit [bcc58ceb3](https://github.com/faycalbaklouti/qubes-os-security-lab/commit/bcc58ceb3abf803d946809cb9b7ec90c5d013be8): new page advisories/UPSTREAM-STATUS.md, status lines of ten advisories (02-HIGH, 03, 04, 39, 55, 57, 59, 62, 63, 78), two notes in advisories/WORKAROUNDS.md, and one link each in README.md and advisories/README.md. Applied as docs.patch under the tracker lock, the same steps as docs_publish.py, then gate_push.py: check_index PASS (89 linked issues, 6055 local links), test_index 10 passed, pattern scan PASS on 14 paths, exact secret scan 0 hits in 103647 files.
- Tracker commit 14b7a081c: docs/submissions.md refreshed by ledger/refresh_submissions_job.py (305 items).
- Not posted anywhere: the Matrix draft is /home/user/sec/ledger/matrix-unfixed-20261217.v2.md on the workstation, for the orchestrator to edit into the existing post.

## Checks

- style-check (on aws2, linguistic detectors on): UPSTREAM-STATUS.md 0 failures, 1 warning; commit message 0 failures, 0 warnings; Matrix draft 0 failures, 1 warning. The ten edited advisories have the same failure lines before and after the edit (their failures are older text this lane did not touch).
- WARN W11 on the `qubes-open` title of the page: the finding is about those four names, so they stay.
- WARN "headings in a comment" on the Matrix draft: the request asks for `###` headings and tables instead of folds, which Element Web doesn't render.
- OWED.md and the STATUS files are internal lane records. style-check reports the missing disclosure line, a workstation path and the word "orchestrator" there; that is expected, because they tell the orchestrator where things are and are not posted.
- render_md.py --check on aws2: 0 errors, 0 warnings. Desktop and phone screenshots were looked at; the long sections are lists because wide tables scroll sideways on phones.

## Model record

| Step | Model |
|---|---|
| Upstream checks, states, STATUS files, tracker page and advisory edits, Matrix draft, OWED.md and this note | Claude Opus 5.5 (anthropic/claude-opus-5-5), every turn of this task; no other model |
| Style and render checks | style-check and render_md.py, no model |
