# FACTS: QubesOS/qubes-core-admin-linux#255, for the PR body

Written by Claude Opus 5.5 after the plan round, from the final diff (commit 42fdf2290ee5, tree f35a6e23, unchanged since 15 Dec) and the published proof page. Kind `[sec:mid]`. Title unchanged: `dracut: use an LVM devices file in the initramfs [sec:mid]`. The commit message (below) already says what and why; start from it.

Place: V = visible text, T = the bold "Testing and verification" fold (three to five plain sentences), F = a plain fold below it with the decisive lines, P = proof page only, X = leave out.

## Commit message (unchanged)

    dracut: use an LVM devices file in the initramfs

    dom0 can boot from an unencrypted qubes_dom0 VG on another disk
    instead of its own. Such a VG can be created by a qube with write
    access to that disk, or by another OS. LVM activates the VG while the
    initramfs waits for the passphrase. The system on the other disk then
    runs as dom0, with dom0's LUKS container unlocked. The devices file,
    /etc/lvm/devices/system.devices, limits LVM to dom0's own PVs, but
    dracut doesn't copy it into the initramfs.

    Copy the devices file, when there is one, into hostonly images. The
    signed UKI uses a no-hostonly image, which can't include one host's
    devices file. For no-hostonly images, add a cmdline hook that creates
    the file at boot from the LUKS devices named on the kernel command
    line. LVM in a no-hostonly image then uses only those devices, so dom0
    will no longer boot if its root LV needs any other PV. If the command
    line names no LUKS devices, the hook writes no file and LVM scans as
    before.

    Fixes QubesOS/qubes-issues#11407

## Facts

| # | Fact | Place |
|---|---|---|
| 1 | Security grounds, first, with the attacker named by role ("a malicious qube"): a malicious qube that can write to a second internal disk can make dom0 boot that disk's system instead of its own. It writes an unencrypted volume group named `qubes_dom0` there; LVM in dom0's initramfs activates it while the initramfs waits for the passphrase, and after the user unlocks the real disk, the system on the second disk runs as dom0 with dom0's LUKS container open. Another OS on that disk can do the same. | V, first sentences |
| 2 | Precondition: a second internal disk that a qube (or another OS) can write to is in the machine at the next boot. A default install doesn't give a qube such a disk. | V, one clause |
| 3 | What was shown: on Qubes OS 4.3.2 in a KVM virtual machine, dom0 booted the second disk's root filesystem with the stock package. The second disk was prepared on the KVM host, not in a qube, so the qube's part was not run. | V: one clause saying exactly that dom0 booted the second disk's system on Qubes OS 4.3.2 (do not write that the attack was shown); the KVM host detail in T |
| 4 | Cause: the LVM devices file `/etc/lvm/devices/system.devices` limits LVM to dom0's own PVs on the running system, but dracut doesn't copy it into the initramfs. Without it, LVM in the initramfs can activate a volume group on the second disk. | V |
| 5 | Change, hostonly: a hostonly initramfs gets a copy of the devices file as it is at build time, when the file exists. An existing install gets it with the next kernel update or `dracut -f`. | V (the first sentence); the second in T or V as one clause |
| 6 | Change, no-hostonly: a no-hostonly initramfs, as used in the signed UKI, can't carry one host's devices file. A cmdline hook writes the file at boot from the LUKS devices named on the kernel command line (`rd.luks.uuid=` on a default install, also `rd.luks.name=` and the forms without `rd.`). Without LUKS options on the command line, the hook writes nothing and LVM scans as before. | V |
| 7 | Limitation that changes the merge decision: with LUKS devices on the command line, LVM in a no-hostonly initramfs uses only those devices, so dom0 no longer boots if its root LV needs any other PV, for example an unencrypted PV in the root volume group. A hostonly initramfs still boots such a layout. | V |
| 8 | Open question for the maintainer, asked in the thread on 15 Dec and not answered yet: are the LUKS devices enough for the signed UKI, or should the hook also read an explicit list of devices from the kernel command line? | V, one sentence at the end if the text needs something from the review; else X (it is in the thread) |
| 9 | Where it ran and before/after, in one or two sentences: the package built from this commit on top of `release4.3` (4.3.26), the stock 4.3.26 package and a build with the commit reverted were each installed in dom0 of Qubes OS 4.3.2 in a KVM virtual machine, with a second disk holding an unencrypted `qubes_dom0` volume group prepared on the KVM host. Stock and reverted booted the second disk's root from the hostonly initramfs and from the no-hostonly initramfs of the UKI through GRUB (stock also from the unsigned UKI in the UEFI shell); this commit booted dom0's own disk in all three. | T |
| 10 | Normal use, one sentence: with the commit, dom0 booted normally without the second disk, started a qube and a qube on a second LVM pool, and direct boots with other layouts (LUKS1, two LUKS devices, Btrfs on LUKS, an unencrypted disk) found their own root. | T |
| 11 | The limitation was observed: a root LV on the unencrypted PV of a volume group that also has a LUKS PV boots with 4.3.26 and finds no root within 200 seconds with this commit. | F only (fact 7 already states it) |
| 12 | Not tested, one sentence: a signed UKI with Secure Boot, GRUB chainloading the UKI, real hardware, md or partition PVs, an install from an ISO; and the UKI build requires only `qubes-core-dom0-linux >= 4.2.15-1`, so nothing forces a UKI rebuild with this package yet. | T |
| 13 | Proof page with all logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/da82577fa12362fecd5dca24744dbca2d5114b70/proofs/QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md | T, last sentence |
| 14 | CI commands of the repository (black, pylint, mypy, the tests) pass on the commit, as on its base. | X (on the proof page) |
| 15 | The testing fold holds three to five sentences in all (facts 9, 10, 12, 13). | layout |
| 16 | `Fixes QubesOS/qubes-issues#11407` | the last line of the text, below all folds |
| 17 | The disclosure sentence is added by the lane after the writer: do not write one. | X |

Leave out (X): how the bug was found, the PR's history and earlier designs (an explicit device-list option, the first hostonly-only version), council rounds, the lab's host names, kernel and package versions beyond Qubes OS 4.3.2 and 4.3.26, KSM, the 18 and 26 counts unless the fold needs them, `rd.hostonly=0`, the boot notices LVM prints.

## Decisive lines (verbatim; for F)

From `logs/dom0-runs/lab-summary.txt` (one line per boot of the test dom0; "second disk: 1" means the second disk was attached; SECOND_DISK_ROOT means the root filesystem came from the second disk, DOM0_UP means dom0 came up from its own disk):

    U1-noho-stock | second disk: 1 | ramdisk bytes: 239802985 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
    U2-noho-patched | second disk: 1 | ramdisk bytes: 239803389 | expected: DOM0_UP | got: DOM0_UP | as-expected
    U3-noho-reverted | second disk: 1 | ramdisk bytes: 239802985 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
    H1-hostonly-stock | second disk: 1 | ramdisk bytes: 38957355 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
    H2-hostonly-patched | second disk: 1 | ramdisk bytes: 38960507 | expected: DOM0_UP | got: DOM0_UP | as-expected
    H3-hostonly-reverted | second disk: 1 | ramdisk bytes: 38957355 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
    E1-uefi-uki-stock | second disk: 1 | UEFI, unified image 56eade947ad0 | expected: SECOND_DISK_ROOT | got: SECOND_DISK_ROOT | as-expected
    E2-uefi-uki-patched | second disk: 1 | UEFI, unified image 922e2c2337e8 | expected: DOM0_UP | got: DOM0_UP | as-expected
    R1-hostonly-patched-pool2 | second disk: 1 | ramdisk bytes: 38960507 | expected: DOM0_UP | got: DOM0_UP | as-expected
    R2-noho-patched-pool2 | second disk: 1 | ramdisk bytes: 239803389 | expected: DOM0_UP | got: DOM0_UP | as-expected
    R3-noho-patched-no-second-disk | second disk: 0 | ramdisk bytes: 239803389 | expected: DOM0_UP | got: DOM0_UP | as-expected

From `logs/dom0-runs/lab-U1-noho-stock.txt` (stock, no-hostonly initramfs: the root LV comes from the second disk, `sdb`):

    [   29.041469] TEST-INIT: dm-0 is qubes_dom0-root (LVM-83rl6aY38zdOq19UgEsleRzLPyleVgRXLcjagS0xzOentiX3KE7gqq5VbXRya3EQ) on sdb

From `logs/dom0-runs/lab-U2-noho-patched.txt` (this commit, same initramfs kind: the hook ran, and the root is on dom0's LUKS device):

    [    5.056495] localhost dracut-cmdline[273]: Limiting LVM to the LUKS devices named on the kernel command line.
    /dev/mapper/qubes_dom0-root 252:4   ext4
        │  └─luks-40b2c296-9944-486c-b67c-261fef8c126e (252:0)

From `logs/dom0-runs/lab-dom0.txt` (qubes started after the patched boots):

    QUBE_OK work 6.18.64-1.qubes.fc41.x86_64
    QUBE_OK work-pool2 6.18.64-1.qubes.fc41.x86_64

From `logs/direct-boots/boots-summary.txt` (the limitation, a root LV on an unencrypted PV of a mixed volume group):

    L1-noho-patched-mixed-vg | noho-patched | rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7 | disks/mixed-luks.qcow2 disks/mixed-plain.qcow2 | expected: NO ROOT | got: NO ROOT within 200 s | as-expected
    L1b-noho-stock-mixed-vg | noho-stock | rd.luks.uuid=luks-c3d0a33b-7159-4200-a522-4572996039e7 | disks/mixed-luks.qcow2 disks/mixed-plain.qcow2 | expected: a root LV on an unencrypted PV of a mixed VG | got: a root LV on an unencrypted PV of a mixed VG | as-expected

From `logs/checks/30-ci-checks.txt`:

    ======================== 45 passed, 2 warnings in 0.51s ========================
