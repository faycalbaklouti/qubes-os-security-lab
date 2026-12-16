# A Xen update doesn't reach `xen.efi` in a custom ESP directory

A Xen update can leave the machine booting the old Xen. This happens on a dom0 whose firmware starts `xen.efi` from a directory other than `\EFI\qubes\`. The `%post` script of `xen-hypervisor` can't read the output of efibootmgr 18. So it copies the new `xen.efi` to `\EFI\qubes\` instead of the directory the firmware uses. Nothing reports the mismatch.

This needs a hand-made setup. The R4.3.2 installer makes a firmware entry for GRUB, not for `xen.efi` ([install folder](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md)), and with the default directory the fallback in the script copies to the right place. Verdict: `bug:low`, kept in this tracker.

## Result

The firmware entry `Boot0003` points at `\EFI\qubes-direct\xen.efi`, a copy of the installed Xen 4.19.5. The update is `rpm -Uvh xen-hypervisor-4.19.6-7`.

| Run and `%post` script | `xen.efi` in the custom directory afterwards | Xen after reboot |
|---|---|---|
| before: shipped in 4.19.6-7 | still 4.19.5 (`8df0d64a...`) | 4.19.5, with 4.19.6-7 installed |
| after: same script, awk program replaced | 4.19.6 (`f9a026b9...`) | 4.19.6 |
| reverted: shipped again, 4.19.5 put back | still 4.19.5 (`8df0d64a...`) | not booted |

The shipped script on efibootmgr 18 output (`logs/wave7.log`):

```text
BootCurrent: 0003
Boot0003* Qubes Direct Custom	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)/\EFI\qubes-direct\xen.efi
xen_extra : .5
xen_version : 4.19.5
=== EFI_DIR as computed by the shipped %post awk on this efibootmgr 18 output ===
EFI_DIR=[Boot0003* Qubes Direct Custom	HD(1,GPT,cd54e191-1666-4a85-b524-115e5d409750,0x800,0x12c000)//EFI/qubes-direct/xen.efi]
```

After the update and a reboot through the same entry:

```text
=== running Xen after the STOCK upgrade (installed: xen-hypervisor-4.19.6-7.fc41.x86_64) ===
xen_extra : .5
xen_version : 4.19.5
```

## Cause

The script expects the format that older efibootmgr versions print, `File(\EFI\qubes-direct\xen.efi)`, and strips the wrapper around the directory. The code is in [xen.spec.in on release4.3, lines 757 to 773](https://github.com/QubesOS/qubes-vmm-xen/blob/9a0e6ec386ae5e0960a63c665147bf8c67abe0b7/xen.spec.in#L757-L773), and `main` has the same block. efibootmgr 18, which Qubes OS 4.3 ships as 18-7, prints `/\EFI\qubes-direct\xen.efi`. Neither pattern matches, so the script takes the whole line as the directory. The `-d` test on it fails, and the script falls back to `\EFI\qubes\`.

The script adds `smt=off` and the grant-table limits to `xen.cfg` only in `\EFI\qubes\`. This comes from reading the script and wasn't tested.

The kernel-install plugin in `qubes-core-admin-linux` has the same awk program. Its proof is in [the kernel-install folder](../QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18/README.md).

## Setup

| Item | Value |
|---|---|
| dom0 | Qubes OS 4.3.2 installed in UEFI mode: Xen 4.19.5-2, kernel 6.18.51-1, `efibootmgr` 18-7 |
| Update | `xen-hypervisor-4.19.6-7.fc41.x86_64.rpm` from the Qubes R4.3 repository |
| Custom directory | `\EFI\qubes-direct\` with `xen.efi`, the running kernel, its initramfs and a `xen.cfg`; firmware entry made with `efibootmgr -c` and put first in the boot order |
| Machine | QEMU 8.2.2 (q35, KVM), OVMF 2024.02 without Secure Boot, S3 disabled |

KSM was on at the KVM host. Nothing here depends on timing or memory. Lab host names and directories are replaced in the logs.

The "after" run doesn't rebuild the package. It takes the installed script text from `rpm -q --qf '%{POSTIN}'`, which was checked to be identical to the text in the RPM file. It replaces only the awk program and runs the script as RPM would for an upgrade. The diff is printed in `logs/wave7.log` and is the same change as `patches/qubes-vmm-xen-spec-efibootmgr18.patch`.

## Reproduce

1. On a UEFI dom0, copy `\EFI\qubes\xen-<version>.efi` to `\EFI\qubes-direct\xen.efi`, add a `xen.cfg`, the kernel and the initramfs next to it, and create a firmware entry for it with `efibootmgr -c`.
2. Boot through that entry and update `xen-hypervisor`.
3. Compare `sha256sum /boot/efi/EFI/qubes/xen.efi /boot/efi/EFI/qubes-direct/xen.efi`, reboot, and read `xl info | grep xen_version`.

`scripts/wave7-xenspec.sh` is the whole run. The helper scripts are in the [install folder](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

## Not tested

- A rebuilt `xen-hypervisor` package with the changed scriptlet.
- Real hardware. All boots ran under OVMF.
- The `xen.cfg` edits in a custom directory.
- The prototype change beyond these runs. It was written to test the finding. It was not reviewed or sent anywhere.

## Files

| File | Content |
|---|---|
| `logs/wave7.log`, `scripts/wave7-xenspec.sh` | the three runs and their script. The log ends with a separate boot test, described in [the S3 folder](../linux__xen-pv-dom0__e820-acpi-nvs-s3/README.md) |
| `logs/serial/17*.log` | serial console of the setup boot and of the boots before and after the change |
| `patches/qubes-vmm-xen-spec-efibootmgr18.patch` | the prototype change to `xen.spec.in` |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, prototype change by Claude Opus 5.5 and Gemini 4 Neon, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
