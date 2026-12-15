# EXP-U4-04: Unpreemptible `1,048,576`-Iteration Ring -1 Loop in `guest_physmap_mark_populate_on_demand()`

## Summary
In `xen/common/memory.c:241` and `xen/arch/x86/mm/p2m-pod.c:1385-1406` (`xen-hypervisor-4.19.6-7.fc41`, `xen.git` `stable-4.19`, and `xen.git` `staging` HEAD):
1. `populate_physmap()` bypasses `max_order(curr_d)` (`0`) when `XENMEMF_populate_on_demand` is set, allowing `extent_order` up to `MAX_ORDER` (`20`, i.e., `1,048,576` 4 KiB pages = 4 GiB per extent) for any caller passing `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` with `d != curr_d` — which includes an unprivileged HVM device-model stubdomain (`curr_d->target == d`) for any HVM domain without PCI/IO passthrough (e.g. a Windows HVM stubdomain).
2. `guest_physmap_mark_populate_on_demand(d, gfn, order)` computes `chunk_order = ffsl(gfn | left) - 1` **once outside the loop**. When `gfn` is odd (e.g. `gfn = 0x100001`) and `order = 20`, `chunk_order` is `0` for all `1,048,576` iterations, executing `1,048,576` sequential `gfn_lock` + `pod_lock` + `p2m_set_entry` + EPT flush + `ioreq_request_mapcache_invalidate` operations inside a **single non-preemptible extent** with no `hypercall_preempt_check()`.

## Minimal Maintainer-View Fix
Reject `order > PAGE_ORDER_1G` (`18`, matching the maximum order ever requested by `xg_dom_x86.c` and supported by PoD) in `guest_physmap_mark_populate_on_demand()`, and recompute `chunk_order = min(gfn ? ffsl(gfn) - 1 : PAGE_ORDER_1G, flsl(left) - 1)` on each iteration so unaligned ranges coalesce into power-of-two superpage chunks in at most `2 * 18 = 36` loop iterations (a >1,000x reduction) while aligned toolstack calls still finish in 1 iteration. Full `xen.gz` build verified with `-Werror` on both `xen-4.19.6-qubes` and `xen-staging`.
