# QubesOS/qubes-core-admin-client#545

Internal instructions for the judge, prepared by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2).

| Field | Value |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/545 |
| Fork | `faycalbaklouti/qubes-core-admin-client` |
| Branch | `fix/backup-restore-scrypt-xml-tar` |
| Expected remote head | `553dbb362dc94ef022c9aefdc61b8afabb26e695` |
| Bundle | `qubes-core-admin-client-545.bundle` |
| SHA256 | `7e3b016d04a7d5e9c29558b87aaf2c9ab9b6d4e867dbfa63dad68e98100eda5e` |
| Ref | `refs/heads/fix/backup-restore-scrypt-xml-tar` |
| Unsigned head commit | `25f939e92fe23bfcb813f8fd72a824aae70a9991` (2 commits) |
| Parent on main | `e0746d6fe3540e4f0e8d62556d931290aa7f1511` |
| Required tree | `00e97786f274ffc44ec1f58fa4b49ca8b2bc3360` |
| Council | `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-545/`, `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-545-shape/`, `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-545-prose/` |

1. Read the PR, comments and reviews again. Stop on a changed head, approval, closure or new maintainer request.
2. Check the SHA256 and run `git bundle verify` in a clone that has main e0746d6. Fetch the listed ref. Match the head commit, the parent and `git rev-parse FETCH_HEAD^{tree}` against this table and the last shape round's TREE_HASH.
3. Check every commit has author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and no trailer. Sign each commit, keeping messages and author dates, verify the tree again, and push once with an explicit lease on the old head.
4. Replace the body with body.md (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-admin-client__545-rework/README.md is the proof folder's README permalink) and the title with title.txt. No review reply is owed.
