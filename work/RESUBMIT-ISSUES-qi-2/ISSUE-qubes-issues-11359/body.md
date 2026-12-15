### Qubes OS release

R4.3 (`qubes-core-dom0-linux-4.3.26-1.fc41`)

### Brief summary

Some PCI devices stay bound to their dom0 drivers although you asked dom0 to hide them. If the kernel command line has `rd.qubes.hide_pci=` more than once, only the last option takes effect.

### Steps to reproduce

1. Choose two PCI devices that dom0 can boot without and that `lspci -nnk` shows with a driver other than `pciback`. `<BDF1>` and `<BDF2>` below are their addresses.
2. Append `rd.qubes.hide_pci=<BDF1> rd.qubes.hide_pci=<BDF2>` to the dom0 kernel command line.
3. Reboot.
4. Run `lspci -nnk -s <BDF1>` and `lspci -nnk -s <BDF2>` in dom0.

### Expected behavior

Both devices show `Kernel driver in use: pciback`.

### Actual behavior

Only the second device shows `pciback`. The first one keeps its dom0 driver. With `00:1f.2` in the first option and `00:1f.3` in the second:

```text
00:1f.2 SATA controller [0106]: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode] [8086:2922] (rev 02)
	Subsystem: Red Hat, Inc. QEMU Virtual Machine [1af4:1100]
	Kernel driver in use: ahci
	Kernel modules: ahci
[...]
00:1f.3 SMBus [0c05]: Intel Corporation 82801I (ICH9 Family) SMBus Controller [8086:2930] (rev 02)
	Subsystem: Red Hat, Inc. QEMU Virtual Machine [1af4:1100]
	Kernel driver in use: pciback
	Kernel modules: i2c_i801
```

### Additional information

QubesOS/qubes-core-admin-linux#251 fixes this. [`qubes-pciback.sh`](https://github.com/QubesOS/qubes-core-admin-linux/blob/261db2ec539d01749966ecec7ef3466cb7eaad79/dracut/modules.d/90qubes-pciback/qubes-pciback.sh#L55) reads the option with `getarg`, which returns only the last value. So the script ignores the earlier options without a warning and checks only the last value for invalid characters. With the PR, it reads all values with `getargs`.

For comparison, dracut reads repeated `rd.lvm.lv=` options with `getargs` ([source](https://github.com/dracut-ng/dracut-ng/blob/3fce598fb45aa5618cdf885eb48cf327104ffcb8/modules.d/90lvm/parse-lvm.sh#L7)), and the command line of my test had that option twice.

I tested on Qubes OS 4.3.2 running in a virtual machine, with `qubes-core-dom0-linux` 4.4.1 built from commit `a2ff2c3b`. `qubes-pciback.sh` is identical in [4.3.26](https://github.com/QubesOS/qubes-core-admin-linux/blob/261db2ec539d01749966ecec7ef3466cb7eaad79/dracut/modules.d/90qubes-pciback/qubes-pciback.sh) and [a2ff2c3b](https://github.com/QubesOS/qubes-core-admin-linux/blob/a2ff2c3b286439df7f7efa8808dfd749f6ce86a0/dracut/modules.d/90qubes-pciback/qubes-pciback.sh).

Workaround: put all devices into one option, separated by commas (`rd.qubes.hide_pci=<BDF1>,<BDF2>`). The script turns the commas into spaces ([line 59](https://github.com/QubesOS/qubes-core-admin-linux/blob/261db2ec539d01749966ecec7ef3466cb7eaad79/dracut/modules.d/90qubes-pciback/qubes-pciback.sh#L59)). I tested that form only in dracut test images with a fake `/sys/bus/pci`, not with a reboot.

<details><summary>Trace: dom0 rebooted with two options, before the fix</summary>

The command line of this test also had `rd.qubes.hide_all_usb`, which hid the USB controller `00:03.0`. After installing the test package, I rebuilt the initramfs with `dracut -f --hostonly --no-compress` before rebooting.

```text
=== 1. BEFORE (After reboot on STOCK qubes-core-dom0-linux with two rd.qubes.hide_pci= args) ===
boot_id: 551653eb-c3dc-4dd7-9b40-d3ab37836883 hostname: dom0
qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
00:1f.2 (first rd.qubes.hide_pci= arg):
00:1f.2 SATA controller [0106]: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode] [8086:2922] (rev 02)
	Subsystem: Red Hat, Inc. QEMU Virtual Machine [1af4:1100]
	Kernel driver in use: ahci
	Kernel modules: ahci
00:1f.3 (second rd.qubes.hide_pci= arg):
00:1f.3 SMBus [0c05]: Intel Corporation 82801I (ICH9 Family) SMBus Controller [8086:2930] (rev 02)
	Subsystem: Red Hat, Inc. QEMU Virtual Machine [1af4:1100]
	Kernel driver in use: pciback
	Kernel modules: i2c_i801
Dec 12 17:06:43 dom0 kernel: Command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
Dec 12 17:06:43 dom0 kernel: Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
Dec 12 17:06:44 dom0 systemd-modules-load[258]: Inserted module 'xen_pciback'
Dec 12 17:06:44 dom0 kernel: xen_pciback: backend is vpci
Dec 12 17:06:45 dom0 dracut-cmdline[287]: Using kernel command line parameters:    placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
Dec 12 17:06:45 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
Dec 12 17:06:45 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device
```

Full log: the file ending in `before-stock.log` in the [proof folder of QubesOS/qubes-core-admin-linux#251](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c65497103b472490aa47339c40a58a7549a82b01/proofs/QubesOS__qubes-core-admin-linux__251).

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (earlier review: unknown), text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
