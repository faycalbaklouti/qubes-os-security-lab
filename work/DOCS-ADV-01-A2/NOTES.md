# DOCS-ADV-01-A2 lane notes

skills loaded: clear-human-communication, qubes-description-quality, qubes-submission-council (code skill not needed: no code edits) 2026-12-18 07:21 UTC
writer: anthropic/claude-opus-5-5 (writer gate; family.note: Fable unavailable at start)
host: qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636
base: tracker origin/main 7a81f7356b694a854bad52002d76b76caa6ce947 (2026-12-18T06:58:05Z)
draft basis: the 14 held texts of DOCS-ADV-01 (held/docs-held-A-D.patch, base 2354e669); between 2354e669 and 7a81f735 only 02-HIGH, 08-MEDIUM and the folder-01 README changed (17 Dec upstream-status edits, commits bcc58ceb3 and 4a3c427e4), which are merged by hand.
fact sources: advisories/UPSTREAM-STATUS.md (checked 18 Dec 05:57 UTC), docs/submissions.md (18 Dec 06:02 UTC), GITHUB-SNAPSHOT (taken 18 Dec 06:46 UTC), JUDGE-QUEUE done notes, proofs/*, QSB-131 and QSB-132 (raw secpack, read 18 Dec).

## Work log

- Copied the 14 held texts over the HEAD versions, merged the 17 Dec edits of 02-HIGH, 08-MEDIUM and the folder-01 README by hand, refreshed every status line to 18 Dec from the sources above, and smoothed some passages.
- Checked after every edit: every fenced block of the HEAD page is present byte for byte in the new page (fence indentation normalised); no link target of HEAD dropped except the broken WORKAROUNDS anchor and two bare WORKAROUNDS.md links replaced by section anchors.
- render_md.py --check: 0 errors, 0 warnings on all 14 pages. Renders of HEAD and new versions under tmp/renders on aws2 (LFS screenshots of traces/42-shots copied from the lab checkout for rendering only, not part of the diff).
- Council round 1 started 18 Dec ~07:50 UTC on docs.patch (565 KB, 14 files, +2927 -883).

## Council and finish (18 Dec)

- Round 1 (07:50 to 07:52 UTC): clean; 34 cuts: 24 applied, 3 with a change, 7 rejected; reader questions led to the 01-HIGH lab-help marking in the README, the 4.3.21 note of 08-MEDIUM and the deletion of the forum-posting sentence (RESPONSES-round-1.md).
- Round 2: clean; 25 cuts: 16 applied, 2 with a mechanical change, 5 rejected, 2 reverted for W11; the notes on the 04-HIGH and 08-MEDIUM command blocks moved above the blocks (RESPONSES-round-2.md).
- Round 3: clean; 14 cuts: 10 applied, 4 rejected; one reader-flagged pointer sentence deleted; no author wording after this round (RESPONSES-round-3.md).
- Final: blocks intact (14/14), render_md --check 0/0 on all pages, style-check FAILs only in verbatim blocks and link-target file names, 4 W11 warnings answered in SUMMARY.md.
- docs.patch: 14 files, +2921 -883, sha256 87601bbdc822b4171a7645c48af78cf31e08ddc0bd651aa142d1f59130130455; applies to 7a81f735 and to the lab tracker HEAD 1b0e36825.
- A memory reflection run (reflection-run-2) ran during the lane; it worked only in its own memory worktree. git status of the clone showed only the 14 pages and the 3 LFS screenshots copied for rendering (not in the patch).

## Gate fix (resume session, 18 Dec, 08:43 to about 09:10 UTC)

skills loaded: clear-human-communication, qubes-description-quality, qubes-submission-council 2026-12-18 about 08:47 UTC (resume session; no code edits)
writer: anthropic/claude-opus-5-5 (PI_MODEL; family.note: Fable unavailable at start)

- The push gate refused docs.patch: `check_index.py` needs the exact text `10,000 clean post-fix rounds” statement is withdrawn` on the netback page. Fresh clone (the earlier one was deleted); the patch applied unchanged on GitHub main 62a8ab800, where none of the 14 pages had changed since 7a81f735.
- The lab checkout's HEAD and origin/main were 62a8ab800; its local branch `main` was the older bbe1f1c0, so the base came from `git ls-remote` of GitHub.
- One sentence changed in "The withdrawn patch 16"; part council DOCS-ADV-01-A2-1 round 1 clean, its one cut applied. `council.py` refuses round 4 of DOCS-ADV-01-A2 without a GRANT file, and `docs_publish.py` approves from the own council's clean round 3.
- GitHub main moved to 5cd987ba during the work; branch moved there, docs.patch byte-identical (sha256 cb21d562). `check_index.py`: PASS without the patch, FAIL (M4-01) with the old patch, PASS with the new one. `render_md.py --check` 0/0 on all 14 pages at 5cd987ba.
