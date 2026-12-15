# push.md: QubesOS/qubes-anaconda-addon#30 (pr-keep)

Nothing to push: the code stays exactly as it is on the PR.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-anaconda-addon/pull/30 |
| head branch | `fix/usb-keyboard-choice` (our fork) |
| base | `main`, `d19b7de1a14db30e59918a16077499faa7c2bb16` |
| head commit | `10761f1d38a72fb4e28b0c4fc748de4ecdbb5215` (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed with C639016166787AC6 on 12 Dec) |
| tree | `51f5b22529273bfb2925b467ab387565e5f9703c`, the tree of the clean shape round (`COUNCIL/RESUBMIT-CODE-anaconda-addon-30/round-1/TREE.txt`) |
| bundle | `qubes-anaconda-addon-30-keep.bundle`: this one commit on `refs/heads/fix/usb-keyboard-choice`, prerequisite `d19b7de` (`logs/bundle-verify.txt`) |

Don't amend, rebase, re-sign or force-push `10761f1d`. The shape round reviewed this exact tree, GitLab CI passed on it (pipeline 3190551200), and the proof's patched RPM carries its `qubes_os.py` byte for byte.

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-anaconda-addon refs/pull/30/head   # still 10761f1d38a72fb4e28b0c4fc748de4ecdbb5215
git ls-remote https://github.com/QubesOS/qubes-anaconda-addon refs/heads/main      # d19b7de1a14db30e59918a16077499faa7c2bb16, or #30 still merges cleanly
```

Also check that there is no comment or review by another person after 2026-12-13T09:30:07Z (ryrona2's "Okay.", the last one seen; the snapshot of 15 Dec 09:56 UTC had nothing newer).

The judge's step: have the prose step write the body again from FACTS.md (regenerate, don't append), run D6 and `style-check --kind pr-body --repo QubesOS/qubes-anaconda-addon --title "Save the USB keyboard choice in initial setup [sec:mid]"` on it, keep the title, and edit the body in place once. No reply is owed: nobody asked for a change.
