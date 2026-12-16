Title: dom0 hides only the devices of the last rd.qubes.hide_pci= option [bug:mid]

### Qubes OS release

R4.3 (`qubes-core-dom0-linux` 4.3.26)

### Brief summary

If the dom0 kernel command line has `rd.qubes.hide_pci=` more than once, dom0 hides only the devices of the last option. The devices of the earlier options keep their normal dom0 drivers instead of `pciback`. You can hit this by splitting the list over two options, for example by adding a second option in GRUB later. A single option with a comma-separated list works.

### Steps to reproduce

1. In dom0, run `lspci -k`. Pick two PCI devices whose `Kernel driver in use` is not `pciback` and that dom0 doesn't need to boot (not the disk controller or the graphics card). Call their addresses `<A>` and `<B>`.
2. Add `rd.qubes.hide_pci=<A> rd.qubes.hide_pci=<B>` to the dom0 kernel command line in GRUB, then reboot.
3. In dom0, run:
   ```
   lspci -k -s <A>
   lspci -k -s <B>
   ```

### Expected behavior

Both show `Kernel driver in use: pciback`, as they do with one option `rd.qubes.hide_pci=<A>,<B>`.

### Actual behavior

Only `<B>`, from the last option, is bound to `pciback`. This is from a Qubes OS 4.3.2 dom0 in a VM, booted with `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`:
```
00:1f.2 (first rd.qubes.hide_pci= arg):
	Kernel driver in use: ahci
00:1f.3 (second rd.qubes.hide_pci= arg):
	Kernel driver in use: pciback
```

### Additional information

I think the cause is that the dracut module reads the option with `getarg`, which returns only the last occurrence. `getargs` returns all of them:
https://github.com/QubesOS/qubes-core-admin-linux/blob/261db2ec539d01749966ecec7ef3466cb7eaad79/dracut/modules.d/90qubes-pciback/qubes-pciback.sh#L55

The same code is on `main`.

**Workaround:** Put all addresses in one option, comma-separated: `rd.qubes.hide_pci=<A>,<B>`.

**Fix:** QubesOS/qubes-core-admin-linux#251 reads every occurrence. With it, both devices showed `Kernel driver in use: pciback` after the same reboot.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-admin-linux__251/README.md

<details><summary>Stock reboot with both options (decisive lines)</summary>

The first line is the end of the logged kernel command line. 00:03.0 is the USB controller hidden by `rd.qubes.hide_all_usb`.

```
rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
00:1f.2 (first rd.qubes.hide_pci= arg):
00:1f.2 SATA controller [0106]: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode] [8086:2922] (rev 02)
	Kernel driver in use: ahci
00:1f.3 (second rd.qubes.hide_pci= arg):
00:1f.3 SMBus [0c05]: Intel Corporation 82801I (ICH9 Family) SMBus Controller [8086:2930] (rev 02)
	Kernel driver in use: pciback
Dec 12 17:06:45 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
Dec 12 17:06:45 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device
```

</details>

Written with AI assistance: AI models found the bug, tested it on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
