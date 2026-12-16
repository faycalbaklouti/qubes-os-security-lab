# QubesOS/qubes-core-admin-client#544

Internal instructions for the judge, prepared by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-client-2).

| Field | Value |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/544 |
| Fork | `faycalbaklouti/qubes-core-admin-client` |
| Branch | `fix/qvm-start-daemon-audio-only-spawn` |
| Expected remote head | `9b36a8a3d863c0791b70cabcb91929a39e2519b4` |
| Bundle | `qubes-core-admin-client-544.bundle` |
| SHA256 | `764f0e9088f6a11a67cb45e1b4f07396c84ad355e2f4b79af4a738ce6d837d79` |
| Ref | `refs/heads/fix/qvm-start-daemon-audio-only-spawn` |
| Unsigned head commit | `ef8a9393ab6ec33633029abff23ebce4bdf0e507` (3 commits) |
| Parent on main | `e0746d6fe3540e4f0e8d62556d931290aa7f1511` |
| Required tree | `9b6534d2e73bbbe617ddc56a038ec62ce7d42058` |
| Council | `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-544/`, `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-544-shape/`, `COUNCIL/RESUBMIT-V3-core-admin-client-2-PR-544-prose/` |

1. Read the PR, comments and reviews again. Stop on a changed head, approval, closure or new maintainer request.
2. Check the SHA256 and run `git bundle verify` in a clone that has main e0746d6. Fetch the listed ref. Match the head commit, the parent and `git rev-parse FETCH_HEAD^{tree}` against this table and the last shape round's TREE_HASH.
3. Check every commit has author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and no trailer. Sign each commit, keeping messages and author dates, verify the tree again, and push once with an explicit lease on the old head.
4. Replace the body with body.md (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-core-admin-client__544-rework/README.md is the proof folder's README permalink) and the title with title.txt. No review reply is owed.
