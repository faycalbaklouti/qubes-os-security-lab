# push.md: QubesOS/qubes-vmm-xen#224 (pr-revision)

One commit that replaces the PR's only commit, plus a new title and a new body. Nobody commented on or reviewed the PR, so there is no reply.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-vmm-xen/pull/224 |
| head branch | `fix/libxenvchan-init-failure` on the fork `faycalbaklouti/qubes-vmm-xen` |
| base | `main` at `9b0525df4bcc56954bce94730ff4021fa9b9393a` (`git ls-remote`, 16 Dec 05:4x UTC), the PR's own base |
| PR head seen | `dcfefe003d03213ad9b07398bd94eebd921cbf50` (`git ls-remote` of refs/pull/224/head and of the fork branch, 16 Dec; GitHub snapshot of 04:07Z) |
| new commit | `1afbc3f7784ebd3bd31679bad63265614ccf710d`, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| tree | `d2559619c6bf6a5df135fbdef484d079b324d393`, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-vmm-xen-PR-224/round-3/TREE.txt`, which names the earlier commit `680c6173` with the same tree; the commit was only re-dated) |
| bundle | `qubes-vmm-xen-pr224.bundle` (sha256 `8538f06f6afc5b758a5f088c03bdfb7409b1174f730739d7859be60d526488ea`): `refs/heads/fix/libxenvchan-init-failure` at `1afbc3f7`, prerequisite `9b0525df`; checked in a fresh clone of upstream (`logs/bundle-verify.txt`) |
| title | `title.txt`: `Fix libxenvchan crash when server init fails [bug:mid]` (was `libxenvchan: fix use of uninitialized fields on init failure [bug:mid]`) |
| body | `body.md`, which replaces the whole description; replace `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/QubesOS__qubes-vmm-xen__224/README.md` with the permalink of proofs/QubesOS__qubes-vmm-xen__224/README.md once published |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-vmm-xen refs/pull/224/head refs/heads/main
# refs/pull/224/head still dcfefe003d03213ad9b07398bd94eebd921cbf50
# main still 9b0525df4bcc..., or main has no new patch touching tools/libs/vchan and Patch0630 is still free in xen.spec.in
```

Also check that #224 has no comment, review or label by anyone else (none in the snapshot of 16 Dec 04:07Z; PR updatedAt 2026-12-12T14:00:58Z). If one appeared, hold the item.

The push: sign the one commit with the same tree and message, then push it with `--force-with-lease=refs/heads/fix/libxenvchan-init-failure:dcfefe003d03213ad9b07398bd94eebd921cbf50`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `d2559619c6bf6a5df135fbdef484d079b324d393`. Then set the title and body in place, with no comment.

The patch file inside the tree has the header `Date: Wed, 16 Dec 2026 06:30:00 +0000` (a hand-set time that was briefly in the future; it is part of the reviewed tree, so it is left as is).

The proof folder replaces proofs/QubesOS__qubes-vmm-xen__224 of 12 Dec, which tested the PR's first version (three hunks, with the client calloc()). The old body links that folder at commit a429659f; the new body links only the new one.
