# dom0 stops at boot under OVMF with S3 enabled

A Qubes OS 4.3.2 dom0 doesn't boot in a QEMU machine with OVMF firmware when S3 (suspend to RAM) is left enabled. Both the installed kernel 6.18.51-1 and the updated 6.18.66-2 halt early in boot with `Xen hypervisor allocated kernel memory conflicts with E820 map`.

This reliability issue was seen only in this virtual machine. It isn't a security issue. ACPI NVS placement on real hardware is unknown. Kept in this tracker.

## Observation

With S3 enabled, OVMF reports three small ACPI NVS ranges between 8 MiB and 9 MiB, inside the range where Xen loads the dom0 kernel. These lines of the serial console are collected at the end of [wave7.log](../QubesOS__qubes-vmm-xen__xen-efi-custom-dir/logs/wave7.log). The whole console is `logs/serial/18-s3-on-61866-com1.log`.

```text
(XEN) [0000000000800000, 0000000000807fff] (ACPI NVS)
(XEN) [000000000080b000, 000000000080bfff] (ACPI NVS)
(XEN) [0000000000810000, 00000000008fffff] (ACPI NVS)
(XEN) [000000007fb7f000, 000000007fbfefff] (ACPI NVS)
(XEN) [000000007ff60000, 000000007fffffff] (ACPI NVS)
(XEN) Dom0 kernel: 64-bit, lsb, paddr 0x200000 -> 0x4000000
Xen hypervisor allocated kernel memory conflicts with E820 map
(XEN) Hardware Dom0 halted: halting machine
```

| Run | Xen | dom0 kernel | Result |
|---|---|---|---|
| 06 | 4.19.5 | 6.18.51-1 | halted after 15 s |
| 18 | 4.19.6 | 6.18.66-2 | halted after 15 s |

All other boots of the audit pass `-global ICH9-LPC.disable_s3=1` to QEMU. With that option the installed system starts dom0 through its normal boot entry, as in the update test of the [install folder](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md). An earlier proof in this tracker hit the same halt with the same OVMF build and booted under BIOS instead ([255-uki proof](../QubesOS__qubes-core-admin-linux__255-uki/README.md), section "Why not under UEFI").

## Likely cause

This part is read from source and was not tested.

When an ACPI NVS range overlaps memory Xen gave the dom0 kernel, `xen_e820_resolve_conflicts()` can swap it with RAM as it walks the memory map. In the 6.18 stable branch the loop goes over the map once, although each swap changes the map. Mainline restarts the loop after each swap since [5f8719945244](https://github.com/torvalds/linux/commit/5f8719945244dd65b5fa06195f4600db62581610), "x86/xen: Fix a potential problem in xen_e820_resolve_conflicts()", whose message says that entries might otherwise be skipped. The stable branch didn't have that change at 6.18.68 on 14 December 2026 (sections G1 to G3 of the [source check](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log)).

Three NVS ranges next to each other fit that description. No kernel with the mainline change was booted, so its effect here is unknown.

## Setup

| Item | Value |
|---|---|
| dom0 | Qubes OS 4.3.2 installed in UEFI mode; run 06 as installed, run 18 after the update |
| Machine | QEMU 8.2.2 (q35, KVM, 4 vCPUs, 6 GiB), OVMF 2024.02, Secure Boot off |
| Difference from the other runs | QEMU started without `-global ICH9-LPC.disable_s3=1` |

KSM was on at the KVM host. The result doesn't depend on timing or memory accounting. Lab host names and directories are replaced in the logs.

## Reproduce

Boot an installed Qubes OS 4.3.2 disk in QEMU with OVMF and no `disable_s3` option, and read the serial console. `u42-boot-disk.sh` in the [install folder](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md) does that with `S3=on`.

The two runs are the first section of [wave4a.log](../QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices/uefi-nvme-rerun/logs/wave4a.log) and the last section of [wave7.log](../QubesOS__qubes-vmm-xen__xen-efi-custom-dir/logs/wave7.log).

## Not tested

- Real hardware, and firmware other than OVMF.
- A kernel with the mainline change.
- A repeat by the audit's verifier, who didn't run these boots. The earlier proof named above is the only other observation of the halt.

## Files

| File | Content |
|---|---|
| `logs/serial/06-s3-on-618-e820-com1.log` | serial console of run 06 |
| `logs/serial/18-s3-on-61866-com1.log` | serial console of run 18 |

Models used: test runs by Claude Opus 5.5 and Gemini 4 Neon, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
