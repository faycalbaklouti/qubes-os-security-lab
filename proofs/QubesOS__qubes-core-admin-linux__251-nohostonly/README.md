# qubes-core-admin-linux#251: repeated rd.qubes.hide_pci options in a no-hostonly initramfs

If the option that hides PCI devices from dom0 is given twice on the kernel command line, the stock dracut hook uses only the last device list. With QubesOS/qubes-core-admin-linux#251 it uses both. This check runs the hook's option handling inside no-hostonly initramfs images built by dracut 103, the version in the Qubes OS 4.3 dom0.

## Trees

- Stock: `a2ff2c3b2864`, the base of #251. The hook is the same on main `2532b67`.
- #251: commit `32b4331d`, tree `5ba87bf2`.
- Reverted: #251 with its commit reverted, byte-identical to stock.

## How it was run

A Fedora 41 container with `dracut-103-4.fc41`. For each tree, `dracut --no-hostonly --no-kernel --force` built an initramfs with that tree's `90qubes-pciback` module. Each image holds the hook and the tools it calls: the dracut library, `dracut-util` and `grep`.

The script unpacked each image and took the hook's lines from `manual_pcidevs=` to the device list check out of the image. It ran them in a chroot of that image, with the image's own tools, once per kernel command line (written to `/etc/cmdline.d/`). There `warn` prints WARN and `die` prints DIE instead of logging. Script: [harness.sh](harness.sh). Full output, with the paths found in each image: [harness.log](harness.log).

## Results

| Kernel command line | Stock and reverted | #251 |
|---|---|---|
| `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3` | `00:1f.3` | `00:1f.2 00:1f.3` |
| `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci` | nothing | `00:1f.2` |
| `rd.qubes.hide_pci=rd.qubes.hide_pci` | WARN, DIE | nothing |

Six other command lines give the same result in all three images. Five of them are valid: no option, a bare option, one device, one comma-separated list, and a bare option followed by a list. The sixth, a list followed by the invalid value `zz`, stops the boot in all three (WARN, DIE).

The last row of the table is a limitation of #251. A value equal to the option name looks like a bare option to the hook, so #251 ignores it. Stock stops the boot on it.

## Not covered

This check is not a boot. The hook's later steps did not run here: `lspci` and binding the devices to `pciback`. On 12 Dec, a Qubes OS 4.3.2 dom0 running in a KVM virtual machine was booted with a hostonly initramfs and two `rd.qubes.hide_pci=` options: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c65497103b472490aa47339c40a58a7549a82b01/proofs/QubesOS__qubes-core-admin-linux__251/README.md

A unified kernel image uses the same initramfs file as its ramdisk section (`uki-generate`), so it holds the same hook and tools.

The container ran on a build host with KSM on. Nothing here depends on timing or memory.

Models used: finding by an unrecorded model, patch by Claude Opus 5.5, verification by Claude Opus 5.5 (the 12 Dec boot and this check), review by Gemini 4 Carbon, Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
