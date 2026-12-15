# PLAN: dom0 `zpool import` reads ZFS pools that qubes wrote to their volumes

Author: anthropic/claude-opus-5-5 (refusal fallback; claude-fable-5-2 declined this turn), 14 Dec 2026. Evidence and code excerpts: CONTEXT.md.

## Problem

With ZFS installed in dom0 (opt-in), `zpool import` without `-d` lets libblkid probe every block device and then reads ZFS labels from each candidate in `zpool_open_func()`, qube volumes included (LVs of halted and running qubes, zvols of a ZFS storage pool). A compromised qube that writes a pool into its private volume gets that pool's config passed to the dom0 kernel by a plain `zpool import`, and `zpool import -a` imports and mounts it where the qube chose: over `/usr/local/bin` in the verified run, so the dom0 user's next `qvm-ls` ran the qube's script.

## Deliverables

1. Issue on QubesOS/qubes-issues ("Bug report (Markdown template)", Bug type, `[sec:mid]`): security grounds first, the steps, the decisive lines, the workaround, a pointer to the PR.
2. PR on QubesOS/qubes-zfs (option A), one commit, with a three-arm proof on a 4.3.2 dom0 running the 2.4.5-1 packages.

## Options for the fix

A. qubes-zfs carries one patch to OpenZFS: `zpool_open_func()` (`lib/libzutil/os/linux/zutil_import_os.c`) skips block devices whose udev properties have `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` or `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1`. Qubes' own udev rules set these on every qube volume: loop and xvd devices, LVs named `vm-*`, zvols of a qvm pool (fail-closed), encrypted volatile `*@crypt`. Spec: `Patch0:` and `%patch -P0 -p1`.
   + One place: every candidate goes through `zpool_open_func()` (the libblkid list, the `-d`/`-s` directory scans, paths read from labels), next to the existing `should_skip_dev()` check. No second copy of the policy: it reads the marking dom0 already keeps. libudev is already linked (`HAVE_LIBUDEV`).
   - First downstream patch in a repo that has only packaged upstream so far; it needs a rebase on OpenZFS updates (identical file in 2.4.4 and 2.4.5; master moved this check into `zpool_dev_probe_ok()`).
   - It also applies to an explicit `-d`. Pools on loop devices or on LVs named `vm-*` can't be imported in dom0 any more; Qubes' rules treat both as qube volumes.
   - libblkid still reads the first sectors of every device during the default scan, as `blkid` and `lsblk -f` do. The patch stops the ZFS label parsing, the kernel tryimport and the mount.
A'. Same patch shape with a device-path allow-list, as marmarek did for LVM in QSB-078 (qubes-lvm2 `2a17e61`: accept LUKS, nvme, sd, md; reject the rest).
   + Allow-list. - A second copy of the device policy; the LVM list broke legitimate setups twice (`8fd2d2a`, "broke legitimate uses", Fixes #7344; `436f434`, loop partitions) until the devices file replaced it (`1775316`).
B. qubes-core-admin-linux sets `ZPOOL_IMPORT_PATH=/dev/disk/by-id:/dev/disk/by-partuuid` through profile.d, a sudoers `env_keep` and a zfs-import-scan drop-in (the finder's patch).
   - Four places, and any environment without them (cron, salt, `env -i`) still scans everything. `ZPOOL_IMPORT_PATH` also drives short-name lookup in `zpool create/add/attach/replace` (`zfs_resolve_shortname()`), so `zpool create tank sdb` stops working: a behaviour change beyond the bug.
C. Issue only, with the design left to the maintainers (the verifier's proposal). - Maintainers ask for an issue together with its PR (ben, 12 Dec; "making a PR for every issue opened").
D. The same check upstream in `zpool_dev_probe_ok()`. + Its long-term home. - Not a substitute: users stay exposed until a release, and upstream documents scanning every device. A separate follow-up, not this lane.

## Maintainers' preference, with evidence

- marmarek fixed the LVM version in the packaging repo of the upstream tool, as a patched default (qubes-lvm2 `2a17e61`, "Scan only devices that are not controlled by any VM."). That points to A or A'.
- Which devices qubes control is already recorded by the udev rules in qubes-core-admin-linux (#118, merged by marmarek: "If we cannot determine if a zvol is a Qubes volume, assume it is a Qubes volume"). A reads that record; A' copies it.
- marmarek on our #255: "for the signed UKI build the no-hostonly mode should also be fully functional". A fix that holds only in some environments (B) would read as temporary; A covers every caller of libzfs.
- qubes-zfs guide: keep deltas small and leave `version`/`rel` alone, so one patch file and two spec lines.

Choice: A, as issue plus PR. If the council finds the design must be left to the maintainers: C, with A described in the issue.

## Kind and priority

`sec:mid`: code execution in dom0 behind an ordinary admin command (`zpool import -a`, for example for a backup disk). Not high: ZFS in dom0 is opt-in and nothing happens until the user imports pools. The issue and the PR carry the same tag.

## Proof plan

Built as shipped: rpmbuild of the qubes-zfs spec plus the patch in a Fedora 41 container, from the zfs-2.4.5 tarball checked against `zfs-key.asc`. Lab: Qubes OS 4.3.2 dom0, nested, KSM on at the host. Arms: Qubes' 2.4.5-1 from current-testing, the PR build, the PR with the patch reverted (same build method), then the repository packages restored (`rpm -V` clean). Scenario in each arm: a halted qube on the default LVM pool, a running qube (`-snap` LV), a qube on a ZFS pool (zvol) and a qube with an encrypted volatile volume, each holding a pool it wrote; `zpool import`, `zpool import -a`, `-d /dev` and `-s`. Must keep working: exported pools on a whole disk and on a LUKS mapping are listed and imported by default; import from the cache file; a qube on the ZFS pool starts and stops; `zpool status` and `zfs list`.
