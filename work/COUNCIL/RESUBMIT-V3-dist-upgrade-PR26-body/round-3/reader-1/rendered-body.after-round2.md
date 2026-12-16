A compromised qube can get its writable volume into dom0's LVM devices file if it runs during stage 5 of the R4.3 upgrade. LVM in dom0 then reads the qube's volume group metadata on every later scan, even after reboots. I upgraded R4.2.4 to R4.3.2 with the official 4.2.5-1 and observed that stage 5 added the volatile volumes of sys-net and of a qube on a file pool. When sys-net wrote a volume group named `qubes_dom0`, starting and creating qubes failed in all three attempts.

Stage 5 keeps sys-net, sys-firewall and sys-usb running, plus any qube named with `--keep-running`. This requires either [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) setup: ephemeral volatile volumes, or an LVM pool next to a non-LVM pool. A default install is not affected.

R4.2 hides these volumes with the default `global_filter` added to lvm2 for QSB-078. R4.3 uses Fedora's lvm2, which has no such default. In stage 5, `vgimportdevices --all` adds the PVs of every complete volume group visible to dom0, including those running qubes wrote on their own volumes.

Stage 5 now passes the ten default filter rules from the [R4.2 lvm2 patch](https://github.com/QubesOS/qubes-lvm2/blob/release4.2/lvm2-set-default-global_filter.patch) to `vgs` and `vgimportdevices --all` in their original order. A `global_filter` in `lvm.conf` wins because the default could exclude devices it allows. Importing only the root volume group or the Qubes pools would drop a second volume group from LVM. Rerunning `--finalize` now fills an empty devices file with the accepted PVs. `main` leaves it empty.

After an official upgrade, rerunning `--finalize` only adds entries. The proof page shows how to list and remove existing ones.

Between the stage 3 package swap and stage 5, dom0 still has neither the R4.2 filter nor a devices file, so LVM reads the qubes' volume groups. Should stage 3 also create the devices file, or is that a separate change?

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#9421

Written with AI assistance: AI models found the bug, wrote the patch and this text, and tested it in real upgrades from R4.2.4 to R4.3.2 in virtual machines, with nothing checked by hand.
