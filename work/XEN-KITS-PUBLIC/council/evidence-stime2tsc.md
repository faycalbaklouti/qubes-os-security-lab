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

## Added for round 3 (checked 15 Dec 2026 at staging 217b999d4264 and xenbits stable heads)

Source comparison on 15 December (function bodies hashed and compared with staging 217b999d4264; heads stable-4.17
8c9ebf3f31, stable-4.18 f1e71090c5, stable-4.19 43da705865, stable-4.20 539665a2a2, stable-4.21 2e40b1f2c8,
stable-4.22 1d52afd7ca; stable-4.17 SUPPORT.md: "Security-Support-Until: 2027-12-12"; stable-4.18: 2028-11-16):
stime2tsc() and scale_delta(): identical on stable-4.22; stable-4.17 to stable-4.21 have older bodies (u64 types, delta clamped at 0 before the conversion) with the same unchecked `delta <<= scale->shift` in scale_delta().
The same table is in the proof README, section "Same code on the stable branches".
First publication in the tracker (README section "When each bug was first published"): the overflow with its own proof on 13 December 2026, commit 6c56d05b5e2e. Our xen-devel RFC of 12 December ("x86/viridian: prevent overflow and zero interval in start_stimer()", archive msg00923) covers only the Viridian path.

Other guest paths that set a timer which reaches reprogram_timer() -> stime2tsc() without a clamp at 2^50 ns:
- SCHEDOP_poll: do_poll() calls set_timer(&v->poll_timer, sched_poll->timeout) with the guest's absolute timeout
  (xen/common/sched/core.c:1551-1552).
- the Viridian synthetic timers and the vLAPIC TSC-deadline MSR (VERDICTS.md).
do_set_timer_op() (sched/core.c:2096-2112) replaces negative timeouts and timeouts more than 2^50 ns ahead with a
timer 100 ms ahead ("Warning: huge timeout set"). VCPUOP_set_singleshot_timer (common/domain.c:2262-2284) passes any
timeout >= NOW() to set_timer().
reprogram_timer() (xen/arch/x86/apic.c:1211-1239): with tdt_enabled it writes stime2tsc(timeout) to
MSR_IA32_TSC_DEADLINE (line 1222); the TMICT branch saturates the count at UINT32_MAX with
__builtin_umull_overflow() (lines 1230-1233).
timer_softirq_action() (common/timer.c:527-538) programs the earliest deadline of all timers on that CPU, so the far
timer only reaches the hardware when no nearer timer is pending there. In the test the guest stopped its own
periodic timer and blocked, and dom0 was pinned to CPUs 0, 2 and 3. Only CPU 1 was tested.
logs/w2/far_stockn-dom0.log: the selftest guest pinned to CPU 1 exited 124 after the 40 s limit, and xl list showed
it with 0.0 s of CPU time ("test-pv64-selftest 3 128 1 ------ 0.0").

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

Live test host (logs/w2/far_stockn-serial.log and -dom0.log): "Detected 2700.056 MHz processor.", "TSC deadline
timer enabled", and in the guest "system time 19936602452 ns, tsc_shift -1, tsc_to_system_mul 0xbda02da7". The XTF
test uses 2^(63 + tsc_shift) ns + 1.5 s, which was 2^62 ns + 1.5 s there, and skips when 63 + tsc_shift >= 63
(source comment: "Skip: no time info, or a TSC below 2 GHz (no timeout overflows)").
Unit test of the conversion (logs/2026-12-13/stime2tsc/conversion-unit-test.log): shift +2 with the boundary
0x4000000000000000 (2^62 ns) at 2.10, 2.70 and 3.50 GHz; shift +3 with 0x2000000000000000 (2^61 ns) at 4.50 and
6.00 GHz; the unmodified conversion wraps past the boundary, the saturating one returns 0xffffffffffffffff.
The 'd' key output is one sample of the CPU 1 stack; the selftest guest exited with 124 at the 40 s limit and
xl list showed 0.0 for its CPU time.

Other guest paths that set a Xen timer from a guest-chosen time, at 217b999d4264 (every Xen timer is programmed
through reprogram_timer() and so stime2tsc() when it is the nearest on its CPU):
- SCHEDOP_poll: set_timer(&v->poll_timer, sched_poll->timeout) (xen/common/sched/core.c:1551-1552).
- Viridian synthetic timers: set_timer(&vs->timer, timeout + NOW()) (xen/arch/x86/hvm/viridian/time.c:223).
- vLAPIC TSC-deadline MSR: the guest's deadline becomes delta = gtsc_to_gtime(value - guest_tsc)
  (xen/arch/x86/hvm/vlapic.c:1226-1239), then create_periodic_time() calls set_timer(&pt->timer, pt->scheduled)
  (xen/arch/x86/hvm/vpt.c:554). Not tested, and how far ahead this path lets a guest go wasn't checked.

Added for round 4, 15 Dec 21:30 UTC: staging moved to 63ff34b475b8 (19:24 UTC, XSA-552). There `case VCPUOP_set_singleshot_timer:` is at xen/common/domain.c:2263 (2262 at 217b999d4264), and the case body is identical (diff of 39 lines). timer.c, apic.c, time.c, softirq.c, sched/core.c, viridian/time.c and vlapic.c are the same as at e1b61f9f54f7, so the other cited lines hold (checked with git show and git diff --stat).
