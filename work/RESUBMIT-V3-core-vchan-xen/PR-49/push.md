# Push procedure: QubesOS/qubes-core-vchan-xen#49 revision (lane RESUBMIT-V3-core-vchan-xen)

Shape round 4 (granted by the orchestrator, openai/gpt-6.3-astra) said ship on tree
`4871cd114c07bf424dde0f75be859510c9688324` (PR-49/SHAPE.md). Push only that tree; the hold is
released by the orchestrator.

Re-read #49 (body, comments, reviews, CI) and QubesOS/qubes-issues#9717 live first; a newer
maintainer comment wins over this file. State read on 16 Dec around 02:40 UTC from the snapshot
(01:58Z): #49 open, head `505731685e9f`, no comments, no reviews, conflicting with main after #48.

- Branch `faycalbaklouti:fix/evtchn-status-peer-check-9717`, base `main` (`866285adb878`).
- Final commit `9abc46f9a024aa7e8c4c1c36f234dda0063e8d56`, tree
  `4871cd114c07bf424dde0f75be859510c9688324`, parent `866285adb87896e3e25d97c5865e3fef1ec73689`,
  author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`,
  unsigned, no trailers.
- Bundle: `PR-49/qubes-core-vchan-xen-49-rv3.bundle` (refs `fix/evtchn-status-peer-check-9717`,
  `upstream-main`), sha256 `767976161d402bb815fcebeca3095d283e0c38f5644cf625c14b072eac79b274`.
- Proof folder: `proof-for-publish/QubesOS__qubes-core-vchan-xen__49-rev-866285a/` (58 files,
  text only, no LFS). Replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7d871b99611713fef1c313792f144dd10ae5f3a4/proofs/QubesOS__qubes-core-vchan-xen__49-rev-866285a/README.md in `PR-49/body.md` with its README permalink.
- Title unchanged: `vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs [bug:low]`. No reply:
  nobody asked for the change.

1. Publish the proof folder (publish_and_push.py, as for other proofs) and note the permalink.
2. In a clone of faycalbaklouti/qubes-core-vchan-xen:

       git fetch <bundle> fix/evtchn-status-peer-check-9717:v49-rv3
       git checkout v49-rv3
       git commit --amend --no-edit -S'C639016166787AC6'
       test "$(git rev-parse 'HEAD^{tree}')" = 4871cd114c07bf424dde0f75be859510c9688324
       test "$(git rev-parse HEAD^)" = 866285adb87896e3e25d97c5865e3fef1ec73689
       git push --force-with-lease=fix/evtchn-status-peer-check-9717:505731685e9f4b78f219ebf16dfa7b433c9ebbbc \
         origin HEAD:fix/evtchn-status-peer-check-9717

3. Replace the #49 body in place with `PR-49/body.md` (https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7d871b99611713fef1c313792f144dd10ae5f3a4/proofs/QubesOS__qubes-core-vchan-xen__49-rev-866285a/README.md filled). No comment on #49 or #48.
4. Check that CI starts on the new head and the conflict is gone.

This item replaces the held `VCHAN-49-revision` (VCHAN-49-REV, tree 704a43ed811b): don't push both.
