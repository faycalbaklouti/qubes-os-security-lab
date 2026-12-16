# Push instructions for Whonix/Whonix-Installer#5

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-Whonix-Whonix-Installer, the code author of this revision). For the judge; the lane has no credentials and pushed nothing.

## What goes out

Two commits that replace the PR's one commit (`0c6ed98`). The old commit also quoted the VBoxManage path, re-raised write errors in `StreamSaveToFile` and dropped the program search on Linux; the new branch keeps only the fix for #4, keeps the search on other systems and splits the two mechanisms into two commits (reasons in PR-5/DECISION.md). Every changed line was written in this lane; the old commit was made in a Gemini 4 Neon session.

| | |
|---|---|
| PR | https://github.com/Whonix/Whonix-Installer/pull/5 |
| Head branch | `fix/harden-exe-lookup-and-process-args` (in our fork; check the PR's head repository) |
| Head on GitHub now | `0c6ed98ba6d4843985590d9adb4cc488d253dadc` (`refs/pull/5/head` read at 2026-12-16T11:25Z; snapshot of 05:11Z shows the same) |
| Bundle | `Whonix-Installer-5.bundle`, sha256 `44af8b70e48553fe6f88c74d3f2965fe763aa4976f39b25fe7d6a529253489b1`, needs `44fea80` |
| Ref in the bundle | `refs/heads/fix/harden-exe-lookup-and-process-args` = `728f5a24d50eacd0630aa63c937dc5a5d55ec222` (unsigned) |
| Commits | `eba0cd7` Do not search for VBoxManage or Whonix-Starter on Windows; `728f5a2` Start cmd.exe and msiexec.exe from System32 |
| Parent | `44fea807192570900bbb8ceccac0596f7cdd807f` (upstream `master`, unchanged at 11:25Z) |
| Tree that the shape review judged | `0d03a08e0d9037908a6623dad8fa44507b79d72a` (council round 3, verdict ship) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Title | unchanged: `Run VBoxManage.exe, cmd.exe and msiexec.exe only from fixed paths [bug:low]` |
| Diff against `master` | old head: `2 files changed, 25 insertions(+), 33 deletions(-)`; this revision: `2 files changed, 21 insertions(+), 28 deletions(-)` |

## Steps

1. Read the PR and issue #4 again (body, comments, reviews, head). If anyone has commented or reviewed since 16 Dec 11:25 UTC, stop and follow their word.
2. In a clone of our fork that has upstream `master`:

   ```
   git bundle verify Whonix-Installer-5.bundle
   git fetch Whonix-Installer-5.bundle refs/heads/fix/harden-exe-lookup-and-process-args
   git checkout -B fix/harden-exe-lookup-and-process-args FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print 0d03a08e0d9037908a6623dad8fa44507b79d72a
   git log --format='%an <%ae>%n%cn <%ce>%n%B' master..HEAD
   ```

3. Sign both commits without changing them (`git rebase --exec 'git commit --amend --no-edit -S' master`, author dates kept), then check the tree again: it must still be `0d03a08e0d9037908a6623dad8fa44507b79d72a`. The PR's current commit is signed too.
4. Push once:

   ```
   git push --force-with-lease=fix/harden-exe-lookup-and-process-args:0c6ed98ba6d4843985590d9adb4cc488d253dadc origin HEAD:fix/harden-exe-lookup-and-process-args
   ```

5. Publish the proof folder `proof-for-publish/Whonix__Whonix-Installer__5__rework/` from the lane dir and put the permalink of its README where `body.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5256022fb145694cdb628bc66ccd83538d168134/proofs/Whonix__Whonix-Installer__5__rework/README.md`.
6. Replace the PR body with `body.md`. The title stays. No reply is owed to anyone (no reviews or comments on the PR).
7. The held issue-edit for #4 (`RESUBMIT-V3-ISSUES-other-5-Whonix-Installer-4`) links the old proof folder `Whonix__Whonix-Installer__5`, which describes the old commit `0c6ed98`. Its stock-side lines still hold (this lane saw the same on `master`); when that item is re-judged, it may point at `Whonix__Whonix-Installer__5__rework` instead.

## Checks already done on this branch

- `style-check --kind commit-msg --repo Whonix/Whonix-Installer` on both commits: 0 failures, 0 warnings (INFO only).
- `style-check --kind shape --git . --base master`: 0 failures, 0 warnings (the checker counts no Pascal lines; the real size is 21+/28-).
- CI steps of the repository (`test.sh`, `build-dummy.sh`, ShellCheck) in `debian:stable` with the workflow's packages, on each commit: pass. Linux `--ws=nogui` build of each commit: compiles, same compiler messages as `master`.
- Council: plan (round 1), patch (round 2) and shape (round 3, ship) by GPT 6.3 Astra; body round by the council under item `RESUBMIT-V3-Whonix-Whonix-Installer-PR-5-body`; every point answered in each round's RESPONSES.md.
- End to end on Windows 11 with nested VT-x, installers built from `master` and from this tree with the official Whonix LXQt payloads: master with stand-ins (both run elevated), this branch with stand-ins (none runs, VirtualBox, both VMs and Whonix-Starter installed), Gateway start, and the Hyper-V disable option (proof folder). The VM and its disk are deleted.
