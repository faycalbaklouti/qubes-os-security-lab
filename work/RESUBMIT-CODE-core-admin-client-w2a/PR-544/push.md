# QubesOS/qubes-core-admin-client#544

Internal instructions for the judge, prepared by GPT 6.3 Astra. Require a clean plan, patch and final shape review and the reviewed PR text before acting.

| Field | Value |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/544 |
| Fork | `faycalbaklouti/qubes-core-admin-client` |
| Branch | `fix/qvm-start-daemon-audio-only-spawn` |
| Expected remote head | `9b36a8a3d863c0791b70cabcb91929a39e2519b4` |
| Bundle | `qubes-core-admin-client-544.bundle` |
| SHA256 | `fc8fbcdcbe93aefc69c998499fe05350e5017ec048fd3697541f748779051df8` |
| Ref | `refs/heads/rc544` |
| Unsigned commit | `bc34b852eadd33d09ed563e25a1dac902fd82701` |
| Parent on main | `e0746d6fe3540e4f0e8d62556d931290aa7f1511` |
| Required tree | `e9e9d5701270ed319e38af2f4f062c027726e681` |
| Council | `COUNCIL/RESUBMIT-CODE-core-admin-client-w2a-544/` |

1. Read the PR, comments and reviews again. Stop on a changed head, approval, closure or new maintainer request.
2. Check the SHA256 and run `git bundle verify qubes-core-admin-client-544.bundle` in a clone with the parent. Fetch the listed ref from the bundle. Match the commit, parent and `git rev-parse FETCH_HEAD^{tree}` against the table and the last clean shape record. Require patch review of `bc34b852`. The CI logs refer to `80ef264b`, whose tree is identical. Its message was superseded.
3. Confirm the one commit has author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and no co-author trailer. Sign with `C639016166787AC6`, keeping the message and author date. Check the tree again. Use an explicit lease on the listed branch and old head for the one replacement push.
4. Use the existing proof link in `FACTS.md`. The live run covers the same two production lines on 4.3. The screenshots include other lab names. Do not embed the GIF. Use a bare reference to qubes-issues#10534 because the other denials remain. No review reply was requested.

The diff shrank from +61/-2 to +50/-2. The commit message passed. The shape check's test-copy warning is explained in `DECISION.md`: the helper expects unrelated calls. See `FACTS.md` for the full-suite errors.
