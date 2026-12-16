# QubesOS/qubes-core-admin-client#548

Internal instructions for the judge, prepared by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2).

| Field | Value |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/548 |
| Fork | `faycalbaklouti/qubes-core-admin-client` |
| Branch | `qvm-device-ls-s-filter` |
| Expected remote head | `55c137579d3aed72cf2d9c643f2844d6e86dd2b5` |
| Bundle | `qubes-core-admin-client-548.bundle` |
| SHA256 | `e75893ca773197603d772a49aeb0d7acda11d6b1530d555cb98454793d566ded` |
| Ref | `refs/heads/qvm-device-ls-s-filter` |
| Unsigned head commit | `d71578533e9727c904e78daf53bf817a304e1f56` (2 commits) |
| Parent on main | `e0746d6fe3540e4f0e8d62556d931290aa7f1511` |
| Required tree | `dfe11166f22d1c088b3d47a8f38ae51d4cce5453` |
| Council | `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-548/` (rounds 1-3 patch, round 4 shape under GRANT-ROUND-4), `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-548-prose/` (round 2 is the final body) |

1. Read the PR, comments and reviews again. Stop on a changed head, approval, closure or new maintainer request.
2. Check the SHA256 and run `git bundle verify` in a clone that has main e0746d6. Fetch the listed ref. Match the head commit, the parent and `git rev-parse FETCH_HEAD^{tree}` against this table and the round-4 shape record (TREE_HASH).
3. Check every commit has author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and no trailer. Sign each commit, keeping messages and author dates, verify the tree again, and push once with an explicit lease on the old head.
4. Replace the body with body.md (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-admin-client__548-rework/README.md is the proof folder's README permalink); the title is unchanged. No review reply is owed.
