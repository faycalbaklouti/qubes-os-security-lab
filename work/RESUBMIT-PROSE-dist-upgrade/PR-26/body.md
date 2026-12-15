A compromised qube can get one of its volumes onto the list of devices that LVM in dom0 uses, during an in-place upgrade from R4.2. The entry survives reboots, and LVM in dom0 can then read metadata supplied by the qube on later scans. The qube has to be running during stage 5 and keep a complete volume group on that volume. The net, firewall and USB qubes can be running then, and so can any qube listed with `--keep-running`.

[QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) treats this exposure of LVM in dom0 to a qube's data as a security issue. The systems at risk have an LVM pool in dom0 and either ephemeral volatile volumes or a second, non-LVM pool. Default installations aren't affected. Each system goes through this upgrade once. After a real upgrade of R4.2.4 with the official package, LVM in dom0 listed the logical volumes of two such qubes, even after a reboot. I haven't shown a qube imitating the disks of other qubes, reading their data, or running code in dom0.

R4.2 hid the volumes of both configurations from LVM with the default `global_filter` of its lvm2 package, the QSB-078 fix. R4.3 has no such default and uses the devices file instead. On an upgraded system, stage 5 builds that file with `vgimportdevices --all` from every complete volume group that LVM in dom0 sees while qubes run.

Stage 5 now applies the default filter of the [R4.2 lvm2 package](https://github.com/QubesOS/qubes-lvm2/blob/release4.2/lvm2-set-default-global_filter.patch) to both the `vgs` check and the import, with the same rules in the same order ([comparison](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/filter-rules.txt)). If `lvm.conf` sets a `global_filter`, stage 5 uses that one. QSB-078 advised users whose root device the default filter rejects to set their own filter. Forcing the default would leave their root volume group out of the devices file. Importing only the root volume group would be simpler, but it would drop other volume groups that R4.2 used, such as a pool on a second disk. `vgs` ignores `global_filter` while a devices file is in use, so the check now runs without one. So stage 5 now imports what the filter accepts when `--finalize` runs again over an empty devices file. In a [container test](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/container-empty-devices-file.txt), `main` left such a file empty.

I tested this on R4.2.4 from the official ISO, with the `fedora-41-xfce` template. `sys-net` had an ephemeral volatile volume and `work` was on the file pool. Each wrote a complete volume group onto its volatile volume at boot. From the disk saved after stage 3, I ran stages 4 to 6 once with the official RPM and once with an RPM built from the same source tree as this commit.

| Package | Devices file after stage 5 and after a reboot | `sys-net` then writes a volume group named `qubes_dom0` |
|---|---|---|
| official 4.2.5-1 | LUKS PV, volatile volumes of `sys-net` and `work` | starting and creating a qube fail |
| patched | LUKS PV only | starting and creating a qube succeed |

With the patched RPM the upgrade completed unattended. After both upgrades I could create, grow, clone, back up and remove a qube, and start a disposable. In separate stage 5 runs with the devices file removed, the patched RPM imported a second LUKS volume group, and one that only a `global_filter` in `lvm.conf` accepts. The Btrfs test system had no LVM pool, so it falls outside the configurations that QSB-078 lists. There both qubes were on the file-reflink pool. The official RPM added their volatile volumes to the devices file, and the patched RPM added none. I haven't tested a whole upgrade of a system whose root device needs its own `global_filter`. The logs, scripts and other cases are in the [proof folder](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/README.md).

On a system already upgraded with the official package, a repeated `--finalize` with the patched RPM leaves the qubes' entries in place, because stage 5 never removes an entry.

LVM in dom0 still reads the volume groups of running qubes between the package upgrade in stage 3 and the import in stage 5. Should stage 3 create the devices file too?

<details><summary>After stage 3, just before the disk for both runs was saved: no devices file, an accept-all filter, and LVM in dom0 already lists the volume group of work</summary>

Full log: [upgrade-stages-1-3.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/upgrade-stages-1-3.txt), its last block. `[...]` marks lines left out here.

```
### upgrade-stages-1-3.txt: after stage 3, before the reboot
## AFTER-STAGE-3-BEFORE-THE-REBOOT date=2026-12-14T18:42:41Z host=dom0 boot_id=4ecfc8f8-788b-4512-a3c2-140fb76ee7bd
Qubes release 4.3.2 (R4.3)
6.6.77-1.qubes.fc37.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes: dom0 work
## /etc/lvm/devices
total 8
[...]
cat: /etc/lvm/devices/system.devices: No such file or directory
## lvm-devices-import units: disabled disabled
## global_filter set in the LVM config: no
## effective settings: use_devicesfile=1 scan_lvs=0 global_filter=["a|.*|"]
## what the qubes wrote (their kernel logs)
work: [   28.673352] volume group written to xvdc
[...]
## pvs as dom0 uses LVM now
  PV                                                    VG          PV UUID                               
  /dev/loop7                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
[...]
```

</details>

<details><summary>Before, official qubes-dist-upgrade 4.2.5-1: stage 5 adds the volumes of two running qubes to the devices file, and they are still there after a reboot</summary>

Full logs: [official-stages-4-6.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/official-stages-4-6.txt), [official-stages-5-6-full-output.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/official-stages-5-6-full-output.txt), [official-after-reboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/official-after-reboot.txt). The output of stage 4, the template upgrade, is in [official-stage-4-full-output.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/official-stage-4-full-output.txt). `[...]` marks lines left out here: that output, the other lines that stages 5 and 6 print, two `dmesg` errors that the proof README explains, and listings that repeat the one before them.

```
### official-stages-4-6.txt: stage 4
## qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade --keep-running work --assumeyes
## stage 4 exit status: 0 2026-12-14T19:37:50Z
[...]
### official-stages-4-6.txt: between stage 4 and stage 5
## AFTER-STAGE-4-BEFORE-STAGE-5 date=2026-12-14T19:37:50Z host=dom0 boot_id=9ee0aa7d-e596-405e-bb6f-28e621105ee0
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
## /etc/lvm/devices
total 8
[...]
cat: /etc/lvm/devices/system.devices: No such file or directory
## lvm-devices-import units: disabled disabled
## global_filter set in the LVM config: no
## effective settings: use_devicesfile=1 scan_lvs=0 global_filter=["a|.*|"]
[...]
## dom0 block devices of those volumes
/dev/mapper/qubes_dom0-vm--sys--firewall--volatile@crypt
/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
/dev/mapper/qubes_dom0-vm--sys--usb--volatile@crypt
/dev/loop6 /var/lib/qubes/appvms/work/volatile.img
/dev/loop4 /var/lib/qubes/appvms/work/private.img
/dev/loop5 /var/lib/qubes/appvms/work/private-cow.img
## pvs as dom0 uses LVM now
  PV                                                    VG          PV UUID                               
  /dev/loop6                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
## vgs as dom0 uses LVM now
  VG          VG UUID                                #PV #LV
  qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1   1
  qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1   1
  qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1  26
[...]
## qubes-dist-upgrade --releasever=4.3 --finalize --check-supported-templates --keep-running work --assumeyes
## stages 5-6 exit status: 0 2026-12-14T19:38:38Z
### official-stages-5-6-full-output.txt: an excerpt of the output of that command
INFO: Saving log to /var/log/qubes-dist-upgrade.log
INFO: Please wait while running pre-checks...
[...]
WARNING: /!\ MAKE SURE YOU HAVE MADE A BACKUP OF ALL YOUR VMs AND dom0 DATA /!\
---> (STAGE 5) Synchronizing menu entries and supported features
[...]
---> (STAGE 5) Creating LVM devices cache
  Added 3 devices to devices file.
---> (STAGE 5) Updating PCI device IDs
[...]
---> (STAGE 5) Enabling minimal-netvm / minimal-usbvm services
[...]
---> (STAGE 5) Cleaning up salt
[...]
---> (STAGE 5) Adjusting default kernel
[...]
  Logical volume "Qubes42UpgradeBackup" successfully removed.
INFO: Removing /boot backup from /boot/qubes42upgrade-backup
--> (STAGE 5) Preloading disposable qubes skipped (below 15GB RAM)
---> (STAGE 6) Checking if all templates (and standalones) are supported in R4.3
[...]
### official-stages-4-6.txt: after stage 6
## dom0 snapshot left: 0; /boot backup left: 0
## AFTER-STAGE-6 date=2026-12-14T19:38:38Z host=dom0 boot_id=9ee0aa7d-e596-405e-bb6f-28e621105ee0
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
## /etc/lvm/devices
total 16
[...]
-rw------- 1 root root  672 Dec 14 19:38 system.devices
[...]
# Created by LVM command vgimportdevices pid 5689 at Mon Dec 14 19:38:28 2026
# HASH=2584194573
HOSTNAME=dom0
VERSION=1.1.1
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img DEVNAME=/dev/loop6 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf

### official-after-reboot.txt: after a reboot
## AFTER-A-REBOOT date=2026-12-14T19:43:32Z host=dom0 boot_id=383bb771-ef45-46ce-a12d-69631aee9313
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes: dom0 sys-net sys-usb work
[...]
## /etc/lvm/devices
total 16
[...]
-rw------- 1 root root  665 Dec 14 19:43 system.devices
[...]
# Created by LVM command lvcreate pid 3362 at Mon Dec 14 19:43:24 2026
# HASH=4043264918
HOSTNAME=dom0
VERSION=1.1.4
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img DEVNAME=/dev/loop6 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
## pvs as dom0 uses LVM now
  PV                                                    VG          PV UUID                               
  /dev/loop6                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
## lvmdevices --check
rc=0
## volume groups other than qubes_dom0 in the lvs command that qubesd runs:
  qube_netvg  data                                      -wi-------
  qube_workvg data                                      -wi-------
```

</details>

<details><summary>Before, official 4.2.5-1: sys-net then writes a volume group named qubes_dom0, and starting or creating a qube fails</summary>

Full log: [official-collision.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/official-collision.txt). The commands are quoted below from [collision.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/scripts/dom0/collision.sh).

```
### collision.sh, lines 8 to 20 and 24 to 37: the commands of both collision runs
try() {  # <label>
    timeout 600 qvm-start test-old > /tmp/t-op.out 2>&1; echo "   $1: start of an existing qube rc=$?"
    grep -v '^$' /tmp/t-op.out | tail -2 | cut -c1-220 | sed 's/^/      | /'
    qvm-shutdown --wait --timeout 120 test-old >/dev/null 2>&1 || qvm-kill test-old >/dev/null 2>&1
    qvm-create --class AppVM --template "$TPL" --label blue --prop netvm= test-new > /tmp/t-op.out 2>&1; echo "   $1: creating a qube rc=$?"
    grep -v '^$' /tmp/t-op.out | tail -2 | cut -c1-220 | sed 's/^/      | /'
    qvm-remove -f test-new >/dev/null 2>&1
    return 0
}
lvmstate() {
    echo "   vgs in dom0:"; vgs -o vg_name,vg_uuid,pv_count 2>&1 | sed 's/^/      /'
    echo "   devices in LVM's hints: $(grep '^scan:' /run/lvm/hints 2>/dev/null | cut -d' ' -f1 | sed 's/^scan://' | paste -sd' ')"
}
qvm-create --class AppVM --template "$TPL" --label blue --prop netvm= --prop memory=500 --prop maxmem=500 test-old; echo "create test-old rc=$?"
echo "=== A: before sys-net writes anything new"
lvmstate; try "before"
echo "=== B: sys-net writes a volume group named qubes_dom0 onto its volatile volume"
timeout 120 qvm-run -p -u root sys-net 'cat > /tmp/vg-dom0.img && dd if=/tmp/vg-dom0.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo written' < $T/vg-qubes_dom0.img 2>&1 | sed 's/^/   | /'
lvmstate
try "first attempt"; try "second attempt"; try "third attempt"
lvmstate
echo "   LVM lines in the journal of qubesd: $(journalctl -u qubesd --since "$START" --no-pager 2>/dev/null | grep -ciE 'multiple vgs|same name')"
journalctl -u qubesd --since "$START" --no-pager 2>/dev/null | grep -iE 'multiple vgs|same name' | tail -2 | cut -c1-240 | sed 's/^/      | /'
echo "=== C: sys-net writes its first volume group back"
timeout 120 qvm-run -p -u root sys-net 'dd if=/rw/hdr/pv.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo written' 2>&1 | sed 's/^/   | /'
try "after the first group is back"; try "once more"
lvmstate

### official-collision.txt
## name collision start=2026-12-14T19:47:28Z host=dom0 boot_id=383bb771-ef45-46ce-a12d-69631aee9313
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
create test-old rc=0
=== A: before sys-net writes anything new
   vgs in dom0:
        VG          VG UUID                                #PV
        qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1
        qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1
        qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/loop6 /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
   before: start of an existing qube rc=0
   before: creating a qube rc=0
=== B: sys-net writes a volume group named qubes_dom0 onto its volatile volume
   | written
   vgs in dom0:
        WARNING: VG name qubes_dom0 is used by VGs CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF and qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T.
        Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
        Device /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt has PVID 9cT0HXidx3SjUNWdLTy8OmNzrQpJap5u (devices file i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa)
        VG          VG UUID                                #PV
        qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1
        qubes_dom0  CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF   1
        qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/loop6 /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
   first attempt: start of an existing qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   first attempt: creating a qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   second attempt: start of an existing qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   second attempt: creating a qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   third attempt: start of an existing qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   third attempt: creating a qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   vgs in dom0:
        WARNING: VG name qubes_dom0 is used by VGs CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF and qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T.
        Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
        VG          VG UUID                                #PV
        qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1
        qubes_dom0  CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF   1
        qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: 
   LVM lines in the journal of qubesd: 3
      | Dec 14 19:48:23 dom0 qubesd[1925]:   Multiple VGs found with the same name: skipping qubes_dom0
      | Dec 14 19:48:23 dom0 qubesd[1925]:   Multiple VGs found with the same name: skipping qubes_dom0
=== C: sys-net writes its first volume group back
   | written
   after the first group is back: start of an existing qube rc=0
   after the first group is back: creating a qube rc=0
   once more: start of an existing qube rc=0
   once more: creating a qube rc=0
   vgs in dom0:
        VG          VG UUID                                #PV
        qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1
        qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1
        qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/loop6 /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
remove test-old rc=0
COLLISION DONE 2026-12-14T19:50:02Z
```

</details>

<details><summary>After, with this change: the devices file holds only the LUKS PV after stage 5 and after a reboot</summary>

Full logs: [patched-stages-4-6.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/patched-stages-4-6.txt), [patched-after-reboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/patched-after-reboot.txt). Apart from `Added 1 devices to devices file.`, the output of stages 5 and 6 is the same as in the official run, line for line ([official-stages-5-6-full-output.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/official-stages-5-6-full-output.txt), [patched-stages-5-6-full-output.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/patched-stages-5-6-full-output.txt)). The output of stage 4 is in [patched-stage-4-full-output.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/patched-stage-4-full-output.txt). `[...]` marks lines left out here: that output, the other lines of stages 5 and 6, two `dmesg` errors that the proof README explains, and listings that repeat the one before them.

```
### patched-stages-4-6.txt: stage 4
## qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade --keep-running work --assumeyes
## stage 4 exit status: 0 2026-12-14T20:01:48Z
[...]
### patched-stages-4-6.txt: between stage 4 and stage 5
## AFTER-STAGE-4-BEFORE-STAGE-5 date=2026-12-14T20:01:48Z host=dom0 boot_id=0b54cc60-7601-443c-846d-838860dabf75
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
## /etc/lvm/devices
total 8
[...]
cat: /etc/lvm/devices/system.devices: No such file or directory
## lvm-devices-import units: disabled disabled
## global_filter set in the LVM config: no
## effective settings: use_devicesfile=1 scan_lvs=0 global_filter=["a|.*|"]
[...]
## dom0 block devices of those volumes
/dev/mapper/qubes_dom0-vm--sys--firewall--volatile@crypt
/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
/dev/mapper/qubes_dom0-vm--sys--usb--volatile@crypt
/dev/loop6 /var/lib/qubes/appvms/work/volatile.img
/dev/loop4 /var/lib/qubes/appvms/work/private.img
/dev/loop5 /var/lib/qubes/appvms/work/private-cow.img
## pvs as dom0 uses LVM now
  PV                                                    VG          PV UUID                               
  /dev/loop6                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
## vgs as dom0 uses LVM now
  VG          VG UUID                                #PV #LV
  qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1   1
  qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1   1
  qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1  26
[...]
## qubes-dist-upgrade --releasever=4.3 --finalize --check-supported-templates --keep-running work --assumeyes
## stages 5-6 exit status: 0 2026-12-14T20:02:37Z
[...]
---> (STAGE 5) Creating LVM devices cache
  Added 1 devices to devices file.
---> (STAGE 5) Updating PCI device IDs
[...]
## dom0 snapshot left: 0; /boot backup left: 0
## AFTER-STAGE-6 date=2026-12-14T20:02:37Z host=dom0 boot_id=0b54cc60-7601-443c-846d-838860dabf75
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
## /etc/lvm/devices
total 16
[...]
-rw------- 1 root root  364 Dec 14 20:02 system.devices
[...]
# Created by LVM command vgs pid 5507 at Mon Dec 14 20:02:30 2026
# HASH=4140785851
HOSTNAME=dom0
VERSION=1.1.2
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ

### patched-after-reboot.txt: after a reboot
## AFTER-A-REBOOT date=2026-12-14T20:08:01Z host=dom0 boot_id=42d8442a-1f3d-4c76-b72a-3e063beea4db
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
## running qubes: dom0 sys-net sys-usb work
[...]
## /etc/lvm/devices
total 16
[...]
-rw------- 1 root root  364 Dec 14 20:02 system.devices
[...]
# Created by LVM command vgs pid 5507 at Mon Dec 14 20:02:30 2026
# HASH=4140785851
HOSTNAME=dom0
VERSION=1.1.2
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
## pvs as dom0 uses LVM now
  PV                                                    VG         PV UUID                               
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0 T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
## lvmdevices --check
rc=0
## volume groups other than qubes_dom0 in the lvs command that qubesd runs:
(none)
```

</details>

<details><summary>After, with this change: the same write by sys-net changes nothing, and starting and creating a qube still succeed</summary>

Full log: [patched-collision.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/patched-collision.txt). The commands are the same as in the official run, quoted in its section from [collision.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/scripts/dom0/collision.sh).

```
### patched-collision.txt
## name collision start=2026-12-14T20:12:04Z host=dom0 boot_id=42d8442a-1f3d-4c76-b72a-3e063beea4db
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
create test-old rc=0
=== A: before sys-net writes anything new
   vgs in dom0:
        VG         VG UUID                                #PV
        qubes_dom0 qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5
   before: start of an existing qube rc=0
   before: creating a qube rc=0
=== B: sys-net writes a volume group named qubes_dom0 onto its volatile volume
   | written
   vgs in dom0:
        VG         VG UUID                                #PV
        qubes_dom0 qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5
   first attempt: start of an existing qube rc=0
   first attempt: creating a qube rc=0
   second attempt: start of an existing qube rc=0
   second attempt: creating a qube rc=0
   third attempt: start of an existing qube rc=0
   third attempt: creating a qube rc=0
   vgs in dom0:
        VG         VG UUID                                #PV
        qubes_dom0 qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5
   LVM lines in the journal of qubesd: 0
=== C: sys-net writes its first volume group back
   | written
   after the first group is back: start of an existing qube rc=0
   after the first group is back: creating a qube rc=0
   once more: start of an existing qube rc=0
   once more: creating a qube rc=0
   vgs in dom0:
        VG         VG UUID                                #PV
        qubes_dom0 qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5
remove test-old rc=0
COLLISION DONE 2026-12-14T20:17:13Z
```

</details>

<details><summary>Stage 5 repeated with the devices file removed, including while sys-net shows a volume group named qubes_dom0: three entries with the official RPM, the LUKS PV only with this change</summary>

Full log: [patched-stage-5-cases.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/patched-stage-5-cases.txt). Commands: [finalize-cases.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/scripts/dom0/finalize-cases.sh). `[...]` marks lines left out here.

```
### patched-stage-5-cases.txt
## stage 5 cases start=2026-12-14T20:17:44Z host=dom0 boot_id=42d8442a-1f3d-4c76-b72a-3e063beea4db
Qubes release 4.3.2 (R4.3)
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
running: dom0 sys-firewall sys-net sys-usb work
devices file at the start:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
every PV dom0 could scan: /dev/loop6                                            qube_workvg;/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0 ;/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg 

=== 1: devices file removed, official package
   devices file removed
   installed: qubes-dist-upgrade-4.2.5-1.fc41.noarch
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 3 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf

=== 2: devices file removed, this change
   devices file removed
   installed: qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ

[...]
=== 7: sys-net shows a volume group that is also named qubes_dom0 while the import runs
   sys-net wrote vg-qubes_dom0.img
   every PV dom0 could scan: WARNING: VG name qubes_dom0 is used by VGs CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF and qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T.;Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.;/dev/loop6                                            qube_workvg;/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0 ;/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qubes_dom0 
--- 7a: official package
   devices file removed
   installed: qubes-dist-upgrade-4.2.5-1.fc41.noarch
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   WARNING: VG name qubes_dom0 is used by VGs CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF and qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T.
   |   Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
   |   WARNING: VG name qubes_dom0 is used by VGs CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF and qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T.
   |   Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
   |   Added 3 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=9cT0HXidx3SjUNWdLTy8OmNzrQpJap5u
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
--- 7b: this change
   devices file removed
   installed: qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   sys-net wrote vg-qube_netvg.img
```

</details>

<details><summary>Normal use after both upgrades, and stage 5 cases with this change: a second LUKS volume group, a global_filter set in lvm.conf, repeated runs</summary>

Full logs: [patched-normal-use.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/patched-normal-use.txt), [official-normal-use.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/official-normal-use.txt), [patched-stage-5-cases.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/patched-stage-5-cases.txt). The normal-use commands are quoted below from [normal-use.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/scripts/dom0/normal-use.sh). The stage 5 cases ran [finalize-cases.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/scripts/dom0/finalize-cases.sh). `[...]` marks lines left out here.

```
### patched-normal-use.txt
## normal use start=2026-12-14T20:08:38Z host=dom0 boot_id=42d8442a-1f3d-4c76-b72a-3e063beea4db
Qubes release 4.3.2 (R4.3)
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
running: dom0 sys-firewall sys-net sys-usb work
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
=== 1: create, start, use and shut down a qube on the default pool
   create rc=0
   start rc=0
   | it-runs
   | /dev/xvdb ext4
   |  2.0G
   run rc=0
   state: test-app Halted
=== 2: grow its private volume to 3 GiB
   extend rc=0
   start rc=0
   | size of /rw now:  2.9G
=== 3: clone it and remove the clone
   clone rc=0
   | test-clone: Cloning private volume
   remove of the clone rc=0
=== 4: back it up and verify the backup
   backup rc=0
   | 
   | 
   verify-only rc=0
   | qubesadmin.backup: -> Verifying test-app...
   | qubesadmin.backup: -> Done.
=== 5: a disposable (gets a new ephemeral volatile volume)
   | disposable-runs
   disposable rc=0
=== 6: remove the qube
   remove rc=0
=== 7: LVM and qubesd afterwards
   lvmdevices --check rc=0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   LVM lines in the journal of qubesd since the start: 0
NORMAL USE DONE 2026-12-14T20:11:24Z

### normal-use.sh, lines 10 to 38: the commands of both normal-use runs
echo "=== 1: create, start, use and shut down a qube on the default pool"
qvm-create --class AppVM --template "$TPL" --label green --prop netvm= --prop memory=500 --prop maxmem=500 $Q; echo "   create rc=$?"
timeout 900 qvm-start $Q; echo "   start rc=$?"; wait_qrexec $Q
timeout 120 qvm-run -p $Q 'echo it-runs; findmnt -no SOURCE,FSTYPE /rw; df -h --output=size /rw | tail -1' 2>&1 | sed 's/^/   | /'; echo "   run rc=${PIPESTATUS[0]}"
stop_vm $Q; echo "   state: $(qvm-ls --raw-data --fields NAME,STATE $Q | tr '|' ' ')"
echo "=== 2: grow its private volume to 3 GiB"
qvm-volume extend $Q:private 3221225472; echo "   extend rc=$?"
timeout 900 qvm-start $Q; echo "   start rc=$?"; wait_qrexec $Q
timeout 120 qvm-run -p $Q 'df -h --output=size /rw | tail -1' 2>&1 | sed 's/^/   | size of \/rw now: /'
stop_vm $Q
echo "=== 3: clone it and remove the clone"
qvm-clone $Q test-clone > /tmp/t-op.out 2>&1; echo "   clone rc=$?"; tail -1 /tmp/t-op.out | sed 's/^/   | /'
qvm-remove -f test-clone; echo "   remove of the clone rc=$?"
echo "=== 4: back it up and verify the backup"
rm -rf /root/t/bak; mkdir -p /root/t/bak; echo backuppass > /root/t/bak/pp
timeout 1200 qvm-backup --yes --passphrase-file /root/t/bak/pp /root/t/bak $Q < /dev/null > /root/t/bak/backup.out 2>&1; echo "   backup rc=$?"
tail -n 2 /root/t/bak/backup.out | sed 's/^/   | /'
BAK=$(ls -t /root/t/bak/qubes-* 2>/dev/null | head -1)
if [ -n "$BAK" ]; then
    echo y | timeout 1200 qvm-backup-restore --verify-only --passphrase-file /root/t/bak/pp "$BAK" > /root/t/bak/verify.out 2>&1; echo "   verify-only rc=${PIPESTATUS[1]}"
    grep -E 'Verifying|Done|rror' /root/t/bak/verify.out | head -5 | sed 's/^/   | /'
else
    echo "   no backup file, verify not run"
fi
rm -rf /root/t/bak
echo "=== 5: a disposable (gets a new ephemeral volatile volume)"
timeout 900 qvm-run -p --dispvm=default-dvm 'echo disposable-runs' 2>&1 | tail -2 | sed 's/^/   | /'; echo "   disposable rc=${PIPESTATUS[0]}"
echo "=== 6: remove the qube"
qvm-remove -f $Q; echo "   remove rc=$?"

### official-normal-use.txt
## normal use start=2026-12-14T19:44:02Z host=dom0 boot_id=383bb771-ef45-46ce-a12d-69631aee9313
Qubes release 4.3.2 (R4.3)
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
running: dom0 sys-firewall sys-net sys-usb work
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
=== 1: create, start, use and shut down a qube on the default pool
   create rc=0
   start rc=0
   | it-runs
   | /dev/xvdb ext4
   |  2.0G
   run rc=0
   state: test-app Halted
=== 2: grow its private volume to 3 GiB
   extend rc=0
   start rc=0
   | size of /rw now:  2.9G
=== 3: clone it and remove the clone
   clone rc=0
   | test-clone: Cloning private volume
   remove of the clone rc=0
=== 4: back it up and verify the backup
   backup rc=0
   | 
   | 
   verify-only rc=0
   | qubesadmin.backup: -> Verifying test-app...
   | qubesadmin.backup: -> Done.
=== 5: a disposable (gets a new ephemeral volatile volume)
   | disposable-runs
   disposable rc=0
=== 6: remove the qube
   remove rc=0
=== 7: LVM and qubesd afterwards
   lvmdevices --check rc=0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
   LVM lines in the journal of qubesd since the start: 0
NORMAL USE DONE 2026-12-14T19:46:43Z

### patched-stage-5-cases.txt
=== 3: this change again, on the file it has just written
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   lines that mention global_filter in the output of that run: 0

=== 4: this change on an empty devices file
   devices file emptied
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ

=== 5: a second LUKS volume group exists when the import runs
     Physical volume "/dev/mapper/second-luks" successfully created.
     Volume group "second_vg" successfully created
     WARNING: Logical volume second_vg/data not zeroed.
     Logical volume "data" created.
   devices file removed
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 2 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-01b452c8de9444b2b07babf205b973a1-second-luks PVID=PijTNnmeZu6f6oJwRqPR4VBUmqaFjJSL
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ

=== 6: a volume group on a device the R4.2 default rejects (a plain loop device)
     Physical volume "/dev/loop10" successfully created.
     Volume group "plain_vg" successfully created
     WARNING: Logical volume plain_vg/data not zeroed.
     Logical volume "data" created.
--- 6a: no global_filter in lvm.conf
   devices file removed
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 2 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-01b452c8de9444b2b07babf205b973a1-second-luks PVID=PijTNnmeZu6f6oJwRqPR4VBUmqaFjJSL
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
--- 6b: lvm.conf sets a global_filter that accepts LUKS devices and that loop device
   lvm.conf now has: 	global_filter=["a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|","a|^/dev/loop10$|","r|.*|"]
   devices file removed
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 3 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-01b452c8de9444b2b07babf205b973a1-second-luks PVID=PijTNnmeZu6f6oJwRqPR4VBUmqaFjJSL
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/root/t/plain.img PVID=HDtkqufTMoqM2RRDCihkzddsRX5Upy28
   lvm.conf put back: global_filter set: 0
     Volume group "plain_vg" successfully removed
     Labels on physical volume "/dev/loop10" successfully wiped.
     Volume group "second_vg" successfully removed
     Labels on physical volume "/dev/mapper/second-luks" successfully wiped.

=== end state
   devices file removed
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   lvmdevices --check rc=0
     PV                                                    VG        
     /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0
STAGE 5 CASES DONE 2026-12-14T20:21:13Z
```

</details>

<details><summary>Container test of both stage 5 blocks on an empty devices file, with lvm2 2.03.25 as in R4.3.2: main leaves the file empty, this change imports the volume group</summary>

Full log: [container-empty-devices-file.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/container-empty-devices-file.txt). `[...]` marks repeats of the device-mapper lines that the log explains at its start. Script: [inner.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/scripts/container/inner.sh). The commit 6974a16 named in the log is the unsigned commit with the tree `d307e4e6` that this PR ships.

```
### container-empty-devices-file.txt
## 2026-12-15T10:51:45Z host=container-host boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a
## scripts: main 2e50777 tree 47a368be5d9cf127a2f96c89bd5b3fe41fa9ef1b, branch 6974a16 tree d307e4e6be6561c3fb69ec0aad12f11683dbfa6b
## the container sees one block device: /dev/loop3p1 (partition 1 of a 64 MiB loop device)
lvm2-2.03.25-4.fc41.x86_64
## The device-mapper lines come from the container, which has no /dev/mapper/control; none of these commands needs it.
  /dev/mapper/control: mknod failed: Operation not permitted
  Failure to communicate with kernel device-mapper driver.
  Check that device-mapper is available in the kernel.
  Incompatible libdevmapper 1.02.199 (2024-07-12) and kernel driver (unknown version).
  Physical volume "/dev/loop3p1" successfully created.
  [...]
  Volume group "testvg" successfully created
## volume groups LVM finds when it ignores the devices file:
  [...]
  testvg /dev/loop3p1

=== main: stage 5 block, the devices file exists and is empty
   block: 7 lines cut from main-qubes-dist-upgrade-r4.3.sh
   | + echo '---> (STAGE 5) Creating LVM devices cache'
   | ---> (STAGE 5) Creating LVM devices cache
   | ++ vgs
   |   [...]
   | + '[' -n '' ']'
   | + lvmdevices --refresh --update
   |   PRODUCT_UUID=<removed>: add
   |   Updated devices file to version 1.1.1
   entries in the devices file afterwards: 0

=== branch: stage 5 block, the devices file exists and is empty
   block: 24 lines cut from branch-qubes-dist-upgrade-r4.3.sh
   | + echo '---> (STAGE 5) Creating LVM devices cache'
   | ---> (STAGE 5) Creating LVM devices cache
   | + lvm_filter=()
   | + lvmconfig --typeconfig current
   | + grep -q '^\s*global_filter='
   | + lvm_filter=(--config 'devices/global_filter=[
   |                 "a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|",
   |                 "a|^/dev/nvme[0-9]+n[0-9]+(p[0-9]+)?$|",
   |                 "a|^/dev/sd[a-z]+[0-9]*$|",
   |                 "a|^/dev/md[0-9]+(p[0-9]+)?$|",
   |                 "r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-qubes|",
   |                 "r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-vm|",
   |                 "r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-.*@crypt$|",
   |                 "a|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-trusted-crypt-|",
   |                 "a|^/dev/loop[0-9]+p[0-9]+$|",
   |                 "r|.*|" ]')
   | ++ vgs --devicesfile '' --config 'devices/global_filter=[
   |                 "a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|",
   |                 "a|^/dev/nvme[0-9]+n[0-9]+(p[0-9]+)?$|",
   |                 "a|^/dev/sd[a-z]+[0-9]*$|",
   |                 "a|^/dev/md[0-9]+(p[0-9]+)?$|",
   |                 "r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-qubes|",
   |                 "r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-vm|",
   |                 "r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-.*@crypt$|",
   |                 "a|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-trusted-crypt-|",
   |                 "a|^/dev/loop[0-9]+p[0-9]+$|",
   |                 "r|.*|" ]'
   |   [...]
   | + '[' -n '  VG     #PV #LV #SN Attr   VSize  VFree 
   |   testvg   1   0   0 wz--n- 60.00m 60.00m' ']'
   | + vgimportdevices --all --config 'devices/global_filter=[
   |                 "a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|",
   |                 "a|^/dev/nvme[0-9]+n[0-9]+(p[0-9]+)?$|",
   |                 "a|^/dev/sd[a-z]+[0-9]*$|",
   |                 "a|^/dev/md[0-9]+(p[0-9]+)?$|",
   |                 "r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-qubes|",
   |                 "r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-vm|",
   |                 "r|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-.*@crypt$|",
   |                 "a|^/dev/disk/by-id/dm-uuid-CRYPT-PLAIN-trusted-crypt-|",
   |                 "a|^/dev/loop[0-9]+p[0-9]+$|",
   |                 "r|.*|" ]'
   |   [...]
   |   Added 1 devices to devices file.
   entries in the devices file afterwards: 1
      IDTYPE=devname IDNAME=/dev/loop3p1 DEVNAME=/dev/loop3p1 PVID=dOXHPc90TOHVbgORH29mSE5vvreXd2qs PART=1
## container exit status: 0
## loop devices left on pv.img: 0
```

</details>

<details><summary>No LVM pool in dom0 (R4.2.4 on Btrfs, upgraded the same way): the official stage 5 adds the volatile volumes of two running qubes, this change adds none</summary>

Full logs: [btrfs-official-stages-4-6.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/btrfs-official-stages-4-6.txt), [btrfs-official-after-reboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/btrfs-official-after-reboot.txt), [btrfs-patched-stages-4-6.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/btrfs-patched-stages-4-6.txt), [btrfs-patched-after-reboot.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/btrfs-patched-after-reboot.txt). `[...]` marks lines left out here: the output of stage 4, the other lines of stages 5 and 6, and listings shown elsewhere in the same log.

```
### btrfs-official-stages-4-6.txt
## qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade --keep-running work --assumeyes
## stage 4 exit status: 0 2026-12-14T22:46:25Z
[...]
## AFTER-STAGE-4-BEFORE-STAGE-5 date=2026-12-14T22:46:25Z host=dom0 boot_id=5a312d1b-96db-4cef-a599-6232577187d4
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
[...]
## pvs as dom0 uses LVM now
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  PV          VG          PV UUID                               
  /dev/loop10 qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
  /dev/loop17 qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
[...]
## qubes-dist-upgrade --releasever=4.3 --finalize --check-supported-templates --keep-running work --assumeyes
## stages 5-6 exit status: 0 2026-12-14T22:47:10Z
[...]
---> (STAGE 5) Creating LVM devices cache
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  Cannot update volume group qube_netvg with duplicate PV devices.
  Failed to write device ids in VG metadata.
  Added 2 devices to devices file.
---> (STAGE 5) Updating PCI device IDs
[...]
## dom0 snapshot left: 0; /boot backup left: 0
## AFTER-STAGE-6 date=2026-12-14T22:47:10Z host=dom0 boot_id=5a312d1b-96db-4cef-a599-6232577187d4
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
## /etc/lvm/devices
total 4
[...]
-rw------- 1 root root 423 Dec 14 22:47 system.devices
[...]
# Created by LVM command vgimportdevices pid 3636 at Mon Dec 14 22:47:00 2026
# HASH=2876838074
HOSTNAME=dom0
VERSION=1.1.1
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile-dirty.img DEVNAME=/dev/loop17 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/sys-net/volatile-dirty.img DEVNAME=/dev/loop10 PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
[...]

### btrfs-official-after-reboot.txt
## AFTER-A-REBOOT date=2026-12-14T22:50:43Z host=dom0 boot_id=91368922-2988-46de-8933-31269a21f7f9
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes: dom0 sys-net sys-usb work
## /etc/lvm/devices
total 4
[...]
-rw------- 1 root root 411 Dec 14 22:50 system.devices
[...]
# Created by LVM command pvs pid 2656 at Mon Dec 14 22:50:43 2026
# HASH=3613159118
HOSTNAME=dom0
VERSION=1.1.3
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile-dirty.img DEVNAME=/dev/loop17 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/sys-net/volatile-dirty.img DEVNAME=/dev/loop10 PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
[...]
## pvs as dom0 uses LVM now
  PV          VG          PV UUID                               
  /dev/loop10 qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
  /dev/loop17 qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
## vgs as dom0 uses LVM now
  VG          VG UUID                                #PV #LV
  qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1   1
  qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1   1
[...]
## lvmdevices --check
rc=0
## volume groups other than qubes_dom0 in the lvs command that qubesd runs:
  qube_netvg  data -wi-------
  qube_workvg data -wi-------

### btrfs-patched-stages-4-6.txt
## qubes-dist-upgrade --releasever=4.3 --template-standalone-upgrade --keep-running work --assumeyes
## stage 4 exit status: 0 2026-12-14T22:46:50Z
[...]
## AFTER-STAGE-4-BEFORE-STAGE-5 date=2026-12-14T22:46:50Z host=dom0 boot_id=bcf9336c-c8e4-48c5-987a-e44a9ee87cce
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
[...]
## pvs as dom0 uses LVM now
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  PV          VG          PV UUID                               
  /dev/loop10 qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
  /dev/loop18 qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
[...]
## qubes-dist-upgrade --releasever=4.3 --finalize --check-supported-templates --keep-running work --assumeyes
## stages 5-6 exit status: 0 2026-12-14T22:47:33Z
[...]
---> (STAGE 5) Creating LVM devices cache
  HOSTNAME=dom0: add
  Updated devices file to version 1.1.1
---> (STAGE 5) Updating PCI device IDs
[...]
## dom0 snapshot left: 0; /boot backup left: 0
## AFTER-STAGE-6 date=2026-12-14T22:47:33Z host=dom0 boot_id=bcf9336c-c8e4-48c5-987a-e44a9ee87cce
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
## /etc/lvm/devices
total 4
[...]
-rw------- 1 root root 159 Dec 14 22:47 system.devices
[...]
# Created by LVM command lvmdevices pid 3587 at Mon Dec 14 22:47:25 2026
# HASH=1890461836
HOSTNAME=dom0
VERSION=1.1.1
[...]

### btrfs-patched-after-reboot.txt
## AFTER-A-REBOOT date=2026-12-14T22:51:02Z host=dom0 boot_id=f966d621-c29d-4191-82e5-c97fcd49e268
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
## running qubes: dom0 sys-net sys-usb work
## /etc/lvm/devices
total 4
[...]
-rw------- 1 root root 159 Dec 14 22:47 system.devices
[...]
# Created by LVM command lvmdevices pid 3587 at Mon Dec 14 22:47:25 2026
# HASH=1890461836
HOSTNAME=dom0
VERSION=1.1.1
[...]
## pvs as dom0 uses LVM now
## vgs as dom0 uses LVM now
[...]
## lvmdevices --check
rc=0
## volume groups other than qubes_dom0 in the lvs command that qubesd runs:
(none)
```

</details>

<details><summary>Already upgraded by the official package: this change kept the entries for the volatile volumes of both qubes, and lvmdevices --deldev removed them</summary>

Full log: [official-then-this-change.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/official-then-this-change.txt). Commands: [limit.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/scripts/dom0/limit.sh). `[...]` marks lines left out here.

```
### official-then-this-change.txt
## limit start=2026-12-14T19:50:25Z host=dom0 boot_id=383bb771-ef45-46ce-a12d-69631aee9313
devices file after the official upgrade:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
qubes-dist-upgrade-4.2.5-1.fc41       ########################################
qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
=== the patched package, stage 5 again
[...]
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
[...]
$ grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img DEVNAME=/dev/loop6 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
$ lvmdevices --deldev /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
   rc=0
$ lvmdevices --deldev /dev/loop6
   rc=0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
  PV                                                    VG        
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0
LIMIT DONE 2026-12-14T19:50:46Z
```

</details>

<details><summary>Package build and lint: only the upgrade script differs in the RPM payload, and shellcheck reports the same findings as on main</summary>

Full logs: [package-build.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/package-build.txt), [shellcheck.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/logs/shellcheck.txt). The commits 2826c7a0 and 6974a16 in these logs are unsigned commits with the tree `d307e4e6` that this PR ships. shellcheck ran as `shellcheck qubes-dist-upgrade.sh scripts/*.sh` on both trees. `[...]` marks lines left out here: key and file listings, the diff of the script, and file hashes.

```
### package-build.txt
## where: host=build-host boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636 date=2026-12-14T17:04:36Z
base=2e5077735aaba6dd9bdceba331f6406ff14805f5 head=2826c7a0256a9d01c977a78ab26cdc0acd8659a8 tree=d307e4e6be6561c3fb69ec0aad12f11683dbfa6b
[...]
## container: Fedora release 41 (Forty One) FC=41
rpm-build-4.20.1-1.fc41.x86_64 ShellCheck-0.10.0-3.fc41.x86_64
/work/official/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm: digests signatures OK
rpmbuild 1.0.main.fc41: ok, warning lines: 2
rpmbuild 1.1.pr26.fc41: ok, warning lines: 2
--- official fc41 package against the rebuild of main (same procedure as the patched build):
identical payload
--- official fc41 package against the patched build:
Files usr/lib/qubes/qubes-dist-upgrade-r4.3.sh and usr/lib/qubes/qubes-dist-upgrade-r4.3.sh differ
--- the differing file:
[...]
--- file list and requires:
same file list
same requires
--- bash -n and shellcheck on the packaged r4.3 script:
bash -n ok
shellcheck -S warning findings: official=2 patched=2
shellcheck -S style findings: official=5 patched=5
[...]
## container: Fedora release 37 (Thirty Seven) FC=37
rpm-build-4.18.2-1.fc37.x86_64 ShellCheck-0.8.0-3.fc37.x86_64
/work/official/qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm: digests signatures OK
rpmbuild 1.0.main.fc37: ok, warning lines: 2
rpmbuild 1.1.pr26.fc37: ok, warning lines: 2
--- official fc37 package against the rebuild of main (same procedure as the patched build):
identical payload
--- official fc37 package against the patched build:
Files usr/lib/qubes/qubes-dist-upgrade-r4.3.sh and usr/lib/qubes/qubes-dist-upgrade-r4.3.sh differ
--- the differing file:
[...]
--- file list and requires:
same file list
same requires
--- bash -n and shellcheck on the packaged r4.3 script:
bash -n ok
shellcheck -S warning findings: official=2 patched=2
shellcheck -S style findings: official=5 patched=5
[...]
BUILD_DONE
BUILD_EXIT=0

### shellcheck.txt
## 2026-12-14T23:12:34Z host=build-host shellcheck version: 0.9.0
[...]
## branch 6974a16 tree d307e4e6be6561c3fb69ec0aad12f11683dbfa6b
exit status 1  findings: 8
## main 2e50777 tree 47a368be5d9cf127a2f96c89bd5b3fe41fa9ef1b
exit status 1  findings: 8
[...]
## the two lists without line and column numbers
identical: the change adds no finding
## bash -n
ok qubes-dist-upgrade.sh
ok scripts/qubes-dist-upgrade-r4.2.sh
ok scripts/qubes-dist-upgrade-r4.3.sh
ok scripts/qubes-dist-upgrade-r4.3-vm.sh
ok scripts/upgrade-template-standalone.sh
```

</details>

QubesOS/qubes-issues#9421

Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2, Gemini 4 Neon and Claude Opus 5.5, patch by Claude Fable 5.2 with its commit message revised by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5 with fold summaries by Claude Fable 5.2.

Written with AI assistance.
