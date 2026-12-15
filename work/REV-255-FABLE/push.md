# Push procedure for the QubesOS/qubes-core-admin-linux#255 revision (lane REV-255-FABLE)

No fixed wait: push once this item has passed the judge's checks.

- PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/255
- State read on 2026-12-15T10:22Z (anonymous API): head faycalbaklouti:fix/dracut-lvm-system-devices = 696df560a7300ecc67446715da8faf8e235d60e2,
  one commit on f2120f69f8fa906698d994c68880c48a2ee87ddd; one comment (marmarek, 2026-12-13T20:45:39Z), no review; assignee marmarek.
  `main` is now 2532b67d2b53c8fd70f602c180edbab4c949d0a2: one commit ahead of f2120f69, in vmupdate/ only, and it merges with this
  commit without a conflict.
- Revision: ONE commit that replaces 696df560 (the push is a force-push with a lease):
  e725f8333e7b2a3f1fd77c417260a69b5ffb1278 "dracut: use an LVM devices file in the initramfs"
  - tree: f35a6e23e7554513029fef6bdf44459b9eaecf7e (the tree of both shape rounds, council rounds 5 and 11; it must be unchanged after signing)
  - parent: f2120f69f8fa906698d994c68880c48a2ee87ddd (the parent of 696df560 too; don't rebase, a rebase gives another tree than the
    one that was tested and reviewed)
  - author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no Co-authored-by trailer
  - bundle: /srv/qubes-lab/runs/completion-20261212/REV-255-FABLE/rev255-fable.bundle (refs/heads/fix/dracut-lvm-system-devices = e725f833; needs main f2120f69)
  - patch, for reading: /srv/qubes-lab/runs/completion-20261212/REV-255-FABLE/0001-dracut-use-an-LVM-devices-file-in-the-initramfs.patch
- Council record: /srv/qubes-lab/runs/completion-20261212/COUNCIL/REV-255-FABLE/ (rounds and RESPONSES.md),
  plan /srv/qubes-lab/runs/completion-20261212/REV-255-FABLE/PLAN.md, summary /srv/qubes-lab/runs/completion-20261212/REV-255-FABLE/SUMMARY.md.
- Proof folder to publish first: /srv/qubes-lab/runs/completion-20261212/REV-255-FABLE/proof-for-publish/QubesOS__qubes-core-admin-linux__255-no-hostonly/
- The queue item names the files for resubmit_apply.py (kind pr-revision: body_file, title_file, reply_file, branch,
  base, head_commit, tree_hash and this one bundle). That tool does steps 2 to 4 in one run and keeps the commit's
  parent, author, date and message. Step 1, the placeholder and step 5 stay with the judge.

Before anything: read the PR again (head, comments, reviews). If the head isn't 696df560, or anyone wrote
after 2026-12-13T20:45:39Z, stop and judge the texts again; the maintainer's latest word wins.

1. Publish the proof folder and note the permalink of its README.md:

    python3 /tmp/opencode/completion-20261212/publish_and_push.py \
        --src /srv/qubes-lab/runs/completion-20261212/REV-255-FABLE/proof-for-publish/QubesOS__qubes-core-admin-linux__255-no-hostonly \
        --name QubesOS__qubes-core-admin-linux__255-no-hostonly \
        --row "| QubesOS/qubes-core-admin-linux#255 | package installed in dom0 of Qubes OS 4.3.2 (KVM): hostonly initramfs, no-hostonly initramfs of the unified image, unified image under UEFI, second disk with an unencrypted qubes_dom0 VG | 4.3.26 and reverted boot the second disk's root, the commit boots dom0; 18 of 18 dom0 runs and 26 of 26 direct boots as expected | LINK |" \
        --msg "proofs: add the end-to-end record for the QubesOS/qubes-core-admin-linux#255 revision"

   LINK is a Markdown link with the text README.md that points at QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md.

2. Sign and push, in a clone of faycalbaklouti/qubes-core-admin-linux with fix/dracut-lvm-system-devices at 696df560:

    git fetch /srv/qubes-lab/runs/completion-20261212/REV-255-FABLE/rev255-fable.bundle fix/dracut-lvm-system-devices:rev255-fable
    git checkout rev255-fable
    test "$(git rev-parse HEAD)" = e725f8333e7b2a3f1fd77c417260a69b5ffb1278
    test "$(git rev-parse 'HEAD^{tree}')" = f35a6e23e7554513029fef6bdf44459b9eaecf7e
    test "$(git rev-parse HEAD~1)" = f2120f69f8fa906698d994c68880c48a2ee87ddd
    git log -1 --format='%an <%ae> | %cn <%ce> | %G?'
    test "$(git log -1 --format=%B | grep -ci co-authored)" = 0
    GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com \
        git commit --amend --no-edit -S'C639016166787AC6'
    test "$(git rev-parse 'HEAD^{tree}')" = f35a6e23e7554513029fef6bdf44459b9eaecf7e
    git log -1 --format='%an <%ae> | %cn <%ce> | %G? | %s'
    git push --force-with-lease=fix/dracut-lvm-system-devices:696df560a7300ecc67446715da8faf8e235d60e2 \
        origin HEAD:fix/dracut-lvm-system-devices

3. Edit the PR in place: the title to pr-title.txt, the body to pr-body.md with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/da82577fa12362fecd5dca24744dbca2d5114b70/proofs/QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md replaced by the README
   permalink from step 1 (the placeholder occurs once; replace it in the file before the body is judged, so the
   judged bytes are the posted ones). The suffix stays [sec:mid], the same as QubesOS/qubes-issues#11407.
4. Post reply.md as one comment on the PR.
5. Look at the pipeline on the pushed head afterwards (status `continuous-integration/pullrequest`; it took about
   9 minutes for 696df560 and passed there and on main, see logs/35-ci-state-of-pr-head.txt). The commit touches
   no file that the lint and test jobs read. If a job fails, compare it with main; a failure caused by this commit
   goes back to this lane. `policy/qubesos/maintainer-tag` stays pending until the maintainer tags; that is normal.
6. Log each action with log_action.sh.

The texts were judged by the council exactly as they are in this folder (the last round of each is named in
SUMMARY.md). A change by the judge needs one more council round (qubes-submission-council).
