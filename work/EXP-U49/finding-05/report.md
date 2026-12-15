# EXP-U49-05 (Tracker Note): `zfs-mount.service` + `zfs-import-cache.service` systemd boot ordering cycle on LUKS-encrypted Qubes OS 4.3.2 dom0

`zfs-mount.service` and `zfs-import-cache.service` (enabled automatically by `50-zfs.preset` when `zfs` is installed in Qubes OS 4.3.2 dom0) form a systemd dependency cycle with `local-fs.target` and `cryptsetup.target` on standard LUKS-encrypted Qubes installations. On every boot, systemd breaks the cycle by deleting `zfs-mount.service/start`.

This is a non-security functional reliability bug (tracker note only under the 14 Dec non-security rule). Ironically, deleting `zfs-mount.service/start` on boot acts as an accidental safety break against auto-mounting ZFS filesystems during boot, though administrators relying on dom0 ZFS filesystem mounts at boot see them silently skipped.

## Mechanism

In `zfs-2.4.4-1.fc41` (and `2.4.5-1` in `QubesOS/qubes-zfs` `b6b27b0`):
- `/usr/lib/systemd/system/zfs-import-cache.service` declares `DefaultDependencies=no`, `After=cryptsetup.target`, `Before=zfs-import.target`.
- `/usr/lib/systemd/system/zfs-mount.service` declares `DefaultDependencies=no`, `After=zfs-import.target`, `Before=local-fs.target`.
- On Qubes OS 4.3.2 dom0, `cryptsetup.target` pulls in `systemd-ask-password-wall.path`, which orders after `local-fs.target` (or `shutdown`/`sysinit` paths ordered after `local-fs.target`), creating the cycle:
  `local-fs.target -> zfs-mount.service -> zfs-import.target -> zfs-import-cache.service -> cryptsetup.target -> systemd-ask-password-wall.path -> ... -> local-fs.target`.

## Verbatim live boot evidence (`12b-post-reboot-1.log`)

Host: `dom0` (`nested-lab-u49-on-e2e1`, KSM on at L0), `boot_id=71545496-04e3-48e1-97dc-82641965d979`, kernel `6.18.66-2.qubes.fc41.x86_64`, `zfs-2.4.4-1.fc41.x86_64`, `systemd-256.17-1.fc41.x86_64`:

```text
Dec 14 12:17:46 dom0 systemd[1]: local-fs.target: Found ordering cycle on zfs-mount.service/start
Dec 14 12:17:46 dom0 systemd[1]: local-fs.target: Found dependency on zfs-import.target/start
Dec 14 12:17:46 dom0 systemd[1]: local-fs.target: Found dependency on zfs-import-cache.service/start
Dec 14 12:17:46 dom0 systemd[1]: local-fs.target: Found dependency on cryptsetup.target/start
Dec 14 12:17:46 dom0 systemd[1]: local-fs.target: Found dependency on systemd-ask-password-wall.path/start
Dec 14 12:17:46 dom0 systemd[1]: local-fs.target: Job zfs-mount.service/start deleted to break ordering cycle starting with local-fs.target/start
```

`zfs-import-cache.service` still ran and imported `zp` (`Active: active (exited)`), while `zfs-mount.service` stayed `inactive (dead)`.
