# EXP-U2-02: Dom0 `lvm2` Lacks `global_filter` Against Untrusted VM Loop, Zvol, and Ephemeral Volatile Crypt Devices When `system.devices` Is Absent

## Summary

Dom0 `/etc/lvm/lvm.conf` ships with `global_filter = ["a|.*|"]`. Whenever `/etc/lvm/devices/system.devices` is absent (default on Btrfs `file-reflink` Qubes OS 4.3 installations, pre-devicesfile upgraded installations, and image deployments such as `perf3bm`), dom0 `lvm` commands scan untrusted guest-writable `/dev/loop*`, `/dev/zd*`, and `/dev/mapper/{*@crypt,vm-volatile-*}` block devices as `root` in dom0. Ignored Qubes DM/zvol VM volumes also omit `ENV{UDISKS_IGNORE}="1"` in udev rules, leaving `HintIgnore: false` in dom0's running `udisks2.service`.

## Environment & Affected Versions

- Shipped Qubes OS 4.3.2 (`perf3bm`, `boot_id: ef0697c8-6fe4-404b-a5cb-a2e10a927de9`; `e2e1-dom0`, `boot_id: c9003412-a75d-4e74-b4a9-3f31cef0422d`):
  - `qubes-core-dom0-linux-4.3.26-1.fc41.x86_64` (`qubes-core-admin-linux` `release4.3` `261db2e`, `main` `27643ac`)
  - `lvm2-2.03.25-4.fc41.x86_64`
  - `udisks2-2.10.2-1.fc41.x86_64` (`udisks2.service` active and running in dom0)
- Affected configurations:
  - Standard Anaconda LVM installations (`e2e1-dom0`) create `/etc/lvm/devices/system.devices` (`use_devicesfile=1`) and use `scan_lvs=0`, which protects default `lvm_thin` LVs there.
  - Standard **Btrfs (`file-reflink`) Qubes OS 4.3 installations** have no LVM VG at install time, so `/etc/lvm/devices/system.devices` does not exist; `qubes-core-dom0` still installs `lvm2` and `qubes.storage.lvm` runs `lvm lvs` at module import (`lvm.py:339`) while running AppVMs' disks exist as `/dev/loopN` in dom0.
  - Pre-devicesfile upgraded LVM hosts or image-deployed bare-metal hosts without `system.devices` (verified live on `perf3bm`, where `/etc/lvm/devices/` has no `system.devices`) whenever any qube uses `ephemeral_volatile=True` (`CRYPT-PLAIN-*` DM devices are not `LVM-*` and are not skipped by `scan_lvs=0`), `varlibqubes` (`file`), `file-reflink`, or `zfs`.

## Root Cause & Cross-Boundary Impact

1. `scan_lvs=0` in `lvm2` only skips DM devices whose `DM_UUID` starts with `LVM-`. It does not skip `/dev/loop[0-9]+` (`file-reflink`/`file`), `/dev/zd[0-9]+` (`zfs`), `/dev/mapper/snapshot-*` / `origin-*` (`file`), or `/dev/mapper/*@crypt` / `vm-volatile-*` (`CRYPT-PLAIN-*` ephemeral encrypted volatile volumes).
2. When `/etc/lvm/devices/system.devices` is absent, `lvm2` falls back to `global_filter` (`["a|.*|"]`), opening those guest-writable block devices as `root` in dom0 to parse LVM2 PV labels and VG metadata in C. With `allow_changes_with_duplicate_pvs=0` (verified in `lvmconfig --type full devices`), duplicate PV UUIDs or conflicting VG metadata on an LVM host without `system.devices` can also block `lvcreate`/`lvremove` across `qubes_dom0`.
3. `00-qubes-ignore-devices.rules`, `11-qubes-ignore-zvol-devices.rules`, and `12-qubes-ignore-lvm-devices.rules` set `DM_UDEV_DISABLE_DISK_RULES_FLAG="1"` (preventing `blkid` probing) but do not set `UDISKS_IGNORE="1"`, whereas `99-qubes-block.rules` only sets `UDISKS_IGNORE="1"` on `MAJOR=="7"` (`loop*`) and `xvd*`. Live `udisksctl dump` on `perf3bm` confirmed every `qubes_dom0-vm--*` device is exported on dom0 D-Bus with `HintIgnore: false`.

## Fix

- Add `/usr/lib/qubes/qubes-lvm-filter-setup` (invoked from `core-dom0-linux.spec.in` `%post` when no custom uncommented `global_filter` is configured) to set:
  `global_filter = [ "r|^/dev/mapper/.*@crypt$|", "r|^/dev/mapper/vm-volatile-|", "r|^/dev/mapper/(snapshot|origin)-|", "r|^/dev/loop[0-9]+|", "r|^/dev/zd[0-9]+|", "r|^/dev/xvd[a-z]+|", "a|.*|" ]`
- Set `ENV{UDISKS_IGNORE}="1"` on ignored VM block devices in `00-qubes-ignore-devices.rules` (resetting to `"0"` for exported non-VM loop files), `11-qubes-ignore-zvol-devices.rules`, and `12-qubes-ignore-lvm-devices.rules`.

## Verification (Evidence Tier: Read-Only Bare-Metal Config Inspection + Real `lvmconfig --validate` Harness)

- Live read-only inspection on `perf3bm` (`lvmconfig --type full devices`, `ls -la /etc/lvm/devices/`, `udisksctl dump`) and `e2e1-dom0`.
- `poc/verify_finding_02.py` (validating against real `/usr/sbin/lvmconfig --validate`): pre-fix `FAILED (failures=2)` (`poc/output-before.txt`) -> post-fix `Ran 2 tests in 0.026s - OK` (`poc/output-after.txt`), `bash -n` clean.
