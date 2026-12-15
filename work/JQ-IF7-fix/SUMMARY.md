# JQ-IF7-fix: judge for IF7-9855-pr-v2 (qubes-core-admin PR for QubesOS/qubes-issues#9855)

Status: done. The item passed every quality gate and is held only for spacing. Record: `../JUDGE-QUEUE/held/IF7-9855-pr-v2.md`. Re-queued as `../JUDGE-QUEUE/items/IF7-9855-pr-v2-spaced.json` with not_before 2026-12-13T20:53:00Z, 24 hours after our latest core-admin PR (#1026, 2026-12-12T20:52:52Z). Nothing was posted, pushed or signed, and nothing was posted on Matrix.

## Why it waits

We opened 8 new PRs in QubesOS/qubes-core-admin in the 24 hours before this judgement (#1018, #1019, #1021 to #1026), and we have 19 open there. The queue allows one new PR per repo per 24 hours, after marmarek's warning that a flood of minor PRs is a denial of service on review. None of our open core-admin PRs waits for an answer from us (#1006 and #999 were answered; #1019 only has ben's CI retry command).

## What I checked

| Gate | Result | Evidence |
|---|---|---|
| 1. User report open and unclaimed | pass: open, unassigned, filed by 3nprob, only triage labels, the EOL bot and our tracker reference in the timeline, no PR anywhere | GitHub API, ISSUE-FIX-CLAIMS.txt |
| 2. Maintainer view | pass: resolves both FIXMEs, same pattern as reflink's `_remove_empty_dir()`, cache-coherent, test_032 guards a regression the fix itself would cause (part of this fix), 3 non-blocking nits noted | held record |
| 2. TC_10_ZFSPool on a real zpool (CI-style env) | main 21 passed; main's zfs.py + new tests 4 failed (test_010/012/030/031); fix 24 passed; whole file 33 passed; no-ack mutant 1 failed (test_032); release4.3 + cherry-pick 24 passed | evidence/jqif7fix-logs/ |
| 2. Lint | pylint 4.2.0 10.00/10, black 26.12.0 -l80 clean | evidence/jqif7fix-logs/lint.log |
| 2. Conflicts | none new with #939, #957, #970 (they already conflict with main outside the ZFS files) | evidence/jqif7fix-logs/merge-tree.log |
| 2. Spacing | fails today (8 core-admin PRs in 24 h), hence the hold | GitHub API |
| 3. End-to-end proof and body | pass: live 4.3.2 before/after/regression published; zfs.py identical to the live-tested commit; 611 folded trace lines match the published logs (2 headers differ by the removed KSM label) | proof at tracker bf90caaf |
| 4. Matrix inbox | pass: no :invisiblethingslab.com message after 2026-12-13 00:25Z (latest ITL: ben, 2026-12-12 17:58:58Z) | matrix-inbox.jsonl, read about 01:52Z |

Priority: [bug:mid], unchanged. The issue is user-reported, every disposable and every removed qube on a ZFS pool leaks a dataset in normal use, ZFS is opt-in, and no security impact is claimed.

## Ready to post

- Title: `planned/pr-9855-title.judged.txt` (`storage/zfs: don't leave empty VM datasets behind [bug:mid]`, unchanged).
- Body: `planned/pr-9855-body.judged.md` (31,817 characters). Five visible-text edits, with the traces untouched: a clearer export_end() sentence, the reflink precedent, a clearer live intro, no lab qube names in the visible table, and a precise caveat on what ran live.
- Commit: unsigned 6297f849 (tree 64606fe6) in `../IF7-fix/artifacts/qubes-core-admin-9855.bundle`. The posting judge signs it with C639016166787AC6 and pushes it.

## Mistake and leftovers

- My first TC_10 attempt failed every test because my script deleted the tracked `test-packages/` stubs. I fixed the script and reran; the table above is the valid run. Neither attempt left a zpool or image file.
- aws4 keeps /var/tmp/jqif7-zfs (107 MB) and zfsutils-linux for the posting judges of this item and IF7-8188-pr-spaced. The last of them removes both (command in the held record).
- Local scratch on this workstation is removed. I never made a signing clone, because the item is held.
- Model: claude-opus-5-5 throughout. There were no refusals.
