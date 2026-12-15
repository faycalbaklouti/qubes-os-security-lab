# qubes-issues#11359: dom0 reboot with two `rd.qubes.hide_pci=` options, before the fix

Issue: https://github.com/QubesOS/qubes-issues/issues/11359. Fix: https://github.com/QubesOS/qubes-core-admin-linux/pull/251.

With two `rd.qubes.hide_pci=` options on the kernel command line, dom0 hid only the device of the second option. The device of the first option kept its dom0 driver.

| Device | Option | Driver after the reboot |
|---|---|---|
| `00:1f.2`, SATA controller | first | `ahci` |
| `00:1f.3`, SMBus controller | second | `pciback` |

Before the options were added, the two devices used `ahci` and `i801_smbus`.

## How it was run

- Date: 12 Dec 2026. System: Qubes OS 4.3.2 with dom0 in a VM, Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41.
- Package: `qubes-core-dom0-linux` 4.4.1 built from commit a2ff2c3b replaced the installed 4.3.26-1. The script that reads the option, `dracut/modules.d/90qubes-pciback/qubes-pciback.sh`, is the same file in both.
- The test added `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3` to the GRUB entry, which already had `rd.qubes.hide_all_usb`. It rebuilt the initramfs with `dracut -f --hostonly --no-compress` and rebooted dom0.
- After the reboot the test ran `lspci -nnk` for both devices and read the boot messages.
- KSM was on at the host of the VM. The result doesn't depend on timing or memory.

## Files

`reboot-before-fix.log` is the full log of this run. The file is a byte-for-byte copy of the before-fix log in the [proof folder of the fix](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c65497103b472490aa47339c40a58a7549a82b01/proofs/QubesOS__qubes-core-admin-linux__251) (sha256 `4df0ce3c9007d4210d9f4ae140714f6668f7f0d5f28d8c24b5ac1343c1f4d0c1`). That folder also holds the log of the run with the fix.

## Not covered

- A reboot of a bare-metal dom0.
- A reboot with the comma-separated form (`rd.qubes.hide_pci=00:1f.2,00:1f.3`). The fix was tested with that form only in dracut test images.
- The released 4.3.26-1 package itself. The run used a build of commit a2ff2c3b, which has the same script.

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
