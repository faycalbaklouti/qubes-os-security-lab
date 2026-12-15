# ZFS storage pool: twelve checks of how dom0 treats qube volumes

dom0 kept the ignore flags on every ZFS volume of a qube in twelve checks of the first lab. Ten checks used the default configuration, and rows 7 and 11 each changed one setting. dom0 made no links under `/dev/disk` for these volumes, assembled no array, registered no Btrfs device and added nothing to `qvm-block`. A separate test covered `zpool import` run by hand, which is the one new security finding of this audit and has [its own record](../QubesOS__qubes-issues__zpool-import-qube-volumes/README.md).

Status: no finding of its own. The verdicts are on the [audit page](../../docs/audits/exp-u49-2026-12-14.md).

These are the first lab's runs on 14 December 2026. The verification also narrowed three claims about `zpool import`, and two checks were not conclusive.

## Checks that held

| # | What the qube volume held, or what was done | Seen in dom0 | Log |
|---|---|---|---|
| 1 | a new qube on the ZFS pool, before and after its first start | the private volume carries the ignore flags before the start, and both volumes after it | [08][l1], lines 578, 663 and 666 |
| 2 | an LVM header with a volume group named like dom0's | the flags stay, and `pvs` lists only dom0's physical volume | [09][l2], case 1, lines 58 to 60 |
| 3 | a RAID superblock on one volume, and on the other a Btrfs filesystem with the UUID of one mounted in dom0 | `/proc/mdstat` shows no array, the Btrfs device list is unchanged, and `findfs` still resolves the UUID to the file in dom0 | [09][l2], case 2, lines 154, 208 to 213 and 244 |
| 4 | a partition table with 16 partitions | no partition devices appear, and forcing a re-read fails with `Invalid argument` | [09][l2], case 3, line 293 |
| 5 | ZFS pools on both volumes, with no import run in dom0 | the flags stay, libblkid has no cache file, and nothing is mounted | [09][l2], case 4a |
| 6 | shutdown of the qube | the volatile volume is gone. The private volume stays and is ignored | [09][l2], case 6 |
| 7 | snapshot devices, made visible by setting `snapdev=visible` by hand | the helper answers `1` for each, and the flags are set | [10][l3], step 2 |
| 8 | `qvm-clone` | the clone's volume carries the flags | [10][l3], step 3 |
| 9 | `qvm-volume revert` | refused while a clone of an older snapshot existed, with `clones of previous snapshots exist`. A later run reverted the volume, and it stayed ignored | [10][l3], line 298, and [10b][l4], step 4 |
| 10 | `qvm-backup` | the private volume stays ignored, and no extra volume is left | [10b][l4], step 5 |
| 11 | a volatile volume with the `ephemeral` encryption, which is a setting of the pool | the encrypted device carries the ignore flag of device-mapper devices | [10b][l4], step 6, lines 22 and 23 |
| 12 | a reboot of dom0 with four halted qubes that hold LVM, RAID, Btrfs and ZFS data | all four volumes ignored, only dom0's pool imported, and no libblkid cache file | [12b][l5], lines 61 to 114 |

The ignore flags are the udev properties `DM_UDEV_DISABLE_DISK_RULES_FLAG` and `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG`. A rule sets them when the helper answers `1`. With them set, udev makes no links under `/dev/disk` and runs no filesystem probe, and Qubes doesn't add the device to `qvm-block`. If an entry was made earlier, while the flags were missing, it stays, as the forced failure in [the helper record](../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/README.md#forced-failure) shows. [07](logs/07-inspect-rules.log) prints the rules as installed.

The checks don't count their own reads. The helper that recorded each step read the first bytes of each volume, and it ran two LVM commands with the devices file switched off. That is why `dd` and the two LVM commands appear among the openers in the audit records of row 1 ([08][l1], lines 731 to 738). The rows of the LVM record use the same switch.

After the backup of row 10, an empty dataset `zp/qubes/.exported/zp_qubes_tst-att_private` remained below `.exported` ([10b][l4], the dataset list of step 5). That is [QubesOS/qubes-issues#9855](https://github.com/QubesOS/qubes-issues/issues/9855), which has its own record: [proofs/QubesOS__qubes-core-admin__zfs-remove-empty-parent](../QubesOS__qubes-core-admin__zfs-remove-empty-parent/README.md).

### Read in the source, not run

| Point | Where |
|---|---|
| The ZFS storage driver runs `zfs`, `zpool` and `dd` with argument lists and never through a shell. Its methods check that a dataset lies inside the container of the pool | `qubes/storage/zfs.py` in qubes-core-admin, `main` at `54618967` |
| The driver has no code for the native encryption of ZFS | the same file |
| The installer offers no ZFS layout | qubes-anaconda-addon at `d19b7de` has no mention of ZFS |
| Qubes OS packages OpenZFS without patches, and the build checks the signature of the upstream tarball | `zfs.spec.in` and `.qubesbuilder` in qubes-zfs at `b6b27b0` |

### Claims about `zpool import` that were narrowed

The audit first described three more effects of `zpool import`. The verification kept the finding and narrowed these three.

1. "The import also happens at boot, through `zfs-import-scan.service`." The run typed the command of that unit and the command of the mount unit by hand. That imported the pool of a halted qube and mounted its filesystems, which is the same as the user running the import ([10][l3], step 1). The unit itself is disabled by the package preset, and the boot of row 12 imported only dom0's pool.
2. "A qube can block the import of a pool." A pool named `extpool` on a loop device was exported, and a qube volume held a pool of the same name. The import of that name then failed with `more than one matching pool` and the hint `import by numeric ID instead` ([09][l2], case 5b-1, line 602). This stops one command, and the message names the way around it. Only the first lab ran it.
3. "The pool of a running qube is listed like that of a halted one." In this lab the pool on a running qube's private volume was not listed, and it was listed after shutdown ([09][l2], cases 4b and 6). The reason was not looked for. A pool on the volatile volume was listed while the qube ran.

In case 4c, `zpool import -aN` stops with `cannot import 'zp': pool already exists`, because the qube named its pool like dom0's pool ([09][l2], line 547).

### Not conclusive

Two checks looked at a pool that copies the identity of another one. Each gave a harmless result once, and the runs don't show why.

- Case 5a: the private volume of a running qube holds a pool with the name and GUID of dom0's imported pool. `zpool import` doesn't list it. OpenZFS skips pools that are already imported, but in this lab the pool on the same volume wasn't listed in case 4b either, with another name and GUID.
- Case 5b-2: a qube volume holds a pool with the name and GUID of an exported pool on a loop device. `zpool import extpool` imported the pool from the loop device, and a file in it had the content of the real pool. That was one run.

The renaming tool is not published: it gave a pool image another name and GUID. The two cases are not offered as results, so nothing here needs it.

## Setup

| | |
|---|---|
| System | Qubes OS 4.3.2 in a KVM virtual machine, with the default LVM layout and KSM on at the host |
| dom0 | kernel 6.18.66-2.qubes.fc41 from `qubes-dom0-security-testing`, running from [06][l6] on, Xen 4.19.6-7, `qubes-core-dom0` 4.3.53-1, `qubes-core-dom0-linux` 4.3.26-1, `systemd-udev` 256.17-1, `lvm2` 2.03.25-4, `util-linux` 2.40.4-1 ([00][l7], [02][l8]) |
| ZFS | `zfs` and `zfs-dkms` 2.4.4-1.fc41 from `qubes-dom0-current`. Version 2.4.5-1 was in `qubes-dom0-current-testing` and was not installed ([01b][l9], [02][l8], [06][l6]) |
| Pool | `zp` on a second virtual disk, with the storage pool for qubes under `zp/qubes` |

The qube writes prepared images to its own private and volatile volumes, as root, from inside. The images were made in dom0 with the normal tools of each format, such as `pvcreate` and `mkfs.btrfs`, and handed to the qube over qrexec.

After each step, a helper script printed the state of dom0: the udev properties, the device links, `qvm-block`, LVM, RAID, Btrfs, the libblkid cache and the ZFS mounts. A second helper set kernel audit watches on the ZFS volumes and on the probing tools, and listed who opened or ran them. Neither helper is published. The first switches off the LVM devices file for two commands, and the second changes the audit rules of dom0.

Nothing in this folder depends on timing or memory accounting.

## Notes on the raw logs

- The lines that start with `bytes:` come from a buffered read in dom0 and can lag behind what the qube wrote. In case 1 that line shows no LVM header on a volume where `pvs` finds one a moment later. No statement here rests on those lines.
- Only the first summary of audit records is used here, the one in `08-create-qube-and-baseline.log`. The later summaries undercount. The kernel files an event under the key of the first watch on a path, and each later step counts only its own key. Case 2 reports `records: 0` although the check itself read both volumes.
- The cases that switch the devices file off for single LVM commands belong to [the LVM record](../QubesOS__qubes-issues__lvm-devices-file-zfs-zvols/README.md).
- Step 7 of `10b-revert-backup-props.log` belongs to [the record of the container properties](../QubesOS__qubes-core-admin__zfs-pool-container-properties/README.md).
- A progress line of `qvm-backup` in `10b-revert-backup-props.log` contains carriage returns, and viewers differ in how they number the lines after it. Citations of that log after that point name the step.
- `12-prep-reboot.log` ends with a failed import from the cache file, `invalid or corrupt cache file contents` in line 41. `12c-import-and-prep-reboot.log` repeats the import with an explicit search directory.
- `09-plant-hostile-payloads.log` has one Python traceback. It comes from the unpublished renaming tool, called with two names of different length, and the log then shows the call with names of equal length.

## Not covered

- Real hardware.
- ZFS 2.4.5 at run time.
- Fuzzing of the code that reads pools and labels.
- The native encryption of ZFS, a dom0 with its root on ZFS, and `zfs-dracut`.
- A dataset that inherits the pool flag from its parent.

## Names in these files

| In these files | What it is |
|---|---|
| `tst-att`, `tst-lvm`, `tst-md`, `tst-btrfs`, `tst-clone` | test qubes on the ZFS pool |
| `tstguestpool`, `alt_guestvg`, `tstp4` and similar | pools, volume groups and labels that the qube wrote |
| `EXPTSTZDISK` | the serial of the second virtual disk, which holds `zp` |
| `/root/exp-tst` | the working directory in dom0 |
| `ZFS-AUDIT` | the audit, in progress lines |
| `90-local-lab.rules` | a small udev rule file of the lab image |
| `q1-lab`, `lab-q2`, `lab-q3`, `lab-qub4`, `lab-qb5`, `lab-qb6` | six qubes of other work that the lab image contained |

The first line of each log names the run, the boot, the kernel, the environment and the KSM state of the host.

Two internal prefixes became `tst` and `alt`. Those names and the six qube names kept the length of the old ones, so the columns stay aligned. In the first line of each log, the name of the environment was shortened. Nothing else in the logs is changed. The host that ran the virtual machine also wrote logs. They are not here, because they carry its name.

## Files

- [00-baseline.log](logs/00-baseline.log): the starting state
- [01b-net-and-list-zfs.log](logs/01b-net-and-list-zfs.log) and [02-check-updates.log](logs/02-check-updates.log): the package repositories
- [06-setup-zpool.log](logs/06-setup-zpool.log): the pool setup
- [07-inspect-rules.log](logs/07-inspect-rules.log): the installed udev rules and ZFS units
- [08-create-qube-and-baseline.log](logs/08-create-qube-and-baseline.log): the first qube
- [09-plant-hostile-payloads.log](logs/09-plant-hostile-payloads.log): the prepared images
- [10-lifecycle-and-snapdev.log](logs/10-lifecycle-and-snapdev.log): the scan commands typed by hand, snapshots, clone and the refused revert
- [10b-revert-backup-props.log](logs/10b-revert-backup-props.log): revert, backup, encryption and the container cases
- [12-prep-reboot.log](logs/12-prep-reboot.log) and [12b-post-reboot-1.log](logs/12b-post-reboot-1.log): the reboot
- [12c-import-and-prep-reboot.log](logs/12c-import-and-prep-reboot.log): the re-import
- [00-baseline.sh](scripts/00-baseline.sh) and [07-inspect-rules.sh](scripts/07-inspect-rules.sh): two scripts that only print state

The scripts that changed dom0 are not published. They set up the pool and the qubes, made and wrote the test images, ran the lifecycle steps and rebooted dom0. The images and the renaming tool are not published either. Each log starts with the headings of its run, which name the steps. Other records of this audit link to these logs instead of keeping copies.

[l1]: logs/08-create-qube-and-baseline.log
[l2]: logs/09-plant-hostile-payloads.log
[l3]: logs/10-lifecycle-and-snapdev.log
[l4]: logs/10b-revert-backup-props.log
[l5]: logs/12b-post-reboot-1.log
[l6]: logs/06-setup-zpool.log
[l7]: logs/00-baseline.log
[l8]: logs/02-check-updates.log
[l9]: logs/01b-net-and-list-zfs.log

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
