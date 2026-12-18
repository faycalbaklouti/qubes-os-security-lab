# qubes-core-admin-linux#251: a repeated rd.qubes.hide_pci option hides only the last device

When the kernel command line has two options that hide PCI devices from dom0, dom0 hides only the devices of the last one. The option is `rd.qubes.hide_pci=`, and with two of them the device of the first stayed bound to its normal dom0 driver. With the pull request, `pciback` seized both devices. The run was a dom0 reboot in a Qubes OS 4.3.2 virtual machine on 12 December 2026, and the logs are [`e2e-pr251-before-stock.log`](e2e-pr251-before-stock.log) and [`e2e-pr251-after.log`](e2e-pr251-after.log).

The pull request is [QubesOS/qubes-core-admin-linux#251](https://github.com/QubesOS/qubes-core-admin-linux/pull/251), for [QubesOS/qubes-issues#11359](https://github.com/QubesOS/qubes-issues/issues/11359). This record tested its head then, `f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f`, against its base `a2ff2c3b286439df7f7efa8808dfd749f6ce86a0`. On 16 December 2026 that commit was replaced by `d3fa16b4`, which has the same tree, `5ba87bf29a6b`, and a new commit message. The [record of that version](../QubesOS__qubes-core-admin-linux__251-repeated-hide-pci/README.md) adds a check of the option handling of the hook.

## Result

The kernel command line had `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`, next to `rd.qubes.hide_all_usb`. Each build was installed in dom0, the initramfs was rebuilt with `dracut -f --hostonly --no-compress`, and dom0 was rebooted. The table gives the driver of each device after the reboot, from `lspci -nnk` and `dmesg`.

| Device | Stock | PR |
|---|---|---|
| 00:1f.2, first option | `ahci`, not hidden | `pciback` |
| 00:1f.3, second option | `pciback` | `pciback` |
| 00:03.0, USB controller | `pciback` | `pciback` |

00:1f.2 is an Intel ICH9 AHCI controller, and 00:1f.3 an Intel ICH9 SMBus controller. Before any option was added they used `ahci` and `i801_smbus` (lines 9 to 16 of the stock log). On stock the second option overwrites the first. The USB controller is hidden by `rd.qubes.hide_all_usb`, and the kernel log shows `pciback` seizing it in both reboots.

With the PR, the devices that are not hidden kept their normal drivers (lines 29 to 41 of the PR log). The VGA device 00:01.0 uses `bochs-drm`, and the SCSI controller 00:02.0 and the console device 00:04.0 use `virtio-pci`. The stock log doesn't list these three devices. The first version of this page also gave the drivers of the baseline for them and for 00:03.0, which the published logs don't show.

Stock, after the reboot (lines 37 to 46 and 52 to 53 of [`e2e-pr251-before-stock.log`](e2e-pr251-before-stock.log)):

```text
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
Dec 12 17:06:45 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
Dec 12 17:06:45 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device
```

With the PR, after the reboot (lines 19 to 28 and 47 to 49 of [`e2e-pr251-after.log`](e2e-pr251-after.log)):

```text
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
Dec 12 17:21:23 dom0 kernel: pciback 0000:00:03.0: xen_pciback: seizing device
Dec 12 17:21:23 dom0 kernel: pciback 0000:00:1f.2: xen_pciback: seizing device
Dec 12 17:21:23 dom0 kernel: pciback 0000:00:1f.3: xen_pciback: seizing device
```

## Environment

Qubes OS 4.3.2 ran as a QEMU/KVM guest with 8 vCPUs and 12 GiB, with Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41.x86_64 and a dracut initramfs. KSM was on in the outer host. The test reads driver bindings after a reboot, so timing and memory sharing don't affect it.

Both packages were built and installed in dom0: `qubes-core-dom0-linux-4.4.1-1.stock.a2ff2c3b2864.fc41.x86_64` from the base, and `qubes-core-dom0-linux-4.4.1-1.pr251.f2ca1b27a3ac.fc41.x86_64` from the PR head.

## Not covered

- The single option with a comma-separated list, `rd.qubes.hide_pci=00:1f.2,00:1f.3`, was not tested separately.
- A reboot of a bare-metal dom0 was not run.

## Files

| File | What it holds |
|---|---|
| [e2e-pr251-before-stock.log](e2e-pr251-before-stock.log) | baseline, stock package, reboot, drivers |
| [e2e-pr251-after.log](e2e-pr251-after.log) | PR package, reboot, drivers, the devices that are not hidden |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | both logs as folds, and the test summary written for the PR description |

<!-- models: QubesOS/qubes-issues#11359 -->
## Models used for each step of QubesOS/qubes-issues#11359

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution) |
| verification | Claude Fable 5.2 (attribution; the end-to-end reboot test of QubesOS/qubes-core-admin-linux#251 on the proof page) |
| review | earlier: unknown (attribution); this text: GPT 6.3 Astra (council rounds 1 to 3, round-4 title reader), Gemini 4 Neon through ai-gateway, the council's fallback (round-3 and round-4 body cut and reader) |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py; writer.log model=claude-opus-5-5), cut-only edits by GPT 6.3 Astra (round 2) and Gemini 4 Neon (rounds 3 and 4, cut only, no text that ships was written by it), fact sheet, plan and restorations by Claude Opus 5.5 (this lane); the earlier body it replaces was written by Claude Opus 5.5 (attribution) |
| kind judgement | unchanged [bug:mid]; no kind-judge record (unknown in attribution) |
<!-- /models: QubesOS/qubes-issues#11359 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
