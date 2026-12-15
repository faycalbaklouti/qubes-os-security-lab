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
