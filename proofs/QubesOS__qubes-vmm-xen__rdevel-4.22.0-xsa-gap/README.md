# R4.4 development Xen 4.22.0 lacks the XSA-524, 525, 535 and 543 fixes of R4.3 (tracker only)

The Xen hypervisor of the Qubes R4.4 development repository ships without the fixes for XSA-524, XSA-525, XSA-535 and XSA-543. The package is `xen-4.22.0-1.18.fc41` in `rdevel/current-testing`. Qubes R4.3 ships the fixes in `xen-4.19.6-7` (QSB-123, QSB-125, QSB-126). This record checked the shipped source and binary packages on 13 December 2026, built Xen 4.22.0 with the eight advisory patches, and booted both hypervisors with a Qubes dom0 kernel. The trace is [logs/verify-trace.txt](logs/verify-trace.txt).

R4.4 is unreleased: `yum.qubes-os.org/r4.4/` returns 404, `rdevel/current` ships no `xen` package, and `qubes-repo-devel` states it carries no security support. Qubes maintainers stated on `QubesOS/qubes-vmm-xen#229` that `main` takes XSA fixes through upstream point releases, not through patches for each XSA. Upstream Xen tagged `RELEASE-4.22.1` on 27 Nov 2026 with XSA-524, 525 and 535, and `stable-4.22` includes XSA-543 (`0dba024`).

On 18 December 2026, `main` of `qubes-vmm-xen` was still at `9b0525df`, so these fixes are still missing there. Three newer records in this folder check the same build:

- [On an installed R4.4 development system](installed-system-2026-12-14/README.md) (14 December): the running hypervisor is this build, and the four patch sets still apply to its source.
- [Re-check of 15 and 16 December](recheck-2026-12-15/README.md): the same build was still the newest, and it also lacks the fixes for XSA-537 and XSA-538 of 15 December.
- [Comparison with `stable-4.22`](stable-4.22-comparison-2026-12-15/README.md) (15 December): the upstream fixes that this build lacks, from 4.22.1 and later.

## Result

| Check | shipped | patched |
|---|---|---|
| XSA-524 fix | missing | present |
| XSA-525 fix | missing | present |
| XSA-535 fix | missing | present |
| XSA-543 fix | missing | present |
| hypervisor build | 1,156,706 bytes, 2 warnings | 1,156,549 bytes, 2 warnings |
| live KVM boot with a Qubes dom0 | boots to PV dom0 init | the same |

"Shipped" is `xen-4.22.0-1.18`, and "patched" is the same source package with the 8 advisory patches `0503` to `0510`. Both builds used the `xen/.config` from the source package, and the sizes are those of `xen/xen.gz`. Both boots used the Qubes `6.18.66-2.qubes.33` dom0 kernel, with HAP and VMX enabled, and `/sys/hypervisor/version` reads `4.22.0`.

What the binaries show for each advisory:

- XSA-524 (`amd_iommu_setup_device_table`): missing in the source and binary packages. The function is `0x2bf` bytes as shipped and `0x2d7` bytes patched, with the v2 `PFN_UP` fix.
- XSA-525 (`TSA_FILL_NO` in `spec_ctrl.c`): absent from the strings of `xen-syms-4.22.0`. The patched build has `TSA_FILL_NO` and `X86_FEATURE_TSA_FILL_NO`.
- XSA-535 (`guest_remove_page`, `xenmem_add_to_physmap_one`): as shipped, `put_page` comes before `p2m_put_gfn`, and `xenmem_add_to_physmap_one` is `0xa16` bytes. Patched, the calls are reordered as the advisory does, and the function is `0xb34` bytes.
- XSA-543 (`replace_grant_p2m_mapping`): as shipped, it checks the `p2m_is_grant` bitmask (`bt %rax, %rcx`) without checking `GNTMAP_readonly`. Patched, it checks `flags & 0x4` and the exact `exp_type` (`cmp %edx, %r13d`).

## Commands

```sh
# 1. Inspect shipped binary RPM symbols and disassembly
rpm2cpio xen-hypervisor-4.22.0-1.18.fc41.x86_64.rpm | cpio -idm
objdump -d --disassemble=replace_grant_p2m_mapping usr/lib/debug/xen-syms-4.22.0
strings usr/lib/debug/xen-syms-4.22.0 | grep TSA

# 2. Build patched Xen 4.22.0 from the shipped SRPM + 8 upstream XSA patches
# and boot both shipped xen-4.22.0.gz and patched xen.gz with Qubes 6.18.66-2 dom0 under KVM
qemu-system-x86_64 -enable-kvm -cpu host -smp 2 -m 2048 -display none -serial stdio -no-reboot -cdrom test.iso
```

## Versions and test setup

- Upstream repository checked: `QubesOS/qubes-vmm-xen` `main` at `9b0525df4bcc56954bce94730ff4021fa9b9393a` (13 Dec 2026).
- Shipped development source RPM: `xen-4.22.0-1.18.fc41.src.rpm`, sha256 `ab521a378b40a57cb6479e2d3696fd34f66df8d9eb77c8603a3adfddddb3e90b`.
- Shipped development binary RPM: `xen-hypervisor-4.22.0-1.18.fc41.x86_64.rpm`, sha256 `c6203f00d1282ead897c2e51104c9e0ed10fa8eb16e2b171221de561149fe456`.
- dom0 kernel of the live KVM boot check: `kernel-6.18.66-2.qubes.33.fc41.x86_64.rpm`, sha256 `e677c26fec7d42b1b83a18112f24df1135ab3893a637f71a8462c88bd9df58bd`.
- The boots ran in KVM nested virtualization, with KSM on in the host. This isn't a timing or memory-accounting test.

## Not covered

None of the four XSAs was exploited against Xen 4.22.0. Their security impact follows the upstream Xen advisories and the assessments of QSB-123, 125 and 126 by Qubes OS. The boot check verified the start of the PV dom0 and the capabilities of the hypervisor on Intel VMX, not on AMD Zen 5 hardware or in a full Qubes desktop install.

## Files

| File | What it holds |
|---|---|
| [logs/verify-trace.txt](logs/verify-trace.txt) | RPM sha256 sums, the upstream `stable-4.22` log, and the binary checks of the shipped and patched `xen-syms` |
| [logs/boot-shipped-4.22.0-1.18.log](logs/boot-shipped-4.22.0-1.18.log) | the live KVM boot log of the exact shipped `xen-4.22.0.gz` with Qubes `6.18.66-2.qubes.33` |
| [logs/boot-patched-4.22.0-xsa524-525-535-543.log](logs/boot-patched-4.22.0-xsa524-525-535-543.log) | the live KVM boot log of the patched `xen.gz` with Qubes `6.18.66-2.qubes.33` |
| [patches/qubes-vmm-xen-main-apply-xsa524-525-535-543.patch](patches/qubes-vmm-xen-main-apply-xsa524-525-535-543.patch) | a reference commit for `qubes-vmm-xen` `main`, which passes `git apply --check` on `9b0525df4bcc`. The maintainers prefer the upstream point release, `4.22.1` or later. |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
