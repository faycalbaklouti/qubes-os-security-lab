# Evidence for the time-area report (XEN-KITS-vcpu-time)

## Debug build of staging e1b61f9f54f7, unmodified, QEMU threads pinned to two host CPUs (logs/w3/time_stocky_pin-*)
host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1 xen_build=stock-debugy pin=20,21
[time_stocky_pin] Booted stock-debugy cleanly on port 22731 (t=10s)
qemu threads pinned to host CPUs 20,21

8:--- hvm64: vCPU0 registers vCPU1 handle area while vCPU1 maps/unmaps its phys area (200,000 iterations) ---
13:Race finished: ap_iters=200000 ap_rc=0 bsp_remote_calls=506310 post_unmap_writes=0
14:Success: 0 post-unmap writes across 200000 map/unmap iterations
16:[exit=0]
17:--- hvm32: vCPU0 registers vCPU1 handle area while vCPU1 maps/unmaps its phys area (200,000 iterations) ---
22:[exit=124]

2:(XEN) Xen version 4.23-unstable (ubuntu@ec2.internal) (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0) debug=y Mon Dec 14 22:08:49 UTC 2026
994:(XEN) ----[ Xen-4.23-unstable  x86_64  debug=y  Not tainted ]----
996:(XEN) RIP:    e008:[<ffff82d04037c434>] update_secondary_system_time+0x109/0x21b
1007:(XEN) Xen code around <ffff82d04037c434> (update_secondary_system_time+0x109/0x21b):
1031:(XEN)    [<ffff82d04037c434>] R update_secondary_system_time+0x109/0x21b
1033:(XEN)    [<ffff82d04037d014>] F force_update_vcpu_system_time+0xe/0x14
1034:(XEN)    [<ffff82d040348eac>] F compat_vcpu_op+0x347/0x371
1046:(XEN) Panic on CPU 1:
1047:(XEN) FATAL PAGE FAULT
1049:(XEN) Faulting linear address: ffff82c000265000


## Second pinned debug run (logs/w4/time_stocky_pin2-*): no fault
1:host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1 xen_build=stock-debugy pin=22,23
13:Race finished: ap_iters=200000 ap_rc=0 bsp_remote_calls=464846 post_unmap_writes=0
14:Success: 0 post-unmap writes across 200000 map/unmap iterations
22:Race finished: ap_iters=200000 ap_rc=0 bsp_remote_calls=461282 post_unmap_writes=0
23:Success: 0 post-unmap writes across 200000 map/unmap iterations

## Release build, pinned and unpinned (logs/w3/time_stockn_pin-*, logs/w2/time_stockn-*): no fault, no late write
1:host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1 xen_build=stock-debugn pin=22,23
13:Race finished: ap_iters=200000 ap_rc=0 bsp_remote_calls=394460 post_unmap_writes=0
22:Race finished: ap_iters=200000 ap_rc=0 bsp_remote_calls=399853 post_unmap_writes=0

1:host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1 xen_build=stock-debugn pin=none
12:Race finished: ap_iters=200000 ap_rc=0 bsp_remote_calls=397289 post_unmap_writes=0
21:Race finished: ap_iters=200000 ap_rc=0 bsp_remote_calls=402743 post_unmap_writes=0

## Staging fd1959f8f6f5, 12 December (tracker commit 9c59367, folder 02-vcpu-time-remote-update-1)
tuaf_stocky-serial.log and tuaf_stocky2-serial.log: "Panic on CPU 0: FATAL PAGE FAULT" (2 of 2 debug runs, QEMU threads pinned to two host CPUs).

## Source at staging 3ddf525d3708
xen/arch/x86/domain.c:1711-1728 VCPUOP_register_vcpu_time_memory_area: sets v->arch.time_info_guest and calls force_update_vcpu_system_time(v) for the vCPU named in the call (another vCPU of the same domain allowed).
xen/arch/x86/time.c:1872-1883 update_secondary_system_time(): `struct vcpu_time_info *map = v->arch.time_guest_area.map;` (line 1876) and `write_time_guest_area(map, u)` without a lock.
xen/common/domain.c:1974-1997 unmap_guest_area(): `domain_lock(d); map = area->map; ... area->map = NULL; ... domain_unlock(d);` then `unmap_domain_page_global(...)` and `put_page_and_type(pg)` after unlocking.
xen/arch/x86/domain_page.c map_domain_page_global(): `#ifndef CONFIG_DEBUG ... return mfn_to_virt(...)` (directmap) for frames within the directmap, else vmap(); unmap_domain_page_global() returns at once for directmap addresses.
sizeof(struct vcpu_time_info) = 32 bytes (xen/include/public/xen.h).
Introducing commit: c2e285ea0e6d (2023, "x86: update GADDR based secondary time area", first in RELEASE-4.18.0). stable-4.19 to 4.22 have the same code.

## Added for round 3 (checked 15 Dec 2026 at staging 217b999d4264 and xenbits stable heads)

Source comparison on 15 December (function bodies hashed and compared with staging 217b999d4264; heads stable-4.17
8c9ebf3f31, stable-4.18 f1e71090c5, stable-4.19 43da705865, stable-4.20 539665a2a2, stable-4.21 2e40b1f2c8,
stable-4.22 1d52afd7ca; stable-4.17 SUPPORT.md: "Security-Support-Until: 2027-12-12"; stable-4.18: 2028-11-16):
update_secondary_system_time() and map_guest_area(): identical on stable-4.18 to stable-4.22; stable-4.17 has no map_guest_area() and an older update_secondary_system_time() without the mapped area (the code came with 60e544a8c58f and c2e285ea0e6d in Xen 4.18).
The same table is in the proof README, section "Same code on the stable branches".
First publication in the tracker (README section "When each bug was first published"): 2 December 2026, commit 26264db5e0ed (with a claim of host compromise, withdrawn on 12 December in commit caf2f6765c77); the debug-build logs on fd1959f8f6f5 on 12 December, commit 9c59367ef779.

Current mechanism at 217b999d4264: VCPUOP_register_vcpu_time_phys_area (arch/x86/domain.c:1730-1750) calls
map_guest_area() (common/domain.c:1857), which swaps area->pg and area->map under domain_lock (1916-1930) and unmaps
the page and drops its reference after unlocking (1960-1963). It pauses a remote target vCPU first (1903-1914). The
remote updaters are do_vcpu_op() (arch/x86/domain.c:1725) and compat_vcpu_op() (arch/x86/x86_64/domain.c:116) for
VCPUOP_register_vcpu_time_memory_area, and map_guest_area() itself for the vcpu_info area of another vCPU (1953).
map_domain_page_global() (arch/x86/domain_page.c:300-305): without CONFIG_DEBUG it returns the directmap address for
frames up to PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1)), else vmap().
Serial log logs/w3/time_stocky_pin-serial.log lines 1046-1049:
  (XEN) Panic on CPU 1:
  (XEN) FATAL PAGE FAULT
  (XEN) [error_code=0002]
  (XEN) Faulting linear address: ffff82c000265000
The 2 December mail to security@xenproject.org: its body isn't available to this lane; the mail says so
conditionally ("If it named a vcpu_time race, ...") and the queue item makes the judge check the Sent copy.

## Added for round 4 (checked 15 Dec 2026)

Commit identifiers checked in xen.git (git log -1 on 15 Dec 2026):
- 00a70f44a68c762a "[HVM] Update VPIC device model for new interrupt delivery code. ..." (2006-11-26)
- fd1291a826e17108 "X86: Prefer TSC-deadline timer in Xen" (2010-10-29)
- 6e387461ed6d8952 "x86/hvm/ioreq: add a new mappable resource type..." (2018-04-03)
- f6b6ae78679b363f "x86/hvm/ioreq: fix page referencing" (2018-11-20, "This is part of XSA-276")
- fefe9682f9c3b72b "ioreq: avoid insufficiently set up servers" (2026-12-10)
- 60e544a8c58fdc72 "x86: introduce GADDR based secondary time area registration alternative" (2023-10-05)
- c2e285ea0e6dea9c "x86: update GADDR based secondary time area" (2023-10-05)
- e4dccc73a36f06f2 "libxl: Do not trust frontend for disk eject event" (2016-06-02, XSA-175)
- c69871a2fb26de79 "libxl: Do not trust backend for disk eject vdev" (2016-06-02, XSA-178)
- 62b4d4769ca3 "libxl: Fix NULL pointer due to XSA-178 fix wrong XS nodename" (2016-06-08)
- 43a858403e9d0ce8 "libxl: use libxl__device_kind to get device XS entry" (2018-01-25)
Hypercall tables (xen/include/hypercall-defs.c:234 and 264 at 217b999d4264): vcpu_op is in the tables of pv32
(compat), pv64 (do), hvm32 (compat) and hvm64 (do) guests. PVH guests are HVM domains and use the HVM tables.

Order in map_guest_area() after unlocking (common/domain.c:1960-1963): unmap_domain_page_global(), which returns at
once for a directmap address, then put_page_and_type(pg). A write through the old pointer after line 1963 reaches a
page that Xen no longer holds a reference to.

Runs on e1b61f9f54f7, one line each (logs in the proof folder):
- debug build, QEMU threads pinned to two host CPUs (logs/w3/time_stocky_pin-*): the 32-bit guest crashed Xen
  (FATAL PAGE FAULT); the 64-bit guest finished first with "post_unmap_writes=0".
- debug build, pinned again (logs/w4/time_stocky_pin2-*): both guests finished, "post_unmap_writes=0", no fault.
- debug build, unpinned (logs/w2/time_stocky-*, "pin=none"): both guests finished, "Success: 0 post-unmap writes
  across 200000 map/unmap iterations", no fault.
- release build, pinned (logs/w3/time_stockn_pin-*) and unpinned (logs/w2/time_stockn-*): both guests finished,
  "post_unmap_writes=0", no fault.
- debug build with the domain lock taken in update_secondary_system_time() for a vCPU other than current, around
  reading and writing the mapped area, pinned (logs/w4/time_fixy_pin-*): both guests finished, "post_unmap_writes=0".
