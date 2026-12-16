# The unified Xen image under Secure Boot with test keys: with an empty config, the boot options come from the firmware entry

The firmware refuses an unsigned or altered unified Xen image under Secure Boot with the OVMF test keys, and it boots a signed one. Built with an empty config, as the package `qubes-vmm-xen-unified` builds it, the signed image then takes the command lines for Xen and for dom0 from the unsigned load options in the firmware boot entry. The four boots are an observation, not a finding. Qubes OS doesn't claim Secure Boot support, and a firmware boot entry is written from dom0 or in the firmware setup, by someone who already controls the boot.

Options taken from the firmware entry matter for the work on signed boot images ([qubes-issues#8206](https://github.com/QubesOS/qubes-issues/issues/8206)). In run 16E-4 the firmware entry set every Xen option, `smt=off` included. The GRUB runs in the [GRUB entry folder](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/README.md) had Secure Boot off.

## Result

| Run | Image | Result |
|---|---|---|
| 16E-1 | unsigned | firmware: `Access Denied` |
| 16E-2 | signed, one byte changed afterwards | firmware: `Access Denied` |
| 16E-3 | signed, config built in | boots; `Secure Boot: enabled (user)` |
| 16E-4 | signed, empty config, started from a firmware entry with load options | boots under Secure Boot; both command lines come from the load options |

Runs 16E-1 and 16E-2 show the same screen:

![OVMF console: BdsDxe failed to load Boot0001, Access Denied, no bootable option or device was found](screenshots/16e1-sb-unsigned.png)

Run 16E-4. The load options were written from dom0 with `efibootmgr`. They leave out `ucode=scan` and the grant-table limits on purpose and add a marker for dom0. The run log collects these lines from the serial console ([wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log), section 16E-4). The whole console is `logs/serial/16e4-uki-sb-loadopts-com1.log`:

```text
BdsDxe: starting Boot0002 "U42 Signed UKI LoadOpts" from HD(1,GPT,CD54E191-1666-4A85-B524-115E5D409750,0x800,0x12C000)/\EFI\qubes\uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi
Xen 4.19.6 (c/s ) EFI loader
Using builtin config file
(XEN) Command line: console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M smt=off no-real-mode edd=off
[ 1.613260] Kernel command line: kernel root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap u42_unsigned_loadopts_marker=yes
```

In the booted dom0 the `SecureBoot` variable reads `06 00 00 00 01`, where the last byte is the value 1. `BootCurrent` is `0002`.

## Setup

| Item | Value |
|---|---|
| Images | built in dom0 with the shipped `uki-generate` from Xen 4.19.6-7, kernel 6.18.66-2 and dom0's hostonly initramfs; one with an empty `[global]` config as in the package spec, one with a full config |
| Signing | `sbsign` on the KVM host with the test key that Ubuntu's OVMF package ships (`PkKek-1-snakeoil`) |
| Firmware | OVMF 2024.02, `OVMF_CODE_4M.secboot.fd` with the matching test-key variable store |
| Machine | QEMU 8.2.2 (q35, KVM, 4 vCPUs, 6 GiB), S3 disabled; the installed Qubes OS 4.3.2 disk attached in every run |

KSM was on at the KVM host. Nothing here depends on timing or memory. The test key is public, so these runs say nothing about a real key setup. Names that start with `U42` or `u42` are this audit's test names, and lab host names and directories are replaced in the logs.

## Reproduce

The runs are the sections 16E-1 to 16E-4 of [wave6-v3.sh](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/scripts/wave6-v3.sh) in the [GRUB entry folder](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/README.md), and [wave6.log](../QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/logs/wave6.log) there is the output.

1. Build and sign the image, and put it on a small disk as `\EFI\BOOT\bootx64.efi`.
2. Boot that disk with the Secure Boot firmware and its test-key variables.
3. For 16E-4, copy the signed empty-config image to `\EFI\qubes\`. Write the load options to a file as UTF-16LE text that ends in a NUL character, create a firmware entry for the image with `efibootmgr -c` and that file as `-@ <file>`, and boot that entry. Lines 321 to 329 of the script create the entry, and line 334 boots it.

## Not tested

- A real key setup, and firmware other than OVMF.
- An image built with `dracut --no-hostonly` as the package does.
- A config built into the image together with load options, to see which one wins.
- A second, independent run. The audit's verifier read these logs and did not repeat the boots.

## Files

| File | Content |
|---|---|
| `logs/serial/16e1-*`, `16e2-*`, `16e3-*`, `16e4-*` | serial console of the four boots |
| `screenshots/16e1-sb-unsigned.png`, `16e2-sb-tampered.png` | whole-screen captures of the two refusals (the files are identical) |

Models used: test runs by Gemini 4 Neon, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.
