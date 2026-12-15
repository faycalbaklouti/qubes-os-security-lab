Title: r4.3: build the LVM devices file only from devices R4.2 used [sec:mid or bug:mid, priority judge]

Repository: QubesOS/qubes-dist-upgrade, branch from main (2e50777, version 4.2.5).

---

After an R4.2 to R4.3 upgrade, dom0's LVM can permanently trust a disk that sys-net (or another running qube) writes. On R4.2 the Qubes lvm2 package kept LVM away from such devices with a default `global_filter` (the QSB-078 change). R4.3 uses Fedora's lvm2 and relies on the devices file instead. A fresh install gets that file from the installer, listing only the LUKS disk. An upgrade gets it from stage 5, which runs `vgimportdevices --all` while sys-net, sys-firewall and sys-usb are still running, and that imports every PV it sees. Until stage 5 runs, there is no filter at all.

This only matters with the configurations QSB-078 named: ephemeral volatile volumes (`ephemeral_volatile=True` on the pool), or a file-backed pool next to the LVM pool. In those, a running qube's volatile or file volume is a dom0 device whose content the qube controls.

The change imports with the R4.2 default filter, unless the user set their own `global_filter`, and does it right after the dom0 distro-sync in stage 3 as well, so the first R4.3 boot already has the file.

Test, nested lab, R4.2.4 installed from the official ISO with `ephemeral_volatile=True` on `vm-pool`; sys-net's `/rw/config/rc.local` writes an LVM header onto its own `/dev/xvdc` at boot, standing in for a compromised sys-net:

| | First R4.3 boot, before stage 5 | Devices file after stage 5 | `pvs` after the upgrade and a reboot |
|---|---|---|---|
| qubes-dist-upgrade 4.2.5 | no file, sys-net's VG listed | LUKS PV and `CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt` | sys-net's VG listed |
| with this patch | LUKS PV only (created in stage 3), sys-net's VG not listed | LUKS PV only | only the LUKS PV |
| fresh R4.3.2 install, same setup | n/a | LUKS PV only | only the LUKS PV |

With a devices file already present, the `vgs` check in the new function makes lvm print "Please remove the lvm.conf global_filter, it is ignored with the devices file." once in stage 5. It is harmless; adding `--devicesfile ""` to that `vgs` call would avoid it, but that variant was not tested.

Not tested: a user-set `global_filter`, an R4.2 Btrfs install, real hardware. Full record: <PROOF_URL>

<details><summary>Stock 4.2.5: devices file after stage 5</summary>

```
<B-05a-devices-file-after-stage5.txt, verbatim>
```
</details>

<details><summary>Stock 4.2.5: before stage 5 and after the final reboot</summary>

```
<B-04c-window-after-reboot-before-stage5.txt and B-05d-after-upgrade-and-reboot.txt, verbatim>
```
</details>

<details><summary>With this patch: after stage 3, first R4.3 boot, after stage 5, after the final reboot</summary>

```
<U2-03, U2-05, U2-07 and U2-10 logs, verbatim>
```
</details>

Written with AI assistance.
