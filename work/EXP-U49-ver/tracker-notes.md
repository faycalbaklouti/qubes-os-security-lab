# EXP-U49-ver: tracker notes for findings that get no upstream submission

Verifier: EXP-U49-ver, 14 Dec 2026, anthropic/claude-opus-5-5 (a different model family from the finder lane, which ran mostly on Gemini). Lab: private nested Qubes OS 4.3.2 lab (KVM, KSM on at the host), dom0 kernel 6.18.66-2, Xen 4.19.6-7, qubes-core-dom0 4.3.53, qubes-core-dom0-linux 4.3.26, `zfs-2.4.4-1.fc41` from qubes-dom0-current. Log names refer to `logs/` in this lane directory.

## EXP-U49-01: `zvol_is_qubes_volume` fails open when `zvol_id` fails

Verdict: downgraded to a hardening bug (`bug:low`). Tracker only: no security impact was demonstrated, and non-security submissions are stopped (14 Dec).

What holds. `11-qubes-ignore-zvol-devices.rules` first sets `QUBES_IS_PART_OF_QVM_POOL=1` ("If we cannot determine if a zvol is a Qubes volume, assume it is a Qubes volume"), then lets `zvol_is_qubes_volume` override it. The helper prints `0` and exits 0 when `zvol_id` exits non-zero (lines 17-20 on qubes-core-admin-linux main `f2120f6`), so a failing `zvol_id` turns the fail-closed default into "probe this volume". In the 2023 review of the helper (QubesOS/qubes-core-admin-linux#118) marmarek asked for `set -e` precisely so that a failure to get the dataset errs on the safe side; the explicit `|| ret=$?` branch defeats that. With `zvol_id` forced to fail, udev ran blkid on a qube-written ext4, created `/dev/disk/by-label/U49V-QUBE-WRITTE -> ../../zd1024` and listed `dom0:zd1024 Block_Storage: hosted by dom0 U49V-QUBE-WRITTE` in `qvm-block`, the label being the qube's. With a two-line change (exit 1 instead of `echo 0` in the two error branches) the zvol stayed ignored, and restoring the stock helper brought the leak back (`logs/14-f01-injected.log`, harness tier: the failure was injected by bind-mounting `/bin/false` over `zvol_id`, as the lane did). Once leaked, the `qvm-block` entry stayed after the zvol was ignored again, because `99-qubes-block.rules` skips ignored devices and so never removes the entry.

What does not hold. The realistic trigger the lane named is `zvol_open()` timing out on `spa_namespace_lock` (1000 ms, `-ERESTARTSYS`). On the ZFS that Qubes ships now (2.4.4) I could not produce it at default settings: 202 qube-layout zvols, 0 failed open after creating them one by one (`logs/04-setup.log`), after an export and re-import of the pool with udev debug logging (the helper printed `1` for all 202 zvols and all 202 `zvol_id` runs in `60-zvol.rules` succeeded: `logs/09-f01-cycle-stock-1.log`, `logs/15-cycle-journal.log`), after a real dom0 boot (`logs/07-after-boot-2.log`), after a boot that imports a second pool in parallel (`logs/07-after-boot-3-twopool.log`), and after a boot with the Qubes pool disk limited to 150 IOPS like an HDD, where the import took 71 s (`logs/07-after-boot-4-throttled.log`). OpenZFS 2.4 imports pools in parallel and doesn't hold the namespace lock across the whole load (the debug log shows both pools loading at once), which leaves little room for the timeout. The lane's own "natural" run used `zvol_open_timeout_ms=1` and found one device whose property was still unset (an unprocessed event, not a `0`), with no `qvm-block` entry. So qubes-issues#10013 (hundreds of `dom0:zd*` entries on a 4.3 ZFS pool) is not shown to have this cause; its device names (zd1001, zd1007) aren't multiples of 16, which ZFS 2.4.4 always uses for whole-disk zvols, so it likely ran another ZFS version.

Sub-claims. "ZFS tools missing" is unreachable: `/dev/zd*` exists only with ZFS installed, and the same packages ship `zvol_id` and `zfs`. Partitions `p1`-`p9` reach the early `echo 0` only when a Qubes zvol has `volmode=full`, which needs an administrator-prepared container (EXP-U49-04). The missing rule in the initramfs matters only with `zfs-dracut`, which `qubes-dom0-update zfs zfs-dkms` does not install (`logs/04-setup.log`: "package zfs-dracut is not installed", no ZFS in the initramfs). dom0's own zvols with partitions `p10`+ or spaces in the name being hidden is a functional bug for non-Qubes zvols.

If a natural trigger turns up (another ZFS version, real hardware), this becomes a `sec:low` PR candidate on qubes-core-admin-linux with `Fixes QubesOS/qubes-issues#10013` once that link is shown. The fix should then be the two-line change in the helper only. The lane's patch 0001 also edits `dracut/modules.d/90qubes-udev/module-setup.sh`, which our open QubesOS/qubes-core-admin-linux#255 changes too.

## EXP-U49-03: dom0 LVM reads qube zvols when there is no LVM devices file

Verdict: confirmed as a variant, duplicate of [QubesOS/qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413). No new item.

The root cause and the fix are the ones #11413 already describes: a dom0 without `/etc/lvm/devices/system.devices` lets `lvm` read every block device, and `scan_lvs = 0` only excludes logical volumes. ZFS zvols (`/dev/zd*`, major 230) are not logical volumes, and a halted qube's private zvol stays in `/dev` across reboots. On a default LVM install the devices file lists only dom0's LUKS PV, so zvols are ignored (EXP-U49 `09-plant-hostile-payloads.log` case 1, `12b-post-reboot-1.log`). The ZFS case changes neither the fix (create the devices file at install time) nor the priority. Evidence tier: EXP-U49's live nested-lab log plus the lvm2 configuration; not re-run here.

## EXP-U49-04: `qubes/storage/zfs.py` container handling

Verdict: confirmed by source on qubes-core-admin main `54618967` (14 Dec). Non-security, tracker only.

- `__init_container()` adopts an existing dataset that already carries `org.qubes-os:part-of-qvm-pool=true` without checking `volmode`, and adopts an unflagged existing dataset without setting `mountpoint=none`. It never sets `snapdev=hidden`.
- `init_volume()` passes `cfg.get("snap_on_start_forensics", False)` instead of the pool's own `snap_on_start_forensics`, so the pool option has no effect on volumes.
- `destroy()` on a root pool with `DESTROY_ROOT_POOLS = False` keeps the child zvols but resets `volmode` and the Qubes flag on the root (EXP-U49 `10c-pool-edge-cases.log`). `qvm-pool remove` does not call `destroy()`.

None of these lets a qube read or change anything in dom0 by itself: the mounted datasets are empty containers created by dom0, and `volmode=full` or `snapdev=visible` need an administrator to prepare the dataset that way. Code analysis without a user report.

## EXP-U49-05: ordering cycle between the ZFS units and `cryptsetup.target`

Verdict: confirmed live, non-security, tracker only.

All three boots with ZFS installed logged a cycle (`logs/07-after-boot-2.log`, `-3-twopool.log`, `-4-throttled.log`). The full loop (`logs/12-f05-cycle.log`): `local-fs.target` after `zfs-mount.service`, after `zfs-import.target`, after `zfs-import-cache.service`, after `cryptsetup.target`, after `systemd-ask-password-wall.path`, after `usbguard.service`, after `systemd-tmpfiles-setup.service`, after `systemd-confext.service`, after `local-fs.target`. The link from `usbguard.service` to the password path comes from Qubes' drop-in `usbguard.service.d/30_qubes.conf` in qubes-core-dom0-linux (`Before=systemd-ask-password-plymouth.path systemd-ask-password-wall.path`, `logs/12b-usbguard-order.log`); `zfs-import-cache.service` is `After=cryptsetup.target` upstream. systemd breaks the loop differently per boot: it dropped `zfs-mount.service` twice, so dom0's own ZFS datasets were not mounted (`findmnt -t zfs` empty with `zz-data/files` set to mount at `/srv/zz-data`), and `cryptsetup.target` once, which would skip any secondary crypttab disks. The pools are still imported.

## Sub-claims of EXP-U49-02 that this verifier narrowed

- Boot-time import through `zfs-import-scan.service`: the ZFS preset disables that unit, it runs only when `zpool.cache` is missing or empty, and at boot it scans before any pool is imported, so it can't see a pool inside a zvol of the Qubes pool. Not a default path. Every boot in this lab imported only the host pools (`logs/07-after-boot-*.log`).
- Same-name pool blocking `zpool import <name>` of an exported host pool ("more than one matching pool"): taken from the lane's log, not re-run; only a denial of an admin action with a workaround (import by numeric id). Left out of the issue text.
