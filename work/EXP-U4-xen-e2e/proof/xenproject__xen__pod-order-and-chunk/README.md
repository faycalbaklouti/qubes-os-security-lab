# Nested Xen E2E Proof: x86/PoD `populate_physmap` Order Limit and Chunk Coalescing

## Summary
On upstream Xen `staging` (`fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`), `populate_physmap()` allows any caller with `XSM_TARGET` permission (including a non-control HVM stubdomain) to pass `extent_order` up to `MAX_ORDER` (`18` on x86_64, 1 GiB) when `XENMEMF_populate_on_demand` is set, bypassing `max_order(curr_d)` (`9`, 2 MiB). In addition, `guest_physmap_mark_populate_on_demand()` computes `chunk_order` once from `ffsl(gfn | left) - 1`, so an unaligned `order=18` GFN runs 262,144 single-page `mark_populate_on_demand()` calls without preemption, and an aligned `order=18` call over a pre-shattered 4 KiB range scans 262,144 entries continuously under `gfn_lock(p2m)`.

The patch restricts the `MAX_ORDER` bypass in `xen/common/memory.c` to `is_control_domain(curr_d)`, rejects `order > PAGE_ORDER_1G` in `guest_physmap_mark_populate_on_demand()`, and recalculates `chunk_order` per iteration so unaligned 1 GiB ranges coalesce into at most 19 chunks.

## Environment & Versions
- Upstream tree: `xen.git` `staging` at `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`)
- Compiler: `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`
- Test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`), 2.70 GHz x86_64 CPU, Xen cmdline `dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot`
- KSM state: host KVM KSM=1, nested dom0 KSM=0 (absolute timings reflect nested KVM overhead; before/after latency ratios were measured in the same environment on both `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`)
- Untested scope: not tested on bare-metal Xen hardware or non-x86 architectures.

## Before / After Results

| Test Case | Build | Stock (`fd1959f`) | Patched |
|---|---|---|---|
| Dom0 `order=18`, odd `gfn=0x100001` (1st pass) | `CONFIG_DEBUG=n` | `rc=1`, `51.003 ms` (262,144 4K calls) | `rc=1`, `0.076 ms` (19 coalesced calls, 671x faster) |
| Dom0 `order=18`, aligned `gfn=0x100000` (after 1st pass) | `CONFIG_DEBUG=n` | `rc=1`, `7.570 ms` (262,144 pre-shattered scan) | `rc=1`, `0.031 ms` (244x faster) |
| Dom0 `order=18`, odd `gfn=0x100001` (1st pass) | `CONFIG_DEBUG=y` | `rc=1`, `296.748 ms` | `rc=1`, `0.700 ms` (424x faster) |
| Non-control `XSM_TARGET` stubdom `order=18` odd `gfn=0x100001` | `CONFIG_DEBUG=y` | `rc=1`, `820,883,052` TSC cycles (~297 ms) | `rc=0` (rejected), `5,848` TSC cycles (~2 us) |
| Non-control `XSM_TARGET` stubdom `order=18` pre-shattered aligned | `CONFIG_DEBUG=y` | `rc=1`, `304,216,450` TSC cycles (~110 ms) | `rc=0` (rejected), `3,542` TSC cycles (~1 us) |
| Non-control `XSM_TARGET` stubdom wall time (all 4 cases) | `CONFIG_DEBUG=n` | `173 ms` | `20 ms` |
| Non-control `XSM_TARGET` stubdom `order=9` (valid `max_order`) | `CONFIG_DEBUG=y` | `rc=1`, `16,006` TSC cycles | `rc=1`, `14,626` TSC cycles |
| Normal PoD HVM guest boot (`memory=128, maxmem=512`, XTF `selftest`) | `CONFIG_DEBUG=n` & `=y` | `Test result: SUCCESS` | `Test result: SUCCESS` |

## Security Impact Assessment
On release builds (`CONFIG_DEBUG=n`), `CONFIG_PAGEALLOC_MAX_ORDER` is `18` (`2 * PAGETABLE_ORDER`, 1 GiB) on x86_64. Because `populate_physmap()` checks `hypercall_preempt_check()` between extents, a compromised non-PCI HVM stubdomain can hold a pCPU without preemption for ~51–59 ms per extent (~300–376 ms on `CONFIG_DEBUG=y`), which is well below Xen's 5-second NMI watchdog threshold. This is framed as a low-priority hardening and non-preemptible loop fix for `xen-devel` rather than an embargoed security advisory.

## Artifacts
- `fix.patch` — patch against Xen `staging` `fd1959f8f6f5`
- `pod_dom0_test.c` — dom0 privcmd harness (`set_target` and `XENMEM_populate_physmap`)
- `pod_stubdom_test.c` — PV64 XTF non-control target-domain probe
- `stock-debugn-dom0.log`, `patched-debugn-dom0.log`, `stock-debugy-dom0.log`, `patched-debugy-dom0.log` — verbatim dom0 logs
- `stock-debugn-serial.log`, `patched-debugn-serial.log`, `stock-debugy-serial.log`, `patched-debugy-serial.log` — verbatim Xen serial logs
- `traces.md` — collapsed verbatim traces for review
