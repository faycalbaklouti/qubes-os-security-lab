# Two hardening notes: blkid scans on file-backed pools, and package keys after an upgrade

Independent check of two audit notes, 13 Dec 2026. Neither shows a security impact, and neither is meant for an upstream report. All runs were in nested Qubes labs (KVM, KSM on at the host, `15-host-ksm.txt`). Nothing was posted upstream by this check.

## 1. blkid and qube volumes on a Btrfs install

Qubes keeps dom0's udev from probing qube volumes. On a Btrfs install each qube volume is a loop device, and anything in dom0 that makes libblkid scan all block devices still reads them.

Measured on a fresh R4.3.2 install on Btrfs (ISO state, `util-linux-2.40.4-1`, `dracut-103-4`) with one qube running. The qube had made a Btrfs filesystem on its own `/dev/xvdc` with the label and UUID of dom0's root filesystem. Opens of its three loop devices were counted with inotify while one command at a time ran in dom0 (`u25vb-vb11.txt`):

| Command in dom0 | Opens of the qube's volumes | Loop entries in `/run/blkid/blkid.tab` afterwards |
|---|---|---|
| nothing for 5 seconds (control) | 0 | 0 |
| `dd` from one of the volumes (control) | 1 | 0 |
| three `blkid` calls with a device argument, as the audit listed for dracut | 0 | 0 |
| `dracut --force` to a scratch file | 0 | 0 |
| `grub2-mkconfig` to a scratch file | 0 | 0 |
| `kernel-install add` for the running kernel | 0 | 0 |
| plain `blkid` | 1 per volume | 3: the qube's private volume, its copy of dom0's root, and a kernel modules image |
| the three `blkid` calls again | 0 | 3 |
| `dracut --force` again | 1, of the volume with the copied label and UUID | 3 |
| `kernel-install add` again | 1, of the same volume | 3 |
| `blkid -U` and `findfs` for dom0's root UUID | 0, and both answer dom0's device | 3 |
| `blkid -U` for a UUID that no device has | 1 per volume | 3 |
| `findfs` for a UUID that no device has | 1, of the qube's root volume | 3 |

A full scan, that is plain `blkid` or `blkid -U` with a UUID that no device has, reads every qube volume once and caches what the qube wrote there. Once the cache holds an entry with dom0's own label and UUID, dracut and kernel-install read that one volume again on each run. Lookups for dom0's root kept answering dom0's device, `/dev/disk/by-uuid` pointed to it, and nothing was mounted or assembled from the qube's data.

The audit's note said a dom0 kernel update makes blkid open every running qube's volume (17 blkid runs, 323 opens). That was not reproduced. With an empty cache, dracut, grub2-mkconfig and kernel-install opened none of the volumes; with a filled cache, one. A whole kernel package install was not run here, only these steps of it. The audit counted with audit watches during a real `rpm -ivh` of a kernel package; this check counted with inotify during single steps.

## 2. Package keys after an upgrade from R4.2

`rpm -qa 'gpg-pubkey*'` in dom0:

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

The fresh list is in `u25vb-vb08.txt` part E. The upgraded lists are the same in both upgrade runs, one with the official `qubes-dist-upgrade-4.2.5-1` and one with a patched build: `u25vu-a1-post-reboot.txt` part 4 and `u25vu-a2-post-reboot.txt` part 2.

Only the key lists were checked. Whether one of the old keys can be used for anything was not tested.

## Notes on the raw logs

- `u25vb-vb09.txt` part 2 is an earlier run of the same count. Its first two `blkid` lines show 8 and 2 opens per volume. They most likely came from LVM cleanup commands that were run by hand in dom0 at that moment; the counter sees opens by any process. `u25vb-vb11.txt` repeats the run with nothing else going on and counts 0 there.
- `u25vb-vb07.txt` part 2 and `u25vb-vb08.txt` part C tried to count with audit watches. The counts there are empty or zero even for plain `blkid`, so that method did not work and those numbers mean nothing. The cache contents and the UUID lookups in `u25vb-vb08.txt` part C are valid.
- `u25vb-vb03b.txt` part 2 is the first look at the copied UUID. Its plain `blkid` call is labelled as what dracut runs; that label is wrong, dracut passes a device.
- The other parts of these logs belong to other checks made in the same lab.

## Files

- `u25vb-vb11.txt`, `u25vb-vb09.txt`, `u25vb-vb08.txt`, `u25vb-vb07.txt`, `u25vb-vb03b.txt`
- `u25vu-a1-post-reboot.txt`, `u25vu-a2-post-reboot.txt`, `15-host-ksm.txt`
- Scripts: `scripts/`
