# Two hardening notes: blkid scans on file-backed pools, and package keys after an upgrade

This is an independent check of two audit notes, made on 13 December 2026. A full libblkid scan in dom0 opened each volume of a running qube once, on a Btrfs install, and cached what the qube wrote there. The package keys in dom0 after an upgrade from R4.2 differ from those of a fresh R4.3.2 install. Neither check shows a security impact, and neither was meant for an upstream report.

All runs were in Qubes OS installs running nested under KVM. KSM was on at the host ([`15-host-ksm.txt`](15-host-ksm.txt)), and no result here is a timing or memory figure. Nothing was posted upstream by this check.

## 1. blkid and qube volumes on a Btrfs install

Qubes keeps the udev of dom0 from probing qube volumes. On a Btrfs install the volumes of a running qube are loop devices in dom0, and anything in dom0 that makes libblkid scan all block devices still reads them.

This was measured on a fresh R4.3.2 install on Btrfs, in the state of the ISO (`util-linux-2.40.4-1`, `dracut-103-4`), with one qube running. The qube had made a Btrfs filesystem on its own `/dev/xvdc`, with the label and UUID of the root filesystem of dom0. The opens of its three loop devices were counted with inotify while one command at a time ran in dom0 ([`u25vb-vb11.txt`](u25vb-vb11.txt)). The last column counts the loop entries in the blkid cache, `/run/blkid/blkid.tab`, after each command:

| Command in dom0 | Opens of the qube's volumes | Loop entries in the cache |
|---|---|---|
| nothing for 5 seconds (control) | 0 | 0 |
| `dd` from one of the volumes (control) | 1 | 0 |
| three `blkid` calls with a device argument, as the audit listed for dracut | 0 | 0 |
| `dracut --force` to a scratch file | 0 | 0 |
| `grub2-mkconfig` to a scratch file | 0 | 0 |
| `kernel-install add` for the running kernel | 0 | 0 |
| plain `blkid` | 1 per volume | 3 |
| the three `blkid` calls again | 0 | 3 |
| `dracut --force` again | 1, of the volume with the copied label and UUID | 3 |
| `kernel-install add` again | 1, of the same volume | 3 |
| `blkid -U` and `findfs` for the root UUID of dom0 | 0, and both answer the device of dom0 | 3 |
| `blkid -U` for a UUID that no device has | 1 per volume | 3 |
| `findfs` for a UUID that no device has | 1, of the root volume of the qube | 3 |

A full scan is plain `blkid`, or `blkid -U` with a UUID that no device has. After one, the cache held three loop entries: the private volume of the qube, the volume with the copied label and UUID, and a kernel modules image. With the entry of the copied label and UUID in the cache, `dracut --force` and `kernel-install add` each opened that one volume once. Lookups for the root of dom0 kept answering the device of dom0, and `/dev/disk/by-uuid` pointed to it. Nothing was mounted or assembled from the data of the qube.

The note of the audit said that a dom0 kernel update makes blkid open the volumes of every running qube (17 blkid runs, 323 opens). That was not reproduced. With an empty cache, dracut, grub2-mkconfig and kernel-install opened none of the volumes, and with a filled cache, one. A whole kernel package install was not run here, only these steps of it. The audit counted with audit watches during a real `rpm -ivh` of a kernel package, and this check counted with inotify during single steps.

## 2. Package keys after an upgrade from R4.2

The output of `rpm -qa 'gpg-pubkey*'` in dom0:

| Key | Fresh R4.3.2 install | Upgraded from R4.2.4 |
|---|---|---|
| Qubes OS Release 4.3 Signing Key | yes | yes |
| Qubes OS Release 4.3 Unstable Signing Key | yes | yes |
| Qubes OS Release 4.3 Community Templates Signing Key | yes | no |
| Qubes OS Devel Host Packages Signing Key | yes | no |
| Fedora 41 | yes | yes |
| Qubes OS Release 4.2 Signing Key | no | yes |
| Qubes OS Release 4.2 Unstable Signing Key | no | yes |
| Qubes OS Release 4.2 Community Templates Signing Key | no | yes |
| Fedora 37 | no | yes |

The fresh list is in [`u25vb-vb08.txt`](u25vb-vb08.txt) part E. The upgraded lists are the same in both upgrade runs, one with the official `qubes-dist-upgrade-4.2.5-1` and one with a patched build. They are in [`u25vu-a1-post-reboot.txt`](u25vu-a1-post-reboot.txt) part 4 and [`u25vu-a2-post-reboot.txt`](u25vu-a2-post-reboot.txt) part 2.

Only the key lists were checked, not whether an old key can still be used for anything. A later issue about the keys of fresh installs, [QubesOS/qubes-issues#11404](https://github.com/QubesOS/qubes-issues/issues/11404), was closed as completed on 16 December 2026.

## Notes on the raw logs

- [`u25vb-vb09.txt`](u25vb-vb09.txt) part 2 is an earlier run of the same count. Its first two `blkid` lines show 8 and 2 opens per volume. They most likely came from LVM cleanup commands that were run by hand in dom0 at that moment, because the counter sees opens by any process. [`u25vb-vb11.txt`](u25vb-vb11.txt) repeats the run with nothing else going on and counts 0 there.
- [`u25vb-vb07.txt`](u25vb-vb07.txt) part 2 and [`u25vb-vb08.txt`](u25vb-vb08.txt) part C tried to count with audit watches. The counts there are empty or zero even for plain `blkid`, so that method did not work and those numbers mean nothing. The cache contents and the UUID lookups in `u25vb-vb08.txt` part C are valid.
- [`u25vb-vb03b.txt`](u25vb-vb03b.txt) part 2 is the first look at the copied UUID. Its plain `blkid` call is labelled as what dracut runs. That label is wrong, because dracut passes a device.
- The other parts of these logs belong to other checks made in the same lab.

## Files

| File | What it holds |
|---|---|
| [`u25vb-vb11.txt`](u25vb-vb11.txt) | the blkid counts of section 1 |
| [`u25vb-vb09.txt`](u25vb-vb09.txt) | an earlier run of the same count |
| [`u25vb-vb08.txt`](u25vb-vb08.txt) | the fresh key list (part E), the cache contents and the UUID lookups (part C) |
| [`u25vb-vb07.txt`](u25vb-vb07.txt) | an attempt to count with audit watches |
| [`u25vb-vb03b.txt`](u25vb-vb03b.txt) | the first look at the copied UUID |
| [`u25vu-a1-post-reboot.txt`](u25vu-a1-post-reboot.txt) | the key list after the upgrade with the official package |
| [`u25vu-a2-post-reboot.txt`](u25vu-a2-post-reboot.txt) | the key list after the upgrade with a patched build |
| [`15-host-ksm.txt`](15-host-ksm.txt) | the KSM state of the host |
| [`scripts/`](scripts/) | the scripts |

Models used: tests by Claude Fable 5.2 and Gemini 4 Neon, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
