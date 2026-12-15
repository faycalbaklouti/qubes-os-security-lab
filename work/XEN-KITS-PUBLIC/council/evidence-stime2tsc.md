# Evidence for the timer report (XEN-KITS-stime2tsc)

## Release build of staging e1b61f9f54f7, unmodified (logs/w2/far_stockn-dom0.log)
host=kvm-host-b host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1 xen_build=stock-debugn xen_gz_sha256=a0c6759e9ef34a5d start=2026-12-15T10:49:58Z
[far_stockn] Booted stock-debugn cleanly on port 22723 (t=10s)
--- boot log: timer mode ---
(XEN) Using APIC driver default
cc_compiler            : gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0
--- pin dom0's vCPUs to host CPUs 0,2,3 ---
Name                                ID  VCPU   CPU State   Time(s) Affinity (Hard / Soft)
Domain-0                             0     0    2   -b-       9.0  0,2-3 / all
Domain-0                             0     1    0   r--       4.6  0,2-3 / all
Domain-0                             0     2    3   -b-       4.3  0,2-3 / all
Domain-0                             0     3    3   -b-       4.2  0,2-3 / all
--- before: XTF pv64 selftest pinned to host CPU 1 (40 s limit) ---
10:50:20
Parsing config from /tmp/st.cfg
Test: Xenstore read
  Found domid 1
Test result: SUCCESS
[selftest-before exit=0]
10:50:21
--- xl create far.cfg (guest pinned to host CPU 1) ---
Parsing config from /tmp/far.cfg
--- guest console 10 s later ---
Environment: PV 64bit (Long mode 4 levels)
Single-shot vCPU timer set far in the future
system time 19936602452 ns, tsc_shift -1, tsc_to_system_mul 0xbda02da7
stop_periodic_timer rc=0, set_singleshot_timer(now + 2^62 ns + 1.5 s = 0x40000004fdb89854) rc=0
Blocking. The timer is now the only one this vCPU has queued.
Name                                ID  VCPU   CPU State   Time(s) Affinity (Hard / Soft)
Domain-0                             0     0    3   r--       9.0  0,2-3 / all
Domain-0                             0     1    2   -b-       4.7  0,2-3 / all
Domain-0                             0     2    0   -b-       4.4  0,2-3 / all
Domain-0                             0     3    3   -b-       4.2  0,2-3 / all
test-pv64-xkp-sshot-far              2     0    1   -b-       0.0  1 / all
--- outer host: CPU use of this VM's vCPU threads, 10 s after the timer was set ---
--- after: XTF pv64 selftest pinned to host CPU 1 (40 s limit) ---
10:50:37
Parsing config from /tmp/st.cfg
[selftest-after exit=124]
10:51:17
Name                                        ID   Mem VCPUs	State	Time(s)
Domain-0                                     0  1536     4     r-----      23.8
test-pv64-xkp-sshot-far                      2   128     1     -b----       0.0
test-pv64-selftest                           3   128     1     ------       0.0

53:(XEN) CPU:    1
83:(XEN)    [<ffff82d04024300a>] S common/softirq.c#__do_softirq+0x5a/0x95
84:(XEN)    [<ffff82d04032e996>] S arch/x86/domain.c#idle_loop+0xc6/0x123
85:(XEN)    [<ffff82d04032e8d0>] S arch/x86/domain.c#idle_loop+0/0x123


## Build with stime2tsc() saturating (logs/w2/far_fixn-dom0.log)
1:host=kvm-host-b host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1 xen_build=stime2tsc-debugn xen_gz_sha256=887052fbed586d63 start=2026-12-15T10:49:58Z
20:10:50:20
24:Test result: SUCCESS
26:10:50:21
43:10:50:37
47:Test result: SUCCESS
48:[selftest-after exit=0]
49:10:50:39
56:(XEN) RIP:    e008:[<ffff82d04032e389>] arch/x86/domain.c#default_idle+0xc9/0xe0
67:(XEN) Xen code around <ffff82d04032e389> (arch/x86/domain.c#default_idle+0xc9/0xe0):
82:(XEN)    [<ffff82d04032e389>] R arch/x86/domain.c#default_idle+0xc9/0xe0


## First run, dom0 not pinned (logs/w1/sshot_pv_stockn-dom0.log, aws4 host)
16:stop_periodic_timer rc=0, set_singleshot_timer(now + 2^62 ns + 1.5 s = 0x40000005b8ca8154) rc=0
19:Domain-0                             0     0    1   ---      12.8  all / all
20:Domain-0                             0     1    0   -b-       6.0  all / all
26:Connection timed out during banner exchange
27:[ssh exit=255]
28:Connection timed out during banner exchange
30:Connection timed out during banner exchange


## Source at staging 3ddf525d3708
xen/common/domain.c:2262-2287 VCPUOP_set_singleshot_timer: any timeout >= NOW() goes to set_timer(), no clamp.
xen/common/sched/core.c:2087-2121 do_set_timer_op(): offsets >= 2^50 ns are replaced by NOW() + 100 ms.
xen/common/timer.c:527-538 timer_softirq_action(): next deadline = MAX(deadline, now + slop), reprogram_timer(); raises TIMER_SOFTIRQ again only when reprogram fails.
xen/arch/x86/apic.c:1211-1239 reprogram_timer(): `wrmsrl(MSR_IA32_TSC_DEADLINE, timeout ? stime2tsc(timeout) : 0)` when tdt_enabled (line 1222); the TMICT branch saturates with __builtin_umull_overflow (lines 1226-1234).
xen/arch/x86/time.c:136-151 scale_delta(): `delta <<= scale->shift` before the multiply, no overflow check. time.c:1179-1199 stime2tsc(): local_tsc + scale_delta(stime - local_stime).
xen/common/softirq.c:36-54 __do_softirq(): `i = ffsl(pending) - 1` picks the lowest pending bit; TIMER_SOFTIRQ = 0, SCHEDULE_SOFTIRQ = 3 (xen/include/xen/softirq.h), TIME_CALIBRATE_SOFTIRQ = NR_COMMON_SOFTIRQS + 1 (xen/arch/x86/include/asm/softirq.h).
xen/arch/x86/time.c:1991-2022 local_time_calibration() (TIME_CALIBRATE_SOFTIRQ handler) is where `t->stamp = *c` moves the per-CPU stamp.
xen/arch/x86/apic.c:1155-1169: tdt_enable defaults to true and is kept when the CPU has X86_FEATURE_TSC_DEADLINE.
Introducing commits: fd1291a826 (2010, "X86: Prefer TSC-deadline timer in Xen"), eb1a565927 (2007, VCPUOP single-shot timer). stable-4.19 to 4.22 have the same stime2tsc(), scale_delta() and hypercall code.
Published 13 Dec: tracker commit 6c56d05, proofs/xenproject__xen__stime2tsc-overflow (harness log unit_asan_ubsan.log, reachability on fd1959f8f6f5).
Our 12 Dec RFC: https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00923.html (Viridian start_stimer() clamp only).

## Timer mode at boot (both builds)
logs/w2/far_stockn-dom0.log:(XEN) TSC deadline timer enabled
logs/w2/far_fixn-dom0.log:(XEN) TSC deadline timer enabled
logs/w2/far_stockn-serial.log:(XEN) TSC deadline timer enabled
