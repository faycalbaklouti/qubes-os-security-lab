# QubesOS/qubes-vmm-xen `main` (`rdevel` `xen-4.22.0-1.18`): missing XSA-524, XSA-525, XSA-535 and XSA-543 fixes

This record verifies that the Qubes R4.4 development hypervisor build (`rdevel/current-testing` `xen-4.22.0-1.18.fc41`) ships without the fixes for XSA-524, XSA-525, XSA-535 and XSA-543 that Qubes R4.3 ships in `xen-4.19.6-7` (QSB-123, QSB-125, QSB-126).

Tracker-only: R4.4 is unreleased (`yum.qubes-os.org/r4.4/` returns 404, `rdevel/current` ships no `xen` package, and `qubes-repo-devel` states it carries no security support). Qubes maintainers stated on `QubesOS/qubes-vmm-xen#229` that `main` pulls XSA fixes via upstream point releases rather than per-XSA patches; upstream Xen tagged `RELEASE-4.22.1` on 27 Nov 2026 with XSA-524/525/535, and `stable-4.22` includes XSA-543 (`0dba024`).

## Versions and environment

- Upstream repo checked: `QubesOS/qubes-vmm-xen` `main` at `9b0525df4bcc56954bce94730ff4021fa9b9393a` (13 Dec 2026).
- Shipped development SRPM: `xen-4.22.0-1.18.fc41.src.rpm` (sha256 `ab521a378b40a57cb6479e2d3696fd34f66df8d9eb77c8603a3adfddddb3e90b`).
- Shipped development binary RPM: `xen-hypervisor-4.22.0-1.18.fc41.x86_64.rpm` (sha256 `c6203f00d1282ead897c2e51104c9e0ed10fa8eb16e2b171221de561149fe456`).
- Dom0 kernel used for live KVM boot check: `kernel-6.18.66-2.qubes.33.fc41.x86_64.rpm` (sha256 `e677c26fec7d42b1b83a18112f24df1135ab3893a637f71a8462c88bd9df58bd`).
- Host environment: KVM nested virtualization on lab host (KSM on at L0; not a timing or memory-accounting test).

## Before and after

| Check | Shipped `xen-4.22.0-1.18` | Patched (`+0503..0510`, 8 advisory patches) |
|---|---|---|
| XSA-524 (`amd_iommu_setup_device_table`) | Missing in SRPM and binary (`0x2bf` bytes) | Present (`0x2d7` bytes; uses v2 `PFN_UP` fix) |
| XSA-525 (`TSA_FILL_NO` in `spec_ctrl.c`) | Absent from `xen-syms-4.22.0` strings | `TSA_FILL_NO` and `X86_FEATURE_TSA_FILL_NO` present |
| XSA-535 (`guest_remove_page`, `xenmem_add_to_physmap_one`) | `put_page` before `p2m_put_gfn`; `xenmem_add_to_physmap_one` `0xa16` bytes | Reordered per advisory; `xenmem_add_to_physmap_one` `0xb34` bytes |
| XSA-543 (`replace_grant_p2m_mapping`) | Checks `p2m_is_grant` bitmask (`bt %rax, %rcx`) without checking `GNTMAP_readonly` | Checks `flags & 0x4` and exact `exp_type` (`cmp %edx, %r13d`) |
| Hypervisor build (`xen/.config` from SRPM) | `xen/xen.gz` 1,156,706 bytes, 2 warnings | `xen/xen.gz` 1,156,549 bytes, 2 warnings |
| Live KVM boot with Qubes `6.18.66-2.qubes.33` dom0 | Boots to PV dom0 init, HAP/VMX enabled, `/sys/hypervisor/version` = `4.22.0` | Boots to PV dom0 init, HAP/VMX enabled, `/sys/hypervisor/version` = `4.22.0` |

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

## What was not tested

None of the four XSAs were exploited against Xen 4.22.0; security impact follows upstream Xen advisories and Qubes' QSB-123/125/126 assessments. The boot check verified PV dom0 startup and hypervisor capabilities on Intel VMX, not AMD Zen 5 hardware or a full Qubes desktop install.

## Files

- `logs/verify-trace.txt`: RPM SHA-256 sums, upstream `stable-4.22` log, and shipped vs patched `xen-syms` binary checks.
- `logs/boot-shipped-4.22.0-1.18.log`: live KVM boot log of the exact shipped `xen-4.22.0.gz` with Qubes `6.18.66-2.qubes.33`.
- `logs/boot-patched-4.22.0-xsa524-525-535-543.log`: live KVM boot log of the patched `xen.gz` with Qubes `6.18.66-2.qubes.33`.
- `patches/qubes-vmm-xen-main-apply-xsa524-525-535-543.patch`: reference commit for `qubes-vmm-xen` `main` (clean `git apply --check` on `9b0525df4bcc`; upstream point release `4.22.1`+ is preferred by maintainers).
