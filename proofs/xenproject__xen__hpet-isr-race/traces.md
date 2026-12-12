<details><summary>Before: stock Xen staging fd1959f (CONFIG_DEBUG=y) — host ASSERT_UNREACHABLE() panic</summary>

```text
(d1) --- Xen Test Framework ---
(d1) Environment: HVM 32bit (No paging)
(d1) EXP-U4-03 HPET level-triggered ISR race and regression test
(d1) Pre-race normal HPET level IRQ setup: st_before=0x0 rte_before=0x10000
(d1) Pre-race normal HPET level IRQ: hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061
(XEN) Assertion 'unreachable' failed at arch/x86/hvm/hpet.c:222
(XEN) ----[ Xen-4.23-unstable  x86_64  debug=y  Not tainted ]----
(XEN) CPU:    1
(XEN) RIP:    e008:[<ffff82d040302f3d>] arch/x86/hvm/hpet.c#hpet_timer_fired+0x92/0xe1
(XEN) RFLAGS: 0000000000010207   CONTEXT: hypervisor (d1v0)
(XEN) rax: 0000000000000200   rbx: ffff830175d51a10   rcx: ffff83017866c660
(XEN) rdx: 0000000000000000   rsi: 0000000000000001   rdi: ffff830175d51df0
(XEN) rbp: ffff83017865fe40   rsp: ffff83017865fe28   r8:  ffff830175d58f00
(XEN) r9:  ffff83017866c660   r10: 0000000000000000   r11: 0000000000000000
(XEN) r12: 0000000000000001   r13: ffff830175d51df0   r14: ffff830172c11530
(XEN) r15: ffff830172c11000   cr0: 0000000080050033   cr4: 00000000007526e0
(XEN) cr3: 0000000178752000   cr2: 0000000000000000
(XEN) fsb: 0000000000000000   gsb: 0000000000000000   gss: 0000000000000000
(XEN) ds: 0000   es: 0000   fs: 0000   gs: 0000   ss: 0000   cs: e008
(XEN) Xen code around <ffff82d040302f3d> (arch/x86/hvm/hpet.c#hpet_timer_fired+0x92/0xe1):
(XEN)  ef e8 1b 49 f3 ff eb c5 <d6> 48 89 e2 25 ff 3f 00 00 48 81 ca ff 7f 00 00
(XEN) Xen stack trace from rsp=ffff83017865fe28:
(XEN)    ffff82d040302eab 0000000000000001 ffff830175d51cd8 ffff83017865fea0
(XEN)    ffff82d04031d8e0 ffff830172c11000 ffff830172c11528 ffff830175d51cd8
(XEN)    0000000000000363 ffff830172c11501 ffff830172c11000 ffff830172c11000
(XEN)    0000000000000000 0000000000000000 0000000000000000 ffff83017865fef0
(XEN)    ffff82d0402ebca1 ffff82d040236f4b ffff830172c11000 0000000000000000
(XEN)    ffff830172c11000 0000000000000000 0000000000000000 0000000000000000
(XEN)    0000000000000000 00007cfe879a00d7 ffff82d040204664 0000000000000000
(XEN)    0000000000000000 0000000000000000 0000000000000000 0000000000000000
(XEN)    0000000000000001 00000000756e6547 0000000000000000 0000000000000000
(XEN)    0000000000000000 0000000000000000 000000000000000d 000000006c65746e
(XEN)    0000000049656e69 00000000000043fb 0000000000000000 0000beef0000beef
(XEN)    0000000000103e8c 000000bf0000beef 0000000000000083 0000000000118f50
(XEN)    000000000000beef 0000000000000000 0000000000000000 0000e01000000001
(XEN)    ffff830172c11000 000000313817b000 00000000007526e0 0000000000000000
(XEN)    0000000000000000 0000000300000000 0000004600000003
(XEN) Xen call trace:
(XEN)    [<ffff82d040302f3d>] R arch/x86/hvm/hpet.c#hpet_timer_fired+0x92/0xe1
(XEN)    [<ffff82d040302eab>] S arch/x86/hvm/hpet.c#hpet_timer_fired+0/0xe1
(XEN)    [<ffff82d04031d8e0>] F pt_update_irq+0x3b3/0x3ee
(XEN)    [<ffff82d0402ebca1>] F vmx_intr_assist+0x3e/0x54c
(XEN)    [<ffff82d040204664>] F vmx_asm_vmexit_handler+0xd4/0x1c0
(XEN) 
(XEN) 
(XEN) ****************************************
(XEN) Panic on CPU 1:
(XEN) Assertion 'unreachable' failed at arch/x86/hvm/hpet.c:222
(XEN) ****************************************
(XEN) 
(XEN) Manual reset required ('noreboot' specified)
```

</details>

<details><summary>After: patched Xen staging fd1959f (CONFIG_DEBUG=y) — 250k race iters + post-race level IRQ + selftest pass</summary>

```text
host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1
Warning: Permanently added '[127.0.0.1]:22941' (ED25519) to the list of known hosts.
dom0_boot_id=e74749cc-b324-4241-9207-afe405324ef3 dom0_ksm=0
xen_version            : 4.23-unstable
xen_changeset          : Fri Dec 11 13:07:56 2026 +0100 git:fd1959f-dirty
xen_commandline        : dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot
cc_compiler            : gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
--- Running 3-vCPU HPET ISR race (500,000 BSP iters) + post-race level IRQ regression on patched debug Xen ---
Parsing config from /tmp/hpet-race.cfg
--- Xen Test Framework ---
Environment: HVM 32bit (No paging)
EXP-U4-03 HPET level-triggered ISR race and regression test
Pre-race normal HPET level IRQ setup: st_before=0x0 rte_before=0x10000
Pre-race normal HPET level IRQ: hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061
BSP progress i=131072 ap1_writes=61437 ap2_writes=50412 ap_clears=5601
Completed 250000 BSP race iterations (ap1_writes=117024, ap2_writes=96003, ap_clears=10666)
Post-race normal HPET level IRQ setup: st_before=0x0 rte_before=0x18061
Post-race normal HPET level IRQ: hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061
Success: survived 250000 HPET ISR race iterations and passed normal IRQ regression
Test result: SUCCESS
--- Running XTF hvm64 selftest regression ---
Parsing config from /tmp/st.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
XTF Selftests
Test: Exception Table
Test: Userspace execution
Test: NULL unmapped
Test: Unhandled Exception Hook
Test: Exception Table Handler
Test: Custom IDT entry
Test: Driver basic initialisation
Test: vsnprintf() with CRLF expansion
Test: Xenstore read
  Found domid 2
Test result: SUCCESS
```

</details>
