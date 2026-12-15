# EXP-U25 finding 01: an R4.2 to R4.3 in-place upgrade can make dom0's LVM trust a disk that sys-net writes

## What happens

On R4.2, Qubes' own lvm2 package has a default `global_filter` that keeps dom0's LVM away from devices that qubes control. R4.3 ships Fedora's lvm2 without that filter and relies on the LVM devices file (`/etc/lvm/devices/system.devices`) instead. A fresh R4.3.2 install gets the file from the installer, listing only the LUKS disk. An upgraded system gets it from stage 5 of `qubes-dist-upgrade`, which runs `vgimportdevices --all`: that imports every PV dom0 can see at that moment.

Stage 5 first shuts down every qube except dom0, the USB qube, the UpdateVM and its network chain, and the UpdatesProxy targets (`shutdown_nonessential_vms`, `scripts/qubes-dist-upgrade-r4.3.sh` lines 86-121 and 556 on `main` 2e50777), so on a default system sys-net, sys-firewall and sys-usb keep running. If the pool uses ephemeral (encrypted) volatile volumes, which is one of the two configurations QSB-078 (2022) was about, each running qube's volatile volume is a dm-crypt device in dom0 whose contents the qube writes. A compromised sys-net that writes an LVM header onto its own volatile volume gets that device added to the devices file. From then on dom0's LVM, including the `lvs` call qubesd's thin-pool driver makes for its volume cache, reads sys-net's metadata on every call, across reboots. Between the first R4.3 boot and stage 5 there is no filter at all.

The QSB-078 configuration (b) used here is opt-in: `qvm-pool set vm-pool -o ephemeral_volatile=True` (or the per-volume `ephemeral` property). Default installs are not affected. Configuration (a) of QSB-078 (an LVM pool plus a file-backed pool) would be affected the same way if one of the qubes kept running in stage 5 has a loop-backed volume, or if any such qube runs between the first R4.3 boot and stage 5 (source reading, not tested).

## Evidence (nested lab u25u on aws4, KSM on at L0)

R4.2.4 installed from the signed ISO (default LVM thin, sys-net, disposable sys-firewall and sys-usb, fedora-41-xfce), then `qubes-dist-upgrade --releasever=4.3` stages 1-3, reboot, stages 4-6 (`--all-post-reboot`). sys-net's `/rw/config/rc.local` writes a 2 MiB LVM header (VG `u25_guestvg`) onto its own `/dev/xvdc` at every boot; that stands for a compromised sys-net.

R4.2.4 before the upgrade, `lvm2-2.03.09-6.fc37` (`B-03-4.2-lvm-control.txt`):

```
## R4.2 lvm with the Qubes default global_filter: lvm2-2.03.09-6.fc37.x86_64
  /dev/mapper/luks-dae7fa89-15cb-4c2d-9b56-2d9ba29448a9 qubes_dom0 ...
## same lvm, filter overridden to accept everything (shows what the filter hides)
  /dev/mapper/luks-dae7fa89-15cb-4c2d-9b56-2d9ba29448a9 qubes_dom0
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
```

First R4.3 boot, before stage 5 (`B-04c-window-after-reboot-before-stage5.txt`):

```
cat: /etc/lvm/devices/system.devices: No such file or directory
global_filter=["a|.*|"]
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   u25_guestvg TSPUs7-u6Bv-AopN-j1bN-8wvA-y7e0-VoaQcl
qubesd cache would get: u25_guestvg/vm-guestmade-private 8388608B -wi-------
```

Stage 5 (`B-05a-devices-file-after-stage5.txt`):

```
---> (STAGE 5) Creating LVM devices cache
  Added 2 devices to devices file.
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=TSPUs7u6BvAopNj1bN8wvAy7e0VoaQcl
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-dae7fa89...-luks-dae7fa89-15cb-4c2d-9b56-2d9ba29448a9 ...
```

After stage 5 the `lvs` command qubesd's thin-pool driver runs still returned sys-net's LV (`B-05b-after-stage456-before-reboot.txt`). After the upgrade and another reboot, the entry still matches sys-net's new volatile volume (its name is fixed per qube), and dom0 `pvs`/`vgs` list the guest VG again (`B-05d-after-upgrade-and-reboot.txt`); in that boot the same `lvs` command returned no LV outside `qubes_dom0`, which this lane did not explain.

Fresh R4.3.2 LVM install with the same configuration and the same sys-net payload (control, lab u25f): see `F-02-lvm-controls.txt`.

## What was and was not shown

Shown: a qube-controlled device permanently added to dom0's LVM devices file by the upgrade tool; dom0 lvm and the command qubesd runs parse that qube's LVM metadata on every call; with a VG named `qubes_dom0`, lvm reports two VGs of that name and keeps using sys-net's device despite a PVID mismatch (`B-07-sysnet-qubes_dom0-collision.txt`).

Not shown: any effect on qube management through the default pool. Starting and creating qubes still worked with the duplicate `qubes_dom0` VG present, apparently because lvm prefers the VG that has active LVs. The same collision does break a secondary LVM pool (starting and creating qubes failed) on a Btrfs install, see finding 03; on an upgraded system with a secondary pool that path was not run. No memory-safety problem in lvm's metadata parser is claimed; QSB-078 describes the exposure of that parser as the reason the filter exists.

## Fix

`patch/0001-r4.3-build-the-LVM-devices-file-only-from-devices-R4.patch` for QubesOS/qubes-dist-upgrade (`main` 2e50777, the 4.2.5 release): import with the R4.2 default filter (unless the user set their own `global_filter`), in stage 5 and right after the dom0 distro-sync in stage 3, so that the first R4.3 boot already has the file. See `patch/README.md` for the test of the patched package.
