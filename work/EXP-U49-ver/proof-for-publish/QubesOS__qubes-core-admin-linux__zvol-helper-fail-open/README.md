# zvol_is_qubes_volume: a failing zvol_id makes udev probe a qube's zvol (no natural trigger found)

Qubes OS 4.3.2 with a ZFS storage pool. `11-qubes-ignore-zvol-devices.rules` (qubes-core-admin-linux) first marks every zvol as a Qubes volume, "If we cannot determine if a zvol is a Qubes volume, assume it is a Qubes volume", and then lets `/usr/lib/udev/zvol_is_qubes_volume` decide. The helper prints `0` and exits 0 when `zvol_id` exits non-zero, which overrides that safe default. This folder shows the effect when `zvol_id` fails, a two-line change that keeps the zvol ignored, and five attempts to make `zvol_id` fail on its own, none of which did. It is a tracker note: no security impact is demonstrated, because no realistic way to make `zvol_id` fail was found.

## Environment

Nested Qubes OS 4.3.2 lab in KVM (KSM on at the host). dom0 updated from current plus security-testing on 14 Dec 2026: kernel 6.18.66-2.qubes.fc41, xen-hypervisor 4.19.6-7, qubes-core-dom0 4.3.53-1, qubes-core-dom0-linux 4.3.26-1 (helper sha256 `1b9febae...` in `logs/04-setup.log`), systemd-udev 256.17-1, zfs 2.4.4-1 from qubes-dom0-current (`zvol_open_timeout_ms=1000`). A Qubes ZFS pool `zp/qubes` (`volmode=dev`, `org.qubes-os:part-of-qvm-pool=true`) held two test qubes and 200 stand-in volumes `zp/qubes/standin-dNNN/private` with an ext4 each. `untrusted-label` is a qube that wrote an ext4 labelled `QUBE-WRITTE` (16-character limit) to its own private volume from inside (`logs/05-plant.log`).

## Mechanism, with zvol_id forced to fail (harness)

`zvol_id` was made to fail by bind-mounting `/bin/false` over it, then udev got a `change` event for the qube's zvol (`logs/14-f01-injected.log`):

| Helper | `zvol_id` | `QUBES_IS_PART_OF_QVM_POOL` | blkid on the qube's data | `/dev/disk/by-label/QUBE-WRITTE` | new `qvm-block` entry |
|---|---|---|---|---|---|
| stock | works | 1 | no | none | no |
| stock | fails | 0 | `ID_FS_TYPE=ext4`, `ID_FS_LABEL=QUBE-WRITTE` | `../../zd1024` | `dom0:zd1024 Block_Storage: hosted by dom0 QUBE-WRITTE` |
| two-line fix | fails | 1 (helper exits 1, prints nothing) | no | none | no |
| stock again | fails | 0 | `ext4` | `../../zd1024` | as above |

The `qvm-block` entry created in the second row stayed in the later rows: once a zvol is ignored again, `99-qubes-block.rules` skips it and nothing removes the entry.

The two-line fix (exit 1 instead of `echo 0` when `zvol_id` fails or returns nothing):

```
-if [ "$ret" != "0" ] ; then echo 0 ; exit ; fi
+if [ "$ret" != "0" ] ; then exit 1 ; fi
...
-if [ -z "$dataset" ] ; then echo 0 ; exit ; fi
+if [ -z "$dataset" ] ; then exit 1 ; fi
```

## Looking for a natural trigger (live)

`zvol_id` fails on its own when `zvol_open()` can't take `spa_namespace_lock` within `zvol_open_timeout_ms` and returns `-ERESTARTSYS` ("Unknown error 512"). None of these runs produced that, with 202 zvols and default settings:

| Scenario | zvols not ignored afterwards | Log |
|---|---|---|
| 202 zvols created one by one and formatted | 0 of 202 | `logs/04-setup.log` |
| pool exported and imported again, udev debug logging on | 0 of 202; helper printed `1` 202 times, 202 `zvol_id` runs succeeded, 0 failed | `logs/09-f01-cycle-stock-1.log`, `logs/15-cycle-journal.log` |
| dom0 reboot, pool imported by `zfs-import-cache.service` | 0 of 202 | `logs/07-after-boot-2.log` |
| dom0 reboot with a second pool imported at the same time | 0 of 202 | `logs/07-after-boot-3-twopool.log` |
| dom0 reboot with the pool disk limited to 150 IOPS like an HDD (import took 71 s) | 0 of 202 | `logs/07-after-boot-4-throttled.log`, `logs/13-throttle.log` |

ZFS 2.4.4 loads pools in parallel (both pools were loading at once in the debug log), so the namespace lock isn't held for a whole import. qubes-issues#10013 (hundreds of `dom0:zd*` entries in `qvm-block` on 4.3) looks like this bug's symptom, but its cause is not shown here, and its device names (`zd1001`, `zd1007`) are not multiples of 16 as ZFS 2.4.4 names whole-disk zvols, so it likely ran another ZFS version.

## Other cases named by the first pass

- ZFS tools missing: `/dev/zd*` exists only with ZFS installed, and the same packages ship `zvol_id` and `zfs`.
- Partitions `p1` to `p9` of a Qubes zvol: they exist only with `volmode=full`, which needs a container prepared by hand.
- The zvol rule missing from the initramfs: it matters only with `zfs-dracut`, which `qubes-dom0-update zfs zfs-dkms` doesn't install (`logs/04-setup.log`).
- dom0's own zvols with partitions `p10` and up, or spaces in the name, are hidden by mistake: a functional bug for non-Qubes zvols.

## Files

- `logs/`: raw logs, each with host, boot_id and kernel in its first line.
- `scripts/`: the scripts that produced them.
