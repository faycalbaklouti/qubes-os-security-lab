# qubes-issues#11369: measurements of the default Xen mitigations on Qubes OS 4.3.2

> A re-check on 15 December 2026 repeated the bare-metal tests on machine B and read the Xen source. It confirmed the lazy FPU results and the clock channel under the default HWP request and with `hdc=no`. It disagrees with this page in four places:
>
> - The HWP `performance` preset (`EPP=0`) doesn't close the clock channel. The receiver used here keeps its core busy through a 150 ms window per bit and decodes at chance under that preset. A receiver that sleeps between short reads still decoded 59 to 64 of 64 bits in nine runs.
> - The lock-hardening costs under Item 3 can't be told apart from differences between two stock boots.
> - The nested `xen-cpuid -p` listing and the single Credit2 runqueue under Item 1 say nothing about leaf `0x1F`. The Xen source shows that Xen reads only leaf `0xB`.
> - The shared-L3 run isn't a lower bound for E-cores that share an L2 cache.
>
> It also found that the lazy FPU item doesn't apply to R4.4, because Xen 4.22 has no lazy mode. The [re-check section](#re-check-of-15-december-2026) gives every verdict with its evidence.

Two qubes that share a CPU core passed bits to each other through the FPU state when eager FPU switching was off, on physical hardware with Qubes OS 4.3.2. Xen 4.19.6 turns eager FPU off by default on AMD CPUs and on Intel CPUs that are not Family 6. The nested runs confirm that boot setting, and on Intel Family 15 they showed the channel too.

Two qubes on separate cores passed bits through the clock speed under the default HWP setting. With eager FPU on, the runs detected no FPU channel. With `EPP=0` or a fixed `desired` target they detected no clock channel, but turning off HDC alone left it intact. The logs are in [`logs/`](logs/), and the probes are in [`src/`](src/).

These measurements back up [QubesOS/qubes-issues#11369](https://github.com/QubesOS/qubes-issues/issues/11369), which asks to evaluate the default Xen mitigations on modern x86 CPUs. The cross-qube tests ran between two throwaway PVH qubes that took part on purpose, on the `fedora-44-xfce` template with 1 vCPU, 600 MiB and `netvm=none`. One qube sent a harmless 64-bit ASCII bitstring (`"QUBES432"`), or alternated benign AVX2 or OpenSSL SHA-512 bursts with idle windows. The other qube measured. No memory content or secret keys are read.

## Overview

| Item of the issue | Result on physical hardware | Setting tested |
|---|---|---|
| 2. Lazy FPU | a channel between qubes on one core with eager FPU off, none detected with it on | eager FPU, the default on these Intel CPUs |
| 4. HWP and HDC | a channel across separate cores with the default `EPP=128`, none detected with the tested settings | `EPP=0` or a fixed `desired` target |
| 3. Lock hardening | overhead only | the `lock-harden` boot option |
| 1. Hybrid E-core topology | no hybrid CPU here, so the shared L3 was measured instead | none |

## Re-check of 15 December 2026

A second audit repeated the bare-metal tests on machine B in six boots, with the same Qubes OS 4.3.2 packages and KSM off in dom0. It ran its own probes and, as a control, this page's frequency pair, rebuilt from [`src/hwp_rx.c`](src/hwp_rx.c) and [`src/hwp_tx.c`](src/hwp_tx.c). It also read the source of Xen 4.19.6 as built for R4.3, and of Xen 4.22.0, which qubes-vmm-xen `main` builds for the next release. It didn't repeat the runs on machine A, the nested boots or the shared-L3 run. Where it disagrees with this page, its result stands. The [re-check record](../QubesOS__qubes-issues__11369-recheck/README.md) has its logs, probes and commands.

| Claim on this page | Re-check | Verdict |
|---|---|---|
| Lazy FPU forced: 64/64 bits at 20 bps, 61/64 at 200 bps | 64/64 at 20 bit/s in four runs; 60 and 62/64 at 200 bit/s with a sender that stays runnable, like this page's | confirmed (bare metal) |
| Lazy FPU forced: passive AVX2 and SHA-512 20/20, no false positives | 20/20 in all four passive runs, no false positives | confirmed (bare metal) |
| The signal also reaches qubes with PKRU in XCR0 (`0x2e7`) | XCR0 was `0x2e7` in all 18 runs with lazy switching; the source explains why | confirmed (bare metal, source) |
| Eager FPU on: 0 of 674,916,958 reads | 0 of 7,954,615,477 reads in 18 runs on two stock boots | confirmed (bare metal) |
| Eager FPU costs about 0% | no consistent difference in hypercall loops, qrexec calls, 1 GiB transfers, qube starts or two qubes running AVX2 on one core | confirmed (bare metal) |
| Xen 4.19.6 switches lazily by default on AMD and on Intel outside Family 6 | also on the Intel Family 6 Atom and Knights models that `should_use_eager_fpu()` lists | confirmed, one group added (source) |
| R4.4: not covered on this page | Xen 4.22.0 has no lazy FPU mode and reports `spec-ctrl=eager-fpu=` as an invalid value | new: R4.4 isn't affected (source) |
| HWP with the default `EPP=128`, HDC on or off: 64/64 at 5 bps | this page's receiver: 59 to 64/64 in four runs; the re-check's receiver: 63 or 64/64 in 18 runs | confirmed (bare metal) |
| `EPP=0` (`performance`): 35/64 and 33/64, no channel | this page's receiver: 34/64 twice; the re-check's receiver: 59 to 64/64 in nine runs | different: the channel stays open (bare metal) |
| `desired:35`: 32/64, no channel | this page's receiver: 28 and 29/64; the re-check's receiver: 25 to 33/64 in eight runs, 42/64 in one | confirmed for this value: neither receiver decoded the payload (bare metal) |
| Lock hardening: +0.9% to +1.4% on dom0 `sched_yield` loops | as large as the difference between two stock boots, except four threads under `performance` | not separable from boot-to-boot differences (bare metal) |
| Lock hardening: +0.5% on qrexec calls, +1.2% on qube starts | within the ranges of the two stock boots | no consistent change (bare metal) |
| Xen 4.19.6 skips leaf `0x1F`, shown by the nested `xen-cpuid -p` listing and one runqueue | topology detection reads only leaf `0xB`, in Xen 4.19.6 and 4.22.0; the listing and the runqueue can't show this | confirmed by source; the nested observations aren't evidence |
| The shared L3 is probably a lower bound for E-core clusters | not measured | not supported |

The frequency result depends on how the receiver samples its clock. The re-check's receiver runs about 86 microseconds of register adds and then sleeps for 0.9 or 4 ms. Under the default request, its clock averaged 4.56 to 4.65 GHz per slot with the sender busy and 1.09 to 1.36 GHz with the sender asleep. Under `performance` the two were 4.63 to 4.73 GHz and 3.54 to 4.29 GHz, still far enough apart to decode. This page's receiver keeps its core busy for 150 ms per bit. Under `performance` its difference shrank to +13.8 and +0.5 MHz. Under `desired:35` the clock stayed at 3.43 to 3.45 GHz either way, and neither receiver decoded the payload. Other fixed levels and the power cost weren't measured. With `hdc=no` and turbo off, the re-check's receiver still got 62 to 64 of 64 bits in three runs.

With lock hardening, the fastest of seven one-thread `sched_yield` runs took 2515.9 ns. That is 30.8 ns (1.2%) more than the 2485.1 ns of a fresh stock boot. But it is only 1.0 ns more than a stock boot that had been up 21 hours with an idle qube from another test. With four threads and the default HWP request, it fell between the two stock boots: 627.5 ns against 618.6 and 627.7. Under `performance`, its fastest four-thread run was 2.7 to 2.9% slower than both stock boots, 631.4 ns against 613.9 and 615.0. But the boot with `spec-ctrl=eager-fpu=0` and no lock hardening was slower than both there too, at 625.5 ns.

For topology, Xen keeps basic CPUID leaves only up to 0xd in its policy (`CPUID_GUEST_NR_BASIC`). So `xen-cpuid -p` never lists leaf 0x1F, whatever the CPU reports. Credit2 groups CPUs into runqueues by socket by default, with a limit on CPUs per runqueue (`cpu_add_to_runqueue()` in `xen/common/sched/credit2.c`). So one runqueue for eight cores in one socket says nothing about leaf 0x1F either. In the source, `detect_extended_topology()` reads only leaf 0xB.

Like this page, the re-check had no AMD or Intel hybrid hardware, and every frequency run used a cooperating sender.

## Environment

All tests ran on shipped Qubes OS 4.3.2 binaries. Xen is `xen-hypervisor-4.19.6-7.fc41.x86_64`, with build-id `0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`. Its built-in command line is `ept=exec-sp spec-ctrl=unpriv-mmio`. dom0 has `qubes-core-dom0-4.3.53-1.fc41.noarch`.

These are timing measurements, so kernel samepage merging (KSM) matters. It was off in dom0 on every machine. It was on only in the outer host of the nested runs.

- Physical machine A: Intel Xeon E-2386G (Rocket Lake, Family 6 Model `0xa7`), 6 P-cores with `smt=off`, 12 MiB L3 and 512 KiB L2/core. Its dom0 kernel is `6.18.64-1.qubes.fc41`, with KSM off in dom0 (`0`). It ran the stock read-only HWP and HDC runs and the shared-L3 measurement, with boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- Physical machine B: an identical Intel Xeon E-2386G, with 6 P-cores and `smt=off`. Its dom0 kernel is `6.18.66-2.qubes.fc41`, with KSM off in dom0 (`0`). It ran one-shot A/B boots against stock, each started with `grub2-reboot`, with these options:
  - `hwp:verbose`
  - `hwp:hdc=no`
  - `spec-ctrl=lock-harden`
  - `spec-ctrl=eager-fpu=0`
- Nested, AMD Family 25: Qubes OS 4.3.2 inside QEMU with `-cpu host,+vmx,+invtsc,vendor=AuthenticAMD,family=25,model=17,stepping=1`, on an Intel Xeon 6975P-C. The dom0 kernel is `6.18.64-1.qubes.fc41`. KSM was on in the outer host, L0. QEMU had `mem-merge=off`, and KSM was off in dom0 (`0`). This run confirms that the stock Qubes 4.3.2 command line turns `EAGER_FPU` off on AMD Family 25, with boot_id `947c943f-c204-46cc-a903-5aee1e7e4593`.
- Nested, Intel Family 15: QEMU with `-cpu host,+vmx,+invtsc,vendor=GenuineIntel,family=15,model=6,stepping=4,-pku`, so `CR4.PKE=0`. The kernel and the KSM state are the same as above. It takes the stock path where `should_use_eager_fpu() == false` (`spec_ctrl.c:970-972`), with PVH qubes.
- Nested, leaf `0x1F` topology: QEMU with `-cpu host,+vmx,+invtsc -smp 8,sockets=1,dies=2,cores=4,threads=1`, with the same kernel and KSM state. It shows that Xen 4.19.6 skips leaf `0x1F` and puts all 8 cores in one flat Credit2 runqueue, with boot_id `a7427693-25fd-495b-8d42-c6f64d8562b7`.

## Item 2: lazy FPU, `XGETBV(ECX=1)` and `XINUSE`

In shipped Xen 4.19.6, `should_use_eager_fpu()` returns `false` for all non-Intel CPUs and all non-Family-6 Intel CPUs. The code is `xen/arch/x86/spec_ctrl.c:964-972`. The measured channel is `XGETBV(1)`. It reads `XINUSE`, which tells whether the YMM registers hold state.

With eager FPU off on physical hardware, the channel carried 64/64 bits at 20 bps, which is 100%. At 200 bps it carried 61/64 (95.3%). In the passive AVX2 and OpenSSL SHA-512 tests, all 10 busy intervals of each test were detected and none of its 10 idle intervals was flagged: 20/20 (100% TP, 0% FP). With eager FPU on, the stock setting of these machines, none of 674,916,958 samples showed dirty YMM state (0.000%). They come from five runs: three of the covert test and the two passive tests.

The physical runs also showed that the channel works on default `fedora-44-xfce` PVH qubes with `CR4.PKE=1`. In these qubes `pku ospke` is enabled, and `XCR0=0x2e7`. Xen uses non-compacted XSAVE: `XSTATE_COMPACTION_ENABLED` is clear in `xcomp_bv`. So `xstate_all(v)` returns `false`. The line is `xen/arch/x86/include/asm/xstate.h:125`. Then `vcpu_restore_fpu_nonlazy()` restores only `XSTATE_NONLAZY` (PKRU). The hardware YMM state, bit 2 of `XINUSE`, stays as the previous qube's vCPU left it.

### Physical machine B: three boots

The two test qubes shared pCPU 2, and KSM was off.

#### Arm 1: `spec-ctrl=eager-fpu=0`

The boot_id is `0c472de8-f11f-414f-8925-d5b31904a185`, and Xen has no `EAGER_FPU`. The published logs of this boot are `logs/bare-metal-b/boote-*`, in [this folder](logs/bare-metal-b/): the passive AVX2 run, the overhead run and `xl dmesg`. The covert runs and the SHA-256 run of this boot have no published log.

| Test | Result |
|---|---|
| Covert (`"QUBES432"`, 64b) | leaked across 50/20/10/5 ms |
| Passive AVX2 (20x200ms) | 20/20 (TP 10/10, FP 0/10) |
| Passive OpenSSL (20x200ms) | tested with SHA-256: `sha_ni` stays in XMM, 0 YMM |

#### Arm 2: stock, `EAGER_FPU=1`

The boot_id is `ed9b0144-d0b2-4b75-9f7e-37812a4da64e`, and `EAGER_FPU` is present. The logs are `logs/bare-metal-b/cleanstock-eager1-*`, in [this folder](logs/bare-metal-b/).

| Test | Result |
|---|---|
| Covert | 0 / 278,084,698 YMM reads (0.000%, no edge) |
| Passive AVX2 | 0 / 197,903,894 (TP 0/10, FP 0/10) |
| Passive OpenSSL SHA-512 | 0 / 198,928,366 (TP 0/10, FP 0/10) |

#### Arm 3: back to `spec-ctrl=eager-fpu=0`

The boot_id is `5c6939a0-aa29-4ce0-9aa9-59f0fda68262`, and `EAGER_FPU` is absent again. The logs are `logs/bare-metal-b/arm3-eager0-*`, in [this folder](logs/bare-metal-b/).

| Test | Result |
|---|---|
| Covert | 64/64 (100.0%) at 20 bps, 55/64 (85.9%) at 50 bps, 54/64 (84.4%) at 100 bps and 61/64 (95.3%) at 200 bps |
| Passive AVX2 | 20/20 (TP 10/10, FP 0/10) |
| Passive OpenSSL SHA-512 | 20/20 (TP 10/10, FP 0/10) |

### Nested runs: stock boots and one eager-FPU boot

None of these runs adds an `eager-fpu=0` flag. The AMD run and Arms 1 and 3 of the Intel run use the true stock Qubes OS 4.3.2 command line. Arm 2 of the Intel run adds `spec-ctrl=eager-fpu=1`.

AMD Family 25 Model 17: Xen 4.19.6 turns `EAGER_FPU` off by default, as [`logs/nested-amd-fam25/amd-fam25-arm1-meta.log`](logs/nested-amd-fam25/amd-fam25-arm1-meta.log) shows. PVH guests don't boot when QEMU reports `vendor=AuthenticAMD` on Intel nested VMX, because the ISA and the MSRs don't match. So this run shows only the boot setting.

Intel Family 15 runs with `family=15,model=6,-pku`, so `CR4.PKE=0`. Its logs are in [`logs/nested-nonfam6/`](logs/nested-nonfam6/). With the stock command line, it takes the same early return in `spec_ctrl.c:970-972`.

- Arm 1 is stock, with `EAGER_FPU` absent (boot `c11812aa...`). It leaked 63,722/698,813 YMM reads on the covert test (`SYNC_EDGE_FOUND=1`), 12,563/48,374 on passive AVX2 and 10,410/134,472 on passive SHA-512.
- Arm 2 has `spec-ctrl=eager-fpu=1` (boot `a2532536...`). With `EAGER_FPU` present, it dropped to 0/8,031,080 YMM reads (0.000%).
- Arm 3 is back to stock (boot `e37987e5...`). `xl dmesg` shows `EAGER_FPU` absent again.

Scheduling on the outer KVM host (L0) disturbed the single nested capture slice of Arm 3. The three boots on physical machine B are the deterministic result.

### Overhead of eager FPU

Against `spec-ctrl=eager-fpu=0`, stock eager FPU costs about 0% (<1%, within noise) in most measurements. For `qrexec` the times were 136.41 vs 137.18 ms, and for a qube cold boot 6.925 vs 6.977 s. The same holds for guest syscalls, context switches, hackbench and the integer vCPU switch on a shared pCPU. The AVX2 vCPU switch was faster with eager FPU: 173.6 ms against 184.3 ms. The tables are under [Overhead on machine B](#overhead-on-machine-b).

## Item 4: HWP and HDC across separate cores

On both physical machines, `xen-cpuid -p` reports raw `CPUID.06H:EAX = 0x0003eff7`: HWP bit 7 = 1 and HDC bit 13 = 1. Booting with `loglvl=all cpufreq=hwp:verbose` shows that Xen enables HDC by default: `(XEN) HWP: Hardware Duty Cycling (HDC) supported, enabled`. With `cpufreq=hwp:verbose,hdc=no` it is off: `(XEN) HWP: Hardware Duty Cycling (HDC) supported, disabled`.

PV dom0 can't read the raw HWP and HDC MSRs 0xDB, 0xDB0 and 0x770..0x777. Reads of `/dev/cpu/0/msr` return `EIO`, because Xen filters direct MSR reads from PV dom0. So the HDC state comes from the boot log that `hwp_available()` and `hwp_init_msrs()` write in Xen.

Two unprivileged PVH qubes ran on separate physical cores, pCPU 2 and pCPU 6, with no shared L1/L2. The receiver ran a fixed dependent-ALU timing loop with zero memory accesses. The sender alternated AVX2 FMA bursts and idle periods in 200 ms slots, which gives 5.00 bps. It sent an 8-bit calibration preamble (`00110011`) and then the 64-bit `"QUBES432"` payload. The settings form a 2x2 factorial of HDC on or off and `EPP=128` or `EPP=0`, plus three extra runs.

| Setting | Busy minus idle | Bits right |
|---|---:|---:|
| machine A, stock | +359.13 MHz | 64/64 (100.00%) |
| machine A, stock, 300 ms / 3.33 bps | +311.01 MHz | 64/64 (100.00%) |
| machine B, `hdc=no` | +388.72 MHz | 64/64 (100.00%) |
| machine B, `hdc=no`, turbo off | +264.26 MHz | 64/64 (100.00%) |
| machine B, HDC on, `EPP=0` | -3.01 MHz | 35/64 (54.69%) |
| machine B, `hdc=no`, `EPP=0` | -6.75 MHz | 33/64 (51.56%) |
| machine B, `hdc=no`, desired:35 | +5.80 MHz | 32/64 (50.00%) |

In the last three rows the receiver decodes at chance level, so these runs show no channel.

The settings in the table:

- Stock means HDC on, `EPP=128` and turbo on.
- `hdc=no` stands for the boot option `cpufreq=hwp:hdc=no`, which turns HDC off. The energy setting stays `EPP=128` unless the row says otherwise.
- Turbo off is `xenpm disable-turbo-mode`.
- `EPP=0` is `xenpm set-cpufreq-cppc performance`.
- `desired:35` is `xenpm set-cpufreq-cppc desired:35`, which turns autonomous HWP off.

The idle and busy means in MHz, with the log of each row:

1. machine A, stock: 4300.76 / 4659.89, in [`logs/bare-metal-a/hwp-cal-slot200.log`](logs/bare-metal-a/hwp-cal-slot200.log)
2. machine A, stock, 300 ms / 3.33 bps: 4350.09 / 4661.10, in [`logs/bare-metal-a/hwp-cal-slot300.log`](logs/bare-metal-a/hwp-cal-slot300.log)
3. machine B, HDC off: 4261.15 / 4649.87, in [`logs/bare-metal-b/bootc-hdc-no-synced-slot200.log`](logs/bare-metal-b/bootc-hdc-no-synced-slot200.log)
4. machine B, HDC off, turbo off: 3192.26 / 3456.52, in [`logs/bare-metal-b/bootc-hdc-no-noturbo-synced-slot200.log`](logs/bare-metal-b/bootc-hdc-no-noturbo-synced-slot200.log)
5. machine B, HDC on, `EPP=0`: 4743.20 / 4740.20, in [`logs/bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log`](logs/bare-metal-b/cleanstock-stock-hdc-on-epp0-synced-slot200.log)
6. machine B, HDC off, `EPP=0`: 4691.51 / 4684.77, in [`logs/bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log`](logs/bare-metal-b/bootc-hdc-no-epp0-synced-slot200.log)
7. machine B, HDC off, desired:35: 3450.17 / 3455.97, in [`logs/bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log`](logs/bare-metal-b/bootc-hdc-no-desired35-synced-slot200.log)

On the Rocket Lake Xeon E-2386G, in the 200 ms runs with turbo on and the default energy setting, the clock jump across cores was +359 to +389 MHz. The runs point to HWP autonomous P-state scaling under the default `EPP=128` (`balance`) as its cause, not to HDC alone or to package turbo throttling. Turning off HDC alone (`cpufreq=hwp:hdc=no`) left the 100% channel at 5 bps intact. With `EPP=0`, which is `performance`, the runs showed no channel. This probably costs power: on machine B with `hdc=no`, the idle clock rose from 4261.15 to 4691.51 MHz. With a fixed `desired` target the runs showed no channel either.

The [re-check](#re-check-of-15-december-2026) found that `EPP=0` doesn't close the channel for a receiver that sleeps between short reads, which decoded 59 to 64 of 64 bits.

## Item 3: `spec-ctrl=lock-harden` (XSA-453)

In stock `xl dmesg`, `HARDEN_LOCK` is compiled in. But `LOCK_HARDEN` is absent from `Xen settings:`. With `spec-ctrl=lock-harden`, `LOCK_HARDEN` is present there.

On machine B, `lock-harden` cost +0.9% to +1.4% against stock on tight dom0 hypercalls that take the Credit2 scheduler lock. That is +24 to +31 ns on `sched_yield` 1T, and the 4T minimum went from 615.3 to 623.7 ns. The option cost +0.5% on 30x `qrexec`, from 136.41 to 137.09 ms, and +1.2% on 3x qube boot, from 6.925 to 7.008 s. On guest syscalls, context switches and hackbench the cost was about 0%.

The [re-check](#re-check-of-15-december-2026) couldn't separate these costs from differences between two stock boots.

## Overhead on machine B

These are clean boots on the same Xeon E-2386G, with `smt=off`, KSM off and no extra background qubes. Under each measure, the tables give one row per boot:

- Stock: `eager-fpu=1` and `lock-harden=0`.
- Lock hardening: `spec-ctrl=lock-harden`, with `eager-fpu=1`.
- Lazy FPU: `spec-ctrl=eager-fpu=0`, with `lock-harden=0`.

Hypercall numbers give the steady-state minimum (full clock) across 5 runs next to the 5-run median. Guest microbenchmarks give 5-run medians. `qrexec` is 30 sequential calls, and cold boot is 3 full cycles of shutdown, start and `qrexec`.

### dom0 hypercalls

The values are minimum / median in ns. Boot A is a second stock boot.

| Hypercall and boot | Min / median |
|---|---|
| **`xen_version` 1T** | |
| stock | 2235.7 / 2477.3 |
| stock, boot A | 2243.1 / 2256.5 |
| lock hardening | 2238.6 / 2242.1 |
| lazy FPU | 2231.8 / 2292.3 |
| **`evtchn_status` 1T** | |
| stock | 2280.9 / 2604.1 |
| stock, boot A | 2306.5 / 2309.5 |
| lock hardening | 2292.6 / 2296.3 |
| lazy FPU | 2296.1 / 2340.4 |
| **`evtchn_status` 4T** | |
| stock | 585.9 / 593.5 |
| lock hardening | 586.3 / 589.8 |
| lazy FPU | 586.9 / 594.7 |
| **`sched_yield` 1T** | |
| stock | 2505.2 / 3456.5 |
| stock, boot A | 2508.5 / 2516.0 |
| lock hardening | 2535.9 / 2541.7 |
| lazy FPU | 2504.3 / 2526.3 |
| **`sched_yield` 4T** | |
| stock | 615.3 / 678.9 |
| stock, boot A | 617.7 / 619.3 |
| lock hardening | 623.7 / 625.9 |
| lazy FPU | 616.8 / 641.1 |

`evtchn_status` takes `event_lock`. `sched_yield` takes the Credit2 runqueue lock.

Against stock, lock hardening adds +1.2% to the minimum of `sched_yield` 1T. On the means of the five runs it adds +0.94% against boot A: 2541.6 against 2518.0 ns, from [`bootd-lock-harden-overhead.log`](logs/bare-metal-b/bootd-lock-harden-overhead.log) and [`stock-overhead.log`](logs/bare-metal-b/stock-overhead.log). It adds +1.4% to the minimum of `sched_yield` 4T.

The [re-check](#re-check-of-15-december-2026) couldn't separate these figures from differences between two stock boots.

### Guest microbenchmarks

The values are the medians of the five runs in each log. The changes against stock in parentheses are computed from these medians, and the logs don't print them.

| Benchmark and boot | Median |
|---|---|
| **`getpid` syscall, ns** | |
| stock | 77.0 |
| lock hardening | 77.0 (0.0%) |
| lazy FPU | 77.2 (+0.3%) |
| **Pipe ctx switch int / AVX2, ns** | |
| stock | 973.3 / 976.2 |
| lock hardening | 974.6 / 976.2 (+0.1% / 0.0%) |
| lazy FPU | 976.4 / 977.4 (+0.3% / +0.1%) |
| **`mmap`, fault and `munmap`, 16p, ns** | |
| stock | 14461.8 |
| lock hardening | 13646.4 (within HWP variance) |
| lazy FPU | 14486.1 (+0.2%) |
| **Lite `hackbench` 8x2000, ms** | |
| stock | 5.17 |
| lock hardening | 5.12 (-1.0%) |
| lazy FPU | 5.16 (-0.2%) |
| **50M integer / AVX2 FMA, ms** | |
| stock | 42.95 / 85.78 |
| lock hardening | 42.98 / 85.76 (+0.1% / 0.0%) |
| lazy FPU | 43.03 / 86.75 (+0.2% / +1.1%) |

### Qube-level measurements

The changes against stock in parentheses are computed from the means.

| Measure and boot | Result |
|---|---|
| **Shared-pCPU 2-qube vCPU switch int / AVX2, 3-run mean** | |
| stock | 2004.7 ns / 173.6 ms |
| lock hardening | not run |
| lazy FPU | 2017.6 ns / 184.3 ms |
| **30x sequential `qvm-run --pass-io ... true`, mean / median, ms** | |
| stock | 136.41 / 136.85 (range 123.5-146.8) |
| lock hardening | 137.09 / 137.22 (+0.5%, range 124.8-146.9) |
| lazy FPU | 137.18 / 138.48 (+0.6%, range 124.6-144.1) |
| **3x throwaway qube cold boot, mean, s** | |
| stock | 6.925 (range 6.871-6.965) |
| lock hardening | 7.008 (+1.2%, range 6.956-7.080) |
| lazy FPU | 6.977 (+0.8%, range 6.844-7.160) |

## Item 1: hybrid E-core topology and the shared L3

These tests had no physical Intel 12th-15th Gen hybrid CPU with E-cores, so they include no E-core measurement. Instead there are two results.

### Topology in Xen 4.19.6

The log is [`logs/nested-topo-leaf1f/nested-topo-leaf1f-proof.log`](logs/nested-topo-leaf1f/nested-topo-leaf1f-proof.log). Shipped Xen 4.19.6 booted under QEMU with `-smp 8,sockets=1,dies=2,cores=4,threads=1`, which exposes `Max Basic Leaf = 0x24`. But the raw policy from `xen-cpuid -p` jumps from 0000000d straight to 80000000. Leaf `0x1F` is never parsed, because `detect_extended_topology()` reads only leaf 0x0B. The code is `xen/arch/x86/cpu/common.c:660-717`.

Under `smt=off`, three tools show all 8 cores flattened into one unit:

- `xl info -n`: one `socket 0`.
- `xl cpupool-list -c`: one `Pool-0`.
- `xl debug-keys r`: one `Runqueue 0`.

The [re-check](#re-check-of-15-december-2026) found that only the Xen source, not the listing or the single runqueue, shows how Xen handles leaf `0x1F`.

### Shared L3 on physical machine A

The logs are `logs/bare-metal-a/llc-*.log`, in [this folder](logs/bare-metal-a/). The test ran on the Xeon E-2386G with KSM off and `smt=off`, from pCPU 2 to pCPU 6, over the 12 MiB shared L3.

| Slot | Bits right | Cycles/load, idle / contended |
|---|---|---|
| 100 ms, 10 bps | **64/64 (100.00%)** | 41.48 / 361.14 (+319.66 cycles/load, 8.7x slowdown) |
| 50 ms, 20 bps | **64/64 (100.00%)** | 41.59 / 311.03 (+269.44 cycles/load, 7.5x slowdown) |
| 20 ms, 50 bps | **45/64 (70.31%)** | 43.28 / 101.74 |
| 10 ms, 100 bps | **42/64 (65.62%)** | 47.86 / 71.75 |

The 100 ms and 50 ms runs are preamble-calibrated.

On Intel hybrid CPUs, a cluster of 4 E-cores shares 2-4 MiB of L2. That cache is smaller, faster and lower-noise than a 12 MiB L3. So this L3 channel is probably a conservative lower bound for E-core clusters, an inference from the cache sizes and not a measurement on a hybrid CPU.

The [re-check](#re-check-of-15-december-2026) doesn't support this inference: an L3 run between separate P-cores says nothing about E-cores that share an L2 cache.

Separating the cores would take manual `xl cpupool` setup or core pinning. Another way is Xen support for the `Module` level of leaf `0x1F`. Neither is patched here, and this item is an evaluation measurement with no overhead number.

## Not covered

- E-cores. The tests had no physical Intel hybrid CPU with E-cores.
- The AMD Family 25 run shows only the boot setting, because PVH guests don't boot there.
- Power draw was not measured.
- Scheduling on the outer KVM host disturbed the single nested capture of Arm 3.

## Building the probes

All probes in [`src/`](src/) compile with standard static GCC: `-O2 -Wall -Wextra -static`. `xinuse_rx.c` also uses `-mgeneral-regs-only -mno-sse -mno-sse2 -mno-avx -mno-mmx`. So the receiver executes zero FPU, SSE or AVX instructions inside its capture loop.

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

## Files

- [`logs/bare-metal-a/`](logs/bare-metal-a/): physical machine A.
- [`logs/bare-metal-b/`](logs/bare-metal-b/): physical machine B.
- [`logs/nested-amd-fam25/`](logs/nested-amd-fam25/): the nested AMD Family 25 run.
- [`logs/nested-nonfam6/`](logs/nested-nonfam6/): the nested Intel Family 15 runs.
- [`logs/nested-topo-leaf1f/`](logs/nested-topo-leaf1f/): the nested topology run.
- [`src/`](src/): the probes and benchmarks.

Models used: tests by Gemini 4 Neon, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. Re-check: measurements, source reading and its record by Claude Opus 5.5, with a source check by Claude Fable 5.2. Its notes on this page: text by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
