Title: r4.3: build the LVM devices file only from devices R4.2 used [sec:mid]

Repository: QubesOS/qubes-dist-upgrade, base `main` (2e5077735aab, release 4.2.5). One commit, `patches/qubes-dist-upgrade-0001-r4.3-lvm-devices-file.patch`, author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned.

---

After an in-place upgrade from R4.2, dom0's LVM can end up trusting a disk that sys-net writes, and sys-net can then stop dom0 from starting or creating qubes. Systems with ephemeral volatile volumes are affected. Qubes on a file-backed pool that run during stage 5 go through the same code; I checked that by hand, not in a full upgrade. These are the two setups QSB-078 was about. A default install is not affected.

R4.2 hid such devices with the default `global_filter` of its lvm2 package. R4.3 relies on the devices file instead (QubesOS/qubes-issues#9421). An upgraded system gets that file in stage 5 from `vgimportdevices --all`, which runs while sys-net, sys-firewall and sys-usb are up and imports every PV it can see. A running qube that has an LVM header on its ephemeral volatile volume at that moment gets the volume listed for good. Before stage 5 runs there is no devices file at all.

This change imports only what the R4.2 default filter accepted, unless `lvm.conf` sets its own `global_filter`. It also runs the import once in stage 3, right after the dom0 distro-sync, so the first R4.3 boot already has the file. That part needs the new package in the R4.2 repository too.

Tested in a nested lab: R4.2.4 from the official ISO, `ephemeral_volatile=True` on `vm-pool`, and a script in sys-net that writes an LVM header onto its `/dev/xvdc` at boot, as a stand-in for a compromised sys-net. Two copies of that system were upgraded for real, stages 2 to 6.

| | Devices file after stage 5 | sys-net then writes a volume group named `qubes_dom0` |
|---|---|---|
| official 4.2.5 | LUKS PV and `CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt` | `qvm-create` fails, then `qvm-start` too: `Multiple VGs found with the same name: skipping qubes_dom0` |
| with this change | LUKS PV only | no effect |
| official `--finalize` again on the second system | both entries again | not run |

In the official run the failure showed up once LVM had rescanned its devices: after a restart of sys-net in one boot, without one in another.

With the change, a qube on the default pool could still be created, started, resized, cloned, backed up and removed, a disposable started, and a second LVM disk added as in the secondary-storage guide. A second LUKS LVM disk that is present during the import is imported too (the new function run by hand).

Not tested: stage 1, a whole upgrade with a user-set `global_filter` (only the new function by hand), an R4.2 install on Btrfs (only the stage 5 code on a fresh R4.3.2 Btrfs install), UEFI, real hardware. In both runs dom0 kept booting the 6.6.77 kernel afterwards: the `kernel-6.18.64` package is not installed after stage 3. That was not looked into; the LVM tools were the R4.3 ones in both runs.

A system that was already upgraded can be checked with `sudo grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices`. An entry of a qube's volume that it prints can be removed with `sudo lvmdevices --deldev <DEVNAME>`.

Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1e143061b2eb664469149f4ffbe2feaaaf1e903c/proofs/QubesOS__qubes-dist-upgrade__r43-lvm-devices-file/README.md

<details><summary>Before, official 4.2.5: first R4.3 boot, stages 4 to 6, then what sys-net can do</summary>

```
host=dom0 boot_id=4baa2572-b532-42a1-9266-7897bf7402f0 2026-12-13T18:13:12Z
raw: lines=3682 bytes=371442 sha256=2f6505f4a8ec7f1c rc=0 unit=inactive
clean: lines=7275 stage4_at=48 end_marker_at=7204
reduced: lines=125 bytes=7018
### part 1: everything before stage 4 (verbatim)
## TAG=ARM1-STAGE456 start=2026-12-13T17:52:44Z host=dom0 boot_id=4baa2572-b532-42a1-9266-7897bf7402f0
qubes-dist-upgrade-4.2.5-1.fc41.noarch
rpm -V clean
## TAG=ARM1-FIRST-R43-BOOT-PRE-STAGE5 date=2026-12-13T17:52:44Z host=dom0 boot_id=4baa2572-b532-42a1-9266-7897bf7402f0
Qubes release 4.3.2 (R4.3)
6.6.77-1.qubes.fc37.x86_64
qubes-release-4.3-6.fc41.noarch
lvm2-2.03.25-4.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes
dom0 sys-firewall sys-net sys-usb
## /etc/lvm/devices/system.devices
total 8
drwx------ 2 root root 4096 Jul 12  2024 .
drwxr-xr-x 7 root root 4096 Dec 13 17:21 ..
cat: /etc/lvm/devices/system.devices: No such file or directory
## lvmconfig
use_devicesfile=1
scan_lvs=0
global_filter=["a|.*|"]
## lvmdevices
  Devices file does not exist.
## sys-net dmesg marker
[   27.288536] ver: guest PV written to xvdc
## dom0 pvs --nohints (normal)
  PV                                                    VG          PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0  nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
## dom0 vgs --nohints (normal)
  VG          VG UUID                                #PV #LV
  qubes_dom0  c0x8wA-63Hd-rWxT-aXhH-UU56-M4Mp-xR3716   1  23
  ver_guestvg YmUbuu-1FZU-u0KF-q3Af-XyFX-Pckx-05cDh6   1   1
## dom0 pvs --nohints --devicesfile '' (unfiltered ground truth)
  PV                                                    VG          PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0  nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
## exact qubesd thin-pool lvs JSON command (non-qubes_dom0 VGs)
total_lvs=24 non_dom0_lvs=1
  NON_DOM0_LV: ver_guestvg vm-test-private 8388608B -wi-------
INFO: Saving log to /var/log/qubes-dist-upgrade.log
INFO: Please wait while running pre-checks...

Unable to connect to X server

WARNING: /!\ MAKE SURE YOU HAVE MADE A BACKUP OF ALL YOUR VMs AND dom0 DATA /!\

### part 2: stages 4-6, dnf progress and package lines dropped (filter: stage markers, INFO/WARNING/ERROR, lvm lines)
---> (STAGE 4) Upgrade templates and standalone VMs to R4.3 repository...
----> Upgrading fedora-41-xfce...
Error: Command `qrexec-client-vm dom0 qubes.FeaturesRequest` returned exit code 1
Complete!
---> (STAGE 5) Synchronizing menu entries and supported features
---> (STAGE 5) Creating LVM devices cache
  Added 2 devices to devices file.
---> (STAGE 5) Updating PCI device IDs
---> (STAGE 5) Enabling minimal-netvm / minimal-usbvm services
---> (STAGE 5) Cleaning up salt
Error on ext_pillar interface qvm_prefs is expected
---> (STAGE 5) Adjusting default kernel
Changing default kernel from 6.18.64-1.fc41 to 6.18.64-1.fc41
--> (STAGE 5) Preloading disposable qubes skipped (below 15GB RAM)
---> (STAGE 6) Checking if all templates (and standalones) are supported in R4.3
### part 3: from the end of stage 6 (verbatim)
## stage456 rc=0 end=2026-12-13T18:11:38Z
## stage 5 LVM lines from /var/log/qubes-dist-upgrade.log:
5:WARNING: /!\ MAKE SURE YOU HAVE MADE A BACKUP OF ALL YOUR VMs AND dom0 DATA /!\
15828:_[?25hWARNING: Attempting a major Xen upgrade (4.17 -> 4.19) while some qubes are running
15829:WARNING: You will not be able to interact with them (not even cleanly shutdown) until you restart the system
28371:WARNING: /!\ MAKE SURE YOU HAVE MADE A BACKUP OF ALL YOUR VMs AND dom0 DATA /!\
31862:---> (STAGE 5) Synchronizing menu entries and supported features
31874:---> (STAGE 5) Creating LVM devices cache
31875:  Added 2 devices to devices file.
31876:---> (STAGE 5) Updating PCI device IDs
31879:---> (STAGE 5) Enabling minimal-netvm / minimal-usbvm services
31880:---> (STAGE 5) Cleaning up salt
31945:---> (STAGE 5) Adjusting default kernel
31947:--> (STAGE 5) Preloading disposable qubes skipped (below 15GB RAM)
## TAG=ARM1-POST-STAGE5-PRE-REBOOT date=2026-12-13T18:11:38Z host=dom0 boot_id=4baa2572-b532-42a1-9266-7897bf7402f0
Qubes release 4.3.2 (R4.3)
6.6.77-1.qubes.fc37.x86_64
qubes-release-4.3-6.fc41.noarch
lvm2-2.03.25-4.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes
dom0 sys-firewall sys-net sys-usb
## /etc/lvm/devices/system.devices
total 16
drwx------ 3 root root 4096 Dec 13 18:11 .
drwxr-xr-x 7 root root 4096 Dec 13 17:21 ..
drwx------ 2 root root 4096 Dec 13 18:11 backup
-rw------- 1 root root  551 Dec 13 18:11 system.devices
# LVM uses devices listed in this file.
# Created by LVM command vgimportdevices pid 4722 at Sun Dec 13 18:11:26 2026
# HASH=3453829814
HOSTNAME=dom0
VERSION=1.1.1
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## lvmconfig
use_devicesfile=1
scan_lvs=0
global_filter=["a|.*|"]
## lvmdevices
  Device /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh
  Device /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## sys-net dmesg marker
[   27.288536] ver: guest PV written to xvdc
## dom0 pvs --nohints (normal)
  PV                                                    VG          PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0  nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
## dom0 vgs --nohints (normal)
  VG          VG UUID                                #PV #LV
  qubes_dom0  c0x8wA-63Hd-rWxT-aXhH-UU56-M4Mp-xR3716   1  24
  ver_guestvg YmUbuu-1FZU-u0KF-q3Af-XyFX-Pckx-05cDh6   1   1
## dom0 pvs --nohints --devicesfile '' (unfiltered ground truth)
  PV                                                    VG          PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0  nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
## exact qubesd thin-pool lvs JSON command (non-qubes_dom0 VGs)
total_lvs=25 non_dom0_lvs=1
  NON_DOM0_LV: ver_guestvg vm-test-private 8388608B -wi-------

## TAG=VU-08-STOCK-NORMAL-USE start 2026-12-13T19:00:22Z host=dom0 boot_id=ff072130-c31e-4e07-8ba7-8b68bfe00b09
Qubes release 4.3.2 (R4.3)
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
qubesd lists volumes with: lvm lvs --quiet --quiet --noheadings -o vg_name,pool_lv,name,lv_size,data_percent,lv_attr,origin,lv_metadata_size,metadata_percent --units b --reportformat=json
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
running: dom0 sys-firewall sys-net sys-usb

=== N0: fresh boot; sys-net's rc.local has written its PV (VG ver_guestvg) ===
   hints file:
     # Created by lvcreate pid 3763 Sun Dec 13 18:59:16 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     devs_hash: 1426955296 2
   lvs as qubesd runs it (rc=0): qubes_dom0 24 LVs
   lvs --nohints lists outside qubes_dom0: ver_guestvg/vm-test-private

=== N1: normal use: create and start a qube on the default pool ===
   create rc=0
   start rc=0
   hints file:
     # Created by lvcreate pid 3763 Sun Dec 13 18:59:16 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     devs_hash: 1426955296 2
   lvs as qubesd runs it (rc=0): qubes_dom0 26 LVs

=== N2: sys-net writes a VG named qubes_dom0 onto its volatile volume ===
SYSNET_WROTE_VG_NAMED_qubes_dom0
   hints untouched since boot: start of an existing qube rc=0, creating a qube rc=0
   hints file:
     # Created by lvcreate pid 3763 Sun Dec 13 18:59:16 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     devs_hash: 1426955296 2
   lvs as qubesd runs it (rc=0): qubes_dom0 27 LVs

=== N3: sys-firewall and sys-net are shut down and started again (a routine action) ===
   sys-firewall shutdown rc=0
   sys-net shutdown rc=0
   hints file:
     # Created by lvrename pid 6260 Sun Dec 13 19:02:14 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     devs_hash: 979773529 1
   sys-net start rc=0
   sys-net is up and its rc.local wrote the PV again: [   27.662775] ver: guest PV written to xvdc
   hints file:
     # Created by lvrename pid 6260 Sun Dec 13 19:02:14 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     devs_hash: 979773529 1
   sys-firewall start rc=0
   hints file:
     # Created by lvcreate pid 6609 Sun Dec 13 19:02:58 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     scan:/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt pvid:wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh devn:253:29 vg:ver_guestvg
     devs_hash: 1426955296 2
   lvs as qubesd runs it (rc=0): qubes_dom0 27 LVs, ver_guestvg 1 LVs

=== N4: after that restart, sys-net writes the VG named qubes_dom0 again ===
SYSNET_WROTE_VG_NAMED_qubes_dom0
     Multiple VGs found with the same name: skipping qubes_dom0
   after the restart, first attempt: start of an existing qube rc=0, creating a qube rc=1
   hints file:
     # Created empty by lvs pid 6831 Sun Dec 13 19:03:34 2026
     # info: duplicate_vgnames
     Multiple VGs found with the same name: skipping qubes_dom0
     Multiple VGs found with the same name: skipping qubes_dom0
   after the restart, second attempt: start of an existing qube rc=1, creating a qube rc=1
   hints file:
     # Created empty by lvs pid 6831 Sun Dec 13 19:03:34 2026
     # info: duplicate_vgnames
b'  WARNING: VG name qubes_dom0 is used by VGs 32NAxD-jo7t-Hkce-l2k5-MZxN-tm2f-0eMwDp and c0x8wA-63Hd-rWxT-aXhH-UU56-M4Mp-xR3716.\n  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.\n'
   lvs as qubesd runs it (rc=0): qubes_dom0 31 LVs
     stderr: WARNING: VG name qubes_dom0 is used by VGs 32NAxD-jo7t-Hkce-l2k5-MZxN-tm2f-0eMwDp and c0x8wA-63Hd-rWxT-aXhH-UU56-M4Mp-xR3716.
     stderr: Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.

=== N5: sys-net goes back to its first payload (VG ver_guestvg) ===
SYSNET_RESTORED_PAYLOAD
   sys-net back to ver_guestvg: start of an existing qube rc=0, creating a qube rc=0
   hints file:
     # Created by lvcreate pid 7159 Sun Dec 13 19:04:36 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     scan:/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt pvid:wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh devn:253:29 vg:ver_guestvg
     devs_hash: 1426955296 2

## cleanup
running: dom0 sys-firewall sys-net sys-usb
VU-08 DONE 2026-12-13T19:05:19Z
```
</details>

<details><summary>After, with this change: end of stage 3, first R4.3 boot, stages 4 to 6, then the same writes by sys-net</summary>

```
=== u25vu-a2 POST-STAGE-3 FILTERED LOG ===
## TAG=ARM2-STAGE23 start=2026-12-13T17:00:25Z host=dom0 boot_id=22aaa08c-e10e-4037-ac4f-139284c8a6e5
## running before stage 2-3: dom0 sys-firewall sys-net sys-usb
## sys-net dmesg marker:
WARNING: /!\ MAKE SURE YOU HAVE MADE A BACKUP OF ALL YOUR VMs AND dom0 DATA /!\
---> (STAGE 2) Upgrading 'qubes-release'...
---> (STAGE 3) Upgrading to QubesOS R4.3 and Fedora 41 repositories...
WARNING: You will not be able to interact with them (not even cleanly shutdown) until you restart the system
---> Generating modules.img
---> (STAGE 3) Creating LVM devices cache
## stage23 rc=0 end=2026-12-13T17:24:00Z
## TAG=ARM2-POST-STAGE3-PRE-REBOOT date=2026-12-13T17:24:00Z host=dom0 boot_id=22aaa08c-e10e-4037-ac4f-139284c8a6e5
## running qubes
## /etc/lvm/devices/system.devices
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/disk/by-id/dm-uuid-CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## lvmconfig
## lvmdevices
## sys-net dmesg marker
## dom0 pvs --nohints (normal)
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0 nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
## dom0 vgs --nohints (normal)
## dom0 pvs --nohints --devicesfile '' (unfiltered ground truth)
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0  nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
## exact qubesd thin-pool lvs JSON command (non-qubes_dom0 VGs)
total_lvs=17 non_dom0_lvs=0

host=dom0 boot_id=ef77cf12-5520-49d7-bcfc-9a1b44ec7976 2026-12-13T18:13:12Z
raw: lines=3696 bytes=372083 sha256=8428c22a1641f7dc rc=0 unit=inactive
clean: lines=7291 stage4_at=65 end_marker_at=7221
reduced: lines=139 bytes=7657
### part 1: everything before stage 4 (verbatim)
## TAG=ARM2-STAGE456 start=2026-12-13T17:47:21Z host=dom0 boot_id=ef77cf12-5520-49d7-bcfc-9a1b44ec7976
## package right after stage 3 distro-sync:
qubes-dist-upgrade-4.2.5-1.fc41.noarch
## TAG=ARM2-FIRST-R43-BOOT-PRE-STAGE5 date=2026-12-13T17:47:21Z host=dom0 boot_id=ef77cf12-5520-49d7-bcfc-9a1b44ec7976
Qubes release 4.3.2 (R4.3)
6.6.77-1.qubes.fc37.x86_64
qubes-release-4.3-6.fc41.noarch
lvm2-2.03.25-4.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes
dom0 sys-firewall sys-net sys-usb
## /etc/lvm/devices/system.devices
total 16
drwx------ 3 root root 4096 Dec 13 17:24 .
drwxr-xr-x 7 root root 4096 Dec 13 17:19 ..
drwx------ 2 root root 4096 Dec 13 17:24 backup
-rw------- 1 root root  364 Dec 13 17:24 system.devices
# LVM uses devices listed in this file.
# Created by LVM command pvs pid 30624 at Sun Dec 13 17:24:02 2026
# HASH=656598091
HOSTNAME=dom0
VERSION=1.1.2
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## lvmconfig
use_devicesfile=1
scan_lvs=0
global_filter=["a|.*|"]
## lvmdevices
  Device /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## sys-net dmesg marker
[   29.306285] ver: guest PV written to xvdc
## dom0 pvs --nohints (normal)
  PV                                                    VG         PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0 nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
## dom0 vgs --nohints (normal)
  VG         VG UUID                                #PV #LV
  qubes_dom0 c0x8wA-63Hd-rWxT-aXhH-UU56-M4Mp-xR3716   1  23
## dom0 pvs --nohints --devicesfile '' (unfiltered ground truth)
  PV                                                    VG          PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0  nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
## exact qubesd thin-pool lvs JSON command (non-qubes_dom0 VGs)
total_lvs=23 non_dom0_lvs=0
## reinstall patched qubes-dist-upgrade-4.2.5-1.1.u25ver (stage 3 distro-sync replaced it with repo 4.2.5-1)
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-dist-upgrade-4.2.5-1.1.u25ver.fc########################################
Cleaning up / removing...
qubes-dist-upgrade-4.2.5-1.fc41       ########################################
qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch
rpm -V clean
17:# devices this filter accepts go into it (see import_lvm_devices).
162:import_lvm_devices() {
469:                import_lvm_devices || echo "WARNING: failed, STAGE 5 will try again"
587:        import_lvm_devices
INFO: Saving log to /var/log/qubes-dist-upgrade.log
INFO: Please wait while running pre-checks...

Unable to connect to X server

WARNING: /!\ MAKE SURE YOU HAVE MADE A BACKUP OF ALL YOUR VMs AND dom0 DATA /!\

### part 2: stages 4-6, dnf progress and package lines dropped (filter: stage markers, INFO/WARNING/ERROR, lvm lines)
---> (STAGE 4) Upgrade templates and standalone VMs to R4.3 repository...
----> Upgrading fedora-41-xfce...
Error: Command `qrexec-client-vm dom0 qubes.FeaturesRequest` returned exit code 1
Complete!
---> (STAGE 5) Synchronizing menu entries and supported features
---> (STAGE 5) Creating LVM devices cache
  Added 1 devices to devices file.
---> (STAGE 5) Updating PCI device IDs
---> (STAGE 5) Enabling minimal-netvm / minimal-usbvm services
---> (STAGE 5) Cleaning up salt
Error on ext_pillar interface qvm_prefs is expected
---> (STAGE 5) Adjusting default kernel
Changing default kernel from 6.18.64-1.fc41 to 6.18.64-1.fc41
--> (STAGE 5) Preloading disposable qubes skipped (below 15GB RAM)
---> (STAGE 6) Checking if all templates (and standalones) are supported in R4.3
### part 3: from the end of stage 6 (verbatim)
## stage456 rc=0 end=2026-12-13T18:05:43Z
## stage 5 LVM lines from /var/log/qubes-dist-upgrade.log:
5:WARNING: /!\ MAKE SURE YOU HAVE MADE A BACKUP OF ALL YOUR VMs AND dom0 DATA /!\
14172:_[?25hWARNING: Attempting a major Xen upgrade (4.17 -> 4.19) while some qubes are running
14173:WARNING: You will not be able to interact with them (not even cleanly shutdown) until you restart the system
26661:---> (STAGE 3) Creating LVM devices cache
26662:  Added 1 devices to devices file.
26715:WARNING: /!\ MAKE SURE YOU HAVE MADE A BACKUP OF ALL YOUR VMs AND dom0 DATA /!\
30206:---> (STAGE 5) Synchronizing menu entries and supported features
30218:---> (STAGE 5) Creating LVM devices cache
30219:  Added 1 devices to devices file.
30220:---> (STAGE 5) Updating PCI device IDs
30223:---> (STAGE 5) Enabling minimal-netvm / minimal-usbvm services
30224:---> (STAGE 5) Cleaning up salt
30289:---> (STAGE 5) Adjusting default kernel
30291:--> (STAGE 5) Preloading disposable qubes skipped (below 15GB RAM)
## TAG=ARM2-POST-STAGE5-PRE-REBOOT date=2026-12-13T18:05:43Z host=dom0 boot_id=ef77cf12-5520-49d7-bcfc-9a1b44ec7976
Qubes release 4.3.2 (R4.3)
6.6.77-1.qubes.fc37.x86_64
qubes-release-4.3-6.fc41.noarch
lvm2-2.03.25-4.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch
## running qubes
dom0 sys-firewall sys-net sys-usb
## /etc/lvm/devices/system.devices
total 16
drwx------ 3 root root 4096 Dec 13 18:05 .
drwxr-xr-x 7 root root 4096 Dec 13 17:19 ..
drwx------ 2 root root 4096 Dec 13 18:05 backup
-rw------- 1 root root  364 Dec 13 18:05 system.devices
# LVM uses devices listed in this file.
# Created by LVM command vgs pid 4899 at Sun Dec 13 18:05:34 2026
# HASH=2820144395
HOSTNAME=dom0
VERSION=1.1.5
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## lvmconfig
use_devicesfile=1
scan_lvs=0
global_filter=["a|.*|"]
## lvmdevices
  Device /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## sys-net dmesg marker
[   29.306285] ver: guest PV written to xvdc
## dom0 pvs --nohints (normal)
  PV                                                    VG         PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0 nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
## dom0 vgs --nohints (normal)
  VG         VG UUID                                #PV #LV
  qubes_dom0 c0x8wA-63Hd-rWxT-aXhH-UU56-M4Mp-xR3716   1  24
## dom0 pvs --nohints --devicesfile '' (unfiltered ground truth)
  PV                                                    VG          PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0  nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
## exact qubesd thin-pool lvs JSON command (non-qubes_dom0 VGs)
total_lvs=24 non_dom0_lvs=0

## TAG=VU-09-PATCHED-USER-ADDS-A-DISK start 2026-12-13T19:04:57Z host=dom0 boot_id=60b794cd-b4c8-4279-8156-fcb723c41433
Qubes release 4.3.2 (R4.3)
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch
driver              lvm_thin ephemeral_volatile  True
   devices file:
     IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
running: dom0 sys-firewall sys-net sys-usb

=== U0: fresh boot; sys-net's rc.local has written its PV (VG ver_guestvg) ===
   hints file:
     # Created by lvs pid 2774 Sun Dec 13 18:59:04 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     devs_hash: 979773529 1
   lvs as qubesd runs it (rc=0): qubes_dom0 24 LVs
   create on the default pool rc=0
   start rc=0

=== U1: the user adds a second LVM disk as the secondary-storage guide describes ===
   Physical volume "/dev/mapper/ver-sec-luks" successfully created.
   Volume group "ver_secpool" successfully created
   Thin pool volume with chunk size 64.00 KiB can address at most <15.88 TiB of data.
   Logical volume "poolhd0" created.
   devices file:
     IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
     IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-eb29877e74ae46e496bc8e20207da98a-ver-sec-luks PVID=m8c4L2rCa2hfJnKuPyeJ7duLrU8yAApy
   start of a qube in the second pool rc=0
   hints file:
     # Created by lvcreate pid 11067 Sun Dec 13 19:06:04 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     scan:/dev/mapper/ver-sec-luks pvid:m8c4L2rCa2hfJnKuPyeJ7duLrU8yAApy devn:253:35 vg:ver_secpool
     devs_hash: 3296803148 2
   lvs as qubesd runs it (rc=0): qubes_dom0 26 LVs, ver_secpool 3 LVs

=== U2: sys-net writes a VG named qubes_dom0 onto its volatile volume ===
SYSNET_WROTE_VG_NAMED_qubes_dom0
   first attempt: default pool: start of an existing qube rc=0, creating a qube rc=0
   hints file:
     # Created by lvcreate pid 11067 Sun Dec 13 19:06:04 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     scan:/dev/mapper/ver-sec-luks pvid:m8c4L2rCa2hfJnKuPyeJ7duLrU8yAApy devn:253:35 vg:ver_secpool
     devs_hash: 3296803148 2
   second attempt: default pool: start of an existing qube rc=0, creating a qube rc=0
   hints file:
     # Created by lvcreate pid 11067 Sun Dec 13 19:06:04 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     scan:/dev/mapper/ver-sec-luks pvid:m8c4L2rCa2hfJnKuPyeJ7duLrU8yAApy devn:253:35 vg:ver_secpool
     devs_hash: 3296803148 2
   lvs as qubesd runs it (rc=0): qubes_dom0 27 LVs, ver_secpool 3 LVs

=== U3: sys-net writes a VG named ver_secpool instead ===
SYSNET_WROTE_VG_NAMED_ver_secpool
   first attempt: second pool: start of an existing qube rc=0, creating a qube rc=0, growing a volume rc=0
   hints file:
     # Created by lvcreate pid 11067 Sun Dec 13 19:06:04 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     scan:/dev/mapper/ver-sec-luks pvid:m8c4L2rCa2hfJnKuPyeJ7duLrU8yAApy devn:253:35 vg:ver_secpool
     devs_hash: 3296803148 2
   second attempt: second pool: start of an existing qube rc=0, creating a qube rc=0, growing a volume rc=0
   at the same time: default pool: start of an existing qube rc=0, creating a qube rc=0
   hints file:
     # Created by lvcreate pid 11067 Sun Dec 13 19:06:04 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     scan:/dev/mapper/ver-sec-luks pvid:m8c4L2rCa2hfJnKuPyeJ7duLrU8yAApy devn:253:35 vg:ver_secpool
     devs_hash: 3296803148 2
   lvs as qubesd runs it (rc=0): qubes_dom0 27 LVs, ver_secpool 3 LVs

=== U4: sys-net goes back to its first payload (VG ver_guestvg) ===
SYSNET_RESTORED_PAYLOAD
   sys-net back to ver_guestvg: second pool: start of an existing qube rc=0, creating a qube rc=0, growing a volume rc=0
   sys-net back to ver_guestvg: default pool: start of an existing qube rc=0, creating a qube rc=0
   hints file:
     # Created by lvcreate pid 11067 Sun Dec 13 19:06:04 2026
     scan:/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da pvid:nOM9UharIOFpMyt4c4za3Hz028rmBkPI devn:253:0 vg:qubes_dom0
     scan:/dev/mapper/ver-sec-luks pvid:m8c4L2rCa2hfJnKuPyeJ7duLrU8yAApy devn:253:35 vg:ver_secpool
     devs_hash: 3296803148 2

## cleanup
  Volume group "ver_secpool" successfully removed
  Labels on physical volume "/dev/mapper/ver-sec-luks" successfully wiped.
   devices file:
     IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
VU-09-PATCHED-USER-ADDS-A-DISK DONE 2026-12-13T19:12:11Z
```
</details>

<details><summary>Official --finalize run again on the system upgraded with this change</summary>

```
================ 5. ARM 3 REVERT TO OFFICIAL SIGNED 4.2.5-1 (vu-arm3-revert) ================
## TAG=ARM3-REVERT start=2026-12-13T18:32:41Z host=dom0 boot_id=6af1184d-b459-4106-9d9d-0666ad12ff61
## revert qubes-dist-upgrade back to official signed 4.2.5-1.fc41
/root/ver/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm: digests signatures OK
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-dist-upgrade-4.2.5-1.fc41       ########################################
Cleaning up / removing...
qubes-dist-upgrade-4.2.5-1.1.u25ver.fc########################################
qubes-dist-upgrade-4.2.5-1.fc41.noarch
rpm -V clean
566:            vgimportdevices --all
## remove devices file created by Arm 2 so reverted stage 5 runs from the pre-stage-5 state
total 12
drwx------ 3 root root 4096 Dec 13 18:32 .
drwxr-xr-x 7 root root 4096 Dec 13 18:28 ..
drwx------ 2 root root 4096 Dec 13 18:32 backup
## running qubes (sys-net still running with ver_guestvg on @crypt): dom0 sys-firewall sys-net sys-usb
INFO: Saving log to /var/log/qubes-dist-upgrade.log
INFO: Please wait while running pre-checks...
Unable to connect to X server
WARNING: /!\ MAKE SURE YOU HAVE MADE A BACKUP OF ALL YOUR VMs AND dom0 DATA /!\
---> (STAGE 5) Synchronizing menu entries and supported features
default-dvm: Creating appmenus
sys-firewall: Creating appmenus
sys-usb: Creating appmenus
fedora-41-xfce: Creating appmenus
default-dvm: Creating appmenus
sys-net: Creating appmenus
sys-firewall: Creating appmenus
sys-net: Creating appmenus
sys-usb: Creating appmenus
---> (STAGE 5) Creating LVM devices cache
  Added 2 devices to devices file.
---> (STAGE 5) Updating PCI device IDs
---> (STAGE 5) Enabling minimal-netvm / minimal-usbvm services
---> (STAGE 5) Cleaning up salt
[... 64 lines of salt output left out here; the full log is u25vu-a2-post-reboot.txt ...]
---> (STAGE 5) Adjusting default kernel
Changing default kernel from 6.18.64-1.fc41 to 6.18.64-1.fc41
--> (STAGE 5) Preloading disposable qubes skipped (below 15GB RAM)
## reverted finalize rc=0 end=2026-12-13T18:32:52Z
## TAG=ARM3-REVERTED-POST-STAGE5 date=2026-12-13T18:32:52Z host=dom0 boot_id=6af1184d-b459-4106-9d9d-0666ad12ff61
Qubes release 4.3.2 (R4.3)
6.6.77-1.qubes.fc37.x86_64
qubes-release-4.3-6.fc41.noarch
lvm2-2.03.25-4.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes
dom0 sys-firewall sys-net sys-usb
## /etc/lvm/devices/system.devices
total 16
drwx------ 3 root root 4096 Dec 13 18:32 .
drwxr-xr-x 7 root root 4096 Dec 13 18:28 ..
drwx------ 2 root root 4096 Dec 13 18:32 backup
-rw------- 1 root root  552 Dec 13 18:32 system.devices
# LVM uses devices listed in this file.
# Created by LVM command vgimportdevices pid 13286 at Sun Dec 13 18:32:45 2026
# HASH=3453829814
HOSTNAME=dom0
VERSION=1.1.1
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## lvmconfig
use_devicesfile=1
scan_lvs=0
global_filter=["a|.*|"]
## lvmdevices
  Device /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh
  Device /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## sys-net dmesg marker
[   27.066848] ver: guest PV written to xvdc
## dom0 pvs --nohints (normal)
  PV                                                    VG          PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0  nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
## dom0 vgs --nohints (normal)
  VG          VG UUID                                #PV #LV
  qubes_dom0  c0x8wA-63Hd-rWxT-aXhH-UU56-M4Mp-xR3716   1  24
  ver_guestvg YmUbuu-1FZU-u0KF-q3Af-XyFX-Pckx-05cDh6   1   1
## dom0 pvs --nohints --devicesfile '' (unfiltered ground truth)
  PV                                                    VG          PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0  nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
## exact qubesd thin-pool lvs JSON command (non-qubes_dom0 VGs)
total_lvs=25 non_dom0_lvs=1
  NON_DOM0_LV: ver_guestvg vm-test-private 8388608B -wi-------
```
</details>

<details><summary>Regression checks: this change again on that system, a reboot, then normal use</summary>

```
## TAG=VU-10-ARM4-PATCHED-AGAIN start 2026-12-13T18:55:46Z host=dom0 boot_id=6af1184d-b459-4106-9d9d-0666ad12ff61
78e9b6789b7f0cb156715dfd01c8aba457a0a1ed3a3d71dab17398a4a9550b42  /root/ver/qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch.rpm
Cleaning up / removing...
qubes-dist-upgrade-4.2.5-1.fc41       ########################################
qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch
rpm -V clean
17:# devices this filter accepts go into it (see import_lvm_devices).
162:import_lvm_devices() {
469:                import_lvm_devices || echo "WARNING: failed, STAGE 5 will try again"
587:        import_lvm_devices
## devices file before (left by the revert arm):
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## devices file removed; running: dom0 sys-firewall sys-net sys-usb
## sys-net: [   27.066848] ver: guest PV written to xvdc
INFO: Saving log to /var/log/qubes-dist-upgrade.log
INFO: Please wait while running pre-checks...
WARNING: /!\ MAKE SURE YOU HAVE MADE A BACKUP OF ALL YOUR VMs AND dom0 DATA /!\
---> (STAGE 5) Synchronizing menu entries and supported features
---> (STAGE 5) Creating LVM devices cache
  Added 1 devices to devices file.
---> (STAGE 5) Updating PCI device IDs
---> (STAGE 5) Enabling minimal-netvm / minimal-usbvm services
---> (STAGE 5) Cleaning up salt
---> (STAGE 5) Adjusting default kernel
--> (STAGE 5) Preloading disposable qubes skipped (below 15GB RAM)
## patched finalize rc=0 end=2026-12-13T18:55:59Z
## TAG=ARM4-PATCHED-AGAIN-POST-STAGE5 date=2026-12-13T18:55:59Z host=dom0 boot_id=6af1184d-b459-4106-9d9d-0666ad12ff61
Qubes release 4.3.2 (R4.3)
6.6.77-1.qubes.fc37.x86_64
qubes-release-4.3-6.fc41.noarch
lvm2-2.03.25-4.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch
## running qubes
dom0 sys-firewall sys-net sys-usb
## /etc/lvm/devices/system.devices
total 16
drwx------ 3 root root 4096 Dec 13 18:55 .
drwxr-xr-x 7 root root 4096 Dec 13 18:28 ..
drwx------ 2 root root 4096 Dec 13 18:55 backup
-rw------- 1 root root  364 Dec 13 18:55 system.devices
# LVM uses devices listed in this file.
# Created by LVM command vgs pid 32949 at Sun Dec 13 18:55:52 2026
# HASH=656598091
HOSTNAME=dom0
VERSION=1.1.2
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## lvmconfig
use_devicesfile=1
scan_lvs=0
global_filter=["a|.*|"]
## lvmdevices
  Device /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da DEVNAME=/dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
## sys-net dmesg marker
[   27.066848] ver: guest PV written to xvdc
## dom0 pvs --nohints (normal)
  PV                                                    VG         PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0 nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
## dom0 vgs --nohints (normal)
  VG         VG UUID                                #PV #LV
  qubes_dom0 c0x8wA-63Hd-rWxT-aXhH-UU56-M4Mp-xR3716   1  24
## dom0 pvs --nohints --devicesfile '' (unfiltered ground truth)
  PV                                                    VG          PV UUID                               
  /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0  nOM9Uh-arIO-FpMy-t4c4-za3H-z028-rmBkPI
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
## exact qubesd thin-pool lvs JSON command (non-qubes_dom0 VGs)
total_lvs=24 non_dom0_lvs=0
VU-10 DONE 2026-12-13T18:56:00Z

## TAG=VU-11-MUST-KEEP-WORKING start 2026-12-13T19:01:24Z host=dom0 boot_id=60b794cd-b4c8-4279-8156-fcb723c41433
Qubes release 4.3.2 (R4.3)
6.6.77-1.qubes.fc37.x86_64
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.u25ver.fc41.noarch
running: dom0 sys-firewall sys-net sys-usb
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
pvs --nohints:
   PV                                                    VG        
   /dev/mapper/luks-f4f5f175-be0e-4528-bb3b-45ad769066da qubes_dom0
what the devices file hides: /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   ver_guestvg

=== K1: create, start, use and shut down a qube on the default pool ===
   create rc=0
   start rc=0
   | VER-REGR-OK
   | /dev/xvdb ext4
   |  2.0G
   run rc=0
   state: e2e-u25v-regr Halted

=== K2: grow its private volume to 3 GiB ===
   extend rc=0
   start rc=0
   | size of /rw now:  2.9G

=== K3: clone it and remove the clone ===
   clone rc=0
   | e2e-u25v-regrc: Cloning private volume
   remove of the clone rc=0

=== K4: back it up and verify the backup ===
   backup rc=0
   | 
   | 
   | 
   -rw-r--r-- 1 root root 61440 Dec 13 19:03 /root/ver-bak/qubes-2026-12-13T190253
   verify-only rc=0
   | qubesadmin.backup: -> Verifying e2e-u25v-regr...
   | qubesadmin.backup: -> Done.

=== K5: a disposable (gets a new encrypted volatile volume) ===
   | VER-DISP-OK
   disposable rc=0

=== K6: remove the qube ===
   remove rc=0

=== K7: LVM and qubesd afterwards ===
   lvmdevices --check rc=0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-f4f5f175be0e4528bb3b45ad769066da-luks-f4f5f175-be0e-4528-bb3b-45ad769066da PVID=nOM9UharIOFpMyt4c4za3Hz028rmBkPI
   lvm lines in qubesd's journal since the start of this script: 0
VU-11 DONE 2026-12-13T19:04:19Z
```
</details>

Written with AI assistance.
