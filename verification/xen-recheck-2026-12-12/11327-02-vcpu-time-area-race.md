# Xen: time area of another vCPU is written after it may have been unmapped

Status: open in Xen 4.18 to 4.22 and staging. RFC patch prepared, not mailed yet.

## What breaks

When a guest vCPU registers the secondary time area or the vcpu_info area for
a different vCPU, Xen immediately writes the time data for that other vCPU.
The write uses the other vCPU's mapped time area (`time_guest_area.map`,
added in 4.18) without any lock. The other vCPU can unmap that area at the same
moment with `VCPUOP_register_vcpu_time_phys_area`. Xen then writes 32 bytes
through a stale pointer.

In a release build the pointer is a directmap address, so the write does not
fault. It goes to a page on which Xen has already dropped its references. In a
debug build the mapping is gone and Xen takes a fatal page fault.

## Who can trigger it

A PV, HVM or PVH guest kernel with at least two vCPUs.

## Evidence tier: source reading and build only. Nothing was run.

The two paths were traced on staging (`xen/arch/x86/domain.c:1711-1727`,
`xen/arch/x86/time.c:1826-1883`, `xen/common/domain.c:1858-1966`). Every other
caller of `update_vcpu_system_time()` checks `v == current`; these three do
not. The race window was not hit, and no effect beyond the stale write was
shown. Turning it into corruption of memory that belongs to Xen or another
domain needs the page to be freed and reused inside a window of a few
instructions. That was not attempted. The earlier wording "use-after-free
leading to host compromise" in the retracted advisory 00c is not supported by
this evidence. This note replaces it.

## How to verify

Read the three call sites of `force_update_vcpu_system_time()` and
`update_secondary_system_time()` in `xen/arch/x86/time.c`, then
`map_guest_area()` for the unmap case with `v == current`.

## Fix

An RFC patch for xen-devel is prepared but not mailed yet: only force the
update for the current vCPU. Its `Fixes:` line now names the right commit,
`c2e285ea0e6d` ("x86: update GADDR based secondary time area"); an earlier
draft had a wrong hash. Trade-off: an area registered for another vCPU is filled on that vCPU's
next time update instead of at once. First published here on 3 December 2026
(`patches/verified/xen-qemu/11327-02-*.patch`).

Xen's rules class a guest-reachable stale write as a security issue unless it
can be ruled out, so the RFC will carry security@xenproject.org in Cc.
