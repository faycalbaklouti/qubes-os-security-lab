# zpool import in dom0 imports and mounts a ZFS pool that a qube wrote to its own volume

Qubes OS 4.3.2. When ZFS is installed in dom0, `zpool import` run without `-d` looks for pools on every block device, including the volumes of qubes, whether the qube runs or not. A qube that writes a ZFS pool image to its private volume gets that pool loaded by the dom0 kernel on a plain `zpool import` listing, and imported and mounted at the paths it chose on `zpool import -a`. With a dataset mounted over `/usr/local/bin`, the next command the dom0 user types runs the qube's code.

## Environment

Nested Qubes OS 4.3.2 lab in KVM (KSM on at the host; nothing here depends on timing or memory). dom0 updated from current plus security-testing on 14 Dec 2026, then `qubes-dom0-update zfs zfs-dkms`:

| Package | Version |
|---|---|
| kernel (dom0) | 6.18.66-2.qubes.fc41 |
| xen-hypervisor | 4.19.6-7.fc41 |
| qubes-core-dom0 | 4.3.53-1.fc41 |
| qubes-core-dom0-linux | 4.3.26-1.fc41 |
| zfs, zfs-dkms, libzfs7 | 2.4.4-1.fc41 (qubes-dom0-current) |
| util-linux (libblkid) | 2.40.4-1.fc41 |

Qubes are named by role: `untrusted-zfs` is on a ZFS storage pool, `untrusted-lvm` on the default LVM pool (`vm-pool`), and `test-vm` is the qube of the step-by-step reproducer. Lab-specific names in the logs and scripts were replaced consistently (for example the lab name in each header line is `nested-lab`).

## Results

| Run | Qube's volume | `zpool import` (list) | `zpool import -a` |
|---|---|---|---|
| `logs/08-f02-import.log` | halted qube on a ZFS pool (`/dev/zd16`) | lists the qube's pool; the dom0 kernel loads it (`spa_tryimport: importing ...`, `spa_load(..., config untrusted)`) | imports it next to the external pool and mounts it over `/usr/local/bin`; the dom0 user's `qvm-ls` prints the qube's marker |
| `logs/08b-f02-lvm.log` | qube on the default LVM pool, running and halted | lists the qube's pool on `qubes_dom0-vm--...--private--snap` (running) and `qubes_dom0-vm--...--private` (halted; the LV stays active) | not run here (same import code as the row above) |
| `logs/10-issue-repro.log` | `test-vm` on the default LVM pool, halted; the steps of the issue, typed as the dom0 user with `sudo` | lists pool `evil` on the qube's LV | mounts `evil/bin` over `/usr/local/bin`; `qvm-ls` prints `this qvm-ls comes from test-vm` |
| workaround, `logs/08-f02-import.log` part C and `logs/10-issue-repro.log` | same | `zpool import -d /dev/disk/by-id` lists only the external pool, or nothing | `zpool import -d /dev/disk/by-id -a` imports only the external pool |

Qube volumes have no `/dev/disk/by-id` links (`logs/09a-byid.log`: 0 links to qube LVs or zvols), which is why `-d /dev/disk/by-id` works.

The boot path is not affected: `zfs-import-cache.service` imported only the host pools in every boot (`logs/07-after-boot-*.log`), and `zfs-import-scan.service` is disabled by the ZFS preset.

## Cause

Without `-d` or `ZPOOL_IMPORT_PATH`, `zpool import` calls `zpool_find_import_blkid()` (OpenZFS 2.4.4 `lib/libzutil/os/linux/zutil_import_os.c`), which runs `blkid_probe_all_new()` over every device in `/proc/partitions` and keeps those with `TYPE="zfs_member"`. The udev flags that Qubes sets on qube volumes (`DM_UDEV_DISABLE_DISK_RULES_FLAG`, `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG`) play no part in that scan. Each candidate is then passed to the kernel module (`ZFS_IOC_POOL_TRYIMPORT`, `spa_tryimport()`), so even the listing makes the dom0 kernel parse the qube's pool. `zpool import` also opens the device paths written in the pool's labels, which the qube controls (an earlier run of the reproducer that left the image file in dom0 picked up that file through the label path: `logs/10-issue-repro-try2-confounded-label-path.log`; the final run deletes it first).

## Not covered

- Real hardware (the behaviour is in user-space scanning and doesn't depend on it), other ZFS versions, and `zfs-import-scan.service` at boot.
- No fix was built or tested. Options are a default search path for dom0 (for example `ZPOOL_IMPORT_PATH` set by the qubes-zfs package, which also has to reach `sudo` and systemd units), or an OpenZFS change so that the blkid scan skips devices that udev marks as ignored.
- A qube's pool with the same name as an exported host pool can also make `zpool import <name>` fail with "more than one matching pool"; that was reported by an earlier pass of this audit and is not claimed here.

## Files

- `logs/`: raw logs, each with host, boot_id and kernel in its first line.
- `scripts/`: the scripts that produced them (`08-f02-import.sh`, `08b-f02-lvm.sh`, `10-issue-repro.sh`, `09a-byid.sh`, `05-plant.sh` for the payloads, `04-setup.sh` for the pool and qubes).
