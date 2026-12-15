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

Full record: <PROOF_URL>

