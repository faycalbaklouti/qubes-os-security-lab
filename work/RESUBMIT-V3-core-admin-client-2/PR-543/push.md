# QubesOS/qubes-core-admin-client#543

Internal instructions for the judge, prepared by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2).

| Field | Value |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/543 |
| Fork | `faycalbaklouti/qubes-core-admin-client` |
| Branch | `fix/paranoid-restore-strip-mgmt-tags` |
| Expected remote head | `8df821b6cb0ebf9f9be50eca0ad51c50d522e22e` |
| Bundle | `qubes-core-admin-client-543.bundle` |
| SHA256 | `1167be71e4b9e817988e5327b7e06af3994b66139ab78fa3656be33d616fb7c6` |
| Ref | `refs/heads/fix/paranoid-restore-strip-mgmt-tags` |
| Unsigned head commit | `d9952878c1da170b6b122a70c8ed48a88e120013` (2 commits) |
| Parent on main | `e0746d6fe3540e4f0e8d62556d931290aa7f1511` |
| Required tree | `36c8d59d6852214ecad7e39ea513dfbcc4f01a2f` |
| Council | `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-543/`, `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-543-shape/`, `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-543-prose/` |

1. Read the PR, comments and reviews again. Stop on a changed head, approval, closure or new maintainer request.
2. Check the SHA256 and run `git bundle verify` in a clone that has main e0746d6. Fetch the listed ref. Match the head commit, the parent and `git rev-parse FETCH_HEAD^{tree}` against this table and the last shape round's TREE_HASH.
3. Check every commit has author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and no trailer. Sign each commit, keeping messages and author dates, verify the tree again, and push once with an explicit lease on the old head.
4. Replace the body with body.md (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-admin-client__543-rework/README.md is the proof folder's README permalink) and the title with title.txt ([bug:mid] -> [sec:low]); apply together with QubesOS/qubes-issues#11358 and QubesOS/qubes-core-admin#1032, which carry [sec:low]. No review reply is owed.
