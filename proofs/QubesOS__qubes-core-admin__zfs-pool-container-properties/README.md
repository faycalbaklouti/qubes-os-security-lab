# The ZFS storage driver keeps the mount point of a dataset it adopts

The ZFS storage driver accepts a dataset that already exists as the container of a new pool, and it doesn't reset all of that dataset's properties. The command is `qvm-pool add <POOL_NAME> zfs -o container=<DATASET>`. In the first lab, a dataset with a mount point stayed mounted in dom0, together with the test qube's empty child dataset. The driver also left `volmode=full` on a dataset that already carried the pool flag. With that setting, the kernel makes partition devices for qube volumes. None of this lets a qube reach dom0 by itself, because an administrator has to prepare the dataset that way first.

Status: `bug:low`, kept in this tracker. The verdict is on the [audit page](../../docs/audits/exp-u49-2026-12-14.md). The verifier compared the logs with the source of the driver without repeating the tests.

## Result

| Case | Seen | How it was checked | Log |
|---|---|---|---|
| a new container, created by the driver | `mountpoint=none`, `volmode=dev` and the pool flag set | run | [06-setup-zpool.log][l1], lines 116 to 119 |
| an existing dataset without the pool flag | the driver set the flag and `volmode=dev` on it | run | [10b-revert-backup-props.log][l2], step 7a |
| an existing dataset with a mount point | the mount point stayed. The dataset and the test qube's child dataset were mounted in dom0, read and write, while the dataset had the flag and `volmode=dev` | run | [10c-pool-edge-cases.log](logs/10c-pool-edge-cases.log), step 7a, lines 2 to 12 |
| an existing dataset that has the pool flag and `volmode=full` | `volmode` stayed `full` | run | [10b-revert-backup-props.log][l2], step 7b |
| `snapdev` | the driver never sets it. With `snapdev=visible` set on the pool by hand, each snapshot of a qube volume appeared as a device in dom0 | source, and a run with the property set by hand | [10-lifecycle-and-snapdev.log][l3], step 2 |
| the pool option `snap_on_start_forensics` | `init_volume()` takes it from the configuration of the volume and falls back to `False`, so the pool's own value is not used | source only | |
| `destroy()` on a container at the root of a ZFS pool | it resets `volmode` and the pool flag while volumes remain | source only | |

The pool flag is the ZFS property `org.qubes-os:part-of-qvm-pool`. The udev rule in dom0 ignores a ZFS volume when that flag is set.

The mounted datasets of the third row are empty filesystems that dom0 created. The qube's volume is a separate ZFS volume below them, and it is not mounted. The snapshot devices of the fifth row kept the pool flag, and udev ignored them.

With `volmode=full`, the helper answers "not a qube volume" for partitions 1 to 9 of a qube volume, and dom0 probes them. That run is test 11A in [the helper record](../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/README.md#what-the-first-lab-adds).

## The two points from the source

Both are in the driver file `qubes/storage/zfs.py`, read on the main branch of qubes-core-admin at commit `54618967`. The same functions are unchanged on the release branch for 4.3 and in the installed version 4.3.53.

- `init_volume()` passes `cfg.get("snap_on_start_forensics", False)` to the new volume, in line 608. Here `cfg` is the configuration of the volume, so the pool's own value for that option is not used.
- `destroy()` handles a container at the root of a ZFS pool separately, in lines 685 to 731. It keeps the child datasets unless a constant in the module says otherwise, and then it resets `volmode` and the pool flag in any case.

Two runs in [10c-pool-edge-cases.log](logs/10c-pool-edge-cases.log) touch these points without showing them. `qvm-pool remove` kept both properties on a root pool with a leftover volume (step 7c, lines 13 to 30). Removing a pool only drops it from the configuration and doesn't call `destroy()`. And `qvm-pool set` refused the option with `Setting option snap_on_start_forensics is not supported for pool zfs-pool` (step 7d, line 86). The open pull request [QubesOS/qubes-core-admin#881](https://github.com/QubesOS/qubes-core-admin/pull/881) adds that option to `qvm-pool set`.

## Fix state

As of 15 December 2026, the audit had not submitted a fix upstream. The first lab tested an unreviewed prototype of a driver change, which is not published. The logs of that run are in [the helper record](../QubesOS__qubes-core-admin-linux__zvol-helper-fail-open/README.md#what-the-first-lab-adds). The maintainers would have to decide how the driver treats a property that an administrator set on purpose, such as a mount point.

## Setup

First lab: Qubes OS 4.3.2 in a KVM virtual machine, with KSM on at the host. dom0 had `qubes-core-dom0` 4.3.53-1.fc41 and `zfs` 2.4.4-1.fc41. The pool for qubes is `zp/qubes` on a second virtual disk. The cases above use separate datasets in the same pool, and step 7c uses a pool on a loop device. Nothing here depends on timing or memory accounting.

## Notes on the raw logs

- In `10b-revert-backup-props.log`, the heading of step 7b says "inheriting". The dataset had the flag set on itself, as the word `local` on its flag line shows.
- Step 7c of that log stops with `out of space`. `10c-pool-edge-cases.log` repeats it on a larger pool. Its heading says that the properties were "stripped", and the lines below it show them kept.
- `10b-revert-backup-props.log` is cited by step, because a progress line in it contains carriage returns, and viewers differ in how they number the lines after it.

## Not covered

- A dataset that inherits the pool flag from its parent. The source covers that case, and no run did.
- A run of the shipped `destroy()`.
- A reviewed fix. The first lab tested only an unreviewed prototype.
- Real hardware, and ZFS 2.4.5.

## Names in these files

The first lab's names are listed in [the isolation record](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/README.md#names-in-these-files). Nothing else in the logs is changed.

## Files

- [`10c-pool-edge-cases.log`](logs/10c-pool-edge-cases.log): the repeat of step 7 on a larger pool

The other logs cited here are in [the isolation record](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/README.md):

- `06-setup-zpool.log`
- `10-lifecycle-and-snapdev.log`
- `10b-revert-backup-props.log`

The scripts are not published, because they created the datasets and pools in dom0.

[l1]: ../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/06-setup-zpool.log
[l2]: ../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10b-revert-backup-props.log
[l3]: ../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10-lifecycle-and-snapdev.log

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
