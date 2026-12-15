<details><summary>Before: stock Xen staging fd1959f (CONFIG_DEBUG=y) — host ASSERT panic</summary>

```text
(d1) Pre-edge normal periodic STIMER (5ms): received 5 periodic interrupts (want >= 5)
(d1) Testing edge case 1: periodic STIMER count=0x8000000000000000ULL
(XEN) Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215
(XEN) ----[ Xen-4.23-unstable  x86_64  debug=y  Not tainted ]----
(XEN) CPU:    1
(XEN) RIP:    e008:[<ffff82d0402e9667>] arch/x86/hvm/viridian/time.c#start_stimer+0x9a/0x187
(XEN) RFLAGS: 0000000000010286   CONTEXT: hypervisor (d1v0)
(XEN) rax: 0000000000eb2973   rbx: ffff8301787062a8   rcx: 8000000000000000
(XEN) rdx: 8000000000eb2973   rsi: 00000000002932d1   rdi: 000000017e0326b8
(XEN) rbp: ffff83017865fd78   rsp: ffff83017865fd48   r8:  0000000000000000
(XEN) r9:  ffff83017866c660   r10: 0000000000000000   r11: 0000000000000000
(XEN) r12: 0000000000000000   r13: ffff8301787060f0   r14: ffff830178711000
(XEN) r15: 8000000000000000   cr0: 0000000080050033   cr4: 00000000007526e0
(XEN) cr3: 0000000175d12000   cr2: 0000000000000000
(XEN) fsb: 0000000000000000   gsb: 0000000000000000   gss: 0000000000000000
(XEN) ds: 0000   es: 0000   fs: 0000   gs: 0000   ss: 0000   cs: e008
(XEN) Xen code around <ffff82d0402e9667> (arch/x86/hvm/viridian/time.c#start_stimer+0x9a/0x187):
(XEN)  85 ff 0f 8f 8f 00 00 00 <d6> 44 89 e2 4c 89 f6 48 8d 3d 4b dd 10 00 e8 d0
(XEN) Xen stack trace from rsp=ffff83017865fd48:
(XEN)    0000000000eb2973 ffff830178711000 0000000000000000 ffff83016f58b000
(XEN)    0000000000000000 ffff8301787060f0 ffff83017865fdc0 ffff82d0402e9e3a
(XEN)    ffffffffffffffff 0000000000001607 ffff83016f58b000 ffff8301787060f0
(XEN)    ffff830175d56e30 ffff83016f58b000 ffff83016f58b000 ffff83017865fde8
(XEN)    ffff82d0402ead1f 00000000400000b0 ffff830178711000 0000000000001607
(XEN)    ffff83017865fe28 ffff82d040370fbd ffff83017871152c 00000000400000b0
(XEN)    0000000000000001 ffff830178711000 0000000000001607 ffff83016f58b000
(XEN)    ffff83017865fe70 ffff82d04030a8fc ffff82d040204601 ffff82d040204607
(XEN)    ffff83017865ff00 ffff830178711000 0000000000000000 0000000000000020
(XEN)    0000000000000000 ffff83017865fef0 ffff82d0402f5624 ffff82d040204607
(XEN)    0000000000000000 0000000000000000 0000000040204601 ffff83016f58b000
(XEN)    ffff82d040204601 ffff82d040204607 ffff82d040204601 ffff82d040204607
(XEN)    ffff830178711000 0000000000000000 0000000000000000 0000000000000000
(XEN)    0000000000000000 00007cfe879a00d7 ffff82d04020465f 0000000000000000
(XEN)    0000000000000000 0000000000000000 0000000080000000 00000000400000b1
(XEN)    00000000400000b0 0000000000000000 0000000000000000 0000000000000042
(XEN)    00000000000000d4 0000000000000042 0000000000001607 00000000400000b0
(XEN)    0000000000000000 deadbeefdeadf00d deadbeefdeadf00d 0000beef0000beef
(XEN)    000000000010411d 000000bf0000beef 0000000000000002 0000000000119fc0
(XEN)    000000000000beef 0000000000000000 0000000000000000 0000e01000000001
(XEN) Xen call trace:
(XEN)    [<ffff82d0402e9667>] R arch/x86/hvm/viridian/time.c#start_stimer+0x9a/0x187
(XEN)    [<ffff82d0402e9e3a>] F viridian_time_wrmsr+0x2b2/0x3b8
(XEN)    [<ffff82d0402ead1f>] F guest_wrmsr_viridian+0x12d/0x422
(XEN)    [<ffff82d040370fbd>] F guest_wrmsr+0x483/0xa95
(XEN)    [<ffff82d04030a8fc>] F hvm_msr_write_intercept+0x66/0x427
(XEN)    [<ffff82d0402f5624>] F vmx_vmexit_handler+0xc12/0x1d1f
(XEN)    [<ffff82d04020465f>] F vmx_asm_vmexit_handler+0xcf/0x1c0
(XEN) 
(XEN) 
(XEN) ****************************************
(XEN) Panic on CPU 1:
(XEN) Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215
(XEN) ****************************************
(XEN) 
(XEN) Manual reset required ('noreboot' specified)
```

</details>

<details><summary>Before: stock Xen staging fd1959f (CONFIG_DEBUG=n) — host pCPU APIC timer livelock</summary>

```text
Warning: Permanently added '[127.0.0.1]:22940' (ED25519) to the list of known hosts.
xen_version            : 4.23-unstable
xen_changeset          : Fri Dec 11 13:07:56 2026 +0100 git:fd1959f
xen_commandline        : dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot
Parsing config from /tmp/ll.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
EXP-U4-02 Viridian STIMER stime2tsc release-build check
Writing periodic STIMER0 count=0x00a3d70a3d70a3d8ULL (t0=14546226)
TIMED_OUT_OR_CRASHED rc=124

--- Xen serial tail ---
(XEN) d1: VIRIDIAN MSR_TIME_REF_COUNT: accessed
(XEN) d1v0: VIRIDIAN STIMER0: enabled

                                                   
[   45.335394] watchdog: BUG: soft lockup - CPU#1 stuck for 26s! [sshd:949]

```

</details>

<details><summary>After: patched Xen staging fd1959f (CONFIG_DEBUG=y) — all edge cases + regressions pass</summary>

```text
host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1
Warning: Permanently added '[127.0.0.1]:22940' (ED25519) to the list of known hosts.
dom0_boot_id=7fa6c825-09d5-41ed-9e32-98547b8f7035 dom0_ksm=0
xen_version            : 4.23-unstable
xen_changeset          : Fri Dec 11 13:07:56 2026 +0100 git:fd1959f-dirty
xen_commandline        : dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot
cc_compiler            : gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
--- Running hvm64 expu4-stimer-overflow ---
Parsing config from /tmp/expu4-stimer-overflow.cfg
libxl: error: libxl_qmp.c:1452:qmp_ev_fd_callback: Domain 1:error on QMP socket: Connection reset by peer
libxl: error: libxl_qmp.c:1491:qmp_ev_fd_callback: Domain 1:Error happened with the QMP connection to QEMU
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
EXP-U4-02 Viridian STIMER overflow, stime2tsc livelock, and regression test
Pre-edge normal periodic STIMER (5ms): received 5 periodic interrupts (want >= 5)
Testing edge case 1: periodic STIMER count=0x8000000000000000ULL
Edge case 1 survived cleanly.
Testing edge case 2: periodic STIMER count=0x00a3d70a3d70a3d8ULL (stime2tsc boundary)
Edge case 2 survived cleanly.
Testing edge case 3: one-shot STIMER count=0x8000000000000000ULL
Edge case 3 survived cleanly (premature irqs=0).
Testing edge case 4: non-lazy periodic STIMER count=1
Edge case 4 survived cleanly (irqs=1).
Post-edge normal periodic STIMER (5ms): received 5 periodic interrupts (want >= 5)
Success: all Viridian STIMER edge cases and periodic regressions passed
Test result: SUCCESS
--- Running hvm64 expu4-stimer-missed ---
Parsing config from /tmp/expu4-stimer-missed.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
EXP-U4-02 Viridian STIMER stime2tsc release-build check
Writing periodic STIMER0 count=0x00a3d70a3d70a3d8ULL (t0=14149909)
Completed 50ms wait cleanly (dt=503319 ticks)
Success: no APIC timer livelock on large STIMER count
Test result: SUCCESS
--- Running hvm64 selftest ---
Parsing config from /tmp/selftest.cfg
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
  Found domid 3
Test result: SUCCESS
```

</details>

<details><summary>After: patched Xen staging fd1959f (CONFIG_DEBUG=n) — all edge cases + regressions pass</summary>

```text
host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1
Warning: Permanently added '[127.0.0.1]:22940' (ED25519) to the list of known hosts.
dom0_boot_id=290c818d-16ab-4695-8713-2e7e2bf790ea dom0_ksm=0
xen_version            : 4.23-unstable
xen_changeset          : Fri Dec 11 13:07:56 2026 +0100 git:fd1959f-dirty
xen_commandline        : dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot
cc_compiler            : gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
--- Running hvm64 expu4-stimer-overflow ---
Parsing config from /tmp/expu4-stimer-overflow.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
EXP-U4-02 Viridian STIMER overflow, stime2tsc livelock, and regression test
Pre-edge normal periodic STIMER (5ms): received 5 periodic interrupts (want >= 5)
Testing edge case 1: periodic STIMER count=0x8000000000000000ULL
Edge case 1 survived cleanly.
Testing edge case 2: periodic STIMER count=0x00a3d70a3d70a3d8ULL (stime2tsc boundary)
Edge case 2 survived cleanly.
Testing edge case 3: one-shot STIMER count=0x8000000000000000ULL
Edge case 3 survived cleanly (premature irqs=0).
Testing edge case 4: non-lazy periodic STIMER count=1
Edge case 4 survived cleanly (irqs=3).
Post-edge normal periodic STIMER (5ms): received 5 periodic interrupts (want >= 5)
Success: all Viridian STIMER edge cases and periodic regressions passed
Test result: SUCCESS
--- Running hvm64 expu4-stimer-missed ---
Parsing config from /tmp/expu4-stimer-missed.cfg
--- Xen Test Framework ---
Environment: HVM 64bit (Long mode 4 levels)
EXP-U4-02 Viridian STIMER stime2tsc release-build check
Writing periodic STIMER0 count=0x00a3d70a3d70a3d8ULL (t0=13638565)
Completed 50ms wait cleanly (dt=503505 ticks)
Success: no APIC timer livelock on large STIMER count
Test result: SUCCESS
--- Running hvm64 selftest ---
Parsing config from /tmp/selftest.cfg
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
  Found domid 3
Test result: SUCCESS
```

</details>
