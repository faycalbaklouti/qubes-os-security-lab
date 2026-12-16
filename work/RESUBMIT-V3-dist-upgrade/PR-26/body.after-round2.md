A compromised qube can get its own writable volume added to dom0's LVM devices file if it runs during stage 5 of the R4.3 upgrade. LVM in dom0 then reads the qube's volume group metadata on every subsequent scan, even after reboots. I upgraded R4.2.4 to R4.3.2 with the official 4.2.5-1 and observed that stage 5 added the volatile volumes of sys-net and of a qube on a file pool. When sys-net wrote a volume group named `qubes_dom0`, starting and creating qubes failed in all three attempts.

Stage 5 keeps sys-net, sys-firewall, sys-usb and any qube named with `--keep-running` running. This requires one of the two [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) setups: ephemeral volatile volumes, or an LVM pool next to a non-LVM pool. A default install is not affected.

R4.2 hides these volumes with its lvm2 package's default `global_filter`, the fix for QSB-078. R4.3 uses Fedora's lvm2, which has no such default. In stage 5, `vgimportdevices --all` adds the PVs of every complete volume group visible to dom0, including those running qubes wrote on their own volumes.

Stage 5 now passes the ten default filter rules from the [R4.2 lvm2 patch](https://github.com/QubesOS/qubes-lvm2/blob/release4.2/lvm2-set-default-global_filter.patch) to `vgs` and `vgimportdevices --all` in their original order, so the import accepts what R4.2 accepted. A `global_filter` in `lvm.conf` takes precedence because the default could exclude devices it accepts. Limiting the import to the root volume group or the Qubes pools would drop a second volume group from LVM. On a repeat `--finalize`, an empty devices file now gets the PVs the filter accepts. `main` leaves it empty.

After an official upgrade, rerunning `--finalize` only adds entries. The proof page shows how to list and remove existing ones.

Between the stage 3 package swap and stage 5, dom0 still has neither the R4.2 filter nor a devices file, so LVM reads the qubes' volume groups. Should stage 3 also create the devices file, or should that be a separate change?

<details><summary><strong>Testing and verification</strong></summary>

I tested the in-place R4.2.4 to R4.3.2 upgrade with both QSB-078 setups: sys-net and `work` (on a file pool) each wrote a volume group to their volatile volume at every boot. I ran stages 4 to 6 from the same saved disk with official 4.2.5-1 and again with this commit built as an RPM. Stage 5 added 3 devices before and only dom0's LUKS PV after; the `qubes_dom0` write broke starting and creating qubes in all 3 attempts before and none after. The unattended upgrade finished, and checks passed for qube creation, startup, resizing, cloning, backup and removal, disposable startup, importing a second LUKS volume group and a Btrfs install. I didn't test the interactive path, UEFI, real hardware, Debian and Whonix templates, or a full upgrade of a system whose root device the R4.2 default rejects.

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
