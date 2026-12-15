# Qubes R4.3 packaging status for XSA-542..551 (checked 12 December 2026)

Sources: `QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec` (4.19.6-7) and `main` `9b0525d` (4.22.0-1). `QubesOS/qubes-linux-kernel` `main` `e5a69ec` (7.3.7-2), `stable-6.18` `7331747` (6.18.66-2) and `stable-6.12` `546581e` (6.12.120-2), plus the open update PRs #1428 (7.3.8-1), #1429 (6.18.67-1) and #1430 (6.12.121-1). Also kernel.org ChangeLogs for 6.12.120/121, 6.18.66/67 and 7.3.7/8, and the Qubes XSA tracker (`qubes-os.org/security/xsa/`, fetched 12 December).

Qubes' tracker policy: "we do not classify mere denial-of-service (DoS) attacks as affecting the security of Qubes OS". Every advisory below except XSA-543, 544 and 546 is host or driver-domain DoS only. That explains why Qubes marks them "No" and doesn't ship them in a security update. It doesn't mean the crash is unreachable.

## What a Qubes R4.3 user can do

| XSA | What breaks | Reachable on default R4.3? | Fixed in a Qubes package? | Qubes tracker | Workaround |
|---|---|---|---|---|---|
| 542 Xen VCVTPS2PH | Guest crashes Xen through the instruction emulator | Yes, any qube kernel (HVM or PVH) per advisory; not tested here | No. Not in 4.19.6-7 or in `main` 4.22.0-1 | No (DoS) | None |
| 543 Xen grant unmap | Unaccounted writable mapping: privilege escalation possible | Yes, HVM and PVH qubes | **Yes**: `xen-hypervisor` 4.19.6-7 (`0510-xsa543.patch`, QSB-126). **Not** in `main` 4.22.0-1 | Yes, QSB-126 | Update to 4.19.6-7 |
| 548 Xen soft reset | HVM/PVH guest kernel crashes the host, only if the toolstack performs a guest-requested soft reset | HVM qubes only (`sys-net`, `sys-usb`, Windows). libxl calls `xc_domain_soft_reset()` in the destroy step (`libxl_domain.c:1580`) **before** the Qubes `qemu-save` rename failure that tracker advisory 26 relies on, so the Qubes libxl patches don't block XEN_DOMCTL_soft_reset. Source reading only, not tested live | No | No (DoS) | None tested. (`xl`'s `on_soft_reset` knob doesn't apply to libvirt.) |
| 549 Xen MMIO straddle | HVM guest kernel crashes the host (vIO-APIC NULL dereference) | HVM qubes: `sys-net`, `sys-usb`, Windows/standalone HVMs. PVH qubes can't reach it | No | Not yet listed (published 11 Dec) | Keep qubes that don't need PCI devices in PVH mode |
| 550 Xen compat increase_reservation | 32-bit-mode HVM/PVH guest kernel hits `BUG()` and crashes the host | Per advisory any HVM/PVH guest kernel; a 64-bit qube with root would have to issue the hypercall from 32-bit mode. Not tested here | No | Not yet listed | None |
| 551 Xen PV emulation | PV guest crashes the host (NULL `cpu_policy`; on 4.19 also a decoder `BUG()`) | No PV qubes by default. The Linux device-model stubdomains (`sys-net-dm`, `sys-usb-dm`) are 64-bit PV, so a stubdomain that is already compromised (QEMU escape) could crash the host. Users who set `virt_mode=pv` are exposed. Qubes builds Xen with `CONFIG_PV32` off, so the PV32 gate-op variant is unreachable | No | Not yet listed | Don't use `virt_mode=pv` |
| 544 Linux PV front/back UAF | Backend/frontend use-after-free (dom0 blkback, netvm) | Yes | **Yes**: kernels 7.3.7-2, 6.18.66-2, 6.12.120-2 (`xsa544-linux-{1,2}.patch`) | Yes, QSB-129 | Update kernels |
| 546 Linux netback multicast race | Qube crashes or corrupts its netvm's kernel | Yes (multi-queue frontends) | **Yes**: same kernels (`xsa546-linux.patch`) | Yes, QSB-129 | Update kernels |
| 545 Linux pciback config reads | PCI passthrough frontend reads config space of other devices | Only devices outside PCI segment 0. In R4.3 the frontend is the device-model stubdomain (QEMU reaches the real device through pcifront → dom0 pciback). Most desktops and laptops have only segment 0 | **No.** No Qubes kernel branch carries it, and 6.12.121, 6.18.67 and 7.3.8 (released 6 Dec) don't include the fix. It's in mainline only (`a05103f55401`, merged 9 Dec) | No | Check: `ls /sys/bus/pci/devices/ \| cut -d: -f1 \| sort -u` in dom0. Only `0000` means not affected |
| 547 Linux netback hash cache `BUG_ON` | A qube crashes its netvm (`sys-firewall`/`sys-net`) with a kernel BUG | Yes, a qube using multi-queue with a control ring | **No.** Same as 545: in no Qubes branch, not in the stable releases above, mainline only | No (DoS of a service qube, not dom0) | Advisory: single-queue interfaces (backend `xen_netback.max_queues=1` in the netvm's kernel options). Untested here |

## Evidence

- `release4.3` patch list ends at `0510-xsa543.patch`. No `xsa542`, `xsa548`, `xsa549`, `xsa550` or `xsa551` file or `Patch` line exists (`xen.spec.in` lines 109-119).
- `main` (4.22.0-1) carries only `0500-xsa515.patch` and the two XSA-523 gnttab patches. Upstream 4.22.1 (`RELEASE-4.22.1`, 27 Nov) contains XSA-524/525/535, but `main` is still on 4.22.0 and lacks 524, 525, 535 and 543 (all four are "Yes" on the Qubes tracker). `main` is the next-release development branch, not what R4.3 users install, so this is a note for the rebase rather than a user-facing gap.
- All five xenbits patches (542-4.22, 548, 549, 550, 551-4.20) apply cleanly to 4.19.6-7 and build with the Qubes R4.3 hypervisor config (`build-4196-7-xsa.log`, exit 0). Not booted.
- Kernel: `git ls-tree` on all six refs lists only `xsa544-linux-1.patch`, `xsa544-linux-2.patch` and `xsa546-linux.patch`. The kernel.org ChangeLogs for 6.12.120/121, 6.18.66/67 and 7.3.7/8 contain none of the five XSA-544..547 commit subjects. Mainline merge `a05103f55401` ("Xen XSA-544 - XSA-547 fixes") has all five.
- Our `qubes-linux-kernel#1427` ("Apply XSA-546 and XSA-547 patches") was closed unmerged on 10 December. Qubes then merged XSA-546 itself and left out 547, which matches its tracker ("No" for 545 and 547).

## Is anything important missing from Qubes' queue?

Nothing that Qubes' own policy counts as a security issue. Every missing item (Xen 542, 548, 549, 550, 551; Linux 545, 547) is DoS-only or needs non-default hardware or configuration. That matches the "No" entries on the Qubes tracker. Users still get host crashes from a compromised HVM qube (549), from any qube with root (550, per advisory), and netvm crashes (547) until Qubes rebases. These are reliability items, not QSB material. Don't file anything; Qubes maintainers have already said they apply official patches on their own schedule (`qubes-vmm-xen#227`, 10 December).
