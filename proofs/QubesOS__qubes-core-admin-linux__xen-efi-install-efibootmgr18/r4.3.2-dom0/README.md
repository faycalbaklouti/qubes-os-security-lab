# `90-xen-efi.install` and efibootmgr 18: the run on an installed Qubes OS 4.3.2

A dom0 installed from the R4.3.2 ISO keeps booting the old kernel after a kernel update when the firmware starts `xen.efi` directly. The kernel-install plugin exits 0 without adding the new kernel to `xen.cfg`. The [first run](../README.md) of this kernel-install test showed the same with the Qubes OS build of Xen and a Fedora 41 dom0.

## Result

The firmware entry `Boot0006 "Qubes Direct Xen"` points at `\EFI\qubes\xen.efi`. The update installs kernel 6.18.66-2 and its modules package with `rpm -ivh`.

| Run and plugin | `xen.cfg` afterwards | Kernel after reboot |
|---|---|---|
| before: shipped in 4.3.26-1 | unchanged, `default=6.18.51-1...` | 6.18.51-1 |
| after: same file, awk program replaced | section for 6.18.66-2 added and made default | 6.18.66-2 |
| reverted: shipped again (`rpm -V` clean) | `add` run by hand for 6.18.51-1 adds nothing | not booted |

The shipped plugin, traced with `bash -x` (`logs/wave4c-13.log`):

```text
+ EFI_DIR='Boot0006* Qubes Direct Xen	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes/xen.efi'
+ '[' -z 'Boot0006* Qubes Direct Xen	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes/xen.efi' ']'
+ EFI_DIR='/boot/efiBoot0006* Qubes Direct Xen	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes/xen.efi'
+ '[' '!' -r '/boot/efiBoot0006* Qubes Direct Xen	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes/xen.efi/xen.cfg' ']'
+ exit 0
```

With the changed awk program the new kernel and its initramfs are copied to `\EFI\qubes\`, and the machine boots 6.18.66-2 through the same firmware entry. Removing the old kernel package then drops its section and its files from the ESP.

## Setup

| Item | Value |
|---|---|
| dom0 | Qubes OS 4.3.2 installed in UEFI mode from the signed ISO; Xen 4.19.5, kernel 6.18.51-1, `efibootmgr` 18-7 |
| Plugin | `qubes-core-dom0-linux-kernel-install` 4.3.26-1, installed from the signed package |
| Direct boot | the installed `xen-4.19.5.efi` copied to `\EFI\qubes\xen.efi`, a `xen.cfg` with the options of the GRUB entry, a firmware entry made with `efibootmgr -c` |
| Machine | QEMU 8.2.2 (q35, KVM), OVMF 2024.02 without Secure Boot, S3 disabled |

KSM was on at the KVM host. Nothing here depends on timing or memory. The changed awk program matches the patch in the parent folder. Lab host names and directories are replaced in the logs, and a few log headings that named the earlier run by an internal label now say "EARLIER FINDING" and "the earlier patch".

## Not covered

- Vendor firmware and physical hardware. The nested KVM guest used OVMF UEFI firmware.
- A rebuilt plugin package. The installed file was edited in place and restored.
- The last section of the log. It is a first attempt at a different test, an update of `xen-hypervisor` with `xen.efi` in a custom directory, and it stopped with a timeout after 242 seconds. That test was set up again from a clean snapshot and is in [its own folder](../../QubesOS__qubes-vmm-xen__xen-efi-custom-dir/README.md).

An earlier attempt at this run is at the end of [wave4c.log](../../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/wave4c.log). Its test script had a typo in the awk program (`gsub("\\", ...)`), awk stopped with `Trailing backslash`, and that attempt proves nothing. `scripts/wave4c-13.sh` is the corrected script.

## Files

| File | Content |
|---|---|
| `logs/wave4c-13.log`, `scripts/wave4c-13.sh` | the three runs and their script |
| `logs/serial/13a-*`, `13b-*`, `13c-*` | serial console: direct boot, boot after the shipped plugin, boot after the changed plugin |

The helper scripts are in the [install folder](../../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

Models used: test run by Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5.
