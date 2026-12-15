# EXP-U25 finding 03: on a Btrfs install, a qube can keep dom0 from getting an LVM devices file and then block a secondary LVM pool

## What happens

R4.3 dom0 relies on the LVM devices file (`/etc/lvm/devices/system.devices`) to keep LVM away from disks that qubes write. The installer creates it on LVM installs only. A fresh R4.3.2 install on Btrfs (offered by the installer; default pool `varlibqubes`, driver `file-reflink`) has no devices file, so every qube volume, which is a dom0 loop device there, is visible to dom0's LVM (`use_devicesfile=1`, `global_filter=["a|.*|"]`).

Nothing uses LVM on such a system until the user adds a pool on a second disk the way the Qubes secondary-storage guide describes (`cryptsetup luksFormat`, `pvcreate`, `vgcreate`, `lvcreate -T`, `qvm-pool add ... lvm_thin`). At that point lvm 2.03.25 creates the devices file only if it sees no volume group yet. A qube that has written an LVM header onto its own volume makes lvm print `Not creating system devices file due to existing VGs.` and go on without one. From then on that qube can name a VG like the user's (the guide uses `qubes`) and qube operations on the secondary pool fail.

This is configuration (a) of QSB-078 (an LVM pool together with a non-LVM pool) on a fresh R4.3.2 system, without the protection R4.3 relies on.

## Evidence (nested lab u25b on aws4, KSM on at L0)

Fresh R4.3.2 install from the signed ISO, Btrfs (`autopart --type=btrfs`), dom0 lvm2 2.03.25-4.fc41, qubes-core-dom0 4.3.51. Logs: `A-01-baseline-fresh-btrfs.txt`, `A-03c-start-observe.txt`, `A-07c-secondary-lvm-with-guest-vg.txt`, `A-07d-controls.txt`.

Fresh Btrfs baseline:

```
cat: /etc/lvm/devices/system.devices: No such file or directory
use_devicesfile=1
scan_lvs=0
global_filter=["a|.*|"]
```

Two qubes' own volumes as dom0 sees them (`A-03c-start-observe.txt`, test qubes running; `/dev/loop21` is the private volume of one, `/dev/loop34` the volatile volume of the other):

```
## pvs --nohints
  PV          VG          PV UUID                               
  /dev/loop21 u25_guestvg TSPUs7-u6Bv-AopN-j1bN-8wvA-y7e0-VoaQcl
  /dev/loop34 qubes_dom0  0DQZ0J-xIeZ-YT1w-CdsM-Cf7H-MgvN-aPxOKM
```

Setting up the second disk as the guide does while such a qube's VG is visible:

```
  Physical volume "/dev/mapper/u25data-luks" successfully created.
  Not creating system devices file due to existing VGs.
  Not creating system devices file due to existing VGs.
  Volume group "u25data" successfully created
  Logical volume "poolhd0" created.
devices file after setup: ls: cannot access '/etc/lvm/devices/system.devices': No such file or directory
[...]
start of e2e-u25-lvmq before the guest VG: rc=0
```

Another running qube (on the Btrfs pool) writes a VG named `u25data` with an LV named `poolhd0` onto its volatile volume:

```
## qube operations on the secondary pool while the guest VG is visible
Error:   WARNING: VG name u25data is used by VGs jupOWM-G8ws-Hy0y-MB2K-IWXw-Q8Jt-Np0Zf0 and N1Z9bE-hDUE-36AJ-rpQt-epod-Y0zb-f1NerV.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping u25data
  Use VG uuid in place of the VG name.
start rc=1
app: Error creating VM:   WARNING: VG name u25data is used by VGs jupOWM-G8ws-Hy0y-MB2K-IWXw-Q8Jt-Np0Zf0 and N1Z9bE-hDUE-36AJ-rpQt-epod-Y0zb-f1NerV.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping u25data
  Use VG uuid in place of the VG name.
create rc=1
[...]
## the guest goes away (volatile discarded)
start after the guest stopped: rc=0
```

Controls (`A-07d-controls.txt`):

| Variant | Devices file after setup | Colliding guest VG | Start of a qube in the secondary pool |
|---|---|---|---|
| (a) a qube's VG visible during setup | none ("Not creating system devices file due to existing VGs") | seen by dom0 lvm | fails, rc=1 |
| (b) no qube VG visible during setup | created, lists only the new LUKS PV | ignored | works, rc=0 |
| (c) empty devices file created before setup | the new PV is added to it | ignored | works, rc=0 |

## Severity and limits

The demonstrated effect is a qube stopping the user from starting or creating qubes in their secondary LVM pool (it ends when that qube stops), plus dom0's LVM parsing the qube's metadata. Configuration: Btrfs install (installer option) plus an LVM secondary pool (documented). The attacker needs a qube whose volume shows a VG at the moment the user creates the first PV; a compromised qube with a persistent private volume can prepare that in advance. Without that, lvm creates the file (variant b) and the system is protected. QSB-078 rated this class of LVM confusion as a security issue; the priority judge decides here. Not shown: imitation of another qube's volume (QSB-078 notes it needs the VG UUID, which a qube cannot read).

## Fix and workaround

Workaround, tested (variant c): on a Btrfs install, create an empty devices file before adding an LVM disk:

```
sudo mkdir -p /etc/lvm/devices && sudo touch /etc/lvm/devices/system.devices
```

`pvcreate` and `vgcreate` then add the new disk to it, and qube volumes stay invisible to LVM.

Proposed fix: have the installer write an empty `/etc/lvm/devices/system.devices` on installs that create no LVM physical volume (Qubes anaconda post-install script), and add the same step to the secondary-storage guide for existing Btrfs systems. Not built or tested as an installer change; only the resulting state (variant c) was tested.
