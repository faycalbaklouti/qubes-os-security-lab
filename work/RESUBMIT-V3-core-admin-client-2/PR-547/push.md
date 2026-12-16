# QubesOS/qubes-core-admin-client#547

Internal instructions for the judge, prepared by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2).

| Field | Value |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/547 |
| Fork | `faycalbaklouti/qubes-core-admin-client` |
| Branch | `vm-klass-dom0` |
| Expected remote head | `c12b4e7f907ed53c02ce76db3e5545977192eca4` |
| Bundle | `qubes-core-admin-client-547.bundle` |
| SHA256 | `1fd1d1a34acd95d9d6514cdd5c4e338c2ab922f940900ac0684219b4742fddb2` |
| Ref | `refs/heads/vm-klass-dom0` |
| Unsigned head commit | `924528c1b283c65ac33a4b3d7c6719ad77064782` (2 commits) |
| Parent on main | `e0746d6fe3540e4f0e8d62556d931290aa7f1511` |
| Required tree | `3df6793cc90d36c313ef67f2d8a07b9a035f53af` |
| Council | `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-547/`, `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-547-shape/`, `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-547-prose/` |

1. Read the PR, comments and reviews again. Stop on a changed head, approval, closure or new maintainer request.
2. Check the SHA256 and run `git bundle verify` in a clone that has main e0746d6. Fetch the listed ref. Match the head commit, the parent and `git rev-parse FETCH_HEAD^{tree}` against this table and the last shape round's TREE_HASH.
3. Check every commit has author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and no trailer. Sign each commit, keeping messages and author dates, verify the tree again, and push once with an explicit lease on the old head.
4. Replace the body with body.md (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-admin-client__547-rework/README.md is the proof folder's README permalink); the title is unchanged. No review reply is owed.
