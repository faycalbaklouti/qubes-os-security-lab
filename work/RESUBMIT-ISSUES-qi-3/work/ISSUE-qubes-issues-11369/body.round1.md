### The problem you're addressing (if any)

Even with SMT off, one qube can detect CPU activity of another on Qubes OS 4.3.2. I measured this between two test qubes on an Intel Xeon E-2386G with Xen 4.19.6-7, SMT off and KSM off. One qube detected activity in the other, and two cooperating qubes exchanged a test message. I didn't read memory contents or keys. Four parts of the Xen setup are involved:

- Eager FPU switching. Xen enables it by default only on Intel family 6 CPUs. With it forced off on the Xeon and both qubes on one core, the observing qube told SHA-512 bursts in the other qube from idle time in 20 of 20 windows. The two qubes also exchanged 64 of 64 bits at 20 bits per second. With it on, the default on this CPU, the same tests detected nothing. Qube start and qrexec call times differed by less than the spread between runs. I had no AMD hardware. In a virtual machine with an emulated AMD family 25 CPU, the Xen boot log shows eager FPU switching off. In one with an emulated Intel family 15 CPU it is off by default too. There, 10,410 of 134,472 reads showed the register use of the other qube, and none of 5,083,001 did with `spec-ctrl=eager-fpu=1`.
- CPU frequency. A [Qubes patch](https://github.com/QubesOS/qubes-vmm-xen/blob/e1daec47e5a6be770870bf7f4b3965efbb8c6b74/1016-cpufreq-enable-HWP-by-default.patch) makes Xen use hardware P-states (HWP) on Intel CPUs by default. On the Xeon, a qube on one core saw its clock rise by 359 MHz while a qube on another core was busy. The two qubes also exchanged 64 of 64 bits at 5 bits per second. With Hardware Duty Cycling turned off (`cpufreq=hwp:hdc=no`), 64 of 64 bits still arrived. With `xenpm set-cpufreq-cppc performance`, 35 of 64 arrived, about what guessing gives. I didn't measure the power cost of that setting.
- Lock hardening (`spec-ctrl=lock-harden`). Xen added it against speculative race conditions ([XSA-453](https://xenbits.xen.org/xsa/advisory-453.html)). Qubes OS builds Xen with it and leaves it off. I tested no attack. With it on, the fastest of five runs of a scheduler hypercall test took 1.2% longer with one thread and 1.4% longer with four. The mean start time of a qube rose from 6.925 to 7.008 s over three starts, and the qrexec call times overlapped.
- Intel CPUs with E-cores. Xen 4.19.6 reads CPUID leaf 0xB and not leaf 0x1F, so it doesn't know which E-cores share an L2 cache. With SMT off it would still run two qubes at the same time on such cores. I had no such CPU. In a virtual machine with two dies of four cores, Xen put all eight cores into one pool and one run queue.

The [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99/proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md) has every measurement, the test programs and the logs. The fold shows the log lines behind the numbers above. The lines that start with `#` are mine.

<details><summary>Log lines: eager FPU switching, CPU frequency, lock hardening, core topology</summary>

```text
# Eager FPU switching forced off (spec-ctrl=eager-fpu=0), both qubes on one core
# observer and SHA-512 bursts, 20 windows (arm3-eager0-passive-sha512.log)
SUMMARY mode=window correct=20/20 acc=100.00% tp=10 fn=0 tn=10 fp=0 slot_ms=200 bps=5.00
# two cooperating qubes, 64 bits at 20 bits per second (arm3-eager0-covert-slot50.log)
SUMMARY mode=sync correct=64/64 acc=100.00% tp=26 fn=0 tn=38 fp=0 slot_ms=50 bps=20.00
# Eager FPU switching on, the default on this CPU: the same two tests (cleanstock-eager1-passive-sha512.log, cleanstock-eager1-covert-slot50.log)
XCR0=0x2e7 INIT_XINUSE=0x2a2 TSC_KHZ=3504020 GRAND_YMM=0/198928366 GRAND_MASK=0x2a2
SUMMARY mode=window correct=10/20 acc=50.00% tp=0 fn=10 tn=10 fp=0 slot_ms=200 bps=5.00
SUMMARY mode=sync correct=38/64 acc=59.37% tp=0 fn=26 tn=38 fp=0 slot_ms=50 bps=20.00
# qrexec call time (30 calls, ms) and qube start time (3 starts, s) with eager FPU switching on (cleanstock-overhead.log)
QREXEC_30_MS mean=136.41 median=136.85 min=123.52 max=146.80
BOOT_3_S mean=6.925 min=6.871 max=6.965
# the same with eager FPU switching off (boote-eager-fpu0-overhead.log)
QREXEC_30_MS mean=137.18 median=138.48 min=124.56 max=144.05
BOOT_3_S mean=6.977 min=6.844 max=7.160
# Xen boot log with an emulated AMD family 25 CPU (amd-fam25-arm1-xldmesg.log)
(XEN) CPU Vendor: AMD, Family 25 (0x19), Model 17 (0x11), Stepping 1 (raw 00a10f11)
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB IBPB-entry
# Emulated Intel family 15 CPU, default: Xen boot log and reads (nf6-arm1-stock-xldmesg.log, nf6-arm1-stock-v3-passive-sha512.log)
(XEN) CPU Vendor: Intel, Family 15 (0xf), Model 6 (0x6), Stepping 4 (raw 00000f64)
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB
XCR0=0xe7 INIT_XINUSE=0xa2 TSC_KHZ=2700030 GRAND_YMM=10410/134472 GRAND_MASK=0xa7
# the same CPU with spec-ctrl=eager-fpu=1 (nf6-arm2-eager-fpu1-v3-xldmesg.log, nf6-arm2-eager-fpu1-v3-passive-sha512.log)
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU
XCR0=0xe7 INIT_XINUSE=0xa2 TSC_KHZ=2699969 GRAND_YMM=0/5083001 GRAND_MASK=0xa2
# CPU frequency, 64 bits at 5 bits per second: default (hwp-cal-slot200.log)
SUMMARY payload_correct=64/64 acc=100.00% bps=5.00 delta_mhz=359.13 polarity=BUSY_HIGHER
# with cpufreq=hwp:hdc=no (bootc-hdc-no-synced-slot200.log)
SUMMARY payload_correct=64/64 acc=100.00% bps=5.00 delta_mhz=388.72 polarity=BUSY_HIGHER
# with xenpm set-cpufreq-cppc performance (cleanstock-stock-hdc-on-epp0-synced-slot200.log)
SUMMARY payload_correct=35/64 acc=54.69% bps=5.00 delta_mhz=-3.01 polarity=BUSY_HIGHER
# Lock hardening off: Xen settings line, hypercall times in ns over five runs, qrexec and start times (cleanstock-xldmesg.log, cleanstock-overhead.log)
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN
HCALL_RUN 1 xenver_1t_ns=2829.2 evtchn_lock_1t_ns=5889.9 evtchn_lock_4t_ns=674.3 yield_lock_1t_ns=3456.5 yield_lock_4t_ns=678.9
HCALL_RUN 2 xenver_1t_ns=2235.7 evtchn_lock_1t_ns=2280.9 evtchn_lock_4t_ns=593.5 yield_lock_1t_ns=2824.6 yield_lock_4t_ns=625.8
HCALL_RUN 3 xenver_1t_ns=2477.3 evtchn_lock_1t_ns=2604.1 evtchn_lock_4t_ns=620.1 yield_lock_1t_ns=4296.3 yield_lock_4t_ns=850.7
HCALL_RUN 4 xenver_1t_ns=3820.8 evtchn_lock_1t_ns=2325.9 evtchn_lock_4t_ns=589.3 yield_lock_1t_ns=3873.1 yield_lock_4t_ns=696.7
HCALL_RUN 5 xenver_1t_ns=2276.4 evtchn_lock_1t_ns=3675.0 evtchn_lock_4t_ns=585.9 yield_lock_1t_ns=2505.2 yield_lock_4t_ns=615.3
QREXEC_30_MS mean=136.41 median=136.85 min=123.52 max=146.80
BOOT_3_S mean=6.925 min=6.871 max=6.965
# Lock hardening on, spec-ctrl=lock-harden (bootd-lock-harden-xldmesg.log, bootd-lock-harden-overhead.log)
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN LOCK_HARDEN
HCALL_RUN 1 xenver_1t_ns=2251.9 evtchn_lock_1t_ns=2307.3 evtchn_lock_4t_ns=589.1 yield_lock_1t_ns=2538.0 yield_lock_4t_ns=627.9
HCALL_RUN 2 xenver_1t_ns=2242.1 evtchn_lock_1t_ns=2310.4 evtchn_lock_4t_ns=590.1 yield_lock_1t_ns=2543.0 yield_lock_4t_ns=625.9
HCALL_RUN 3 xenver_1t_ns=2250.2 evtchn_lock_1t_ns=2292.6 evtchn_lock_4t_ns=590.8 yield_lock_1t_ns=2541.7 yield_lock_4t_ns=626.4
HCALL_RUN 4 xenver_1t_ns=2238.6 evtchn_lock_1t_ns=2293.1 evtchn_lock_4t_ns=586.3 yield_lock_1t_ns=2549.2 yield_lock_4t_ns=625.7
HCALL_RUN 5 xenver_1t_ns=2240.0 evtchn_lock_1t_ns=2296.3 evtchn_lock_4t_ns=589.8 yield_lock_1t_ns=2535.9 yield_lock_4t_ns=623.7
QREXEC_30_MS mean=137.09 median=137.22 min=124.79 max=146.89
BOOT_3_S mean=7.008 min=6.956 max=7.080
# Core topology in a virtual machine with two dies of four cores (nested-topo-leaf1f-proof.log)
Pool-0             0,1,2,3,4,5,6,7
(XEN) CPU[00] runq=0, sibling={0}, core={0-7}
(XEN) CPU[07] runq=0, sibling={7}, core={0-7}
```

</details>

### The solution you'd like

Please evaluate which of these Qubes OS should enable by default and which it should document as an option:

- `spec-ctrl=eager-fpu=1` on the Xen command line
- `spec-ctrl=lock-harden`
- a fixed CPU frequency, for example with `xenpm set-cpufreq-cppc performance`

For Intel CPUs with E-cores the question is different. Should Qubes OS keep qubes apart on cores that share an L2 cache, for example with CPU pools, or wait until Xen reads leaf 0x1F?

### The value to a user and who that user might be

Users who keep sensitive work in its own qube would get stronger isolation between qubes. On CPUs outside Intel family 6, AMD CPUs among them, eager FPU switching may prevent the register-use signal. I showed that only on Intel hardware and on an emulated CPU. Lock hardening and a fixed CPU frequency cost performance or power, so users who accept that cost would get a documented option. Users of Intel CPUs with E-cores would learn whether turning SMT off is enough there.

### Completion criteria checklist

(This section is for developer use only. Please do not modify it.)

Models used: finding by a model not recorded, verification by Gemini 4 Neon and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, title by Claude Fable 5.2.

Written with AI assistance.
