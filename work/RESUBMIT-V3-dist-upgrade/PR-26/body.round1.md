A compromised qube that runs during stage 5 (`--finalize`) of the upgrade to R4.3 can get its own writable volume added to the LVM devices file in dom0. LVM in dom0 then reads the volume group metadata the qube writes there on every later scan, also after reboots. I upgraded R4.2.4 to R4.3.2 with the official 4.2.5-1 and observed that stage 5 added the volatile volumes of sys-net and of a qube on a file pool. When sys-net then wrote a volume group named `qubes_dom0`, starting a qube and creating a qube failed in 3 of 3 attempts.

The qubes that can do this are the ones stage 5 keeps running: sys-net, sys-firewall, sys-usb and any qube named with `--keep-running`. The system also needs one of the two setups that [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) names: ephemeral volatile volumes, or an LVM pool next to a non-LVM pool. A default install is not affected.

R4.2 hides these volumes from LVM with the default `global_filter` of its lvm2 package, which was the fix for QSB-078. R4.3 uses Fedora's lvm2, which has no such default. In stage 5, `vgimportdevices --all` adds the PVs of every complete volume group that dom0 can see at that moment. That includes the groups that running qubes wrote on their own volumes.

Stage 5 now passes the ten rules of the R4.2 default filter to `vgs` and `vgimportdevices --all`, so the import accepts what R4.2 accepted. The rules are copied in the same order from the [R4.2 lvm2 patch](https://github.com/QubesOS/qubes-lvm2/blob/release4.2/lvm2-set-default-global_filter.patch). A `global_filter` set in `lvm.conf` still wins. QSB-078 told users with customized storage to set their own filter, and forcing the default on them would drop devices that their filter accepts. I didn't limit the import to the root volume group or the Qubes pools, because then a second volume group, such as a pool on a second disk, would drop out of LVM. One other behaviour changes: a repeat `--finalize` over a devices file that exists but is empty now imports the PVs the filter accepts, where `main` leaves the file empty.

Systems that the official package already upgraded keep their entries, also when `--finalize` runs again, because the import only adds entries. The proof page shows how to list and remove them.

Between the package swap in stage 3 and stage 5, dom0 has neither the R4.2 filter nor a devices file, with or without this change. During that time LVM in dom0 reads the qubes' volume groups. Should stage 3 create the devices file as well, or would you rather have that as a separate change?

<details><summary><strong>Testing and verification</strong></summary>

I upgraded R4.2.4 to R4.3.2 in place on a test system with both QSB-078 setups. On it, sys-net and a qube `work` on a file pool write a volume group to their volatile volumes at every boot. From the same saved disk, I ran stages 4 to 6 once with the official 4.2.5-1 and once with this commit built as an RPM. With the official package, stage 5 added 3 devices, and the `qubes_dom0` write made starting and creating qubes fail in 3 of 3 attempts. With this change, stage 5 added only dom0's LUKS PV, and all 3 attempts succeeded. The unattended upgrade finished and normal use passed: qubes could be created, started, resized, cloned, backed up and removed, and a disposable started. A second LUKS volume group was imported too, and a Btrfs install also passed. I didn't test the interactive path, UEFI, real hardware, Debian and Whonix templates, or a full upgrade of a system whose root device the R4.2 default rejects.

Proof page with full logs: PROOF_URL

</details>

<details><summary>Decisive lines</summary>

Both runs: `qubes-dist-upgrade --releasever=4.3 --finalize --check-supported-templates --keep-running work --assumeyes`

Before, official 4.2.5-1:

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

After, with this change:

```
---> (STAGE 5) Creating LVM devices cache
  Added 1 devices to devices file.
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
```

```
   first attempt: start of an existing qube rc=0
   first attempt: creating a qube rc=0
```

</details>

Related to QubesOS/qubes-issues#9421

Written with AI assistance: AI models found the bug, wrote the patch and this text, and tested it in real upgrades from R4.2.4 to R4.3.2 in virtual machines, with nothing checked by hand.
