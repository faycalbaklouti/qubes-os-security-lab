# push.md: QubesOS/qubes-vmm-xen#226 (pr-revision)

One commit that replaces the PR's only commit, plus a new title and a new body. Nobody commented on or reviewed the PR, so there is no reply.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-vmm-xen/pull/226 |
| head branch | `fix/domctl-createdomain-lock-leak` on the fork `faycalbaklouti/qubes-vmm-xen` |
| base branch | `release4.3` (the PR's base). The new commit's parent is `b65c59ed05bc` (version 4.19.6-8); release4.3 is now `60777e871b5a` (4.19.6-9), and the branch merges into it cleanly (`git merge-tree`). |
| PR head seen | `efc337f0f399a4e03fb4512f8fa8554d9cdbcef3` (`git ls-remote` of refs/pull/226/head and of the fork branch, 16 Dec 07:5x UTC; GitHub snapshot) |
| new commit | `61a1cd4a2849b58480aab9747a9998b32f3feba8`, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| tree | `4e0ce03140b6cd7158336905a6c688f6b7093753`, the tree of the clean shape round and the tree built and booted in the proof |
| bundle | `qubes-vmm-xen-pr226.bundle` (sha256 `49f69b29667261141cc7ea1ad3dbbe485511ca060b52bd0ef27ddb389f43937e`): `refs/heads/fix/domctl-createdomain-lock-leak` at `61a1cd4a2849b58480aab9747a9998b32f3feba8`, prerequisite `b65c59ed05bc` |
| title | `title.txt`: `Fix domctl lock leak in sequential domid patch [bug:low]` (was `... [bug:mid]`; the priority judge's tag, shared with QubesOS/qubes-issues#11354) |
| body | `body.md`, which replaces the whole description; replace `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a293de8d30535ee6a779132c08e324dd83a55ab2/proofs/QubesOS__qubes-vmm-xen__226/README.md` with the permalink of proofs/QubesOS__qubes-vmm-xen__226/README.md once published |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-vmm-xen refs/pull/226/head refs/heads/release4.3
# refs/pull/226/head still efc337f0f399a4e03fb4512f8fa8554d9cdbcef3
# release4.3 still 60777e871b5a, or its new commits don't touch 1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch
```

Also check that #226 has no comment, review or label by anyone else (none in the snapshot; PR updatedAt 2026-12-12T17:24:04Z). If one appeared, hold the item.

The push: sign the one commit with the same tree and message, then push it with `--force-with-lease=refs/heads/fix/domctl-createdomain-lock-leak:efc337f0f399a4e03fb4512f8fa8554d9cdbcef3`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `4e0ce03140b6cd7158336905a6c688f6b7093753`. Then set the title and body in place, with no comment.

The proof folder replaces proofs/QubesOS__qubes-vmm-xen__226 of 12 Dec, which tested the PR's first version (efc337f on 9a0e6ec). The old body links that folder at f6a22c2f and the issue's folder at dea665bf; the new body links only the new folder.
