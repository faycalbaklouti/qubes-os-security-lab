# Push procedure for the QubesOS/qubes-core-admin-linux#255 revision (lane REV-255-UKI)

Not before 2026-12-14T20:46Z (rule 7e: one day after marmarek's comment of 2026-12-13T20:45:39Z,
https://github.com/QubesOS/qubes-core-admin-linux/pull/255#issuecomment-7680047822).

- PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/255
- Head read by REV-255-UKI at 2026-12-14T04:0xZ: faycalbaklouti:fix/dracut-lvm-system-devices =
  696df560a7300ecc67446715da8faf8e235d60e2 (one commit on main f2120f69). Thread then: marmarek's comment only, no reviews.
- Revision: one NEW commit on top of 696df560, so the push is a fast-forward (no force needed):
  7f5491d4135798337f46cd3dc3ddb3ede84544d9 "dracut: let a no-hostonly initramfs take the LVM devices from cmdline"
  - tree: ef5f7d510a6849d93bc11f5256a7c54cdbbc53c7 (must be unchanged after signing)
  - author and committer: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned;
    trailer Co-authored-by: sisyphus-dev-ai (as on 696df560)
  - bundle: /srv/qubes-lab/runs/completion-20261212/REV-255-UKI/planned/rev255-uki.bundle (refs/heads/fix/dracut-lvm-system-devices = 7f5491d4; requires 696df560)
  - patch: /srv/qubes-lab/runs/completion-20261212/REV-255-UKI/planned/0002-dracut-let-a-no-hostonly-initramfs-take-the-LVM-devices.patch
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c1f4a9e97283b7e9cc4133bd7c507c0edddedc1/proofs/QubesOS__qubes-core-admin-linux__255-uki/README.md

Commands, in a clone of faycalbaklouti/qubes-core-admin-linux with fix/dracut-lvm-system-devices at 696df560:

    git fetch /srv/qubes-lab/runs/completion-20261212/REV-255-UKI/planned/rev255-uki.bundle fix/dracut-lvm-system-devices:rev255-uki
    git checkout rev255-uki
    git log --format='%H %an | %cn | %G? | %s' -2
    git commit --amend --no-edit -S'C639016166787AC6'
    test "$(git rev-parse 'HEAD^{tree}')" = ef5f7d510a6849d93bc11f5256a7c54cdbbc53c7
    test "$(git rev-parse HEAD~1)" = 696df560a7300ecc67446715da8faf8e235d60e2
    git log -1 --format='%an <%ae> | %cn <%ce> | %G?'
    git push --force-with-lease=fix/dracut-lvm-system-devices:696df560a7300ecc67446715da8faf8e235d60e2 \
        origin HEAD:fix/dracut-lvm-system-devices

Then, in this order: re-read the PR (head, comments, reviews); edit the title to pr-title.txt (the priority judge
confirms the suffix; the first judgement was [sec:mid]) and the body to pr-body.md in place; post reply-255.md as one
comment; log each action with log_action.sh. If anyone commented after 2026-12-13T20:45:39Z, re-judge the texts first.
