# Evidence for the vPIC report (XEN-KITS-vpic)

All runs: Xen nested under KVM; outer host boot IDs are in the first line of each dom0 log.

## Release build of staging e1b61f9f54f7, unmodified (logs/w2/vpic_stockn-*)
host=kvm-host-b host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1 xen_build=stock-debugn xen_gz_sha256=a0c6759e9ef34a5d start=2026-12-15T10:49:38Z
[vpic_stockn] Booted stock-debugn cleanly on port 22721 (t=10s)

6:xen_commandline        : dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot
8:vcpus=1 
10:vcpus = 2
11:serial = "pty"
16:10:50:02 test-hvm32-xke2e-vpic-race2                  1   127     2     r-----       3.9 Environment: HVM 32bit (No paging) XK-e2e2 vPIC unlocked poll vs OCW3 SMM race (v2) Precondition ready: master ISR=0x01 IMR=0xef IRR=0x11 
17:10:50:22 HYPERVISOR CRASH seen on serial

2:(XEN) Xen version 4.23-unstable (ubuntu@ec2.internal) (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0) debug=n Mon Dec 14 22:08:49 UTC 2026
238:[    0.103129] Xen version: 4.23-unstable (preserve-AD)
915:(XEN) Xen BUG at arch/x86/hvm/vpic.c:169
916:(XEN) ----[ Xen-4.23-unstable  x86_64  debug=n  Not tainted ]----
918:(XEN) RIP:    e008:[<ffff82d040302ae0>] arch/x86/hvm/vpic.c#vpic_intack+0xc0/0xda
929:(XEN) Xen code around <ffff82d040302ae0> (arch/x86/hvm/vpic.c#vpic_intack+0xc0/0xda):
953:(XEN)    [<ffff82d040302ae0>] R arch/x86/hvm/vpic.c#vpic_intack+0xc0/0xda
971:(XEN) Panic on CPU 3:


## Same test with poll tested and cleared under the lock (logs/w2/vpic_fixn-*)
1:host=kvm-host-b host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1 xen_build=vpic-debugn xen_gz_sha256=72be88e50f43df0c start=2026-12-15T10:49:38Z
36:10:56:50 Final master PIC: ISR=0x01 IMR=0xef IRR=0x11 Success: survived 1000000 vPIC poll/SMM race iterations Test result: SUCCESS 
41:Completed 1000000 poll iterations (ap_loops=1445803, acks=129392, nothing_pending=870608)
43:Success: survived 1000000 vPIC poll/SMM race iterations
44:Test result: SUCCESS


## Staging fd1959f8f6f5, 12 December (tracker commit 9c59367, folder 01-vpic-poll-lock-1)
vpic7_patch-dom0.log: "Completed 1000000 poll iterations ... Success: survived 1000000 vPIC poll/SMM race iterations"
vpic6_stock / vpic8_stock: "Xen BUG at arch/x86/hvm/vpic.c:169" (2 of 2 runs, release build)

## Source at staging 3ddf525d3708
xen/arch/x86/hvm/vpic.c:334-346 vpic_ioport_read(): `if ( vpic->poll ) { vpic->poll = 0; return vpic_intack(vpic); }` with no lock.
xen/arch/x86/hvm/vpic.c:159-184 vpic_intack(): takes the lock, `if ( !vpic->int_output ) goto out;`, then `BUG_ON(irq < 0)` at line 169.
xen/arch/x86/hvm/vpic.c:348-368 vpic_intercept_pic_io(): port read -> vpic_ioport_read().
xen/include/public/arch-x86/hvm/save.h:309-333: poll is a 1-bit field in the byte with readsel_isr, auto_eoi, rotate_on_auto_eoi, special_fully_nested_mode, special_mask_mode, is_master; int_output is a separate byte.
Introducing commit: 00a70f44a68c (2006-11-26). stable-4.19, 4.20, 4.21, 4.22 (xenbits refs of 11 Dec) have the same unlocked clear.
Test: tests/xke2e-vpic-race2/main.c in the new folder (also published 12 Dec in the tracker's test-code folder).

## Added for round 3 (checked 15 Dec 2026 at staging 217b999d4264 and xenbits stable heads)

Source comparison on 15 December (function bodies hashed and compared with staging 217b999d4264; heads stable-4.17
8c9ebf3f31, stable-4.18 f1e71090c5, stable-4.19 43da705865, stable-4.20 539665a2a2, stable-4.21 2e40b1f2c8,
stable-4.22 1d52afd7ca; stable-4.17 SUPPORT.md: "Security-Support-Until: 2027-12-12"; stable-4.18: 2028-11-16):
vpic_ioport_read() and vpic_intack(): identical on stable-4.17 to stable-4.22.
The same table is in the proof README, section "Same code on the stable branches".
First publication in the tracker (README section "When each bug was first published"): 5 December 2026, commit d43756b8684e; first staging crash logs 12 December, commit 9c59367ef779.

Serial log logs/w2/vpic_stockn-serial.log lines 915-918:
  (XEN) Xen BUG at arch/x86/hvm/vpic.c:169
  (XEN) ----[ Xen-4.23-unstable  x86_64  debug=n  Not tainted ]----
  (XEN) CPU:    3
  (XEN) RIP:    e008:[<ffff82d040302ae0>] arch/x86/hvm/vpic.c#vpic_intack+0xc0/0xda
The two test builds (no patch is linked from the mail; these are lane notes):
- 15 Dec build on e1b61f9f54f7 (vpic_fixn): in vpic_ioport_read() it takes the vPIC lock, reads poll into a local,
  clears poll, drops the lock, then calls vpic_intack() if poll was set. The other register reads stay unlocked.
  vpic_intack() takes the lock itself (vpic.c:163).
- 12 Dec build on fd1959f8f6f5 (logs/2026-12-12/vpic/fixed-*): takes the lock at the top of vpic_ioport_read(),
  clears poll and drops the lock before calling vpic_intack(), and reads isr, irr and imr with the lock held.
- Both ran 1,000,000 iterations without a crash ("Success: survived 1000000 vPIC poll/SMM race iterations").
IRQ4 comes from the UART that QEMU emulates (serial = "pty"); QEMU raises ISA IRQ levels through
XEN_DMOP_set_isa_irq_level. The guest kernel needs no privilege beyond its own, and the device model and the toolstack
behave normally.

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

Line numbers at staging 217b999d4264 (git show 217b999d4264:xen/arch/x86/hvm/vpic.c | grep -n): vpic_intack() starts at
159 and has BUG_ON(irq < 0) at 169; vpic_ioport_read() starts at 334, with `if ( vpic->poll )` at 336,
`vpic->poll = 0;` at 338 and `return vpic_intack(vpic);` at 339; vpic_intercept_pic_io() starts at 348 and calls
vpic_ioport_read() at 365.
Test steps (tests/xke2e-vpic-race2/main.c): IRQ0 from the PIT is put in service, then `outb(0xef, 0x21)` masks IRQ0
and unmasks IRQ4 (IMR=0xef); the UART THRE interrupt keeps IRQ4 pending (lines 98-112). vCPU 1 writes OCW3 0x68 and
0x48 in a loop (lines 18-19). vCPU 0 loops on OCW3 0x0c and a read of port 0x20 (line 132); after each acknowledged
interrupt v it sends `outb(0x60 | (v & 7), 0x20)`, a specific EOI that leaves ISR bit 0 set, and raises IRQ4 again
(lines 137-139). The 15 Dec fixed build calls vpic_intack() only when the poll value it read under the lock was set.

Added for round 4, 15 Dec 21:30 UTC: staging moved to 63ff34b475b8 (19:24 UTC, XSA-552). vpic.c is the same there as at e1b61f9f54f7 and 217b999d4264, so the cited lines 169, 336-339 and 365 hold at 63ff34b475b8 (checked with git show).
