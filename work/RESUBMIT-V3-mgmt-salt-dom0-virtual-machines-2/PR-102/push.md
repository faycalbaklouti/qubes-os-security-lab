# push.md: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 (pr-keep)

Nothing to push. The commit and the title stay exactly as they are on the PR; only the body is replaced.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/102 |
| head branch | `gui-global-permissions` on the fork `faycalbaklouti/qubes-mgmt-salt-dom0-virtual-machines` |
| base | `main`, e0836d5424d984fa4e3ba69509889efd44bb7dfe (upstream main on 16 Dec 03:50 UTC) |
| head commit | 0fa1b8797da220089280397c6dc8e7ed536ed2f9 (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, signed with C639016166787AC6 on 15 Dec, no trailer) |
| tree | af8ca7f581a7fdd41994033969cd7b267706592d, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102/round-2/TREE`) |
| title | unchanged: `Remove stale global permissions of interface qubes [sec:low]` |
| body | `PR-102/body.md` |

Don't amend, rebase, re-sign or force-push 0fa1b879. The shape round reviewed this exact tree, and the proof page installed its `qvm/template-gui.jinja` byte for byte (sha256 64bebbc2..., `run-fix-4.4.0.log`).

Before the body edit, check that nothing moved and that nobody wrote on the PR since 16 Dec 03:52 UTC:

```
git ls-remote https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines refs/pull/102/head refs/heads/main
# expected: 0fa1b8797da220089280397c6dc8e7ed536ed2f9 refs/pull/102/head
#           e0836d5424d984fa4e3ba69509889efd44bb7dfe refs/heads/main
```

Steps:

1. The proof page is already published (tracker `proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/`). This lane doesn't change it. models_step.py adds the "Models used for each step" section for #102 from the item's `models` field and repoints the body's proof links to that commit.
2. Edit the PR body in place once. No push and no reply, because nobody asked for a change.

`gui-global-permissions.bundle` holds the unchanged branch (prerequisite `e0836d54`), for the record only. It is not in `planned`, because nothing is pushed.
