We ran non-weaponized cross-qube demonstrations and before/after overhead measurements on shipped Qubes OS 4.3.2 (`xen-hypervisor-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`) to provide real-hardware data for the four items above. Bare-metal runs used Intel Xeon E-2386G (Rocket Lake, 6 P-cores, `smt=off`, KSM off in dom0); AMD Family 25, non-Family-6 Intel, and leaf `0x1F` topology checks ran in nested KVM Qubes 4.3.2 VMs (`mem-merge=off`, L0 host KSM on).

| Item | Evidence Tier | Before (Unmitigated / Stock) | After (Mitigated) | Bare-Metal Overhead (KSM off) |
|---|---|---|---|---|
| Lazy FPU (`spec-ctrl=eager-fpu=1`) | Bare-metal 3-arm + nested stock-cmdline | Bare metal (`eager-fpu=0`, default PVH with `CR4.PKE=1`): 64/64 (100%) covert at 20 bps, 61/64 (95.3%) at 200 bps; 20/20 (100% TP, 0% FP) passive AVX2 and OpenSSL SHA-512. Nested AMD Fam 25 and Intel Fam 15 confirm `EAGER_FPU` absent on stock cmdline. | Bare metal (`eager-fpu=1`): 0 / 674.9M YMM-dirty reads (0.000%, no signal). Nested Intel Fam 15 (`spec-ctrl=eager-fpu=1`): 0 / 8.03M reads (0.000%). | ~0% (<1%, within noise) on `qrexec` (136.4 vs 137.2 ms), qube boot (6.93 vs 6.98 s), guest ctx/syscalls, and shared-pCPU vCPU switches |
| Intel HWP + HDC | Bare-metal 2x2 factorial (`smt=off`, separate cores) | `CPUID.06H:EAX=0x0003eff7` (HWP=1, HDC=1); Xen enables HDC by default. Stock (`EPP=128`): +359 MHz, 64/64 (100%) at 5 bps. `cpufreq=hwp:hdc=no` disables HDC yet still leaks +389 MHz, 64/64 (100%) (and +264 MHz, 64/64 with turbo off). | `xenpm set-cpufreq-cppc performance` (`EPP=0`): -3.0 MHz (HDC on, 54.7%) / -6.8 MHz (HDC off, 51.6%). Fixed `desired:35`: +5.8 MHz (50.0%). | `cpufreq=hwp:hdc=no` alone does not close this channel on Rocket Lake; `EPP=0` or fixed `desired` closes it at higher power |
| Lock hardening (`spec-ctrl=lock-harden`) | Bare-metal A/B | Stock: `HARDEN_LOCK` compiled in, `LOCK_HARDEN` absent from `Xen settings:`. | `spec-ctrl=lock-harden`: `LOCK_HARDEN` active in `Xen settings:`. | +0.9% to +1.4% (+24-31 ns) on tight Credit2 runqueue-lock hypercalls; +0.5% `qrexec` (136.4 -> 137.1 ms); +1.2% qube boot (6.93 -> 7.01 s); ~0% guest ctx/syscalls |
| Hybrid E-core L2 clusters | Nested Xen 4.19.6 leaf `0x1F` + bare-metal LLC lower bound | No bare-metal Intel hybrid CPU available. Nested Xen 4.19.6 (`-smp 8,sockets=1,dies=2,cores=4,threads=1`, max leaf `0x24`) omits leaf `0x1F` and places all 8 cores in one flat `Pool-0` / `Runqueue 0`. Bare-metal 12 MiB shared-L3 LLC lower bound: 64/64 (100%) at 10 bps (+319.7 cyc/load) and 20 bps (+269.4 cyc/load). | Manual `xl cpupool` / pinning or Xen leaf `0x1F` `Module` topology support. | N/A |

Two details from the measurements change the default-setting trade-off compared to the original issue text.

First, `spec-ctrl=eager-fpu=1` has no measurable bare-metal overhead (<1%, and slightly faster under shared-pCPU AVX2 contention because it avoids `#NM` exits) while closing a leak that is broader than originally noted. On bare metal with `eager-fpu=0`, the `XGETBV(ECX=1)` `XINUSE` leak worked on default `fedora-44-xfce` PVH qubes even with `CR4.PKE=1` (`pku ospke` active, `XCR0=0x2e7`), because Xen uses non-compacted XSAVE (`xstate_all(v)` is false) and `vcpu_restore_fpu_nonlazy()` restores only PKRU while leaving YMM dirty from the prior qube. Unprivileged ring-3 polling distinguished real OpenSSL `libcrypto` SHA-512 bursts from idle with 100% accuracy (20/20, 0 FP) and decoded a 64-bit ASCII bitstring at 20 bps (64/64) and 200 bps (61/64). OpenSSL SHA-256 on Rocket Lake stayed in 128-bit XMM via `sha_ni` and did not toggle YMM bit 2. Nested boots confirmed stock Qubes 4.3.2 command line leaves `EAGER_FPU` off on AMD Family 25 and non-Family-6 Intel (`should_use_eager_fpu()` in `xen/arch/x86/spec_ctrl.c:964-972`), making `spec-ctrl=eager-fpu=1` a low-cost default candidate.

Second, on Rocket Lake Xeon E-2386G, `cpufreq=hwp:hdc=no` alone did not close the cross-core frequency channel. Even though Xen enables HDC by default on this CPU (`HWP: Hardware Duty Cycling (HDC) supported, enabled`), disabling HDC (`HWP: Hardware Duty Cycling (HDC) supported, disabled`) left the same cross-core clock jump intact (+388.7 MHz, 64/64 at 5 bps), and disabling Turbo Boost on top of `hdc=no` still left +264.3 MHz (64/64). The channel disappeared only when leaving HWP autonomous balance mode (`EPP=128`) via `xenpm set-cpufreq-cppc performance` (`EPP=0`, -3.0 MHz with HDC on and -6.8 MHz with HDC off) or a fixed `desired:35` P-state (+5.8 MHz). That points to autonomous HWP P-state coupling under `EPP=128` rather than HDC alone on this hardware, so `cpufreq=hwp:hdc=no` by itself would not mitigate cross-core frequency coupling on Rocket Lake.

Third, `spec-ctrl=lock-harden` (XSA-453) cost about 1% on bare-metal Xen scheduler-lock hypercalls and 0.5-1.2% on `qrexec` and qube cold boot, with no measurable regression on guest syscalls, pipe context switches, or `hackbench`-lite.

Fourth, we do not have a bare-metal Intel 12th-15th Gen hybrid CPU, so we did not run an E-core measurement. The nested multi-die boot confirms Xen 4.19.6 never parses or stores CPUID leaf `0x1F` (`detect_extended_topology()` reads only leaf `0x0B`), and the bare-metal cross-core 12 MiB L3 LLC contention test (64/64 at 10-20 bps across separate physical cores under `smt=off`) gives a conservative lower bound compared to a smaller, faster 2-4 MiB shared E-core L2 cluster.

Full raw logs, probe C sources, exact commands, `boot_id`s, and KSM states are published in [proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/99b92ef5ef15d435a6ba95a9e36c53d31b7c1a99/proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md).

<details>
<summary>Item 2 trace: Bare-metal 3-arm Lazy FPU XGETBV(1) covert and passive observer (KSM off) + nested AMD/non-Family-6</summary>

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

# Passive observer: harmless AVX2 burst vs idle, and real OpenSSL libcrypto SHA-512 burst vs idle (20x200 ms):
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

# Nested KVM non-Family-6 Intel (family=15, model=6, -pku, CR4.PKE=0, stock cmdline -> spec-ctrl=eager-fpu=1 -> revert):
Arm 1 (stock):           EAGER_FPU absent; covert GRAND_YMM=63722/698813 (SYNC_EDGE_FOUND=1); passive AVX2 12563/48374; passive SHA512 10410/134472
Arm 2 (eager-fpu=1):     EAGER_FPU present; covert 0/2204367; direct 0/440459; passive AVX2 0/303253; passive SHA512 0/5083001
Arm 3 (reverted stock):  EAGER_FPU absent again in xl dmesg
```

</details>

<details>
<summary>Item 4 trace: Bare-metal Intel HWP + HDC state and 2x2 cross-core frequency attribution (KSM off, smt=off)</summary>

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

# Cross-core dependent-ALU timing loop (pCPU 2 sender AVX2 vs idle, pCPU 6 receiver, 8-bit preamble + 64-bit "QUBES432", 200 ms slots = 5 bps):
Stock (HDC on, EPP=128, Turbo on):        PAY_IDLE_MHZ=4300.76 PAY_BUSY_MHZ=4659.89 DELTA=+359.13 MHz  payload_correct=64/64 acc=100.00%
cpufreq=hwp:hdc=no (EPP=128, Turbo on):   PAY_IDLE_MHZ=4261.15 PAY_BUSY_MHZ=4649.87 DELTA=+388.72 MHz  payload_correct=64/64 acc=100.00%
hdc=no + disable-turbo-mode (EPP=128):    PAY_IDLE_MHZ=3192.26 PAY_BUSY_MHZ=3456.52 DELTA=+264.26 MHz  payload_correct=64/64 acc=100.00%
Stock (HDC on) + EPP=0 (performance):     PAY_IDLE_MHZ=4743.20 PAY_BUSY_MHZ=4740.20 DELTA=-3.01 MHz    payload_correct=35/64 acc=54.69%
hdc=no + EPP=0 (performance):             PAY_IDLE_MHZ=4691.51 PAY_BUSY_MHZ=4684.77 DELTA=-6.75 MHz    payload_correct=33/64 acc=51.56%
hdc=no + desired:35 (autonomous HWP off): PAY_IDLE_MHZ=3450.17 PAY_BUSY_MHZ=3455.97 DELTA=+5.80 MHz    payload_correct=32/64 acc=50.00%
```

</details>

<details>
<summary>Item 3 & Item 2 trace: Bare-metal stock vs spec-ctrl=lock-harden vs spec-ctrl=eager-fpu=0 overhead (KSM off)</summary>

```text
# Shipped bare-metal stock xl dmesg:
(XEN)   Compiled-in support: INDIRECT_THUNK RETURN_THUNK HARDEN_ARRAY HARDEN_BRANCH HARDEN_GUEST_ACCESS HARDEN_LOCK
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN

# With spec-ctrl=lock-harden:
(XEN)   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- PSFD-, Other: IBPB-ctxt VERW BRANCH_HARDEN LOCK_HARDEN

# Bare-metal overhead (Xeon E-2386G, KSM=0, clean boot):
# Clean Stock (eager-fpu=1, lock-harden=0):
  dom0 hcall min (ns): xenver_1t=2235.7  evtchn_lock_1t=2280.9  evtchn_lock_4t=585.9  yield_lock_1t=2505.2  yield_lock_4t=615.3
  guest 5-run median:  getpid=77.0ns  ctx_int=973.3ns  ctx_avx=976.2ns  mmap16p=14461.8ns  hackbench=5.17ms  int50m=42.95ms  avx50m=85.78ms
  shared-pCPU 2-qube:  ctx_int=2004.7ns  ctx_avx=2016.7ns  avx50m=173.6ms (3-run mean)
  QREXEC_30_MS mean=136.41 median=136.85 min=123.52 max=146.80
  BOOT_3_S mean=6.925 min=6.871 max=6.965

# spec-ctrl=lock-harden:
  dom0 hcall min (ns): xenver_1t=2238.6  evtchn_lock_1t=2292.6  evtchn_lock_4t=586.3  yield_lock_1t=2535.9  yield_lock_4t=623.7
  guest 5-run median:  getpid=77.0ns  ctx_int=974.6ns  ctx_avx=976.2ns  mmap16p=13646.4ns  hackbench=5.12ms  int50m=42.98ms  avx50m=85.76ms
  QREXEC_30_MS mean=137.09 median=137.22 min=124.79 max=146.89
  BOOT_3_S mean=7.008 min=6.956 max=7.080

# spec-ctrl=eager-fpu=0:
  dom0 hcall min (ns): xenver_1t=2231.8  evtchn_lock_1t=2296.1  evtchn_lock_4t=586.9  yield_lock_1t=2504.3  yield_lock_4t=616.8
  guest 5-run median:  getpid=77.2ns  ctx_int=976.4ns  ctx_avx=977.4ns  mmap16p=14486.1ns  hackbench=5.16ms  int50m=43.03ms  avx50m=86.75ms
  shared-pCPU 2-qube:  ctx_int=2017.6ns  ctx_avx=2006.1ns  avx50m=184.3ms (3-run mean)
  QREXEC_30_MS mean=137.18 median=138.48 min=124.56 max=144.05
  BOOT_3_S mean=6.977 min=6.844 max=7.160
```

</details>

<details>
<summary>Item 1 trace: Nested Xen 4.19.6 leaf 0x1F topology check + bare-metal shared-LLC lower bound (KSM off)</summary>

```text
# Nested Xen 4.19.6 with QEMU -smp 8,sockets=1,dies=2,cores=4,threads=1 (smt=off):
# xen-cpuid -p Raw policy (Max Basic Leaf = 0x24, leaf 0x1F omitted completely):
  00000000:ffffffff -> 00000024:756e6547:6c65746e:49656e69
  0000000b:00000000 -> 00000000:00000001:00000100:00000000
  0000000b:00000001 -> 00000003:00000008:00000201:00000000
  (jumps from 0000000d directly to 80000000; detect_extended_topology() in xen/arch/x86/cpu/common.c:660-717 reads only leaf 0x0B)

# xl info -n / xl cpupool-list -c / xl debug-keys r:
cores_per_socket: 8, threads_per_core: 1
Pool-0: 0,1,2,3,4,5,6,7
(XEN) Runqueue 0: CPU[00]..CPU[07] runq=0, core=-7

# Bare-metal conservative lower bound: cross-core 12 MiB shared L3 LLC contention (Xeon E-2386G, smt=off, KSM=0, pCPU 2 vs pCPU 6, preamble-calibrated 64-bit "QUBES432"):
slot=100ms (10 bps): PAY_IDLE_CYC=41.48 PAY_CONTEND_CYC=361.14 DELTA_CYC=319.66  payload_correct=64/64 acc=100.00%
slot=50ms  (20 bps): PAY_IDLE_CYC=41.59 PAY_CONTEND_CYC=311.03 DELTA_CYC=269.44  payload_correct=64/64 acc=100.00%
slot=20ms  (50 bps): MEAN_IDLE_CYC=43.28 MEAN_CONTEND_CYC=101.74 DELTA_CYC=58.46  correct=45/64 acc=70.31%
slot=10ms (100 bps): MEAN_IDLE_CYC=47.86 MEAN_CONTEND_CYC=71.75  DELTA_CYC=23.89  correct=42/64 acc=65.62%
```

</details>

Written with AI assistance.
