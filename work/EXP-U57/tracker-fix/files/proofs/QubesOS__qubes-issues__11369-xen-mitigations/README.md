# Xen Microarchitectural Mitigations Measurements for QubesOS/qubes-issues#11369

A re-check on 15 Dec 2026 found that the HWP performance preset doesn't close the frequency channel for a receiver that sleeps between short reads. In the same re-check, lock hardening made the one-thread `sched_yield` loop 31 ns (1.2%) slower than on a fresh stock boot, as reported below. A stock boot that had been up 21 hours was as slow, so a difference this size can't be told apart from differences between boots. The re-check has [its own record](../QubesOS__qubes-issues__11369-recheck/README.md).

This directory contains non-weaponized defensive demonstrations, before/after mitigation measurements, C probe source code, and verbatim logs backing up [QubesOS/qubes-issues#11369](https://github.com/QubesOS/qubes-issues/issues/11369).

All cross-qube demonstrations run strictly between consenting throwaway PVH qubes (`fedora-44-xfce`, 1 vCPU, 600 MiB, `netvm=none`) sending a harmless 64-bit ASCII bitstring (`"QUBES432"`) or alternating benign AVX2 / OpenSSL SHA-512 bursts against idle windows. No memory content or secret keys are read.

## Environments, Versions, and KSM State

All tests ran on shipped Qubes OS 4.3.2 binaries (`xen-hypervisor-4.19.6-7.fc41.x86_64`, build-id `0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`, built-in command line `ept=exec-sp spec-ctrl=unpriv-mmio`; `qubes-core-dom0-4.3.53-1.fc41.noarch`).

| Environment | Hardware / VM | dom0 Kernel | KSM State | Role |
|---|---|---|---|---|
| Bare-metal host A | Intel Xeon E-2386G (Rocket Lake, Family 6 Model `0xa7`, 6 P-cores, `smt=off`, 12 MiB L3, 512 KiB L2/core) | `6.18.64-1.qubes.fc41` | OFF in dom0 (`0`) | Stock read-only HWP+HDC and shared-LLC lower-bound runs (`boot_id` `2b9452b8-8c8e-474c-81a2-e988c10e27da`) |
| Bare-metal host B | Identical Intel Xeon E-2386G, 6 P-cores, `smt=off` | `6.18.66-2.qubes.fc41` | OFF in dom0 (`0`) | One-shot `grub2-reboot` A/B runs for `hwp:verbose`, `hwp:hdc=no`, `spec-ctrl=lock-harden`, and `spec-ctrl=eager-fpu=0` vs stock |
| Nested KVM Qubes 4.3.2 (AMD Fam 25) | QEMU `-cpu host,+vmx,+invtsc,vendor=AuthenticAMD,family=25,model=17,stepping=1` on Intel Xeon 6975P-C | `6.18.64-1.qubes.fc41` | L0 host KSM ON; QEMU `mem-merge=off`; dom0 KSM OFF (`0`) | Confirms stock Qubes 4.3.2 cmdline disables `EAGER_FPU` on AMD Family 25 (`boot_id` `947c943f-c204-46cc-a903-5aee1e7e4593`) |
| Nested KVM Qubes 4.3.2 (non-Fam-6 Intel) | QEMU `-cpu host,+vmx,+invtsc,vendor=GenuineIntel,family=15,model=6,stepping=4,-pku` (`CR4.PKE=0`) | `6.18.64-1.qubes.fc41` | L0 host KSM ON; QEMU `mem-merge=off`; dom0 KSM OFF (`0`) | Exercises stock cmdline `should_use_eager_fpu() == false` path (`spec_ctrl.c:970-972`) with PVH qubes (`c11812aa...`, `a2532536...`, `e37987e5...`) |
| Nested KVM Qubes 4.3.2 (leaf `0x1F` topo) | QEMU `-cpu host,+vmx,+invtsc -smp 8,sockets=1,dies=2,cores=4,threads=1` | `6.18.64-1.qubes.fc41` | L0 host KSM ON; QEMU `mem-merge=off`; dom0 KSM OFF (`0`) | Verifies Xen 4.19.6 omits leaf `0x1F` and places all 8 cores in one flat Credit2 runqueue (`boot_id` `a7427693-25fd-495b-8d42-c6f64d8562b7`) |

## Summary Results

| Issue #11369 Item | Evidence Tier | Before (Unmitigated / Stock) | After (Mitigated) | Measured Overhead (Bare Metal, KSM OFF) |
|---|---|---|---|---|
| Item 2: Lazy FPU (`XGETBV(1)` `XINUSE`) | Bare-metal 3-arm (KSM OFF) + nested AMD Fam 25 & non-Fam-6 stock cmdline | Bare metal (`eager-fpu=0`, default PVH with `CR4.PKE=1`): 64/64 (100%) covert at 20 bps, 61/64 (95.3%) at 200 bps; 20/20 (100% TP, 0% FP) passive AVX2 and OpenSSL SHA-512. Nested AMD Fam 25 and Intel Fam 15 confirm `EAGER_FPU` absent on stock cmdline; nested Intel Fam 15 Arm 1 leaks 63,722/698,813 YMM-dirty samples. | Bare metal (`eager-fpu=1` stock): 0 / 674,916,958 YMM-dirty samples (0.000%) across all 5 covert + passive runs. Nested Intel Fam 15 Arm 2 (`spec-ctrl=eager-fpu=1`): 0 / 8,031,080 samples (0.000%). | ~0% (<1%, within noise) on `qrexec` (136.41 vs 137.18 ms), qube cold boot (6.925 vs 6.977 s), guest syscalls/ctx/hackbench, and shared-pCPU vCPU switching. |
| Item 4: Intel HWP + HDC cross-core channel | Bare-metal 2x2 factorial (KSM OFF, `smt=off`, separate physical cores pCPU 2 vs 6) | `CPUID.06H:EAX=0x0003eff7` (HWP=1, HDC=1); `xl dmesg` confirms `HDC supported, enabled`. Stock (`EPP=128`): +359.13 MHz jump, 64/64 (100%) at 5 bps. `cpufreq=hwp:hdc=no` confirms `HDC supported, disabled` yet still leaks +388.72 MHz, 64/64 (100%) at 5 bps (and +264.26 MHz, 64/64 with turbo off). | `xenpm set-cpufreq-cppc performance` (`EPP=0`): -3.01 MHz (HDC on, 35/64 = 54.7% noise) and -6.75 MHz (HDC off, 33/64 = 51.6% noise). `desired:35` (autonomous HWP off): +5.80 MHz (32/64 = 50.0% noise). | `cpufreq=hwp:hdc=no` alone does not close the Rocket Lake cross-core channel. `EPP=0` or a fixed `desired` brought this receiver, which keeps its core busy through a 150 ms window per slot, to chance. A receiver that sleeps between short reads still decodes the channel under `EPP=0` ([re-check](../QubesOS__qubes-issues__11369-recheck/README.md)). |
| Item 3: `spec-ctrl=lock-harden` (XSA-453) | Bare-metal stock vs `spec-ctrl=lock-harden` (KSM OFF) | Stock `xl dmesg`: `HARDEN_LOCK` compiled in, `LOCK_HARDEN` absent from `Xen settings:`. | `spec-ctrl=lock-harden`: `LOCK_HARDEN` present in `Xen settings:`. | +0.9% to +1.4% (+24 to +31 ns) on tight dom0 Credit2 scheduler-lock hypercalls; +0.5% on 30x `qrexec` (136.41 -> 137.09 ms); +1.2% on 3x qube boot (6.925 -> 7.008 s); ~0% on guest syscalls/ctx/hackbench. |
| Item 1: Hybrid E-core shared-L2 topology | Nested Xen 4.19.6 leaf `0x1F` boot + bare-metal shared-LLC lower bound (KSM OFF) | No bare-metal hybrid Intel CPU in lab. Nested Xen 4.19.6 (`-smp 8,sockets=1,dies=2,cores=4,threads=1`, max leaf `0x24`) omits leaf `0x1F` from `xen-cpuid -p` and puts all 8 cores in one flat `Pool-0` / `Runqueue 0` under `smt=off`. Bare-metal cross-core 12 MiB L3 LLC lower bound: 64/64 (100%) at 10 bps (+319.66 cyc/load) and 20 bps (+269.44 cyc/load). | Manual `xl cpupool` / core pinning or Xen leaf `0x1F` `Module` topology support (not patched here). | N/A (evaluation measurement). |

## Item 2 Details: Lazy FPU / `XGETBV(ECX=1)` `XINUSE`

In shipped Xen 4.19.6 (`xen/arch/x86/spec_ctrl.c:964-972`), `should_use_eager_fpu()` returns `false` for all non-Intel CPUs and all non-Family-6 Intel CPUs.

One noteworthy finding from our bare-metal runs: the channel leaks even on default `fedora-44-xfce` PVH qubes with `CR4.PKE=1` (`pku ospke` enabled, `XCR0=0x2e7`). Because Xen uses non-compacted XSAVE (`XSTATE_COMPACTION_ENABLED` clear in `xcomp_bv`), `xstate_all(v)` in `xen/arch/x86/include/asm/xstate.h:125` returns `false`, so `vcpu_restore_fpu_nonlazy()` restores only `XSTATE_NONLAZY` (PKRU) and leaves hardware YMM (`XINUSE` bit 2) untouched from the previous qube's vCPU.

Bare-metal host B results in three boots (KSM OFF, both qubes sharing pCPU 2):

| Arm | `boot_id` | Xen `EAGER_FPU` | Covert (`"QUBES432"`, 64b) | Passive AVX2 (20x200ms) | Passive OpenSSL SHA-512 (20x200ms) | Raw Log(s) |
|---|---|---|---|---|---|---|
| Arm 1 (`spec-ctrl=eager-fpu=0`) | `0c472de8-f11f-414f-8925-d5b31904a185` | Absent | Leaked across 50/20/10/5 ms | 20/20 (TP 10/10, FP 0/10) | Tested with SHA-256 (`sha_ni` stays in XMM, 0 YMM) | `logs/bare-metal-b/boote-*` |
| Arm 2 (Stock `EAGER_FPU=1`) | `ed9b0144-d0b2-4b75-9f7e-37812a4da64e` | Present | 0 / 278,084,698 YMM reads (0.000%, no edge) | 0 / 197,903,894 (TP 0/10, FP 0/10) | 0 / 198,928,366 (TP 0/10, FP 0/10) | `logs/bare-metal-b/cleanstock-eager1-*` |
| Arm 3 (Revert `spec-ctrl=eager-fpu=0`) | `5c6939a0-aa29-4ce0-9aa9-59f0fda68262` | Absent | 64/64 (100.0%) at 20 bps; 55/64 (85.9%) at 50 bps; 54/64 (84.4%) at 100 bps; 61/64 (95.3%) at 200 bps | 20/20 (TP 10/10, FP 0/10) | 20/20 (TP 10/10, FP 0/10) | `logs/bare-metal-b/boote2-arm3-*` |

Nested KVM verification (true stock Qubes 4.3.2 cmdline, no `eager-fpu=0` flag):
- AMD Family 25 Model 17 (`logs/nested-amd-fam25/amd-fam25-arm1-meta.log`): Xen 4.19.6 disables `EAGER_FPU` by default. PVH guests do not boot when spoofing `vendor=AuthenticAMD` over Intel nested VMX due to ISA/MSR chimera mismatch.
- Non-Family-6 Intel (`family=15,model=6,-pku`, `CR4.PKE=0`, `logs/nested-nonfam6/`): hits the exact same `spec_ctrl.c:970-972` early return with stock cmdline. Arm 1 (stock, `EAGER_FPU` absent) leaked 63,722/698,813 YMM reads (`SYNC_EDGE_FOUND=1`) on covert, 12,563/48,374 on passive AVX2, and 10,410/134,472 on passive SHA-512; Arm 2 (`spec-ctrl=eager-fpu=1`, `EAGER_FPU` present) dropped to 0/8,031,080 YMM reads (0.000%); Arm 3 (reverted stock) confirmed `EAGER_FPU` absent again in `xl dmesg` (L0 KVM scheduling interfered with the single nested Arm 3 capture slice; bare metal provides the deterministic 3-arm proof).

## Item 4 Details: Intel HWP + HDC Attribution (Bare Metal, KSM OFF)

On both bare-metal Xeon E-2386G hosts (`smt=off`, KSM OFF), `xen-cpuid -p` reports raw `CPUID.06H:EAX = 0x0003eff7` (HWP bit 7 = 1, HDC bit 13 = 1). Booting with `loglvl=all cpufreq=hwp:verbose` confirms Xen enables HDC by default (`(XEN) HWP: Hardware Duty Cycling (HDC) supported, enabled`), and `cpufreq=hwp:verbose,hdc=no` disables it (`(XEN) HWP: Hardware Duty Cycling (HDC) supported, disabled`). Note: PV dom0 `/dev/cpu/0/msr` returns `EIO` for raw HWP/HDC MSRs (`0xDB`, `0xDB0`, `0x770..0x777`) because Xen filters direct MSR reads from PV dom0, so HDC state is verified directly from Xen's own `hwp_available()` / `hwp_init_msrs()` boot log.

Two unprivileged PVH qubes pinned to separate physical cores (pCPU 2 and pCPU 6, no shared L1/L2) ran a fixed dependent-ALU timing loop (zero memory accesses) while the sender alternated AVX2 FMA bursts vs idle in 200 ms slots (5.00 bps), using an 8-bit calibration preamble (`00110011`) followed by the 64-bit `"QUBES432"` payload:

| Bare-Metal Config (KSM OFF, `smt=off`) | Idle Mean (MHz) | Busy Mean (MHz) | Delta (Busy - Idle) | Accuracy (64b, 5 bps) | Raw Log |
|---|---:|---:|---:|---:|---|
| Stock (`HDC on`, `EPP=128`, Turbo on) - Host A | 4300.76 | 4659.89 | +359.13 MHz | 64/64 (100.00%) | `logs/bare-metal-a/hwp-cal-slot200.log` |
| Stock (`HDC on`, `EPP=128`, Turbo on, 300 ms / 3.33 bps) - Host A | 4350.09 | 4661.10 | +311.01 MHz | 64/64 (100.00%) | `logs/bare-metal-a/hwp-cal-slot300.log` |
| `cpufreq=hwp:hdc=no` (`HDC off`, `EPP=128`, Turbo on) - Host B | 4261.15 | 4649.87 | +388.72 MHz | 64/64 (100.00%) | `logs/bare-metal-b/bootc-hdc-no-synced-slot200.log` |
| `cpufreq=hwp:hdc=no` + `xenpm disable-turbo-mode` (`EPP=128`) - Host B | 3192.26 | 3456.52 | +264.26 MHz | 64/64 (100.00%) | `logs/bare-metal-b/bootc-hdc-no-noturbo-synced-slot200.log` |
| Stock (`HDC on`) + `xenpm set-cpufreq-cppc performance` (`EPP=0`) - Host B | 4743.20 | 4740.20 | -3.01 MHz | 35/64 (54.69%) | `logs/bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log` |
| `cpufreq=hwp:hdc=no` + `EPP=0` (`performance`) - Host B | 4691.51 | 4684.77 | -6.75 MHz | 33/64 (51.56%) | `logs/bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log` |
| `cpufreq=hwp:hdc=no` + `xenpm set-cpufreq-cppc desired:35` - Host B | 3450.17 | 3455.97 | +5.80 MHz | 32/64 (50.00%) | `logs/bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log` |

Honest attribution: on Rocket Lake Xeon E-2386G, the observed cross-core clock jump (+359 to +389 MHz) is caused by HWP autonomous P-state scaling under default `EPP=128` (`balance`), not by HDC alone and not by package turbo throttling. Turning off HDC alone (`cpufreq=hwp:hdc=no`) left the 100% 5 bps channel completely intact. With `EPP=0` (`performance`) or a fixed desired level, this receiver was at chance. In the re-check on host B, a receiver that sleeps between short reads still decoded 59 to 64 of 64 bits under `performance`, and only `desired:35` brought both receivers near chance ([re-check](../QubesOS__qubes-issues__11369-recheck/README.md)).

## Item 3 & Item 2 Bare-Metal Overhead Table (Host B, KSM OFF)

Clean-boot apples-to-apples comparison on identical Xeon E-2386G hardware (`smt=off`, KSM OFF, zero extra background qubes). Hypercall numbers show the steady-state minimum (full-clock) across 5 runs alongside the 5-run median; guest microbenchmarks show 5-run medians; `qrexec` shows 30 sequential calls; cold boot shows 3 full shutdown/start/qrexec cycles.

| Metric | Clean Stock (`eager-fpu=1`, `lock-harden=0`) | `spec-ctrl=lock-harden` (`eager-fpu=1`) | `spec-ctrl=eager-fpu=0` (`lock-harden=0`) |
|---|---:|---:|---:|
| Dom0 `xen_version` hypercall 1T (min / med, ns) | 2235.7 / 2477.3 (Boot A: 2243.1 / 2256.5) | 2238.6 / 2242.1 | 2231.8 / 2292.3 |
| Dom0 `evtchn_status` (`event_lock`) 1T (min / med, ns) | 2280.9 / 2604.1 (Boot A: 2306.5 / 2309.5) | 2292.6 / 2296.3 | 2296.1 / 2340.4 |
| Dom0 `evtchn_status` (`event_lock`) 4T (min / med, ns) | 585.9 / 593.5 | 586.3 / 589.8 | 586.9 / 594.7 |
| Dom0 `sched_yield` (Credit2 runqueue lock) 1T (min / med, ns) | 2505.2 / 3456.5 (Boot A: 2508.5 / 2516.0) | 2535.9 / 2541.7 (+1.2% min / +0.94% vs Boot A mean) | 2504.3 / 2526.3 |
| Dom0 `sched_yield` (Credit2 runqueue lock) 4T (min / med, ns) | 615.3 / 678.9 (Boot A: 617.7 / 619.3) | 623.7 / 625.9 (+1.4% min) | 616.8 / 641.1 |
| Guest `getpid` syscall (median, ns) | 77.0 | 77.0 (0.0%) | 77.2 (+0.3%) |
| Guest pipe ctx switch int / AVX2 (median, ns) | 973.3 / 976.2 | 974.6 / 976.2 (+0.1% / 0.0%) | 976.4 / 977.4 (+0.3% / +0.1%) |
| Guest `mmap`+fault+`munmap` 16p (median, ns) | 14461.8 | 13646.4 (within HWP variance) | 14486.1 (+0.2%) |
| Guest `hackbench`-lite 8x2000 (median, ms) | 5.17 | 5.12 (-1.0%) | 5.16 (-0.2%) |
| Guest 50M integer / AVX2 FMA (median, ms) | 42.95 / 85.78 | 42.98 / 85.76 (0.0%) | 43.03 / 86.75 (+0.2% / +1.1%) |
| Shared-pCPU 2-qube vCPU-switch int / AVX2 (3-run mean) | 2004.7 ns / 173.6 ms | not run | 2017.6 ns / 184.3 ms |
| 30x sequential `qvm-run --pass-io ... true` (mean / med, ms) | 136.41 / 136.85 (range 123.5-146.8) | 137.09 / 137.22 (+0.5%, range 124.8-146.9) | 137.18 / 138.48 (+0.6%, range 124.6-144.1) |
| 3x throwaway qube cold boot (mean, s) | 6.925 (range 6.871-6.965) | 7.008 (+1.2%, range 6.956-7.080) | 6.977 (+0.8%, range 6.844-7.160) |

## Item 1 Details: Hybrid E-Core Shared-L2 Topology and Shared-LLC Lower Bound

We do not have a bare-metal Intel 12th-15th Gen hybrid E-core CPU in this lab and do not fabricate an E-core measurement. Instead we provide:

1. Live Xen 4.19.6 topology proof (`logs/nested-topo-leaf1f/nested-topo-leaf1f-proof.log`): booting shipped Xen 4.19.6 under QEMU `-smp 8,sockets=1,dies=2,cores=4,threads=1` exposes `Max Basic Leaf = 0x24`, yet `xen-cpuid -p` Raw policy jumps from `0000000d` straight to `80000000` (leaf `0x1F` is never parsed; `xen/arch/x86/cpu/common.c:660-717` `detect_extended_topology()` reads only leaf `0x0B`), and `xl info -n`, `xl cpupool-list -c`, and `xl debug-keys r` flatten all 8 cores into one `socket 0` / `Pool-0` / `Runqueue 0` under `smt=off`.
2. Bare-metal shared-LLC lower bound (`logs/bare-metal-a/llc-*.log`, Xeon E-2386G, KSM OFF, `smt=off`, pCPU 2 vs pCPU 6, 12 MiB shared L3):
   - 100 ms slots (10 bps, preamble-calibrated): **64/64 (100.00%)**, 41.48 vs 361.14 cycles/load (+319.66 cycles/load, 8.7x slowdown).
   - 50 ms slots (20 bps, preamble-calibrated): **64/64 (100.00%)**, 41.59 vs 311.03 cycles/load (+269.44 cycles/load, 7.5x slowdown).
   - 20 ms slots (50 bps): **45/64 (70.31%)**, 43.28 vs 101.74 cycles/load.
   - 10 ms slots (100 bps): **42/64 (65.62%)**, 47.86 vs 71.75 cycles/load.
   Shared-L2 clusters on Intel hybrid E-cores (2-4 MiB L2 shared across 4 E-cores) are smaller, faster, and lower-noise than a 12 MiB L3 LLC, so this bare-metal L3 channel is a conservative lower bound.

## Reproducing From Source

All probes in `src/` compile with standard static GCC (`-O2 -Wall -Wextra -static`; `xinuse_rx.c` additionally uses `-mgeneral-regs-only -mno-sse -mno-sse2 -mno-avx -mno-mmx` so the receiver executes zero FPU/SSE/AVX instructions inside its capture loop):

```bash
gcc -O2 -Wall -Wextra -static -o xinuse_tx src/xinuse_tx.c
gcc -O2 -Wall -Wextra -mgeneral-regs-only -mno-sse -mno-sse2 -mno-avx -mno-mmx -static -o xinuse_rx src/xinuse_rx.c
gcc -O2 -Wall -Wextra -static -o hwp_tx src/hwp_tx.c
gcc -O2 -Wall -Wextra -static -o hwp_rx src/hwp_rx.c
gcc -O2 -Wall -Wextra -static -o llc_tx src/llc_tx.c
gcc -O2 -Wall -Wextra -static -o llc_rx src/llc_rx.c
gcc -O2 -Wall -Wextra -static -o xen_hcall_bench src/xen_hcall_bench.c -lpthread
gcc -O2 -Wall -Wextra -static -o xen_overhead_bench src/xen_overhead_bench.c -lpthread
```

Models used: measurements and text by Gemini 4 Neon (14 Dec), corrections of 15 Dec by Claude Opus 5.5.
