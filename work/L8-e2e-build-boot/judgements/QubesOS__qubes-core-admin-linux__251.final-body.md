With `rd.qubes.hide_pci=` given more than once on the dom0 kernel command line, `qubes-pciback.sh` used only the last occurrence, so PCI devices listed in earlier occurrences stayed bound to dom0 drivers. It now collects all occurrences with `getargs` (one value per line). A bare option without a value is still ignored.

Behaviour change to be aware of: values in earlier occurrences were ignored until now. They are now used, so an invalid one makes the script `die`, as a single invalid option already does.

Live result after `dracut` and a dom0 reboot with `rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3` ("not queried" means the run didn't check that device):

| dom0 PCI device | Baseline (no `rd.qubes.hide_pci=`) | Stock (`a2ff2c3b2864`) | This PR (`f2ca1b27a3ac`) |
|---|---|---|---|
| `00:1f.2` AHCI (first `rd.qubes.hide_pci=`) | `ahci` | `ahci` (not hidden) | `pciback` |
| `00:1f.3` SMBus (second `rd.qubes.hide_pci=`) | `i801_smbus` | `pciback` | `pciback` |
| `00:03.0` USB (`rd.qubes.hide_all_usb`) | not queried | `pciback` (from `dmesg`) | `pciback` (from `dmesg`) |
| `00:01.0` VGA, `00:02.0` SCSI, `00:04.0` console (not hidden) | not queried | not queried | `bochs-drm`, `virtio-pci`, `virtio-pci` |

Tested end to end in a nested Qubes OS 4.3.2 dom0 (Xen 4.19.6, kernel `6.18.64-1.qubes.fc41.x86_64`, KSM on at the host level). I built `qubes-core-dom0-linux` 4.4.1 RPMs from `a2ff2c3b2864` and `f2ca1b27a3ac`, added the two options to the GRUB entry, rebuilt the initramfs with `dracut -f --hostonly --no-compress` and rebooted dom0. Not tested live: a bare-metal dom0 reboot, and the single comma-separated form (`rd.qubes.hide_pci=00:1f.2,00:1f.3`), which only the initramfs harness below covers. Proof and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c65497103b472490aa47339c40a58a7549a82b01/proofs/QubesOS__qubes-core-admin-linux__251/README.md

Also tested in initramfs images built by dracut 103 (Fedora 41, as in dom0) and dracut 107 with this module, running the `cmdline` hook against a fake `/sys/bus/pci`. Of 11 command lines, 6 behave as expected before and 11 after. A single comma-separated list, no option, a bare option and `rd.qubes.dom0_usb` are unchanged. `bash -n` passes and shellcheck reports nothing new.

R4.3 is affected; the commit cherry-picks cleanly onto `release4.3`. It merges cleanly with #233 and #166, which touch other parts of the same file.

<details>
<summary>Before: stock package, 00:1f.2 stays on ahci (baseline boot first, then reboot with both options)</summary>

```text
=== QubesOS/qubes-core-admin-linux#251 Live dom0 dracut + Reboot Proof ===
Date (UTC): 2026-12-12T17:03:57Z
boot_id: ea461f99-8377-4fec-bbc6-3e5c021792da hostname: dom0 (nested lab, KSM on at L0)
Kernel: 6.18.64-1.qubes.fc41.x86_64 | Xen: 4.19.6
Stock base SHA: a2ff2c3b286439df7f7efa8808dfd749f6ce86a0
PR #251 head SHA: f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f
--- Baseline lspci drivers for 00:1f.2 (AHCI) and 00:1f.3 (SMBus) without rd.qubes.hide_pci ---
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb
00:1f.2 SATA controller [0106]: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode] [8086:2922] (rev 02)
	Subsystem: Red Hat, Inc. QEMU Virtual Machine [1af4:1100]
	Kernel driver in use: ahci
	Kernel modules: ahci
00:1f.3 SMBus [0c05]: Intel Corporation 82801I (ICH9 Family) SMBus Controller [8086:2930] (rev 02)
	Subsystem: Red Hat, Inc. QEMU Virtual Machine [1af4:1100]
	Kernel driver in use: i801_smbus
	Kernel modules: i2c_i801
--- Installing STOCK qubes-core-dom0-linux RPM + adding two rd.qubes.hide_pci= options to grub.cfg + dracut -f --hostonly --no-compress ---
[... rpm progress bars omitted; see raw log ...]
qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64
	module2	/vmlinuz-6.18.64-1.qubes.fc41.x86_64 placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb  rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
			module2	/vmlinuz-6.18.64-1.qubes.fc41.x86_64 placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb  rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
[... reboot harness lines omitted; see raw log ...]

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

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c65497103b472490aa47339c40a58a7549a82b01/proofs/QubesOS__qubes-core-admin-linux__251/e2e-pr251-before-stock.log
</details>

<details>
<summary>After: this PR, 00:1f.2 and 00:1f.3 both on pciback, USB still seized, non-hidden devices on their normal drivers</summary>

```text
=== 2. AFTER (Installing PR #251 qubes-core-dom0-linux + adding rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3 + dracut + reboot) ===
boot_id_pre_reboot: d74744ca-19fd-472a-82c7-771f901572e5 hostname: dom0
[... rpm progress bars omitted; see raw log ...]
qubes-core-dom0-linux-4.4.1-1.pr251.f2ca1b27a3ac.fc41.x86_64
	module2	/vmlinuz-6.18.64-1.qubes.fc41.x86_64 placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb  rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
			module2	/vmlinuz-6.18.64-1.qubes.fc41.x86_64 placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb  rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
[... reboot harness lines omitted; see raw log ...]
boot_id: 38c62258-a098-431c-ad70-eaaf4f82fb0b hostname: dom0
qubes-core-dom0-linux-4.4.1-1.pr251.f2ca1b27a3ac.fc41.x86_64
placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
00:1f.2 (first rd.qubes.hide_pci= arg):
00:1f.2 SATA controller [0106]: Intel Corporation 82801IR/IO/IH (ICH9R/DO/DH) 6 port SATA Controller [AHCI mode] [8086:2922] (rev 02)
	Subsystem: Red Hat, Inc. QEMU Virtual Machine [1af4:1100]
	Kernel driver in use: pciback
	Kernel modules: ahci
00:1f.3 (second rd.qubes.hide_pci= arg):
00:1f.3 SMBus [0c05]: Intel Corporation 82801I (ICH9 Family) SMBus Controller [8086:2930] (rev 02)
	Subsystem: Red Hat, Inc. QEMU Virtual Machine [1af4:1100]
	Kernel driver in use: pciback
	Kernel modules: i2c_i801
Regression: non-hidden dom0 devices 00:01.0 (VGA), 00:02.0 (virtio-scsi), 00:04.0 (virtio-console) remain on normal drivers:
00:01.0 VGA compatible controller [0300]: Device [1234:1111] (rev 02)
	Subsystem: Red Hat, Inc. Device [1af4:1100]
	Kernel driver in use: bochs-drm
	Kernel modules: bochs
00:02.0 SCSI storage controller [0100]: Red Hat, Inc. Virtio SCSI [1af4:1004]
	Subsystem: Red Hat, Inc. Device [1af4:0008]
	Kernel driver in use: virtio-pci
	Kernel modules: virtio_pci
00:04.0 Communication controller [0780]: Red Hat, Inc. Virtio console [1af4:1003]
	Subsystem: Red Hat, Inc. Device [1af4:0003]
	Kernel driver in use: virtio-pci
	Kernel modules: virtio_pci
Dec 12 17:21:22 dom0 kernel: Command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
Dec 12 17:21:22 dom0 kernel: Kernel command line: placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
Dec 12 17:21:22 dom0 kernel: xen_pciback: backend is vpci
Dec 12 17:21:22 dom0 systemd-modules-load[261]: Inserted module 'xen_pciback'
Dec 12 17:21:23 dom0 dracut-cmdline[294]: Using kernel command line parameters:    placeholder root=/dev/mapper/qubes_dom0-root ro rd.luks.uuid=luks-40b2c296-9944-486c-b67c-261fef8c126e rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles console=hvc0 console=tty0 rd.qubes.hide_all_usb rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3
Dec 12 17:21:23 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
Dec 12 17:21:23 dom0 kernel: pciback 0000:00:1f.2: xen_pciback: seizing device
Dec 12 17:21:23 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device
=== PR #251 AFTER LIVE REBOOT PROOF COMPLETE ===
```

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c65497103b472490aa47339c40a58a7549a82b01/proofs/QubesOS__qubes-core-admin-linux__251/e2e-pr251-after.log
</details>

Fixes QubesOS/qubes-issues#11359

Written with AI assistance.
