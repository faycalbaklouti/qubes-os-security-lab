Eager FPU was on by default on the Xeon where I ran the FPU test, and five runs showed no signal. `cpufreq=hwp:hdc=no` alone didn't close the frequency channel, and `spec-ctrl=lock-harden` made a dom0 hypercall loop 1.2 to 1.4% slower. I measured these three items on two bare-metal Intel Xeon E-2386G machines (Rocket Lake, 6 P-cores), both with `xen-hypervisor-4.19.6-7.fc41` from Qubes OS 4.3.2, `smt=off` and KSM off in dom0. We do not have a bare-metal Intel 12th-15th Gen hybrid CPU or a bare-metal AMD Zen 4/5 CPU in this lab. So I didn't measure the E-core item.

In the cross-qube tests, an unprivileged process in one qube watched another qube's activity, or received data from a cooperating process there. I pinned both qubes to one core for the FPU test, and to separate cores for the frequency test. The probes read no memory contents or keys. For lock hardening I measured only the cost.

| Boot option | Measured | Result |
|---|---|---|
| `spec-ctrl=eager-fpu=1` | AVX use seen by a qube on the same core | On by default on this CPU: no signal in five runs (three with a cooperating sender, two watching only). Forced off with `spec-ctrl=eager-fpu=0`: the observing qube distinguished AVX2 and SHA-512 bursts from idle windows, 20 of 20 each. A cooperating sender passed 64 of 64 bits at 20 bits/s. Forcing it off saved no measurable time on qrexec calls or qube starts. |
| `cpufreq=hwp:hdc=no` | clock changes seen by a qube on another core | With the stock settings on the first Xeon and with `cpufreq=hwp:hdc=no` on the second, a cooperating sender passed 64 of 64 bits at 5 bits/s. |
| `spec-ctrl=lock-harden` | cost | Against the clean stock boot, a dom0 loop of `sched_yield` hypercalls ran 1.2% slower with one thread and 1.4% slower with four (fastest of five runs each). Qube starts took 6.96 to 7.08 s against 6.87 to 6.97 s (three each), and qrexec calls (30 each) averaged 137.1 ms against 136.4 ms. |

As the issue says, Xen 4.19.6 turns eager FPU on by default only on Family 6 Intel CPUs. In nested KVM boots on an Intel host, with the guest CPUID set to AMD Family 25 or Intel Family 15, the stock command line left it off. `spec-ctrl=eager-fpu=1` turned it on in the Family 15 boot. I didn't measure the signal or its cost on AMD. On the second Xeon with eager FPU forced off, the signal appeared even with PKU enabled (`XCR0=0x2e7`). The issue text names only guests with `CR4.PKE=0`.

In the frequency test on the second Xeon, `xenpm set-cpufreq-cppc performance` and a fixed `desired` value each left the receiver with 32 to 35 of 64 bits right, about the half that guessing would get. `performance` held the clock near 4.7 GHz and `desired:35` near 3.45 GHz. I didn't measure power use or workload performance.

[The measurement record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99/proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md) has every log, the probe sources and the build commands.

<details><summary>Commands and output behind each result, run in logs/ of the record</summary>

Eager FPU: the forced-off runs (`spec-ctrl=eager-fpu=0`), the stock runs with it on, the boot logs of the second Xeon and the nested boots, and the qrexec and qube start times with it on and forced off.

```text
$ grep -H -o -E 'XCR0=0x[0-9a-f]+|GRAND_YMM=[0-9]+/[0-9]+|correct=[0-9]+/[0-9]+|bps=[0-9.]+' bare-metal-b/arm3-eager0-covert-slot50.log bare-metal-b/arm3-eager0-passive-avx2.log bare-metal-b/arm3-eager0-passive-sha512.log
bare-metal-b/arm3-eager0-covert-slot50.log:XCR0=0x2e7
bare-metal-b/arm3-eager0-covert-slot50.log:GRAND_YMM=39675932/140165624
bare-metal-b/arm3-eager0-covert-slot50.log:correct=64/64
bare-metal-b/arm3-eager0-covert-slot50.log:bps=20.00
bare-metal-b/arm3-eager0-passive-avx2.log:XCR0=0x2e7
bare-metal-b/arm3-eager0-passive-avx2.log:GRAND_YMM=58127966/197466796
bare-metal-b/arm3-eager0-passive-avx2.log:correct=20/20
bare-metal-b/arm3-eager0-passive-avx2.log:bps=5.00
bare-metal-b/arm3-eager0-passive-sha512.log:XCR0=0x2e7
bare-metal-b/arm3-eager0-passive-sha512.log:GRAND_YMM=57092160/197574007
bare-metal-b/arm3-eager0-passive-sha512.log:correct=20/20
bare-metal-b/arm3-eager0-passive-sha512.log:bps=5.00
$ grep -H -o 'GRAND_YMM=[0-9]*/[0-9]*' bare-metal-b/cleanstock-eager1-covert-slot*.log bare-metal-b/cleanstock-eager1-passive-*.log
bare-metal-b/cleanstock-eager1-covert-slot10.log:GRAND_YMM=0/58671853
bare-metal-b/cleanstock-eager1-covert-slot20.log:GRAND_YMM=0/78789810
bare-metal-b/cleanstock-eager1-covert-slot50.log:GRAND_YMM=0/140623035
bare-metal-b/cleanstock-eager1-passive-avx2.log:GRAND_YMM=0/197903894
bare-metal-b/cleanstock-eager1-passive-sha512.log:GRAND_YMM=0/198928366
$ grep -H -o 'Support for HVM VMs: .*' bare-metal-b/cleanstock-overhead.log bare-metal-b/boote-eager-fpu0-overhead.log nested-amd-fam25/amd-fam25-arm1-meta.log nested-nonfam6/nf6-arm1-stock-meta.log nested-nonfam6/nf6-arm2-eager-fpu1-v3-meta.log
bare-metal-b/cleanstock-overhead.log:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
bare-metal-b/boote-eager-fpu0-overhead.log:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
nested-amd-fam25/amd-fam25-arm1-meta.log:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB IBPB-entry
nested-nonfam6/nf6-arm1-stock-meta.log:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB
nested-nonfam6/nf6-arm2-eager-fpu1-v3-meta.log:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU
$ grep -H -o 'CPU Vendor: [A-Za-z]*, Family [0-9]* ([0-9a-fx]*)' nested-amd-fam25/amd-fam25-arm1-meta.log nested-nonfam6/nf6-arm1-stock-meta.log
nested-amd-fam25/amd-fam25-arm1-meta.log:CPU Vendor: AMD, Family 25 (0x19)
nested-nonfam6/nf6-arm1-stock-meta.log:CPU Vendor: Intel, Family 15 (0xf)
$ grep -H -E '^(QREXEC_30_MS|BOOT_3_S) ' bare-metal-b/cleanstock-overhead.log bare-metal-b/boote-eager-fpu0-overhead.log
bare-metal-b/cleanstock-overhead.log:QREXEC_30_MS mean=136.41 median=136.85 min=123.52 max=146.80
bare-metal-b/cleanstock-overhead.log:BOOT_3_S mean=6.925 min=6.871 max=6.965
bare-metal-b/boote-eager-fpu0-overhead.log:QREXEC_30_MS mean=137.18 median=138.48 min=124.56 max=144.05
bare-metal-b/boote-eager-fpu0-overhead.log:BOOT_3_S mean=6.977 min=6.844 max=7.160
```

Frequency channel: the HDC line from Xen on the second Xeon, without and with `cpufreq=hwp:hdc=no`. Then the runs: the stock settings on the first Xeon, and on the second `hdc=no`, `hdc=no` with turbo off, and the two settings that cut the measured frequency difference to a few MHz. Last, the clock in those two settings.

```text
$ grep -H -o 'HDC) supported, [a-z]*' bare-metal-b/bootb-hwp-verbose-summary.log bare-metal-b/bootc-hdc-no-meta.log
bare-metal-b/bootb-hwp-verbose-summary.log:HDC) supported, enabled
bare-metal-b/bootc-hdc-no-meta.log:HDC) supported, disabled
$ grep -H -o '^SUMMARY payload_correct=[0-9]*/64 acc=[0-9.]*% bps=[0-9.]* delta_mhz=[-0-9.]*' bare-metal-a/hwp-cal-slot200.log bare-metal-b/bootc-hdc-no-synced-slot200.log bare-metal-b/bootc-hdc-no-noturbo-synced-slot200.log bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log
bare-metal-a/hwp-cal-slot200.log:SUMMARY payload_correct=64/64 acc=100.00% bps=5.00 delta_mhz=359.13
bare-metal-b/bootc-hdc-no-synced-slot200.log:SUMMARY payload_correct=64/64 acc=100.00% bps=5.00 delta_mhz=388.72
bare-metal-b/bootc-hdc-no-noturbo-synced-slot200.log:SUMMARY payload_correct=64/64 acc=100.00% bps=5.00 delta_mhz=264.26
bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log:SUMMARY payload_correct=35/64 acc=54.69% bps=5.00 delta_mhz=-3.01
bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log:SUMMARY payload_correct=33/64 acc=51.56% bps=5.00 delta_mhz=-6.75
bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log:SUMMARY payload_correct=32/64 acc=50.00% bps=5.00 delta_mhz=5.80
$ grep -H -o 'PAY_IDLE_MHZ=[0-9.]* PAY_BUSY_MHZ=[0-9.]*' bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log
bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log:PAY_IDLE_MHZ=4743.20 PAY_BUSY_MHZ=4740.20
bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log:PAY_IDLE_MHZ=4691.51 PAY_BUSY_MHZ=4684.77
bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log:PAY_IDLE_MHZ=3450.17 PAY_BUSY_MHZ=3455.97
```

Lock hardening: on the clean stock boot (`cleanstock-overhead.log`), four of the five runs were slow and uneven, from 2824.6 to 4296.3 ns with one thread. The record doesn't say why. So the comparison uses the fastest run of each boot, with one and four threads: 2505.2 and 615.3 ns stock, against 2535.9 and 623.7 ns with lock hardening. A second stock boot (`stock-overhead.log`) matches the stock figures at 2508.5 and 617.7 ns.

```text
$ grep -H -o 'Other: .*' bare-metal-b/cleanstock-overhead.log bare-metal-b/stock-overhead.log bare-metal-b/bootd-lock-harden-overhead.log
bare-metal-b/cleanstock-overhead.log:Other: IBPB-ctxt VERW BRANCH_HARDEN
bare-metal-b/stock-overhead.log:Other: IBPB-ctxt VERW BRANCH_HARDEN
bare-metal-b/bootd-lock-harden-overhead.log:Other: IBPB-ctxt VERW BRANCH_HARDEN LOCK_HARDEN
$ grep -H -o 'yield_lock_1t_ns=[0-9.]* yield_lock_4t_ns=[0-9.]*' bare-metal-b/cleanstock-overhead.log bare-metal-b/stock-overhead.log bare-metal-b/bootd-lock-harden-overhead.log
bare-metal-b/cleanstock-overhead.log:yield_lock_1t_ns=3456.5 yield_lock_4t_ns=678.9
bare-metal-b/cleanstock-overhead.log:yield_lock_1t_ns=2824.6 yield_lock_4t_ns=625.8
bare-metal-b/cleanstock-overhead.log:yield_lock_1t_ns=4296.3 yield_lock_4t_ns=850.7
bare-metal-b/cleanstock-overhead.log:yield_lock_1t_ns=3873.1 yield_lock_4t_ns=696.7
bare-metal-b/cleanstock-overhead.log:yield_lock_1t_ns=2505.2 yield_lock_4t_ns=615.3
bare-metal-b/stock-overhead.log:yield_lock_1t_ns=2512.8 yield_lock_4t_ns=643.9
bare-metal-b/stock-overhead.log:yield_lock_1t_ns=2508.5 yield_lock_4t_ns=617.7
bare-metal-b/stock-overhead.log:yield_lock_1t_ns=2529.2 yield_lock_4t_ns=619.1
bare-metal-b/stock-overhead.log:yield_lock_1t_ns=2523.4 yield_lock_4t_ns=619.3
bare-metal-b/stock-overhead.log:yield_lock_1t_ns=2516.0 yield_lock_4t_ns=626.2
bare-metal-b/bootd-lock-harden-overhead.log:yield_lock_1t_ns=2538.0 yield_lock_4t_ns=627.9
bare-metal-b/bootd-lock-harden-overhead.log:yield_lock_1t_ns=2543.0 yield_lock_4t_ns=625.9
bare-metal-b/bootd-lock-harden-overhead.log:yield_lock_1t_ns=2541.7 yield_lock_4t_ns=626.4
bare-metal-b/bootd-lock-harden-overhead.log:yield_lock_1t_ns=2549.2 yield_lock_4t_ns=625.7
bare-metal-b/bootd-lock-harden-overhead.log:yield_lock_1t_ns=2535.9 yield_lock_4t_ns=623.7
$ grep -H -E '^(QREXEC_30_MS|BOOT_3_S) ' bare-metal-b/cleanstock-overhead.log bare-metal-b/bootd-lock-harden-overhead.log
bare-metal-b/cleanstock-overhead.log:QREXEC_30_MS mean=136.41 median=136.85 min=123.52 max=146.80
bare-metal-b/cleanstock-overhead.log:BOOT_3_S mean=6.925 min=6.871 max=6.965
bare-metal-b/bootd-lock-harden-overhead.log:QREXEC_30_MS mean=137.09 median=137.22 min=124.79 max=146.89
bare-metal-b/bootd-lock-harden-overhead.log:BOOT_3_S mean=7.008 min=6.956 max=7.080
```

Shared L3 on the first Xeon, with the two qubes pinned to separate P-cores: cooperating processes passed 64 of 64 bits at 10 and 20 bits/s.

```text
$ grep -H -o '^SUMMARY payload_correct=[0-9]*/64 acc=[0-9.]*% bps=[0-9.]*' bare-metal-a/llc-cal-slot100.log bare-metal-a/llc-cal-slot50.log
bare-metal-a/llc-cal-slot100.log:SUMMARY payload_correct=64/64 acc=100.00% bps=10.00
bare-metal-a/llc-cal-slot50.log:SUMMARY payload_correct=64/64 acc=100.00% bps=20.00
```

</details>

Written with AI assistance (measurements by Gemini 4 Neon, log checks by Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5 and Claude Fable 5.2 with one sentence kept from the first version by Gemini 4 Neon, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2).
