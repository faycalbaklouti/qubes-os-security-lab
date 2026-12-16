During stage 5 (`--finalize`) of the upgrade to R4.3, a running compromised qube can get its own writable volume added to dom0's LVM devices file. LVM in dom0 then reads the qube's volume group metadata on every subsequent scan, even after reboots. In the official upgrade, stage 5 added the volatile volumes of sys-net and a qube on a file pool. When sys-net wrote a volume group named `qubes_dom0`, starting and creating qubes failed in all three attempts.

Stage 5 keeps these qubes running: sys-net, sys-firewall, sys-usb and any qube named with `--keep-running`. This requires one of the two [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) setups: ephemeral volatile volumes, or an LVM pool next to a non-LVM pool. A default install is not affected.

R4.2 hides these volumes from LVM with the default `global_filter` of its lvm2 package, which was the fix for QSB-078. R4.3 uses Fedora's lvm2, which has no such default. In stage 5, `vgimportdevices --all` adds the PVs of every complete volume group visible to dom0, including those running qubes wrote on their own volumes.

Stage 5 now passes the ten default filter rules from the [R4.2 lvm2 patch](https://github.com/QubesOS/qubes-lvm2/blob/release4.2/lvm2-set-default-global_filter.patch) to `vgs` and `vgimportdevices --all` in their original order, so the import accepts what R4.2 accepted. A `global_filter` set in `lvm.conf` still wins. QSB-078 advised custom filters for customized storage. Forcing the default would drop devices those filters accept. Limiting the import to the root volume group or the Qubes pools would drop a second volume group from LVM. Repeating `--finalize` with an existing empty devices file now imports the PVs the filter accepts. `main` leaves the file empty.

On systems already upgraded by the official package, rerunning `--finalize` keeps existing entries because the import only adds entries. The proof page shows how to list and remove them.

Between the stage 3 package swap and stage 5, dom0 still has neither the R4.2 filter nor a devices file, so LVM reads the qubes' volume groups. Should stage 3 also create the devices file, or should that be a separate change?

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#9421

Written with AI assistance: AI models found the bug, wrote the patch and this text, and tested it in real upgrades from R4.2.4 to R4.3.2 in virtual machines, with nothing checked by hand.
