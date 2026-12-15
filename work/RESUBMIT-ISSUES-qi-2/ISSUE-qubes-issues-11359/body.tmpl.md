### Qubes OS release

R4.3 (`qubes-core-dom0-linux-4.3.26-1.fc41`)

### Brief summary

Some PCI devices stay bound to their dom0 drivers although you asked dom0 to hide them. If the kernel command line has `rd.qubes.hide_pci=` more than once, only the last option takes effect.

### Steps to reproduce

1. Choose two PCI devices that dom0 can boot without and that `lspci -k` shows with a driver other than `pciback`. `<BDF1>` and `<BDF2>` below are their addresses.
2. Append `rd.qubes.hide_pci=<BDF1> rd.qubes.hide_pci=<BDF2>` to the dom0 kernel command line.
3. Reboot.
4. In dom0, run `lspci -nnk -s <BDF1>` and `lspci -nnk -s <BDF2>`.

### Expected behavior

Both devices show `Kernel driver in use: pciback`.

### Actual behavior

Only the second device shows `pciback`. The first one keeps its dom0 driver. In my test, dom0 ran in a VM, and the options named `00:1f.2` first and `00:1f.3` second:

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

QubesOS/qubes-core-admin-linux#251 fixes this. [`qubes-pciback.sh`](https://github.com/QubesOS/qubes-core-admin-linux/blob/261db2ec539d01749966ecec7ef3466cb7eaad79/dracut/modules.d/90qubes-pciback/qubes-pciback.sh#L55) reads the option with `getarg`, which returns only the last value. So it never sees the earlier options and can't warn about them. With the PR, it reads all values with `getargs`.

Dracut itself accepts repeated list options. It reads `rd.lvm.lv=` with `getargs` ([source](https://github.com/dracut-ng/dracut-ng/blob/3fce598fb45aa5618cdf885eb48cf327104ffcb8/modules.d/90lvm/parse-lvm.sh#L7)), and the command line of my test has that option twice.

I tested on Qubes OS 4.3.2 with `qubes-core-dom0-linux` 4.4.1 built from commit `a2ff2c3b`. The script is identical in [4.3.26](https://github.com/QubesOS/qubes-core-admin-linux/blob/261db2ec539d01749966ecec7ef3466cb7eaad79/dracut/modules.d/90qubes-pciback/qubes-pciback.sh) and [a2ff2c3b](https://github.com/QubesOS/qubes-core-admin-linux/blob/a2ff2c3b286439df7f7efa8808dfd749f6ce86a0/dracut/modules.d/90qubes-pciback/qubes-pciback.sh).

Workaround: put all devices into one option, separated by commas (`rd.qubes.hide_pci=<BDF1>,<BDF2>`). I tested that form only in dracut test images with a fake `/sys/bus/pci`, not with a reboot.

<details><summary>Trace: dom0 rebooted with two options, before the fix</summary>

The command line of this test also had `rd.qubes.hide_all_usb`.

```text
{{FOLD}}
```

[Full log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/TRACKER_SHA/proofs/QubesOS__qubes-issues__11359/reboot-before-fix.log)

</details>

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon (earlier review: unknown), text by Claude Fable 5.2.

Written with AI assistance.
