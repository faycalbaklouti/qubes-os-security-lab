### Qubes OS release

R4.3 (`qubes-core-dom0-linux` 4.3.26), also on `main`

### Brief summary

If the dom0 kernel command line lists PCI devices to hide in two separate options, dom0 hides only the devices of the last one. Devices in the earlier `rd.qubes.hide_pci=` options keep their normal dom0 drivers.

### Steps to reproduce

1. In dom0, run `lspci -k`. Pick two PCI devices whose `Kernel driver in use` is not `pciback` and that dom0 doesn't need to boot. Call their addresses `<A>` and `<B>`.
2. Add `rd.qubes.hide_pci=<A> rd.qubes.hide_pci=<B>` to the dom0 kernel command line in GRUB, then reboot.
3. In dom0, run:
   ```
   lspci -k -s <A>
   lspci -k -s <B>
   ```

### Expected behavior

Both show `Kernel driver in use: pciback`.

### Actual behavior

Only `<B>` is bound to `pciback`. On Qubes OS 4.3.2 in a VM, dom0 booted with `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`:
```
00:1f.2 (first rd.qubes.hide_pci= arg):
	Kernel driver in use: ahci
00:1f.3 (second rd.qubes.hide_pci= arg):
	Kernel driver in use: pciback
```

### Additional information

The dracut module reads the option with `getarg`, which returns only the last occurrence. `getargs` returns all of them:
https://github.com/QubesOS/qubes-core-admin-linux/blob/261db2ec539d01749966ecec7ef3466cb7eaad79/dracut/modules.d/90qubes-pciback/qubes-pciback.sh#L55

Workaround: use one comma-separated list: `rd.qubes.hide_pci=<A>,<B>`.

QubesOS/qubes-core-admin-linux#251 reads every occurrence. After the same reboot with the fix, both devices showed `pciback`.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-admin-linux__251/README.md

[collapsed: Stock reboot with both options]

Written with AI assistance: AI models found the bug, tested it on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
