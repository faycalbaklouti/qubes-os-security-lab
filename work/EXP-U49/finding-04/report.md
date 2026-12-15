# EXP-U49-04 (Tracker Note): `qubes/storage/zfs.py` container isolation property gaps, `snap_on_start_forensics` pool default, and root-pool `destroy()`

`qubes/storage/zfs.py` (`qubes-core-dom0-4.3.53-1.fc41`, identical in these sections on `release4.3` `d092db8bd99f` and `main` `54618967645f`) has four container and pool property handling bugs:

1. Pre-existing container inheriting `org.qubes-os:part-of-qvm-pool=true` skips `volmode=dev` (`ZFSPool.__init_container`, `zfs.py:614-635`): if the container dataset already exists and evaluates `org.qubes-os:part-of-qvm-pool` to `"true"` (local or inherited), `__init_container()` returns without checking `volmode`. If `volmode` is `full` (default), every qube volume created in that pool exposes guest partition nodes `/dev/zdXp1..p15` in dom0 (which under stock `zvol_is_qubes_volume` then triggered `EXP-U49-01` dom0 probing on `p1..p9`).
2. Pre-existing container without `org.qubes-os:part-of-qvm-pool=true` skips `mountpoint=none` (`zfs.py:624-635`): when an administrator creates a ZFS pool or dataset first (`zpool create tank ...` or `zfs create tank/qubes`) and then registers it (`qvm-pool add zfs-pool zfs -o container=tank/qubes`), `__init_container()` sets `org.qubes-os:part-of-qvm-pool=true` and `volmode=dev` but omits `mountpoint=none`. As a result, every VM parent dataset `tank/qubes/<vm>` inherits a live dom0 mountpoint and is mounted into dom0 at `/<mountpoint>/<vm>`.
3. `snapdev=hidden` is never enforced on the container (`zfs.py:624-653`): if the parent zpool has `snapdev=visible`, every Qubes revision and clean snapshot (`@qubes:before-start:*`, `@qubes-clean-*`) creates an extra read-only `/dev/zd*` block device in dom0 `/proc/partitions`, multiplying exposure to `zpool import` and non-devicesfile `lvm` scans.
4. `ZFSPool.init_volume()` ignores the pool-level `snap_on_start_forensics` option (`zfs.py:608`): `init_volume()` passes `cfg.get("snap_on_start_forensics", False)` instead of `cfg.get("snap_on_start_forensics", self.snap_on_start_forensics)`, so `qvm-pool add ... -o snap_on_start_forensics=True` has no effect on volumes. (Related upstream PR `QubesOS/qubes-core-admin#881` adds `qvm-pool set` API support for `snap_on_start_forensics` but does not address container properties.)
5. `ZFSPool.destroy()` on a root pool strips `volmode=dev` and `org.qubes-os:part-of-qvm-pool` while leaving child datasets intact (`zfs.py:686-731`): because `DESTROY_ROOT_POOLS = False` by default, `destroy()` on a root zpool container keeps child datasets/zvols in place and immediately runs `zfs inherit volmode` and `zfs inherit org.qubes-os:part-of-qvm-pool`, removing both partition suppression and udev ignore flags from any remaining zvols. (Live verification confirmed that `qvm-pool remove` calls `app.remove_pool()` without invoking `pool.destroy()`, so this path affects direct callers of `ZFSPool.destroy()` rather than `qvm-pool remove`.)

Per the 14 Dec non-security rule and the `qubes-devel` steer, these code-analysis/hardening bugs are recorded as `tracker-only` with a verified patch (`patch/0003-storage-zfs-enforce-container-isolation-properties-and-forensics-default.patch`), not queued for upstream PR submission.

## Before and after live verification (`10b-revert-backup-props.log`, `10c-pool-edge-cases.log`, `13-verify-patches-and-regression.log`)

Before fix (`10c-pool-edge-cases.log`, `10b-revert-backup-props.log`):
- `zp/prepool` created with `mountpoint=/tmp/u49-prepool-mnt`: after `qvm-pool add` and `qvm-create u49-prevm`, `findmnt -t zfs` showed both `/tmp/u49-prepool-mnt` and `/tmp/u49-prepool-mnt/u49-prevm` mounted `rw` in dom0.
- `zp/preinh` created with `org.qubes-os:part-of-qvm-pool=true` and `volmode=full`: after `qvm-pool add`, `volmode` remained `full`.
- `pool.snap_on_start_forensics=True` produced `volume.snap_on_start_forensics=False`.

After fix (`13-verify-patches-and-regression.log`):
- Both `zp/prepool-after` and `zp/preinh-after` converged to `mountpoint=none`, `volmode=dev`, `snapdev=hidden`, and `org.qubes-os:part-of-qvm-pool=true`.
- `pool.snap_on_start_forensics=True` propagated `volume.snap_on_start_forensics=True`.
- `ZFSPool.destroy()` on root pool `zproot_after` preserved `volmode=dev` and `org.qubes-os:part-of-qvm-pool=true` while `zproot_after/childvol` existed, and reverted them cleanly once empty.
