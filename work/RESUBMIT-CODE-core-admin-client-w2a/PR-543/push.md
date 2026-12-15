# QubesOS/qubes-core-admin-client#543

Internal instructions for the judge, prepared by GPT 6.3 Astra. Require a clean plan, patch and final shape review and the reviewed PR text before acting.

| Field | Value |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/543 |
| Fork | `faycalbaklouti/qubes-core-admin-client` |
| Branch | `fix/paranoid-restore-strip-mgmt-tags` |
| Expected remote head | `8df821b6cb0ebf9f9be50eca0ad51c50d522e22e` |
| Bundle | `qubes-core-admin-client-543.bundle` |
| SHA256 | `852756ed181dde2feb45d8e2ad58aec54c77929625db21acb98567cdc49a8fd0` |
| Ref | `refs/heads/rc543m` |
| Unsigned commit | `4dcd78da80749c51d40b10fa482ae065d0868231` |
| Parent on main | `e0746d6fe3540e4f0e8d62556d931290aa7f1511` |
| Required tree | `3d2817b951c2a8435b2589d593b037211c730461` |
| Council | `COUNCIL/RESUBMIT-CODE-core-admin-client-w2a-543/` |

1. Read the PR, comments and reviews again. Stop on a changed head, approval, closure or new maintainer request. Coordinate the `[sec:low]` label with qubes-issues#11358 and qubes-core-admin#1032. Do not apply a separate held body edit over this revision.
2. Check the SHA256 and run `git bundle verify qubes-core-admin-client-543.bundle` in a clone with the parent. Fetch the listed ref from the bundle. Match the commit, parent and `git rev-parse FETCH_HEAD^{tree}` against the table and the last clean shape record. Check the patch review covers this commit.
3. Check the one commit has author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and no co-author trailer. Sign with `C639016166787AC6`, keeping the message and author date. Verify the tree again. Use an explicit lease on the listed branch and old head for the one replacement push.
4. Give the prose step the permanent README link for `QubesOS__qubes-core-admin-client__543-r2`. No review reply was requested.

The production change is identical to the posted one. The diff fell from +15/-1 to +11/-1. The message and shape checks reported no failures or warnings. The proof README's warning concerns the required model disclosure. The live test ran a 4.3 backport. See `FACTS.md` for the limits and full-suite errors.
