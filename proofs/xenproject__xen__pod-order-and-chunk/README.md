# Xen PoD: a stubdomain can mark 1 GiB of its target populate-on-demand in one long, unpreempted call

A device-model stubdomain can make Xen mark a whole 1 GiB range of its target as populate-on-demand in one call. On upstream Xen `staging` (`fd1959f8f6f5`) that call is a single `XENMEM_populate_physmap` extent. When the range is unaligned or already split into 4 KiB entries, that extent runs without a preemption check. One such extent took 51 ms from dom0 on a release build, and about 304 ms from the stubdomain on a `CONFIG_DEBUG=y` build. With the patch, the stubdomain's request is rejected, and dom0's calls coalesce into at most 19 chunks and finish in under a millisecond.

The patch went to xen-devel as an RFC on 13 Dec 2026, without Cc to the Xen security team ([the mail](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00937.html)). The archive shows no reply on 18 Dec 2026.

## The bug and the patch

`populate_physmap()` allows any caller with `XSM_TARGET` permission, including a non-control HVM stubdomain, to pass `extent_order` up to `MAX_ORDER` (`18` on x86_64, 1 GiB) when `XENMEMF_populate_on_demand` is set. That bypasses `max_order(curr_d)` (`9`, 2 MiB).

`guest_physmap_mark_populate_on_demand()` also computes `chunk_order` only once, from `ffsl(gfn | left) - 1`. So an unaligned `order=18` GFN runs 262,144 single-page `mark_populate_on_demand()` calls without preemption, and an aligned `order=18` call over a pre-shattered 4 KiB range scans 262,144 entries continuously under `gfn_lock(p2m)`.

The patch restricts the `MAX_ORDER` bypass in `xen/common/memory.c` to `is_control_domain(curr_d)`, rejects `order > PAGE_ORDER_1G` in `guest_physmap_mark_populate_on_demand()`, and recalculates `chunk_order` per iteration, so unaligned 1 GiB ranges coalesce into at most 19 chunks.

## Results

Stock is `staging` at `fd1959f`. In both tables `rc` counts the extents done, and every stock call returned `rc=1`.

dom0 (the control domain), one `order=18` extent per call:

| Call, build | Stock | Patched |
|---|---|---|
| odd GFN, 1st pass, release | 51.003 ms | 0.076 ms |
| aligned GFN, after it, release | 7.570 ms | 0.031 ms |
| odd GFN, 1st pass, debug | 296.748 ms | 0.700 ms |

The odd GFN is `gfn=0x100001` and the aligned one `gfn=0x100000`, and release means `CONFIG_DEBUG=n`. On stock the odd first pass made 262,144 4K calls and the aligned call a 262,144-entry pre-shattered scan. Patched, the odd pass made 19 coalesced calls, 671x faster on the release build and 424x faster on the debug build, and the aligned call was 244x faster. All patched calls here also returned `rc=1`.

A non-control `XSM_TARGET` stubdomain, in TSC cycles at 2.7 GHz:

| Call, build | Stock | Patched |
|---|---|---|
| `order=18`, odd GFN, debug | 820,883,052 | rejected, 5,848 |
| `order=18`, pre-shattered, debug | 304,216,450 | rejected, 3,542 |
| `order=9`, debug | 16,006 | 14,626 |
| all 4 cases, release, wall time | 173 ms | 20 ms |

At 2.7 GHz, that is about 304 ms and 113 ms on stock, and ~2 us and ~1 us patched. The patched build rejects both `order=18` calls with `rc=0`. `order=9` is a valid `max_order`, and it returned `rc=1` on both builds. The release build omits stubdomain console output, so only total run time was recorded.

A normal PoD HVM guest boot (`memory=128, maxmem=512`, XTF `selftest`) gives `Test result: SUCCESS` on stock and patched, on both `CONFIG_DEBUG=n` and `=y`.

[`traces.md`](traces.md) folds the verbatim dom0 and matching Xen serial logs listed under Files.

## Impact

On release builds (`CONFIG_DEBUG=n`), `CONFIG_PAGEALLOC_MAX_ORDER` is `18` (`2 * PAGETABLE_ORDER`, 1 GiB) on x86_64. `populate_physmap()` checks `hypercall_preempt_check()` only between extents. dom0's single extents took ~51 to 59 ms on a release build (~300 to 376 ms on `CONFIG_DEBUG=y`), and the stubdomain's release run recorded only its total time. A compromised non-PCI HVM stubdomain runs the same loop, so it can hold a pCPU without preemption for about as long per extent. That is well below Xen's 5-second NMI watchdog threshold. So the patch is framed as a low-priority hardening and non-preemptible loop fix for `xen-devel`, rather than an embargoed security advisory.

## Environment and versions

- Upstream tree: `xen.git` `staging` at `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`).
- Compiler: `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`.
- Test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`) on a 2.70 GHz x86_64 CPU.
- Xen command line: `dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot`.
- KSM was on in the host KVM (KSM=1) and off in the nested dom0 (KSM=0). Absolute timings reflect nested KVM overhead; the before/after latency ratios were measured in the same environment on both `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`.

## What was not covered

Not tested on bare-metal Xen hardware or on non-x86 architectures.

## Files

- `fix.patch`: the patch against Xen `staging` `fd1959f8f6f5`.
- `pod_dom0_test.c`: the dom0 privcmd harness (`set_target` and `XENMEM_populate_physmap`).
- `pod_stubdom_test.c`: the PV64 XTF non-control target-domain probe.
- `stock-debugn-dom0.log`, `patched-debugn-dom0.log`, `stock-debugy-dom0.log`, `patched-debugy-dom0.log`: the verbatim dom0 logs.
- `stock-debugn-serial.log`, `patched-debugn-serial.log`, `stock-debugy-serial.log`, `patched-debugy-serial.log`: the verbatim Xen serial logs.
- `traces.md`: collapsed verbatim traces for review.

Models used: finding, patch and tests by models the run records don't name, page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
