# push.md: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 (pr-revision)

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101 |
| head branch | `fix/sys-gui-quote-password-and-lock` on the fork `faycalbaklouti/qubes-mgmt-salt-dom0-virtual-machines` |
| base | `main`, e0836d5424d984fa4e3ba69509889efd44bb7dfe (upstream main on 16 Dec 05:00 UTC) |
| PR head seen | 400dd3cbb7e2f77a5b4c4f79e71c40dd89ff7561 (one commit, no reviews, no comments) |
| new head | f5009650042806e0623b3d15ed22a5a546919234, one commit, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailers |
| tree | 56868d63bfa399f3ec548cd4703a78cbbd638eb1, the tree of the clean shape round (COUNCIL/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101/round-2) |
| bundle | `PR-101/fix-sys-gui-quote-password-and-lock.bundle` (prerequisite e0836d54) |
| title | `title.txt`: `Quote password hash in sys-gui pillars [bug:low]` (was `sys-gui: quote password hash in YAML and lock if unset [bug:low]`) |
| body | `PR-101/body.md` |

Order:

1. Apply the issue edit `RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389` first. Its Additional information
   sentence about #101 must be cut to: "QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101 quotes the hash."
   (this revision no longer changes the `123456` default). If the issue edit is not applied, change the
   body's `Fixes QubesOS/qubes-issues#11389` to `Related to QubesOS/qubes-issues#11389`.
2. Check that nothing moved:
   ```
   git ls-remote https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines refs/pull/101/head refs/heads/main
   # expected: 400dd3cbb7e2f77a5b4c4f79e71c40dd89ff7561 refs/pull/101/head
   #           e0836d5424d984fa4e3ba69509889efd44bb7dfe refs/heads/main
   ```
3. Fetch the bundle, sign the one commit (tree must stay 56868d63), force-push to the head branch.
4. Publish the proof folder `proof-for-publish/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101-quote-hash/`,
   replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101-quote-hash/README.md in the body, then edit the title and body in place. No reply: nobody asked for the change.
