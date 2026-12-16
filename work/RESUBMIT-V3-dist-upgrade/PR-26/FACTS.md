# Fact sheet: QubesOS/qubes-dist-upgrade#26

The PR has one commit, "Import LVM devices with the R4.2 default filter"; its message and diff are in the diff file. Start from the commit message. The PR title becomes the commit subject plus `[sec:mid]`. Placement hints in brackets: [V] visible text, [T] the bold Testing and verification fold, [F] a plain fold below it, [P] proof page only, [X] leave out.

## Security grounds [V, first]

1. Attacker: a compromised qube that runs during stage 5 (`--finalize`) of the in-place upgrade from R4.2 to R4.3. The script keeps sys-net, sys-firewall and sys-usb running then, and any qube named with `--keep-running`.
2. What it controls: the content of its own writable volume, when that volume is an ephemeral volatile volume or belongs to a file-backed pool next to the LVM pool. It can write an LVM volume group there.
3. Boundary: qube to dom0. Stage 5 adds that volume to dom0's LVM devices file, so LVM in dom0 reads the metadata the qube writes there on every later scan, also after reboots.
4. QSB-078 (2022, R4.0 and R4.1) treated this exposure as a security issue. Its words: "a malicious qube that controls a non-LVM, writable storage volume may "confuse" the LVM in dom0 about which storage devices should be used. This may prevent many management actions on qubes from being performed, including creating, removing, starting, and resizing." Its fix, the default `global_filter` of the Qubes lvm2 package, is still in the lvm2 package of R4.2.
5. Precondition: one of the two setups QSB-078 names, ephemeral volatile volumes or an LVM pool next to a non-LVM pool. A default install is not affected.
6. Shown in a real upgrade from R4.2.4 to R4.3.2 with the official qubes-dist-upgrade 4.2.5-1: stage 5 added the volatile volumes of sys-net and of a qube on a file pool to the devices file, and both entries were still there after a reboot. When sys-net then wrote a volume group named `qubes_dom0`, starting a qube and creating a qube failed in 3 of 3 attempts.
7. [P] Not shown: a qube imitating another qube's disks, or code running in dom0.

## Cause [V]

8. R4.2 hides such volumes from LVM with the default `global_filter` built into its lvm2 package. R4.3 uses Fedora's lvm2, which has no such default, and relies on the devices file instead (QubesOS/qubes-issues#9421).
9. An upgraded system gets its devices file in stage 5 from `vgimportdevices --all`. It adds the PVs of every complete volume group that dom0 can see at that moment, including groups that running qubes wrote on their own volumes.

## The change [V]

10. Stage 5 passes the ten rules of the R4.2 default `global_filter` to `vgs` and `vgimportdevices --all` with `--config`, unless `lvm.conf` sets a `global_filter` of its own. The import then accepts what R4.2 accepted.
11. [X: the code comment says it] `vgs` also gets `--devicesfile ""`, because LVM ignores `global_filter` while a devices file is in use, which is the case on a repeat `--finalize`.
12. [V, one clause] One behaviour change beyond the fix: a repeat `--finalize` over a devices file that exists but is empty now imports the PVs the filter accepts. `main` leaves such a file empty.

## Why this design [V only where the maintainer would ask]

13. A `global_filter` in `lvm.conf` wins. QSB-078 told users with customized storage to make sure the filter allows the device that holds their root volume group, so some systems set a filter of their own. Forcing the R4.2 default on them would leave out the devices their own filter accepts.
14. Importing only the root volume group (`vgimportdevices --rootvg`) or only the Qubes pools would drop a second volume group, such as a pool on a second disk, from LVM after the upgrade.
15. The rules are written out because Fedora's lvm2 doesn't have them. They are the same ten rules, in the same order, as the R4.2 lvm2 patch: https://github.com/QubesOS/qubes-lvm2/blob/release4.2/lvm2-set-default-global_filter.patch

## Limits

16. [V, one sentence] A system that the official package already upgraded keeps its entries, also when `--finalize` runs again with this change, because the import only adds entries. The proof page shows how to list and remove them.
17. [V, last, as a direct question] Between the package swap in stage 3 and stage 5, dom0 has neither the R4.2 filter nor a devices file, with or without this change, so LVM in dom0 reads the qubes' volume groups during that time. The question for the maintainer: should stage 3 create the devices file as well, or should that be a separate change?

## Testing and verification [T: three to five plain sentences in all, then the proof link]

18. Where: a real in-place upgrade of R4.2.4, installed from the official ISO, to R4.3.2, on a test system with both QSB-078 setups: sys-net with an ephemeral volatile volume, and a qube `work` on a file pool next to the LVM pool. At every boot each writes a volume group onto its volatile volume, standing in for a compromised qube. Stages 1 to 3 ran once; stages 4 to 6 then ran twice from the same saved disk, once with the official signed 4.2.5-1 and once with this commit built as an RPM from the repository's spec file.
19. Before: stage 5 added 3 devices (dom0's LUKS PV and the volatile volumes of sys-net and `work`). After a reboot the `lvs` command that qubesd runs listed both qubes' volume groups, and the `qubes_dom0` write made starting and creating qubes fail, 3 of 3.
20. After: stage 5 added 1 device, dom0's LUKS PV, and the file was the same after a reboot. The same write had no effect: 3 of 3 attempts succeeded.
21. Reverted: on the upgraded system, with the devices file removed, the official stage 5 added all three devices again, and this change again added only the LUKS PV.
22. Normal use with the change: the unattended upgrade finished with exit status 0 and the system booted. On the default pool a qube could be created, started, grown, cloned, backed up and verified, and removed, and a disposable started. A second LUKS volume group was imported too, and a volume group on a device the R4.2 default rejects was imported only when `lvm.conf` set a `global_filter` that accepts it. The same upgrade of an R4.2.4 system on Btrfs, with no LVM in dom0, left the devices file without entries (the official package adds the volumes of the two qubes), and normal use passed.
23. Not tested: the interactive path (every run used `--assumeyes`, and the change adds no prompt), UEFI, real hardware, Debian and Whonix templates, and a whole upgrade of a system whose root device the R4.2 default rejects.
24. Proof page, with the full logs and the model for each step: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66aa8232dd410cff307ee04896806a127b10adf5/proofs/QubesOS__qubes-dist-upgrade__26/README.md

## Decisive lines [F: verbatim, from the logs on the proof page]

Stages 5 and 6 ran with `qubes-dist-upgrade --releasever=4.3 --finalize --check-supported-templates --keep-running work --assumeyes` in both runs.

Before, official 4.2.5-1: stage 5 and the devices file it left (`official-stages-4-6.txt`), then sys-net's `qubes_dom0` write (`official-collision.txt`):

```
---> (STAGE 5) Creating LVM devices cache
  Added 3 devices to devices file.
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img DEVNAME=/dev/loop6 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
```

```
   first attempt: start of an existing qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   first attempt: creating a qube rc=1
```

After, with this change (`patched-stages-4-6.txt`, then `patched-collision.txt`):

```
---> (STAGE 5) Creating LVM devices cache
  Added 1 devices to devices file.
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
```

```
   first attempt: start of an existing qube rc=0
   first attempt: creating a qube rc=0
```

## References [V, last lines]

25. `Related to QubesOS/qubes-issues#9421` (the R4.3 switch to the devices file, for which the stage 5 import was added). Nothing here closes an issue.
26. QSB-078: https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt

## Leave out

How the bug was found, earlier versions of this PR (the first version also imported in stage 3), test-system and host details, timings, and any AI disclosure (it is added after writing).
