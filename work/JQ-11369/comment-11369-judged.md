We ran defensive cross-qube measurements and overhead benchmarks on shipped Qubes OS 4.3.2 (`xen-hypervisor-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`) to back up the source-only notes above with live hardware data.

Under Qubes OS's threat model, an unprivileged ring-3 process in one qube tries to observe activity in, or signal to, another qube across Xen isolation with `smt=off`. The preconditions are either sharing a physical CPU across vCPU switches (Lazy FPU) or running on separate cores sharing package power or cache (HWP and LLC). All cross-qube runs used consenting throwaway `fedora-44-xfce` PVH qubes sending a benign 64-bit ASCII string (`"QUBES432"`) or alternating benign AVX2 and OpenSSL SHA-512 bursts against idle windows. No memory contents or secret keys were read, and for `spec-ctrl=lock-harden` we measured overhead only.

Bare-metal runs used Intel Xeon E-2386G (Rocket Lake, 6 P-cores, `smt=off`, dom0 KSM off). Stock-cmdline AMD Family 25, non-Family-6 Intel, and leaf `0x1F` topology checks ran in nested KVM Qubes 4.3.2 VMs (L0 KVM host KSM on, QEMU `mem-merge=off`, dom0 KSM off). We do not have a bare-metal Intel 12th-15th Gen hybrid CPU or a bare-metal AMD Zen 4/5 CPU in this lab.

| Item | Evidence tier | Unmitigated / stock | Mitigated | Bare-metal overhead (KSM off) |
|---|---|---|---|---|
| Lazy FPU (`spec-ctrl=eager-fpu=1`) | Bare-metal 3-arm + nested stock-cmdline | Bare metal (`eager-fpu=0`, PKRU active `XCR0=0x2e7`): 64/64 covert at 20 bps, 61/64 (95.3%) at 200 bps; 20/20 (0 FP) passive AVX2 and OpenSSL SHA-512. Nested AMD Fam 25 and Intel Fam 15 confirm `EAGER_FPU` absent on stock cmdline. | Bare metal (`eager-fpu=1` stock): 0 / 674.9M YMM-dirty reads (0.000%). Nested Intel Fam 15 (`spec-ctrl=eager-fpu=1`): 0 / 8.03M reads (0.000%). | ~0% (within run-to-run noise on `qrexec`, qube cold boot, guest microbenchmarks, and 3-run shared-pCPU vCPU switches) |
| Intel HWP + HDC | Bare-metal 2x2 factorial (`smt=off`, separate cores pCPU 2 vs 6) | `CPUID.06H:EAX=0x0003eff7` (HWP=1, HDC=1); Xen enables HDC by default. Stock (`EPP=128`): +359.1 MHz, 64/64 at 5 bps. `cpufreq=hwp:hdc=no` disables HDC yet still leaks +388.7 MHz, 64/64 (and +264.3 MHz, 64/64 with turbo off). | `xenpm set-cpufreq-cppc performance` (`min=max=51, EPP=0`): -3.0 MHz (HDC on, 35/64) and -6.8 MHz (HDC off, 33/64). Fixed `desired:35`: +5.8 MHz (32/64). | `cpufreq=hwp:hdc=no` alone does not close this channel on Rocket Lake; pinning frequency via `performance` or `desired` closes it at higher power |
| Lock hardening (`spec-ctrl=lock-harden`) | Bare-metal A/B (overhead only) | Stock: `HARDEN_LOCK` compiled in, `LOCK_HARDEN` absent from `Xen settings:`. | `spec-ctrl=lock-harden`: `LOCK_HARDEN` active in `Xen settings:`. | Credit2 `sched_yield` hypercalls: +1.2% (+31 ns, 1T min) and +1.4% (+8 ns, 4T min). Guest microbenchmarks ~0%; `qrexec` (+0.5%) and 3x cold boot (+1.2%) within run spread |
| Hybrid E-core L2 clusters | Nested Xen 4.19.6 leaf `0x1F` + bare-metal L3 lower bound | No bare-metal hybrid Intel CPU tested. Nested Xen 4.19.6 (`-smp 8,sockets=1,dies=2,cores=4,threads=1`, max leaf `0x24`) omits leaf `0x1F` and places all 8 cores in one flat `Pool-0` / `Runqueue 0`. Bare-metal 12 MiB shared L3 lower bound: 64/64 at 10 bps (+319.7 cyc/load) and 20 bps (+269.4 cyc/load). | Manual `xl cpupool` / pinning or Xen leaf `0x1F` `Module` topology support. | N/A |

Two findings change the default-setting trade-off compared to the original issue text.

First, `spec-ctrl=eager-fpu=1` has no measurable bare-metal overhead and closes a wider leak than noted earlier. With `eager-fpu=0` on bare metal, unprivileged `XGETBV(ECX=1)` leaked YMM `XINUSE` bit 2 on default `fedora-44-xfce` PVH qubes even with PKRU enabled (`XCR0=0x2e7`, `INIT_XINUSE=0x2a2`). Because Xen uses non-compacted XSAVE when no supervisor `XSAVES`-only state is active, `xstate_all(v)` (`xen/arch/x86/include/asm/xstate.h:125-135`) returns `false`. As a result, `vcpu_restore_fpu_nonlazy()` (`xen/arch/x86/i387.c:222-239`) restores only PKRU and leaves hardware YMM dirty from the prior qube. Ring-3 polling separated OpenSSL `libcrypto` SHA-512 bursts from idle at 20/20 (0 FP) and decoded 64 bits at 20 bps (64/64) and 200 bps (61/64). Nested boots confirmed the stock Qubes 4.3.2 command line leaves `EAGER_FPU` off on AMD Family 25 and non-Family-6 Intel (`should_use_eager_fpu()` in `xen/arch/x86/spec_ctrl.c:963-971`), making `spec-ctrl=eager-fpu=1` a low-cost default candidate.

Second, `cpufreq=hwp:hdc=no` alone did not close the cross-core frequency channel on Rocket Lake Xeon E-2386G. Xen enables HDC by default (`HDC supported, enabled`), and `cpufreq=hwp:hdc=no` disables it (`HDC supported, disabled`), yet the clock jump stayed intact (+388.7 MHz, 64/64 at 5 bps). Disabling Turbo Boost on top of `hdc=no` still left +264.3 MHz (64/64) with the same busy-higher polarity, ruling out turbo throttling as the sole cause. The signal dropped to coin-flip noise only after leaving autonomous `EPP=128` scaling: `xenpm set-cpufreq-cppc performance` sets `min=max=51, EPP=0` (-3.0 MHz with HDC on, -6.8 MHz with HDC off), and fixed `desired:35` gave +5.8 MHz. On this hardware, `cpufreq=hwp:hdc=no` alone would not mitigate cross-core frequency coupling.

Third, `spec-ctrl=lock-harden` (XSA-453) added 1.2-1.4% on tight dom0 Credit2 `sched_yield` lock hypercalls (+30.7 ns 1T min, +8.4 ns 4T min across 5 runs). Because default HWP `EPP=128` caused clock dips in 3 of 5 clean-stock runs, steady-state full-clock minimums are compared and match a second all-full-clock stock boot. Guest syscalls, pipe context switches, and `hackbench`-lite showed ~0% change. Both 30x `qrexec` (136.4 vs 137.1 ms, ranges 123.5-146.8 vs 124.8-146.9 ms) and 3x cold boot (6.93 vs 7.01 s, ranges 6.87-6.97 vs 6.96-7.08 s) stayed inside run-to-run spread.

Fourth, we do not have bare-metal Intel 12th-15th Gen hybrid hardware, so we did not run an E-core measurement. The nested multi-die boot confirms Xen 4.19.6 never parses or stores CPUID leaf `0x1F` (`detect_extended_topology()` in `xen/arch/x86/cpu/common.c:660-717` reads only leaf `0x0B`), flattening all 8 cores into `Pool-0` / `Runqueue 0`. The bare-metal 12 MiB shared-L3 contention run across separate Xeon P-cores (64/64 at 10-20 bps under `smt=off`) gives a conservative lower bound for a smaller 2-4 MiB shared E-core L2 cluster.

Full raw logs, probe C sources, exact commands, `boot_id`s, and KSM states are published at [proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99/proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md).

<details>
<summary>Lazy FPU trace: Bare-metal 3-arm XGETBV(1) (KSM off) and nested AMD / non-Family-6</summary>

```text
# Bare-metal Arm 3 (spec-ctrl=eager-fpu=0, KSM=0, default fedora-44-xfce PVH qubes sharing pCPU 2)
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL BHB-entry

# Covert 64-bit ASCII "QUBES432" at 50 ms (20 bps) and 5 ms (200 bps):
XCR0=0x2e7 INIT_XINUSE=0x2a2 TSC_KHZ=3503999 GRAND_YMM=39675932/140165624 GRAND_MASK=0x2a7
SYNC_EDGE_FOUND=1 PAYLOAD_START_MS=339
EXPECTED=0101000101010101010000100100010101010011001101000011001100110010
DECODED =0101000101010101010000100100010101010011001101000011001100110010
SUMMARY mode=sync correct=64/64 acc=100.00% tp=26 fn=0 tn=38 fp=0 slot_ms=50 bps=20.00

XCR0=0x2e7 INIT_XINUSE=0x2a2 TSC_KHZ=3504023 GRAND_YMM=4259540/48180438 GRAND_MASK=0x2a7
SUMMARY mode=sync correct=61/64 acc=95.31% tp=23 fn=3 tn=38 fp=0 slot_ms=5 bps=200.00

# Passive observer: AVX2 burst vs idle, and OpenSSL libcrypto SHA-512 burst vs idle (20x200 ms):
XCR0=0x2e7 INIT_XINUSE=0x2a2 TSC_KHZ=3504027 GRAND_YMM=58127966/197466796 GRAND_MASK=0x2a7
SUMMARY mode=window correct=20/20 acc=100.00% tp=10 fn=0 tn=10 fp=0 slot_ms=200 bps=5.00

XCR0=0x2e7 INIT_XINUSE=0x2a2 TSC_KHZ=3504032 GRAND_YMM=57092160/197574007 GRAND_MASK=0x2a7
SUMMARY mode=window correct=20/20 acc=100.00% tp=10 fn=0 tn=10 fp=0 slot_ms=200 bps=5.00

# Bare-metal Arm 2 (Clean Stock, EAGER_FPU=1, KSM=0):
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL EAGER_FPU BHB-entry
covert 50ms:    GRAND_YMM=0/140623035 GRAND_MASK=0x2a2 SYNC_EDGE_FOUND=0 tp=0 fn=26
covert 20ms:    GRAND_YMM=0/78789810  GRAND_MASK=0x2a2 SYNC_EDGE_FOUND=0 tp=0 fn=26
covert 10ms:    GRAND_YMM=0/58671853  GRAND_MASK=0x2a2 SYNC_EDGE_FOUND=0 tp=0 fn=26
passive AVX2:   GRAND_YMM=0/197903894 GRAND_MASK=0x2a2 tp=0 fn=10 tn=10 fp=0
passive SHA512: GRAND_YMM=0/198928366 GRAND_MASK=0x2a2 tp=0 fn=10 tn=10 fp=0

# Nested KVM AMD Family 25 Model 17 (stock Qubes 4.3.2 cmdline, no eager-fpu=0 flag):
(XEN) CPU Vendor: AMD, Family 25 (0x19), Model 17 (0x11), Stepping 1 (raw 00a10f11)
(XEN)   Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB IBPB-entry
(XEN)   Support for PV VMs: MSR_SPEC_CTRL IBPB-entry

# Nested KVM non-Family-6 Intel (family=15, model=6, -pku, CR4.PKE=0, stock -> spec-ctrl=eager-fpu=1 -> revert):
Arm 1 (stock):           EAGER_FPU absent; covert GRAND_YMM=63722/698813 (SYNC_EDGE_FOUND=1); passive AVX2 12563/48374; passive SHA512 10410/134472
Arm 2 (eager-fpu=1):     EAGER_FPU present; covert 0/2204367; direct 0/440459; passive AVX2 0/303253; passive SHA512 0/5083001
Arm 3 (reverted stock):  EAGER_FPU absent again in xl dmesg
```

</details>

<details>
<summary>Intel HWP + HDC trace: Bare-metal CPUID, boot log, and 2x2 cross-core frequency factorial (KSM off, smt=off)</summary>

```text
# Raw hardware CPUID via xen-cpuid -p (Xeon E-2386G):
  00000006:ffffffff -> 0003eff7:00000002:00000009:00000000   # bit 7 (HWP)=1, bit 13 (HDC)=1

# Stock boot with cpufreq=hwp:verbose:
(XEN) HWP: 1 notify: 1 act-window: 1 energy-perf: 1 pkg-level: 1 peci: 1
(XEN) HWP: Hardware Duty Cycling (HDC) supported, enabled
(XEN) HWP: Using HWP for cpufreq

# One-shot boot with cpufreq=hwp:verbose,hdc=no:
(XEN) HWP: Hardware Duty Cycling (HDC) supported, disabled
(XEN) HWP: Using HWP for cpufreq

# Cross-core dependent-ALU loop (pCPU 2 sender AVX2 vs idle, pCPU 6 receiver, 8-bit preamble + 64-bit "QUBES432", 200 ms = 5 bps):
Stock (HDC on, EPP=128, Turbo on):               PAY_IDLE_MHZ=4300.76 PAY_BUSY_MHZ=4659.89 DELTA=+359.13 MHz payload_correct=64/64 acc=100.00%
cpufreq=hwp:hdc=no (EPP=128, Turbo on):          PAY_IDLE_MHZ=4261.15 PAY_BUSY_MHZ=4649.87 DELTA=+388.72 MHz payload_correct=64/64 acc=100.00%
hdc=no + disable-turbo-mode (EPP=128):           PAY_IDLE_MHZ=3192.26 PAY_BUSY_MHZ=3456.52 DELTA=+264.26 MHz payload_correct=64/64 acc=100.00%
Stock (HDC on) + performance (min=max=51,EPP=0): PAY_IDLE_MHZ=4743.20 PAY_BUSY_MHZ=4740.20 DELTA=-3.01 MHz   payload_correct=35/64 acc=54.69%
hdc=no + performance (min=max=51,EPP=0):         PAY_IDLE_MHZ=4691.51 PAY_BUSY_MHZ=4684.77 DELTA=-6.75 MHz   payload_correct=33/64 acc=51.56%
hdc=no + desired:35 (autonomous HWP off):        PAY_IDLE_MHZ=3450.17 PAY_BUSY_MHZ=3455.97 DELTA=+5.80 MHz   payload_correct=32/64 acc=50.00%
```

</details>

<details>
<summary>Overhead trace: Bare-metal stock vs spec-ctrl=lock-harden vs spec-ctrl=eager-fpu=0 (KSM off)</summary>

```text
# Shipped bare-metal stock xl dmesg:
(XEN)   Compiled-in support: INDIRECT_THUNK RETURN_THUNK HARDEN_ARRAY HARDEN_BRANCH HARDEN_GUEST_ACCESS HARDEN_LOCK
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN

# With spec-ctrl=lock-harden:
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN LOCK_HARDEN

# Bare-metal overhead (Xeon E-2386G, KSM=0, clean boot; 5-run min/median for hcalls, 5-run median for guest):
# Clean Stock (eager-fpu=1, lock-harden=0; Boot A all-full-clock ref: yield_lock_1t min=2508.5 med=2516.0, 4t min=617.7 med=619.3):
  dom0 hcall min (ns): xenver_1t=2235.7  evtchn_lock_1t=2280.9  evtchn_lock_4t=585.9  yield_lock_1t=2505.2  yield_lock_4t=615.3
  guest 5-run median:  getpid=77.0ns  ctx_int=973.3ns  ctx_avx=976.2ns  mmap16p=14461.8ns  hackbench=5.17ms  int50m=42.95ms  avx50m=85.78ms
  shared-pCPU 2-qube:  ctx_int=2004.7ns (1975.5-2039.3)  ctx_avx=2016.7ns (2006.0-2030.5)  avx50m=173.6ms (160.3-183.8, 3 runs)
  QREXEC_30_MS mean=136.41 median=136.85 min=123.52 max=146.80
  BOOT_3_S mean=6.925 min=6.871 max=6.965

# spec-ctrl=lock-harden:
  dom0 hcall min (ns): xenver_1t=2238.6  evtchn_lock_1t=2292.6  evtchn_lock_4t=586.3  yield_lock_1t=2535.9  yield_lock_4t=623.7
  dom0 hcall med (ns): xenver_1t=2242.1  evtchn_lock_1t=2296.3  evtchn_lock_4t=589.8  yield_lock_1t=2541.7  yield_lock_4t=625.9
  guest 5-run median:  getpid=77.0ns  ctx_int=974.6ns  ctx_avx=976.2ns  mmap16p=13646.4ns  hackbench=5.12ms  int50m=42.98ms  avx50m=85.76ms
  QREXEC_30_MS mean=137.09 median=137.22 min=124.79 max=146.89
  BOOT_3_S mean=7.008 min=6.956 max=7.080

# spec-ctrl=eager-fpu=0:
  dom0 hcall min (ns): xenver_1t=2231.8  evtchn_lock_1t=2296.1  evtchn_lock_4t=586.9  yield_lock_1t=2504.3  yield_lock_4t=616.8
  guest 5-run median:  getpid=77.2ns  ctx_int=976.4ns  ctx_avx=977.4ns  mmap16p=14486.1ns  hackbench=5.16ms  int50m=43.03ms  avx50m=86.75ms
  shared-pCPU 2-qube:  ctx_int=2017.6ns (2004.6-2037.6)  ctx_avx=2006.1ns (2005.5-2006.8)  avx50m=184.3ms (183.8-185.2, 3 runs)
  QREXEC_30_MS mean=137.18 median=138.48 min=124.56 max=144.05
  BOOT_3_S mean=6.977 min=6.844 max=7.160
```

</details>

<details>
<summary>Topology trace: Nested Xen 4.19.6 leaf 0x1F omission and bare-metal shared-LLC lower bound (KSM off)</summary>

```text
# Nested Xen 4.19.6 with QEMU -smp 8,sockets=1,dies=2,cores=4,threads=1 (smt=off):
# xen-cpuid -p Raw policy (Max Basic Leaf = 0x24, leaf 0x1F omitted):
  00000000:ffffffff -> 00000024:756e6547:6c65746e:49656e69
  0000000b:00000000 -> 00000000:00000001:00000100:00000000
  0000000b:00000001 -> 00000003:00000008:00000201:00000000
  (jumps from 0000000d directly to 80000000; detect_extended_topology() reads only leaf 0x0B)

# xl info -n / xl cpupool-list -c / xl debug-keys r:
cores_per_socket       : 8
threads_per_core       : 1
Pool-0             0,1,2,3,4,5,6,7
(XEN) Runqueue 0:
(XEN) CPU[00] runq=0, sibling={0}, core={0-7}
...
(XEN) CPU[07] runq=0, sibling={7}, core={0-7}

# Bare-metal lower bound: cross-core 12 MiB shared L3 contention (Xeon E-2386G, smt=off, KSM=0, pCPU 2 vs pCPU 6, 64-bit "QUBES432"):
slot=100ms (10 bps): PAY_IDLE_CYC=41.48 PAY_CONTEND_CYC=361.14 DELTA_CYC=319.66 payload_correct=64/64 acc=100.00%
slot=50ms  (20 bps): PAY_IDLE_CYC=41.59 PAY_CONTEND_CYC=311.03 DELTA_CYC=269.44 payload_correct=64/64 acc=100.00%
slot=20ms  (50 bps): MEAN_IDLE_CYC=43.28 MEAN_CONTEND_CYC=101.74 DELTA_CYC=58.46 correct=45/64 acc=70.31%
slot=10ms (100 bps): MEAN_IDLE_CYC=47.86 MEAN_CONTEND_CYC=71.75  DELTA_CYC=23.89 correct=42/64 acc=65.62%
```

</details>

Written with AI assistance.