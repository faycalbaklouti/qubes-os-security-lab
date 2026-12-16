# push.md: QubesOS/qvm-create-windows-qube#102 (code revision, one commit)

LANE = /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-qvm-create-windows-qube

1. Re-read https://github.com/QubesOS/qvm-create-windows-qube/pull/102. Its head must still be
   `4f27f2907e96e6a46c096a0fbdcbe60687e79b38` on `faycalbaklouti/qvm-create-windows-qube` branch
   `fix/install-verify-head-and-cleanup`, with no review or comment by a person, and `QubesOS/qvm-create-windows-qube`
   `master` must still be `3da35c5dba0de1ba081d6803a5ab701513223972` (last checked with `git ls-remote` at
   2026-12-16T02:15:55Z). If anything changed, hold the item.
2. In a checkout that has upstream `3da35c5` (the bundle's only prerequisite):
   `git fetch $LANE/PR-102/qvm-create-windows-qube-102.bundle fix/install-verify-head-and-cleanup:review/pr-102`.
   Check `git rev-parse review/pr-102` = `d6b9454bfaafb499fb4717567d8da7dc1083c637`,
   `git rev-parse review/pr-102^{tree}` = `f339f4f9c6df4af35fefbef0603ef7ad4ade1b9d` (the tree of the shape round), and
   `git rev-parse review/pr-102~1` = `3da35c5dba0de1ba081d6803a5ab701513223972`. Bundle sha256:
   `568f49110049c8d11a5ce1e1f54d08a34ed4078655c917759ca54333eb917861`.
3. Sign the one commit with C639016166787AC6, changing nothing else:
   `git checkout review/pr-102 && git -c user.name=faycalbaklouti -c user.email=133955468+faycalbaklouti@users.noreply.github.com commit --amend --no-edit -n -S`.
   Check again: `HEAD^{tree}` = `f339f4f9c6df4af35fefbef0603ef7ad4ade1b9d`, `HEAD~1` = `3da35c5`, author and committer
   `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, `git log -1 --show-signature` good with
   C639016166787AC6, and no trailer in `git log --format=%B -n 1`.
4. Force-push with a lease on the old head:
   `git push --force-with-lease=fix/install-verify-head-and-cleanup:4f27f2907e96e6a46c096a0fbdcbe60687e79b38 <fork remote> HEAD:fix/install-verify-head-and-cleanup`.
   Don't rebase onto a newer `master`. The branch name keeps the word "cleanup" from the first version; GitHub can't
   rename a PR's head branch, and the name isn't shown in the merged history.
5. Publish `$LANE/proof-for-publish/QubesOS__qvm-create-windows-qube__102-revision/` as
   `proofs/QubesOS__qvm-create-windows-qube__102-revision/` in the tracker. Leave `proofs/QubesOS__qvm-create-windows-qube__102/`
   as it is: issue #11392, the current PR body and the tracker note on the cleanup changes link files there. Put the new
   README permalink where `body.md` says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f74d31d71bf616603626d4d3f09617c1b3ead0d/proofs/QubesOS__qvm-create-windows-qube__102-revision/README.md.
6. Set the title to the line in `title.txt` and replace the body in place with `body.md` (one edit). Run
   `style-check --kind pr-body --repo QubesOS/qvm-create-windows-qube --title "<title>" body.md` on the text with the
   permalink in it.
7. Post no reply: nobody asked for the change.
8. Issue QubesOS/qubes-issues#11392: the body says `Fixes QubesOS/qubes-issues#11392`, and the issue's live body still
   describes two cleanup problems this branch no longer touches. The queued item
   `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392.json` (02:48 UTC) rewrites the issue to the signature
   problem only and says #102 "fixes it by verifying `HEAD` instead", which matches this revision. Apply it before or
   together with this one; this lane queues no second edit of the issue.
