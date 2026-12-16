# push.md: QubesOS/qubes-anaconda-addon#30 (pr-keep)

Nothing to push: the code and the commit stay exactly as they are on the PR. The only change on GitHub is one in-place edit of the PR body with `body.md`. The title stays `Save the USB keyboard choice in initial setup [sec:mid]`.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-anaconda-addon/pull/30 |
| head branch | `fix/usb-keyboard-choice` (our fork) |
| base | `main`, `d19b7de1a14db30e59918a16077499faa7c2bb16` |
| head commit | `10761f1d38a72fb4e28b0c4fc748de4ecdbb5215`: author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed with C639016166787AC6 on 12 Dec |
| tree | `51f5b22529273bfb2925b467ab387565e5f9703c`, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-anaconda-addon-PR-30/round-1/TREE.txt`) |
| last activity by someone else | 2026-12-13T09:30:07Z (ryrona2's "Okay." in the review thread) |

Don't amend, rebase, re-sign or force-push `10761f1d`. The shape round reviewed this exact tree, GitLab pipeline 3190551200 passed on it, and the proof's patched RPM carries its spoke file byte for byte.

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-anaconda-addon refs/pull/30/head   # 10761f1d38a72fb4e28b0c4fc748de4ecdbb5215
git ls-remote https://github.com/QubesOS/qubes-anaconda-addon refs/heads/main      # d19b7de1a14db30e59918a16077499faa7c2bb16, or #30 still merges cleanly
```

Also check that no comment or review by someone else is newer than 2026-12-13T09:30:07Z.

Proof: publish `proof-for-publish/QubesOS__qubes-anaconda-addon__usb-keyboard/` under the same name, `proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/`. It is a copy of the published folder with every file byte-identical except README.md, so `publish_proof.py`, which replaces the folder as a whole, keeps all logs, scripts and screenshots. Then replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/49d0503af34ef1c20fe4ce6f6464710814496a78/proofs/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md in `body.md` with the permalink of that README at the new tracker commit.

No reply is owed: nobody asked for a change.
