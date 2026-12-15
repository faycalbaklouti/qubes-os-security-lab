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
