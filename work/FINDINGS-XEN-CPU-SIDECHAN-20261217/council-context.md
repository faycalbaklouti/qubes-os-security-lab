# Evidence for checking the claims in docs-prose.patch (all from files the patch adds or cites)

## What the update had to do (brief, paraphrased)
Publish the 17 Dec Xen CPU side-channel evaluation in the tracker by updating existing pages (no new docs page):
- apply the verifier's corrections before reusing any first-analysis statement: ibpb-ctxt-switch=1 does not exist
  (the working option is ibpb=1); ibpb-entry=dom0,bhb-entry=dom0 is refused by the parser; the ITS_NO/RFDS_NO claim is
  refuted; the "XSAVE compaction bug" is the lazy design; two citations (Island+Reload, Scheduled Disclosure) were not
  verified by the verifier and stay out unless someone reads them (this update read the Scheduled Disclosure abstract,
  see 08-tracker-checks.txt; Island+Reload stays out);
- add a "boot-tested under KVM with that CPU identity, not on real hardware" line to WORKAROUNDS 15.1, 15.2 and to the
  eager-FPU option (its home is advisory 77, WORKAROUNDS has no eager-FPU subsection);
- add the nested 4.19.6-9 re-check of the lazy FPU item to the review page's evidence;
- add one short plain-words section: for each mitigation off by default, the past attacks, what the defaults and
  smt=off already stop, and the risk left, with verified claims only;
- the audit notes page lists every claim with verdict, kind:priority and where it went, plus what was checked and found clean;
- link the recommendation already posted on QubesOS/qubes-issues#11369 (comment 7783532668); nothing is posted.
Proof READMEs must state KSM where tests ran. Lab host names, IPs and internal lane names are scrubbed.

## Boot tests: identity and option (.meta), decisive lines (.log)
--- case=c1-intel-stock cpu=host,+vmx,+invtsc extra=[] boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T16:53:15Z
(XEN) CPU Vendor: Intel, Family 6 (0x6), Model 173 (0xad), Stepping 1 (raw 000a06d1)
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD-, Other: IBPB-ctxt BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU BHB-entry
--- case=c2-zen2-stock cpu=host,vendor=AuthenticAMD,family=23,model=49,stepping=0,-vmx,+ibpb,+amd-stibp,+invtsc extra=[] boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T16:53:15Z
(XEN) CPU Vendor: AMD, Family 23 (0x17), Model 49 (0x31), Stepping 0 (raw 00830f10)
(XEN)   Xen settings: BTI-Thunk: RETPOLINE, SPEC_CTRL: IBRS- STIBP+ SSBD-, Other: BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB IBPB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL IBPB-entry
--- case=c3-zen2-ibpb-ctxt-switch cpu=host,vendor=AuthenticAMD,family=23,model=49,stepping=0,-vmx,+ibpb,+amd-stibp,+invtsc extra=[spec-ctrl=ibpb-ctxt-switch=1] boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T16:53:15Z
(XEN) CPU Vendor: AMD, Family 23 (0x17), Model 49 (0x31), Stepping 0 (raw 00830f10)
(XEN)   Xen settings: BTI-Thunk: RETPOLINE, SPEC_CTRL: IBRS- STIBP+ SSBD-, Other: BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB IBPB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL IBPB-entry
--- case=c4-zen2-ibpb1 cpu=host,vendor=AuthenticAMD,family=23,model=49,stepping=0,-vmx,+ibpb,+amd-stibp,+invtsc extra=[spec-ctrl=ibpb=1] boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T16:53:23Z
(XEN) CPU Vendor: AMD, Family 23 (0x17), Model 49 (0x31), Stepping 0 (raw 00830f10)
(XEN)   Xen settings: BTI-Thunk: RETPOLINE, SPEC_CTRL: IBRS- STIBP+ SSBD-, Other: IBPB-ctxt BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB IBPB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL IBPB-entry
--- case=c5-zen2-ibpb-entry-dom0 cpu=host,vendor=AuthenticAMD,family=23,model=49,stepping=0,-vmx,+ibpb,+amd-stibp,+invtsc extra=[spec-ctrl=ibpb-entry=dom0,bhb-entry=dom0] boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T16:53:23Z
(XEN) CPU Vendor: AMD, Family 23 (0x17), Model 49 (0x31), Stepping 0 (raw 00830f10)
(XEN)   Xen settings: BTI-Thunk: RETPOLINE, SPEC_CTRL: IBRS- STIBP+ SSBD-, Other: BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB IBPB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL IBPB-entry
--- case=c6-zen2-eager-fpu1 cpu=host,vendor=AuthenticAMD,family=23,model=49,stepping=0,-vmx,+ibpb,+amd-stibp,+invtsc extra=[spec-ctrl=eager-fpu=1] boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T16:53:23Z
(XEN) CPU Vendor: AMD, Family 23 (0x17), Model 49 (0x31), Stepping 0 (raw 00830f10)
(XEN)   Xen settings: BTI-Thunk: RETPOLINE, SPEC_CTRL: IBRS- STIBP+ SSBD-, Other: BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU IBPB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU IBPB-entry
--- case=c7-intel-bhb-seq-long cpu=host,+vmx,+invtsc extra=[spec-ctrl=bhb-seq=long] boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T16:53:28Z
(XEN) CPU Vendor: Intel, Family 6 (0x6), Model 173 (0xad), Stepping 1 (raw 000a06d1)
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: LONG, SPEC_CTRL: IBRS+ STIBP+ SSBD-, Other: IBPB-ctxt BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU BHB-entry
--- case=c8-zen2-ibpb-entry cpu=host,vendor=AuthenticAMD,family=23,model=49,stepping=0,-vmx,+ibpb,+amd-stibp,+invtsc extra=[spec-ctrl=ibpb-entry] boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T16:53:28Z
(XEN) CPU Vendor: AMD, Family 23 (0x17), Model 49 (0x31), Stepping 0 (raw 00830f10)
(XEN)   Xen settings: BTI-Thunk: RETPOLINE, SPEC_CTRL: IBRS- STIBP+ SSBD-, Other: BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB IBPB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL IBPB-entry
--- case=c9-intel-fam18-stock cpu=host,family=18,model=1,stepping=0,+vmx,+invtsc extra=[] boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T16:53:28Z
(XEN) CPU Vendor: Intel, Family 18 (0x12), Model 1 (0x1), Stepping 0 (raw 00300f10)
(XEN)   Xen settings: BTI-Thunk: JMP, SPEC_CTRL: IBRS+ STIBP+ SSBD-, Other: IBPB-ctxt BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB
(XEN)   Support for PV VMs: MSR_SPEC_CTRL
(XEN) RIP:    e008:[<ffff82d040284b0b>] mcheck_init+0x10b/0x4c0
(XEN) Xen code around <ffff82d040284b0b> (mcheck_init+0x10b/0x4c0):
(XEN)    [<ffff82d040284b0b>] R mcheck_init+0x10b/0x4c0
(XEN)    [<ffff82d04028d952>] S intel.c#init_intel+0x22/0x460
(XEN) Panic on CPU 1:
(XEN) FATAL PAGE FAULT

## Nested runs (out/<run>/meta.txt)
--- intel-stock
label=intel-stock date=2026-12-17T18:11:25Z boot_id=8388a73c-8c9c-4641-8a16-5fbc81be248a dom0_ksm_run=0
xen_commandline        : placeholder console=com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU BHB-entry
/root/probe/out/intel-stock/rx-pvh.console:[2026-12-17 18:13:19] PROBE_RX_TOTAL reads=441747264 avx_inuse_reads=0 windows=200 windows_ge1pct=0
/root/probe/out/intel-stock/rx-pv.console:[2026-12-17 18:13:45] PROBE_RX_TOTAL reads=2241365952 avx_inuse_reads=0 windows=200 windows_ge1pct=0
--- intel-lazy
label=intel-lazy date=2026-12-17T18:17:13Z boot_id=9c2e55ec-e0ad-46d1-af13-da138acd8622 dom0_ksm_run=0
xen_commandline        : placeholder console=com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 spec-ctrl=eager-fpu=0
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL BHB-entry
/root/probe/out/intel-lazy/rx-pvh.console:[2026-12-17 18:18:55] PROBE_RX_TOTAL reads=461217472 avx_inuse_reads=182110837 windows=200 windows_ge1pct=108
/root/probe/out/intel-lazy/rx-pv.console:[2026-12-17 18:19:20] PROBE_RX_TOTAL reads=2224235008 avx_inuse_reads=1041456516 windows=200 windows_ge1pct=109
--- zen2-stock
guest_extra=[initcall_blacklist=print_s5_reset_status_mmio]
label=zen2-stock date=2026-12-17T18:23:23Z boot_id=7b0acd83-fb8f-42ca-983a-6e77ce723ae9 dom0_ksm_run=0
xen_commandline        : placeholder console=com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB IBPB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL IBPB-entry
/root/probe/out/zen2-stock/rx-pv.console:[2026-12-17 18:23:48] PROBE_RX_TOTAL reads=2249179456 avx_inuse_reads=1060130105 windows=200 windows_ge1pct=109
--- zen2-eager
guest_extra=[initcall_blacklist=print_s5_reset_status_mmio]
label=zen2-eager date=2026-12-17T18:26:37Z boot_id=45eefb4e-d799-423e-b23d-c57cc2c1ec46 dom0_ksm_run=0
xen_commandline        : placeholder console=com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 spec-ctrl=eager-fpu=1
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU IBPB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU IBPB-entry
/root/probe/out/zen2-eager/rx-pv.console:[2026-12-17 18:27:02] PROBE_RX_TOTAL reads=2217105984 avx_inuse_reads=0 windows=200 windows_ge1pct=0
--- rx-pattern-scores.txt
# rx windows scored against tx's 1 s AVX / 1 s scalar pattern. Slot = 10 windows of 100 ms, 'on' if >=5 of them have >=1% AVX-in-use reads; best of 20 phase offsets. With no leak every slot is 'off', which matches half the pattern by construction.
intel-stock  rx-pv.console    reads=2,241,365,952 avx_inuse=            0 windows_ge1pct=  0/200 (parsed 200)  1-s slots matching tx on/off (best phase 0): 10/20
intel-stock  rx-pvh.console   reads=  441,747,264 avx_inuse=            0 windows_ge1pct=  0/200 (parsed 140)  1-s slots matching tx on/off (best phase 0): 7/14
intel-lazy   rx-pv.console    reads=2,224,235,008 avx_inuse=1,041,456,516 windows_ge1pct=109/200 (parsed 200)  1-s slots matching tx on/off (best phase 5): 19/19
intel-lazy   rx-pvh.console   reads=  461,217,472 avx_inuse=  182,110,837 windows_ge1pct=108/200 (parsed 200)  1-s slots matching tx on/off (best phase 4): 19/19
zen2-stock   rx-pv.console    reads=2,249,179,456 avx_inuse=1,060,130,105 windows_ge1pct=109/200 (parsed 200)  1-s slots matching tx on/off (best phase 5): 19/19
zen2-eager   rx-pv.console    reads=2,217,105,984 avx_inuse=            0 windows_ge1pct=  0/200 (parsed 200)  1-s slots matching tx on/off (best phase 0): 10/20
--- outer host boots.log
boot profile=intel cpu=host,+vmx,+invtsc host=<lab host> boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T17:48:41Z
boot profile=intel cpu=host,+vmx,+invtsc host=<lab host> boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T18:00:34Z
boot profile=zen2 cpu=host,vendor=AuthenticAMD,family=23,model=49,stepping=0,-vmx,+ibpb,+amd-stibp,+invtsc host=<lab host> boot_id=01ef7bf1-d7c3-428f-b267-d98f2b13ad88 ksm_run=0 date=2026-12-17T18:20:48Z
--- rpm-upgrade.txt (signature lines)
python3-xen-4.19.6-9.fc41 RSA/SHA256, Tue 15 Dec 2026 08:56:56 PM UTC, Key ID 1c3d9b627f3fada4
xen-4.19.6-9.fc41 RSA/SHA256, Tue 15 Dec 2026 08:56:56 PM UTC, Key ID 1c3d9b627f3fada4
xen-hypervisor-4.19.6-9.fc41 RSA/SHA256, Tue 15 Dec 2026 08:56:57 PM UTC, Key ID 1c3d9b627f3fada4
xen-libs-4.19.6-9.fc41 RSA/SHA256, Tue 15 Dec 2026 08:56:58 PM UTC, Key ID 1c3d9b627f3fada4
xen-licenses-4.19.6-9.fc41 RSA/SHA256, Tue 15 Dec 2026 08:56:58 PM UTC, Key ID 1c3d9b627f3fada4
xen-runtime-4.19.6-9.fc41 RSA/SHA256, Tue 15 Dec 2026 08:56:58 PM UTC, Key ID 1c3d9b627f3fada4
/root/probe/rpms/python3-xen-4.19.6-9.fc41.x86_64.rpm: digests signatures OK
/root/probe/rpms/xen-4.19.6-9.fc41.x86_64.rpm: digests signatures OK
/root/probe/rpms/xen-hypervisor-4.19.6-9.fc41.x86_64.rpm: digests signatures OK
/root/probe/rpms/xen-libs-4.19.6-9.fc41.x86_64.rpm: digests signatures OK
/root/probe/rpms/xen-licenses-4.19.6-9.fc41.x86_64.rpm: digests signatures OK
/root/probe/rpms/xen-runtime-4.19.6-9.fc41.x86_64.rpm: digests signatures OK
--- build ids (boot tests, nested xl dmesg)
     15 (XEN) build-id: 893686539984cf2275dd415f89754cb2c87dede0
--- nested xl dmesg first line
(XEN) Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio
--- AMD Zen 4 check
host=<cloud VM> boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636 date=2026-12-17T17:49:27Z
model name	: AMD EPYC-Genoa Processor
hypervisor
family=0x19 model=0x11 xgetbv1_supported=1 xcr0=0x2e7
round 0: xinuse after vzeroupper=0x2a2 (avx bit 0), after ymm write=0x2a6 (avx bit 1), after vzeroupper=0x2a2 (avx bit 0)
round 1: xinuse after vzeroupper=0x2a2 (avx bit 0), after ymm write=0x2a6 (avx bit 1), after vzeroupper=0x2a2 (avx bit 0)
round 2: xinuse after vzeroupper=0x2a2 (avx bit 0), after ymm write=0x2a6 (avx bit 1), after vzeroupper=0x2a2 (avx bit 0)
# KSM on the cloud VM that ran xinuse.c, read later in the same boot (the check itself ran at 17:49:27 UTC).
host=<cloud VM> boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636 ksm_run=1 pages_shared=0 date=2026-12-17T19:18:16Z
model name	: AMD EPYC-Genoa Processor
# up since 2026-12-14 05:34:13 (uptime -s)
--- recount of the 16 Dec bare-metal results
source proofs/QubesOS__qubes-issues__11369-recheck/results.json sha256 94924c16ad433c196f57f00a8cf5a7e85a2b52b5a50d8a32e30cfed5271e1402
== frequency channel, receiver that sleeps between short reads (decoded bits of 64 per run)
des35 [('s0', 30), ('s0', 29), ('s0', 32), ('b2', 26), ('b2', 42), ('b2', 28), ('b5', 29), ('b5', 25), ('b5', 33)]
noturbo [('b2', 64), ('b2', 62), ('b2', 64)]
perf [('s0', 64), ('s0', 64), ('s0', 59), ('b2', 64), ('b2', 64), ('b2', 64), ('b5', 64), ('b5', 64), ('b5', 64)]
stock [('s0', 64), ('s0', 64), ('s0', 64), ('b2', 64), ('b2', 64), ('b2', 64), ('b5', 64), ('b5', 64), ('b5', 64)]
stock2 [('s0', 64), ('s0', 64), ('s0', 63), ('b2', 64), ('b2', 64), ('b2', 63), ('b5', 64), ('b5', 63), ('b5', 64)]
== frequency channel, busy receiver (150 ms windows)
s0 stock {'s0-fdes35': (28, 7.94), 's0-fperf': (34, 13.79), 's0-fstock': (63, 315.47), 's0-fstock2': (62, 333.74)}
b2 `cpufreq=hwp:verbose,hdc=no` {'b2-fdes35': (29, -6.43), 'b2-fperf': (34, 0.5), 'b2-fstock': (64, 359.43), 'b2-fstock2': (59, 308.87)}
== XGETBV(1) reads showing AVX state in use
s0 stock runs 7 reads 3357704892 avx_in_use 0 xcr0 ['0x2e7']
b1 `spec-ctrl=eager-fpu=0` runs 7 reads 3355556588 avx_in_use 436328650 xcr0 ['0x2e7']
b4 `spec-ctrl=eager-fpu=0` runs 11 reads 4602453394 avx_in_use 523652288 xcr0 ['0x2e7']
b5 stock runs 11 reads 4596910585 avx_in_use 0 xcr0 ['0x2e7']
eager-FPU boots s0+b5: 18 runs 7954615477 reads 0 avx_in_use

## Bare-metal read-only checks (lines that matter)
--- host1-xen-4.19.6-7.txt
host=<bare-metal host 1> boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd date=2026-12-17T17:01:43Z ksm_run=0
xen-hypervisor-4.19.6-7.fc41.x86_64
threads_per_core       : 1
(XEN) Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio
(XEN) Unrecognised CPU model 0xa7 - assuming vulnerable to LazyFPU
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU BHB-entry
--- host2-xen-4.19.6-9.txt
host=<bare-metal host 2> boot_id=e9a577f1-113b-43c8-89f9-a1968ce39ff8 date=2026-12-17T17:01:43Z ksm_run=0
xen-hypervisor-4.19.6-9.fc41.x86_64
threads_per_core       : 1
(XEN) Built-in command line: ept=exec-sp spec-ctrl=unpriv-mmio
(XEN) Unrecognised CPU model 0xa7 - assuming vulnerable to LazyFPU
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU BHB-entry

## Source excerpts (headers and the decisive lines)
# Xen 4.19.6 tag 54ee7c511ae7 + qubes-vmm-xen release4.3 60777e871b5a (4.19.6-9), 84 patches applied with --fuzz=0, 0 failures
## should_use_eager_fpu (arch/x86/spec_ctrl.c)
/* Calculate whether this CPU speculates past #NM */
10:    if ( boot_cpu_data.x86_vendor != X86_VENDOR_INTEL ||
11:         boot_cpu_data.x86 != 6 )
12:        return false;
63:        return false;
70:        return false;
72:    default:
73:        printk("Unrecognised CPU model %#x - assuming vulnerable to LazyFPU\n",
--- 02
9:        opt_ibpb_entry_hvm = opt_ibpb_entry_pv = opt_ibpb_ctxt_switch = 0;
28:        if ( !boot_cpu_has(X86_FEATURE_BTC_NO) )
37:        if ( !boot_cpu_has(X86_FEATURE_SRSO_NO) &&
41:             * SRSO_U/S_NO is a subset of SRSO_NO, identifying that SRSO isn't
88:        opt_ibpb_ctxt_switch = !(opt_ibpb_entry_hvm && opt_ibpb_entry_pv);
109:                    opt_ibpb_entry_dom0 = val;
114:                if ( (val = parse_boolean("pv", s, ss)) >= 0 )
116:                else if ( (val = parse_boolean("hvm", s, ss)) >= 0 )
120:                    rc = -EINVAL;
136:                if ( (val = parse_boolean("pv", s, ss)) >= 0 )
138:                else if ( (val = parse_boolean("hvm", s, ss)) >= 0 )
142:                    rc = -EINVAL;
146:        else if ( (val = parse_boolean("ibpb", s, ss)) >= 0 )
147:            opt_ibpb_ctxt_switch = val;
191:1039:    cmdline_parse(cmdline);
192:1062:    console_init_preirq();
--- 03
12:    if ( cpu_has_hypervisor )
29:    if ( opt_bhi_dis_s == -1 )
30:        opt_bhi_dis_s = has_bhi;
32:    if ( !boot_cpu_has(X86_FEATURE_BHI_CTRL) )
33:        opt_bhi_dis_s = false;
45:            opt_bhb_seq = BHB_NONE;
47:            opt_bhb_seq = BHB_SHORT;
57:        opt_bhb_seq = BHB_SHORT;
63:        opt_bhb_entry_pv = has_bhi && opt_bhb_seq != BHB_NONE;
65:        opt_bhb_entry_hvm = has_bhi && opt_bhb_seq != BHB_NONE;
73:    case BHB_SHORT:
89:2476-The default sequence is `short`, with `tsx` as an alternative available
90:2477-capable hardware, and `long` that can be opted in to.
95:2458-  performance reasons dom0 is unprotected by default.  If it is necessary to
96:2459-  protect dom0 too, boot with `spec-ctrl=ibpb-entry`.
--- 04
## Linux master arch/x86/kernel/cpu/common.c (fetched 2026-12-17T17:01:17Z)
135:	X86_MATCH_VFM(INTEL_ICELAKE_X, &ppin_info[X86_VENDOR_INTEL]),
136:	X86_MATCH_VFM(INTEL_ICELAKE_D, &ppin_info[X86_VENDOR_INTEL]),
1262:#define MMIO		BIT(1)
1266:#define RETBLEED	BIT(3)
1274:#define RFDS		BIT(7)
1276:#define ITS		BIT(8)
1306:	VULNBL_INTEL_STEPS(INTEL_ICELAKE_L,	     X86_STEP_MAX,	MMIO | MMIO_SBDS | RETBLEED | GDS | ITS | ITS_NATIVE_ONLY),
1307:	VULNBL_INTEL_STEPS(INTEL_ICELAKE_D,	     X86_STEP_MAX,	MMIO | GDS | ITS | ITS_NATIVE_ONLY),
1308:	VULNBL_INTEL_STEPS(INTEL_ICELAKE_X,	     X86_STEP_MAX,	MMIO | GDS | ITS | ITS_NATIVE_ONLY),
1314:	VULNBL_INTEL_STEPS(INTEL_LAKEFIELD,	     X86_STEP_MAX,	MMIO | MMIO_SBDS | RETBLEED),
124:    case INTEL_FAM6_ICELAKE_X:
125:    case INTEL_FAM6_ICELAKE_D:
126:    case INTEL_FAM6_ICELAKE_L:
141:135:	X86_MATCH_VFM(INTEL_ICELAKE_X, &ppin_info[X86_VENDOR_INTEL]),
142:136:	X86_MATCH_VFM(INTEL_ICELAKE_D, &ppin_info[X86_VENDOR_INTEL]),
147:1306:	VULNBL_INTEL_STEPS(INTEL_ICELAKE_L,	     X86_STEP_MAX,	MMIO | MMIO_SBDS | RETBLEED | GDS | ITS | ITS_NATIVE_ONLY),
148:1307:	VULNBL_INTEL_STEPS(INTEL_ICELAKE_D,	     X86_STEP_MAX,	MMIO | GDS | ITS | ITS_NATIVE_ONLY),
149:1308:	VULNBL_INTEL_STEPS(INTEL_ICELAKE_X,	     X86_STEP_MAX,	MMIO | GDS | ITS | ITS_NATIVE_ONLY),
150:1314:	VULNBL_INTEL_STEPS(INTEL_LAKEFIELD,	     X86_STEP_MAX,	MMIO | MMIO_SBDS | RETBLEED),
--- 05
2:38:#define XSTATE_NONLAZY (X86_XCR0_BNDREGS | X86_XCR0_BNDCSR | X86_XCR0_PKRU)
3:39:#define XSTATE_LAZY    (XSTATE_ALL & ~XSTATE_NONLAZY)
13:            XSTATE_COMPACTION_ENABLED) &&
35:            fpu_xrstor(v, XSTATE_ALL);
47:        fpu_xrstor(v, XSTATE_NONLAZY);
--- 06
1:## detect_extended_topology reads only leaf 0xb (Xen 4.19.6 and staging 5ff7769ab68d)
12:	cpuid_count(0xb, SMT_LEVEL, &eax, &ebx, &ecx, &edx);
28:		cpuid_count(0xb, sub_index, &eax, &ebx, &ecx, &edx);
34:## staging: eager matches in spec_ctrl.c and command-line doc
35:/tmp/xen-staging/xen/arch/x86/spec_ctrl.c:0
36:/tmp/xen-staging/docs/misc/xen-command-line.pandoc:0
--- 07
## ept exec-sp (vmx.c, vmcs.c) and Qubes config
     * to reboot the system, so doesn't need mitigating against DoS's.
     */
    d->arch.hvm.vmx.exec_sp = is_hardware_domain(d) || opt_ept_exec_sp;

        bool cpu_has_bug_pschange_mc = has_if_pschange_mc();

        if ( opt_ept_exec_sp == -1 )
        {
            /* Default to non-executable superpages on vulnerable hardware. */
            opt_ept_exec_sp = !cpu_has_bug_pschange_mc;

105:CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"
106:# CONFIG_CMDLINE_OVERRIDE is not set
## LAM/LASS/UAI in cpufeatureset.h
0
## ats default
bool __read_mostly ats_enabled;
boolean_param("ats", ats_enabled);
## lock-harden default
68:static bool __initdata opt_lock_harden;
--- 08 (checks made for this update)
# Checks made on 17 Dec 2026 for statements added to the tracker pages in the same update.

## XSA-479, MITIGATION section (https://xenbits.xen.org/xsa/advisory-479.html)
Using "spec-ctrl=ibpb-entry=hvm,ibpb-entry=pv" on the Xen command line will
activate the SRSO mitigation on non-SRSO-vulnerable hardware, but it is a
large overhead.

## XSA-263, IMPACT section (https://xenbits.xen.org/xsa/advisory-263.html)
At the time of writing, there are no known vulnerable gadgets in the compiled
hypervisor code. Xen has no interfaces which allow JIT code to be provided.
Therefore we believe that the hypervisor itself is not vulnerable.
Additionally, we do not think there is a viable information leak by one Xen
guest against another non-cooperating guest.

## XSA-304 (https://xenbits.xen.org/xsa/advisory-304.html)
Xen Security Advisory CVE-2018-12207 / XSA-304
x86: Machine Check Error on Page Size Change DoS
[...]
This corner case can be triggered by guest kernels.

## The 2025 follow-up on hertzbleed.com (https://www.hertzbleed.com/scheduled-disclosure-sp2025.pdf)
Text taken from the PDF's content streams, spaces restored; <?> is a glyph the extraction couldn't decode.
Scheduled Disclosure: Turning Power Into Timing Without Frequency Scaling
Inwhan Chun, Isabella Siu, Riccardo Paccagnella, Carnegie Mellon University
Abstract [...] We demonstrate that not only do remote power-side-channel attacks remain feasible on
modern x86 CPU architectures, but that they are also more effective and work even in the absence of
frequency side-channel leakage. Our attacks take advantage of Thread Director, a hardware optimization
that provides scheduling "hints" to enhance performance and energy efficiency on modern Intel processors.
[...] We show the efficacy of our attacks by leaking keys from constant-time cryptographic code
(5<?> faster than prior attacks on older x86 CPUs) and mounting cross-origin pixel stealing attacks.

## PV L1TF check in Xen 4.19.6
## https://raw.githubusercontent.com/xen-project/xen/RELEASE-4.19.6/xen/arch/x86/include/asm/shadow.h
static inline bool pv_l1tf_check_pte(struct domain *d, unsigned int level,
                                     intpte_t pte)
{
    ASSERT(is_pv_domain(d));
    ASSERT(!(pte & _PAGE_PRESENT));

    if ( d->arch.pv.check_l1tf && !paging_mode_sh_forced(d) &&
         (((level > 1) && (pte & _PAGE_PSE)) || !is_l1tf_safe_maddr(pte)) )
    {
#ifdef CONFIG_SHADOW_PAGING
        struct tasklet *t = &d->arch.paging.shadow.pv_l1tf_tasklet;

        printk(XENLOG_G_WARNING
               "d%d L1TF-vulnerable L%ue %016"PRIx64" - Shadowing\n",
               d->domain_id, level, pte);
        [...]
#else
        printk(XENLOG_G_ERR
               "d%d L1TF-vulnerable L%ue %016"PRIx64" - Crashing\n",
               d->domain_id, level, pte);
        domain_crash(d);
#endif
        return true;
    }

    return false;
}

## The pv-l1tf option in Xen 4.19.6
## https://raw.githubusercontent.com/xen-project/xen/RELEASE-4.19.6/docs/misc/xen-command-line.pandoc
### pv-l1tf (x86)
> `= List of [ <bool>, dom0=<bool>, domu=<bool> ]`

> Default: `false` on believed-unaffected hardware, or in pv-shim mode.
>          `domu`  on believed-affected hardware.

Mitigations for L1TF / XSA-273 / CVE-2018-3620 for PV guests.
[...]
If `CONFIG_SHADOW_PAGING` is not compiled in, this mitigation instead crashes
the guest when an L1TF-vulnerable PTE is written, which still allows updated,
well-behaved PV guests to run, despite Shadow being compiled out.

## Qubes R4.3 Xen build configuration
## qubes-vmm-xen origin/release4.3 60777e871b5ad8871caacfd3199f9fceec5b7fde (2026-12-15), file config; version 4.19.6, rel 9
22:CONFIG_PV=y
25:CONFIG_HVM=y
28:# CONFIG_SHADOW_PAGING is not set
73:CONFIG_SPECULATIVE_HARDEN_LOCK=y
105:CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"
106:# CONFIG_CMDLINE_OVERRIDE is not set
--- literature.txt
# Literature and upstream checks (verification of 17 Dec 2026)

webfetch https://www.amd.com/en/resources/product-security/bulletin/amd-sb-1038.html
  -> "Bulletin ID: AMD-SB-1038 ... Hertzbleed: Turning Power Side-Channel Attacks Into Remote Timing Attacks on x86 ... CVE-2022-23823"  (confirmed)
webfetch https://stefan1wan.github.io/files/cradle-raid26.pdf
  -> a PDF is served at the cited URL (existence only; content not reviewed)
webfetch https://tugraz.elsevierpure.com/en/publications/islandreload-cache-attacks-across-core-types-on-hybrid-intel-proc/
  -> HTTP 403, bot challenge (NOT verified)
Scheduled Disclosure (IEEE S&P 2025, doi:10.1109/sp61157.2025.00208): not fetched (NOT verified)
webfetch https://xenbits.xenproject.org/xsa/advisory-479.html
  -> XSA-479 / CVE-2026-23553 "x86: incomplete IBPB for vCPU isolation" (2026-01-27). Stage 1 roadmap row 7(e) cites XSA-479 for the cost of
     ibpb-entry for dom0; the advisory is about the context-switch IBPB skip, not that option's cost.
webfetch https://github.com/xen-project/xen/commit/70a6abd2cd17f11b8de29ca5782233e430e97d9a.patch
  -> "x86: Always use eager-fpu", Ross Lagerwall, 24 Mar 2026, Reviewed-by: Andrew Cooper. Reason given:
     "There is no measurable performance benefit for using lazy FPU and it adds unwanted complexity so remove the option and always use eager-fpu."
     No security reason, no XSA. The patch deletes the eager-fpu= parser branch (so 4.22 rejects the option) and should_use_eager_fpu().
Linux v4.9 arch/x86/kernel/fpu/init.c still has "static enum { ENABLE, DISABLE } eagerfpu = ENABLE;" (eagerfpu=off possible);
  v4.10 has no lazy path (grep for eagerfpu/use_eager_fpu: 0 matches): lazy FPU removed in v4.10 (confirmed).
Qubes qubes-vmm-xen commit 81eb611 (2020-10-05, Marek Marczykowski-Gorecki) "Allow executable super-pages in EPT":
  "Since the performance impact is huge and DoS attacks are much less severe in Qubes threat model, change the default to prioritize performance."

## #11369 state (snapshot of 17 Dec 16:53 UTC)
labels: C: Xen, security, P: default; title ends [feat:mid]; comments: ours 14 Dec (7690500383), ryrona2 15 Dec,
ours 16 Dec 12:33 (7770789362), ours 16 Dec 17:48 (7780262763), ours 16 Dec 19:46 (7783532668, the recommendation:
'Only eager FPU switching is worth adopting by default.'). No maintainer comment.
advisory 77 already tags the lazy FPU finding 'Folder 02, LOW (sec:low)'.

## score_windows.py output (reproduces rx-pattern-scores.txt line by line)
out/intel-stock/rx-pv.console  reads=2,241,365,952 avx_inuse=0 windows_ge1pct=0/200 (parsed 200)  1-s slots matching tx on/off (best phase 0): 10/20
out/intel-stock/rx-pvh.console  reads=441,747,264 avx_inuse=0 windows_ge1pct=0/200 (parsed 140)  1-s slots matching tx on/off (best phase 0): 7/14
out/intel-lazy/rx-pv.console  reads=2,224,235,008 avx_inuse=1,041,456,516 windows_ge1pct=109/200 (parsed 200)  1-s slots matching tx on/off (best phase 5): 19/19
out/intel-lazy/rx-pvh.console  reads=461,217,472 avx_inuse=182,110,837 windows_ge1pct=108/200 (parsed 200)  1-s slots matching tx on/off (best phase 4): 19/19
out/zen2-stock/rx-pv.console  reads=2,249,179,456 avx_inuse=1,060,130,105 windows_ge1pct=109/200 (parsed 200)  1-s slots matching tx on/off (best phase 5): 19/19
out/zen2-eager/rx-pv.console  reads=2,217,105,984 avx_inuse=0 windows_ge1pct=0/200 (parsed 200)  1-s slots matching tx on/off (best phase 0): 10/20

## Round 1 outcome
Cuts taken or rejected with reasons in round-1/RESPONSES.md; reader questions 2-4 answered in the text.
