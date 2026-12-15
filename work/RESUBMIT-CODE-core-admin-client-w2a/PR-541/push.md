# QubesOS/qubes-core-admin-client#541

Internal instructions for the judge, prepared by GPT 6.3 Astra. This file does not authorize publication. Require a clean final shape review, the proof README and the reviewed PR text first.

| Field | Value |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-client/pull/541 |
| Fork | `faycalbaklouti/qubes-core-admin-client` |
| Branch | `power-state-from-vm-list` |
| Expected remote head | `873d64a6ba3499640297913fd9977a3a45a88e28` |
| Bundle | `qubes-core-admin-client-541.bundle` |
| SHA256 | `acf8f96991feaf1b7f879ebf5573798fb210bbce8073c3c4f31305d743f4a65d` |
| Ref | `refs/heads/rc541` |
| Unsigned commit | `c401443b0865a0207a776aab49b6cc1885dcbd4b` |
| Parent on main | `e0746d6fe3540e4f0e8d62556d931290aa7f1511` |
| Required tree | `43b50ff477b42624c67394c419cbe8a7c59ad53a` |
| Council | `COUNCIL/RESUBMIT-CODE-core-admin-client-w2a-541/` |

1. Check the live PR, including comments and reviews. Stop on a changed head, approval, closure or a new maintainer request.
2. Check the SHA256 and run `git bundle verify qubes-core-admin-client-541.bundle` in a clone with the parent. Fetch the listed ref from the bundle. Match the commit, parent and `git rev-parse FETCH_HEAD^{tree}` against the table and the last clean shape record. Check the patch review covers this commit.
3. Confirm the single commit has author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and no co-author trailer. Sign with `C639016166787AC6`, keeping the message and author date. Check the tree again. Use an explicit lease on the listed branch and old head for the one replacement push.
4. Use the permanent link to `QubesOS__qubes-core-admin-client__541-r2/README.md` in the prose step. No review reply was requested.

The message and shape checks reported no failures or warnings. The diff shrank from 64 to 43 insertions. See `FACTS.md` for the full-suite errors and the live test limits. The restart counts are for all logged callers.
