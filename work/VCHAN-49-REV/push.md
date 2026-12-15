# Push procedure for the QubesOS/qubes-core-vchan-xen#49 revision (lane VCHAN-49-REV)

Re-read PR #49 (body, comments, reviews, CI) and QubesOS/qubes-issues#9717 live before acting; a newer maintainer comment wins over this file. State checked on 14 Dec 2026 around 12:00 UTC: #49 open, no comments, no reviews, `mergeable_state: dirty` (conflicts with main after #48), last pipeline on the old head green; #9717 last comment is ours (12 Dec 07:08 UTC); upstream main still `866285adb878`. `not_before` is empty because no maintainer reviewed #49.

- PR: https://github.com/QubesOS/qubes-core-vchan-xen/pull/49 (title stays `vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs [bug:low]`)
- Head before the revision: `faycalbaklouti:fix/evtchn-status-peer-check-9717` = `505731685e9f4b78f219ebf16dfa7b433c9ebbbc`
- Revised single commit: `aa5f0b995a500e71bbca8b0e97816d30bfe5c960` on upstream `main` `866285adb87896e3e25d97c5865e3fef1ec73689`
  - Bundle: `/srv/qubes-lab/runs/completion-20261212/VCHAN-49-REV/qubes-core-vchan-xen-49-rebased.bundle` (sha256 `87d171a9b1abbae54356a3e207c3891024725f6fcff00e6f450ae04db284a9d0`; `refs/heads/fix/evtchn-status-peer-check-9717` = `aa5f0b9...`, `refs/heads/upstream-main` = `866285a...`)
  - Patch: `/srv/qubes-lab/runs/completion-20261212/VCHAN-49-REV/0001-vchan-use-IOCTL_EVTCHN_STATUS-for-peer-checks-in-VMs.patch`
  - Tree: `704a43ed811b252cc4f20a131aaf523795635ff2` (must stay unchanged after signing; this is the tree the proof tested)
  - Author and committer: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no co-author trailer
- Proof folder: `/srv/qubes-lab/runs/completion-20261212/VCHAN-49-REV/proof-for-publish/QubesOS__qubes-core-vchan-xen__49-rebase-866285a/` (60 files, 9 PNG screenshots for LFS)
- PR body: `/srv/qubes-lab/runs/completion-20261212/VCHAN-49-REV/pr-body.md` (replace every `<TRACKER_SHA>` with the tracker commit printed by the publish step)
- Reply: none planned. No maintainer asked anything, and the body says what the revision is.

1. Publish the proof folder and capture `TRACKER_SHA`:

    python3 /tmp/opencode/completion-20261212/publish_and_push.py \
      --src /srv/qubes-lab/runs/completion-20261212/VCHAN-49-REV/proof-for-publish/QubesOS__qubes-core-vchan-xen__49-rebase-866285a \
      --name QubesOS__qubes-core-vchan-xen__49-rebase-866285a \
      --row "| QubesOS/qubes-core-vchan-xen#49 | on top of #48 (866285a): RPMs from main, the branch and the revert in dom0 and a template, Qubes OS 4.3.2 nested | qube with restricted privcmd boots only with the branch; dom0 unchanged | [README.md](QubesOS__qubes-core-vchan-xen__49-rebase-866285a/README.md) |" \
      --msg "proofs: add the end-to-end record for QubesOS/qubes-core-vchan-xen#49 on top of #48"

2. Sign and force-push with lease in a clone of `faycalbaklouti/qubes-core-vchan-xen`:

    git fetch /srv/qubes-lab/runs/completion-20261212/VCHAN-49-REV/qubes-core-vchan-xen-49-rebased.bundle fix/evtchn-status-peer-check-9717:v49-rebased
    git checkout v49-rebased
    git commit --amend --no-edit -S'C639016166787AC6'
    test "$(git rev-parse 'HEAD^{tree}')" = 704a43ed811b252cc4f20a131aaf523795635ff2
    test "$(git rev-parse HEAD^)" = 866285adb87896e3e25d97c5865e3fef1ec73689
    git log -1 --format='%an <%ae> | %cn <%ce> | %G?'
    git push --force-with-lease=fix/evtchn-status-peer-check-9717:505731685e9f4b78f219ebf16dfa7b433c9ebbbc \
      origin HEAD:fix/evtchn-status-peer-check-9717

3. Replace the PR #49 body in place with `pr-body.md` (after filling `<TRACKER_SHA>`; check that the body stays under 65,536 characters, it is 58,827 with the placeholder). Do not comment on #49, do not comment on #48, and do not resend the kernel patches. Log every action with `log_action.sh`.

4. After the push, check that CI starts on the new head and that GitHub no longer reports a conflict.
