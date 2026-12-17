# Re-check of the measurements for QubesOS/qubes-issues#11369

Setting HWP to its performance preset doesn't close the cross-core frequency channel on an Intel Xeon E-2386G with stock Qubes OS 4.3.2. Under `xenpm set-cpufreq-cppc performance`, a receiver that sleeps between short reads still decoded 59 to 64 of 64 bits at 5 bit/s in nine runs. The receiver of the [first record](../QubesOS__qubes-issues__11369-xen-mitigations/README.md) keeps its core busy through a 150 ms window per slot and averages the clock over it. It got 34 of 64 under the same setting, so with that receiver alone the setting looks like it closes the channel.

This record re-checks the results of the first record on the same CPU model, and [our comment on the issue](https://github.com/QubesOS/qubes-issues/issues/11369#issuecomment-7690500383) summarizes it. The other results were:

- With eager FPU switching forced off, a qube saw AVX use by the qube that ran before it on the same core, also with PKRU state enabled in XCR0. With eager FPU on, which is the default for this CPU, no read showed it, and turning it off saved no measurable time.
- `cpufreq=hwp:hdc=no` alone left the frequency channel open. A fixed `xenpm set-cpufreq-cppc desired:35` kept both receivers from decoding the payload.
- With lock hardening (`spec-ctrl=lock-harden`), a one-thread dom0 `sched_yield` loop was 1.2% slower at best than on a fresh stock boot, 30.8 ns per call. But another stock boot was as slow after 21 hours of uptime, so these runs can't separate a cost of that size from differences between boots. With four threads under the performance preset, the loop was 2.7 to 2.9% slower with lock hardening than on both stock boots. It made no consistent difference to qrexec calls, transfers or qube starts.

Xen 4.22, which qubes-vmm-xen `main` builds, has no lazy FPU mode at all (upstream commit [70a6abd2cd](https://xenbits.xen.org/gitweb/?p=xen.git;a=commit;h=70a6abd2cd17f11b8de29ca5782233e430e97d9a)). So the FPU item applies only to R4.3, whose Xen 4.19.6 still has that mode.

The FPU result is an activity signal between qubes that share a core: it tells whether the other qube used AVX registers, not what they held. The frequency result is a covert channel between two cooperating qubes on different cores. The probes read no memory contents or keys.

## Setup

| Part | Details |
|---|---|
| Host | Intel Xeon E-2386G (Rocket Lake, family 6 model 0xa7), 6 cores, `smt=off`, bare metal (host B of the first record) |
| Software | Qubes OS 4.3.2: `xen-hypervisor-4.19.6-7.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, dom0 kernel 6.18.66-2.qubes.fc41, VM kernel 6.18.66-2.fc41 |
| Xen command line | the Qubes OS default (with `smt=off` and the built-in `ept=exec-sp spec-ctrl=unpriv-mmio`), a serial console, and at most one extra option per boot |
| KSM | off in dom0 on every boot (`/sys/kernel/mm/ksm/run` was 0) |
| Qubes | two throwaway PVH qubes from `fedora-44-xfce` (`openssl-libs-3.5.9-1.fc44`, `glibc-2.43-9.fc44`), 1 vCPU, 800 MiB, no net qube, named receiver-qube and sender-qube in the logs |
| Pinning | FPU tests: both vCPUs on pCPU 4. Frequency tests: sender on pCPU 2, receiver on pCPU 8. Cost tests: no pinning |

The test qubes and the lab paths had other names on the test host. The logs here show the role names instead, and `src/` uses the same names. The s0 logs also list other-qube, an idle qube of another test that was running on that boot.

| Boot | Extra Xen option | boot_id | KSM (dom0 `ksm/run`) |
|---|---|---|---|
| s0 | none (stock, up 21 h) | `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d` | 0 |
| b1 | `spec-ctrl=eager-fpu=0` | `874d3696-9835-4111-a2a2-15ed3cb0a91c` | 0 |
| b2 | `cpufreq=hwp:verbose,hdc=no` | `d3c6fe00-50cf-403b-9d6d-c32d3dd54cfd` | 0 |
| b3 | `spec-ctrl=lock-harden` | `26c1e968-e3bf-45f7-9703-1489a1144768` | 0 |
| b4 | `spec-ctrl=eager-fpu=0` | `4e216aac-a548-4b51-9dc3-d2a27c063fc5` | 0 |
| b5 | none (stock, fresh boot) | `7824a2b8-eb42-41a8-83e8-a7c58072aefd` | 0 |

Each extra option applied to one boot only, through GRUB's `next_entry` (`src/oneshot.sh`), and the default entry stayed stock throughout. Xen's boot log shows the FPU and lock settings (`logs/*.meta`). Eager FPU is missing from its list of guest protections on b1 and b4, and lock hardening is listed on b3 only. On b2 Xen printed no warning for the `cpufreq=` option, which it does for an option it doesn't know. The line that reports the HDC state is a debug message, and b2 ran without `loglvl=all`. With the same option and `loglvl=all`, the first record's boot printed `HDC supported, disabled`.

## How the probes work

I wrote the probes from the description in the first record and read its sources only afterwards. Then I rebuilt its frequency pair from those sources, to run it next to mine as a control.

- `xin_rx.c` reads `XGETBV` with ECX=1 in a loop that has no FPU, SSE or AVX instruction (checked in the disassembly). It counts per millisecond how many reads show bit 2, AVX state in use.
- `burst_tx.c` sends a bit stream. For a 1 it runs AVX2 integer adds or OpenSSL SHA-512. For a 0 it sleeps, or it runs a scalar integer loop and stays runnable.
- `freq_rx.c` measures its own core's clock from a chain of dependent register adds, timed with the TSC. In the sleeping mode it runs 100 blocks of 4,000 adds, about 86 us, and then sleeps 0.9 or 4 ms.
- `hcall_bench.c` times three hypercalls from dom0 through privcmd: a version query, a query of an event channel's state and a scheduler yield. Each loop runs seven times, with one million calls per run (500,000 per thread with four threads).
- `avx_count.c` counts AVX2 blocks in 10 s. Two copies on one core show what lazy FPU switching saves.

I fixed the decoding rules (`src/decode.py`) before the runs. A covert run sends a 16-bit preamble and a 64-bit payload, the bits of 0x9E3779B97F4A7C15. The decoder finds the start, the threshold and the polarity from the preamble alone, then decodes the payload. A passive run has 20 windows of 200 ms, half of them active. A window counts as active when at least 1% of its reads show AVX state in use.

## Results

### Lazy FPU

Xen turns eager FPU on for this CPU because it doesn't know the model: it logs `Unrecognised CPU model 0xa7 - assuming vulnerable to LazyFPU` (`logs/b5-xen-dmesg-fpu.txt`). With eager FPU on (boots s0 and b5), 18 runs made 7,954,615,477 reads and none showed AVX state in use. With eager FPU forced off (boots b1 and b4), the receiver decoded this many of the 64 payload bits:

| Bit rate | Sender sleeps for a 0 | Sender stays runnable for a 0 |
|---|---|---|
| 20 bit/s (50 ms slots) | 64, 64 | 64, 64 |
| 50 bit/s (20 ms slots) | 61, 60 | 64 |
| 100 bit/s (10 ms slots) | 24, 55 | 64 |
| 200 bit/s (5 ms slots) | 38, 18 | 60, 62 |

The passive observer told AVX2 bursts from idle windows in 20 of 20 windows on both boots, and OpenSSL SHA-512 bursts in 20 of 20 on both, with no false positives. The guest's XCR0 was 0x2e7 in every run, which includes PKRU state (bit 9).

A sender that sleeps for a 0 gives the core back only while it sleeps. In a slot of 10 ms or less the receiver then often gets no read at all, so those runs fail. The first record's sender stays runnable in both slot types, like the right column.

Two qubes running AVX2 on one core finished 41.6 to 42.4 million blocks per 10 s trial with eager FPU on, and 41.6 to 41.7 million with it off. So lazy switching didn't make AVX work on a shared core faster.

### Frequency

Sender on pCPU 2 and receiver on pCPU 8, 5 bit/s, 64 payload bits per run. Pooled over the boots that ran each receiver (s0, b2 and b5 for the sleeping receiver, s0 and b2 for the other), without the turbo-off runs, the bits right out of 64 were:

| HWP request (`xenpm set-cpufreq-cppc`) | Receiver that sleeps between short reads | Receiver that keeps its core busy through 150 ms windows |
|---|---|---|
| default (EPP 128) | 63 or 64 in 18 runs | 59 to 64 in 4 runs |
| `performance` | 59 to 64 in 9 runs | 34 in 2 runs |
| `desired:35` | 25 to 33 in 8 runs, 42 in 1 | 28 and 29 |

Chance is 32 of 64. Per run, each cell below lists the decoded bits with the busy-minus-idle clock difference in MHz.

| Boot | HWP setting | Receiver that sleeps between short reads | Receiver that keeps its core busy through a 150 ms window (first record's) |
|---|---|---|---|
| s0 | stock (EPP 128) | 64 (+3463), 64 (+3483), 64 (+3452) | 63 (+315.5) |
| s0 | `performance` preset | 64 (+894), 64 (+376), 59 (+344) | 34 (+13.8) |
| s0 | `desired:35` | 30 (-3), 29 (-2), 32 (-0) | 28 (+7.9) |
| s0 | stock again | 64 (+3337), 64 (+3410), 63 (+3282) | 62 (+333.7) |
| b2 | stock (EPP 128), `hdc=no` | 64 (+3420), 64 (+3468), 64 (+3493) | 64 (+359.4) |
| b2 | `performance` preset, `hdc=no` | 64 (+1126), 64 (+613), 64 (+719) | 34 (+0.5) |
| b2 | `desired:35`, `hdc=no` | 26 (-2), 42 (+1), 28 (+1) | 29 (-6.4) |
| b2 | stock again, `hdc=no` | 64 (+3467), 64 (+3452), 63 (+3363) | 59 (+308.9) |
| b2 | turbo off (EPP 128), `hdc=no` | 64 (+2275), 62 (+2126), 64 (+2256) | not run |
| b5 | stock (EPP 128) | 64 (+3473), 64 (+3425), 64 (+3442) | not run |
| b5 | `performance` preset | 64 (+1039), 64 (+575), 64 (+678) | not run |
| b5 | `desired:35` | 29 (+2), 25 (+0), 33 (-1) | not run |
| b5 | stock again | 64 (+3369), 63 (+3193), 64 (+3405) | not run |

The `performance` preset sets minimum and maximum to the highest performance level (51) with EPP 0. Averaged per slot, the sleeping receiver's clock was 4.56 to 4.65 GHz with the sender busy and 1.09 to 1.36 GHz with it asleep under the stock settings. Under `performance` it was 4.63 to 4.73 GHz and 3.54 to 4.29 GHz. Under `desired:35` it was 3.43 to 3.45 GHz either way (`src/aligned.py`, which aligns the slots on the sender's start time). A receiver that never sleeps saw 4.65 GHz in every slot under the stock settings and under `performance`, and decoded 23 to 38 of 64 in nine runs, which is chance (`src/hwp_arms.sh`, boot s0). The HWP request read back the same as before after every change (`logs/*-para-*.txt`).

Three early runs used a receiver build whose filter for descheduled blocks dropped most blocks. They are the `s0-duty*` files in `logs/`, and I didn't count them.

### Cost

Fastest, median and slowest of seven runs per hypercall loop, 90 qrexec calls, five 1 GiB transfers over qrexec and three qube starts, under the stock HWP settings and again under the `performance` preset:

| Boot | HWP | `sched_yield` 1 thread, ns | `sched_yield` 4 threads, ns | `EVTCHNOP_status` 1 thread, ns | qrexec call, ms | 1 GiB over qrexec, MB/s | qube start, ms |
|---|---|---|---|---|---|---|---|
| s0 stock | stock | 2514.9 / 2520.2 / 2734.5 | 618.6 / 619.6 / 619.8 | 2287.2 / 2288.2 / 2314.9 | 137.0 / 159.4 / 323.0 | 1142 / 1166 / 1183 | 7055 / 7089 / 7192 |
| b5 stock | stock | 2485.1 / 2494.8 / 2502.5 | 627.7 / 629.0 / 629.3 | 2278.7 / 2283.1 / 2292.0 | 132.2 / 161.7 / 381.0 | 1053 / 1201 / 1230 | 6898 / 6982 / 7251 |
| b1 `eager-fpu=0` | stock | 2493.4 / 2496.3 / 2501.4 | 624.0 / 625.2 / 625.9 | 2283.7 / 2284.6 / 2287.1 | 133.7 / 163.9 / 353.7 | 1150 / 1208 / 1234 | 7011 / 7859 / 8147 |
| b3 `lock-harden` | stock | 2515.9 / 2522.7 / 2525.1 | 627.5 / 629.0 / 634.6 | 2289.5 / 2290.5 / 2295.9 | 135.3 / 163.3 / 384.9 | 1092 / 1147 / 1172 | 6878 / 7063 / 7173 |
| s0 stock | `performance` | 2511.1 / 2513.8 / 2518.8 | 615.0 / 616.2 / 617.4 | 2295.4 / 2297.3 / 2303.2 | 132.0 / 140.6 / 303.3 | 1184 / 1193 / 1202 | 6655 / 6707 / 6760 |
| b5 stock | `performance` | 2475.4 / 2495.6 / 2511.1 | 613.9 / 616.4 / 617.5 | 2280.6 / 2287.0 / 2289.7 | 127.1 / 136.6 / 299.7 | 1223 / 1233 / 1241 | 6407 / 6452 / 6498 |
| b1 `eager-fpu=0` | `performance` | 2488.5 / 2515.4 / 2524.8 | 625.5 / 626.4 / 638.3 | 2280.2 / 2284.3 / 2323.1 | 128.4 / 137.6 / 301.3 | 1209 / 1230 / 1257 | 6474 / 6524 / 6633 |
| b3 `lock-harden` | `performance` | 2510.3 / 2521.4 / 2527.7 | 631.4 / 633.7 / 636.2 | 2285.6 / 2293.3 / 2304.5 | 130.3 / 138.8 / 306.7 | 1193 / 1211 / 1219 | 6504 / 6582 / 6627 |

With lock hardening, the fastest one-thread `sched_yield` run took 2515.9 ns, against 2485.1 ns on the fresh stock boot b5, which is 30.8 ns (1.2%) more. The other stock boot, s0, took 2514.9 ns. It had been up 21 hours with an idle qube from another test running, while b1 to b5 were fresh boots with only the two test qubes. So these runs can't separate a cost of this size from differences between boots. The `performance` preset gives the same picture for one thread (2510.3 ns against 2475.4 on b5 and 2511.1 on s0). With four threads and the stock HWP settings, the fastest run with lock hardening fell between those of the two stock boots (627.5 ns against 618.6 and 627.7). Under `performance`, its fastest four-thread run was 2.7 to 2.9% slower than those of both stock boots (631.4 ns against 613.9 and 615.0). `tables.md` also has the event channel loop with four threads and the version query loop.

### CPU topology (CPUID leaf 0x1F)

I had no Intel hybrid CPU, so I measured nothing for this item. In both Xen 4.19.6 and 4.22.0, `detect_extended_topology()` reads only leaf 0xB, and no code under `xen/arch/x86` reads basic leaf 0x1F. The first record also showed that `xen-cpuid -p` lists no leaf between 0xd and 0x80000000 in a nested boot. That listing shows nothing about leaf 0x1F. Xen's CPUID policy holds basic leaves only up to 0xd (`CPUID_GUEST_NR_BASIC`), so it never lists one, whatever the CPU reports. I didn't boot Xen 4.22 on a nested multi-die topology, because the source answers the question and such a boot would show the same listing.

## Compared with the first measurements

The first column gives the results as first reported on 14 Dec, in the first record and the first version of our comment.

| First reported | Here | Verdict |
|---|---|---|
| Eager FPU forced off: 64 of 64 bits at 20 bit/s, 61 of 64 at 200 bit/s | 64 of 64 at 20 bit/s in four runs; 60 and 62 of 64 at 200 bit/s with a sender that stays runnable | confirmed |
| Passive AVX2 and SHA-512: 20 of 20 each, no false positives | 20 of 20 each on two boots, no false positives | confirmed |
| Signal also with PKRU in XCR0 (0x2e7) | XCR0 0x2e7 in every run; the source explains it (below) | confirmed |
| Eager FPU on: no AVX-in-use read in 674.9 million | none in 7,954,615,477 | confirmed |
| Eager FPU costs nothing measurable | no consistent difference in any cost test or the AVX test | confirmed |
| Stock HWP: +359 MHz, 64 of 64 at 5 bit/s (host A) | 62 and 63 of 64 with the first record's receiver, 63 to 64 in twelve runs with mine (host B, HDC on) | confirmed |
| `cpufreq=hwp:hdc=no` alone doesn't close it | 64 and 59 of 64 with the first record's receiver, 63 to 64 with mine | confirmed |
| `performance` brings it to chance | 34 of 64 with the first record's receiver, 59 to 64 of 64 in nine runs with mine | refuted as a way to close the channel |
| `desired:35` brings it to chance | 28 and 29 of 64 with the first record's receiver; 25 to 33 of 64 in eight runs and 42 in one with mine | confirmed for both receivers, one value tested |
| Lock hardening: `sched_yield` loop 1.2% slower (one thread) and 1.4% (four threads) | one thread: 1.2% slower than the fresh stock boot, as slow as the stock boot up 21 hours; four threads: between the two stock boots with the default request, 2.7 to 2.9% slower than both under `performance` | not separable from differences between boots, except four threads under `performance` |
| Lock hardening: qrexec and qube starts within run-to-run spread | qrexec ranges overlap the ranges of both stock boots; qube-start ranges overlap both with the default HWP request and fall between them under `performance` | no consistent change |
| Xen 4.19.6 doesn't read leaf 0x1F | the source of 4.19.6 and 4.22.0 | confirmed by source; the nested listing doesn't show it |

## What the Xen source says

R4.3.2 runs Xen 4.19.6 (qubes-vmm-xen `release4.3`, version 4.19.6, rel 7). The qubes-vmm-xen `main` branch, for the next release, builds Xen 4.22.0 since commit 735109b of 15 Oct 2026. I read 4.22.0 at the upstream tag `RELEASE-4.22.0`. Paths are under `xen/arch/x86/`.

| | Xen 4.19.6 | Xen 4.22.0 |
|---|---|---|
| Eager FPU by default | only on Intel family 6, except the Atom and Knights models listed (`spec_ctrl.c:964-1035`); family-6 models the list doesn't name, such as this Xeon and the 12th-gen hybrid Core models, get eager FPU | always, there is no lazy mode (`i387.c:175-187`, `domain.c:2136`) |
| AVX state at a switch with lazy FPU, guest has PKRU in XCR0 | not restored: only PKRU and BND state are (`i387.c:222-237`) | no lazy mode |
| `spec-ctrl=eager-fpu=` option | accepted | rejected as an invalid value |
| Lock hardening | compiled in, off by default (`spec_ctrl.c:68`) | the same (`spec_ctrl.c:67`) |
| HDC with HWP | on by default (`acpi/cpufreq/hwp.c:22`) | the same (`acpi/cpufreq/hwp.c:23`) |
| CPU topology | from leaf 0xB only (`cpu/common.c:660-717`) | the same (`cpu/common.c:667-724`) |

Xen marks a guest that puts PKRU in XCR0 as using non-lazy state (`xstate.c:978-979`). With lazy FPU, Xen then restores the full state only from a compacted save area (`xstate_all()`, `include/asm/xstate.h:125-135`). Guests never get one, because Xen uses the compacted format only for supervisor state. So the previous vCPU's AVX state stays in the registers for such a guest too. A `spec-ctrl=eager-fpu=1` default helps only R4.3, and Xen 4.22 rejects the option, so it belongs in the R4.3 build. The qubes-vmm-xen patch 1016 makes HWP the default on both branches. At start, Xen keeps the HWP request the firmware set, EPP 128 on this host.

## Not covered

- AMD hardware, where lazy FPU is the default on R4.3.2. The first record has nested boots with an AMD family 25 CPUID, which show only that the setting is off there.
- Intel hybrid CPUs (12th generation and later).
- Power use with the performance preset or a fixed desired level, and desired levels other than 35.
- Whether a qube can tell from its own clock when another, non-cooperating qube is busy. Every frequency run used a cooperating sender.
- The first record's shared-L3 run and its nested boots, which I didn't repeat. An L3 run between separate P-cores says nothing about E-cores that share an L2 cache, so it isn't a lower bound for them.

## Later re-check on Xen 4.19.6-9

On 17 December the lazy FPU test ran again on the current R4.3 build in a nested Qubes OS 4.3.2 dom0 with a spoofed AMD Zen 2 identity. Xen chose lazy switching by default there, and the receiving domain saw the other domain's AVX state in 47.1% of its reads. With `spec-ctrl=eager-fpu=1` it saw none. See the [runs, setup and limits](xen-4.19.6-9-nested/README.md).

## Reproduce

The scripts expect the probes in `/root/recheck` in dom0 and in `/home/user` in the two qubes.

```sh
# build (any Linux with gcc)
gcc -O2 -Wall -Wextra -Werror -static -mgeneral-regs-only -o xin_rx src/xin_rx.c
gcc -O2 -Wall -Wextra -Werror -o burst_tx src/burst_tx.c -ldl
gcc -O2 -Wall -Wextra -Werror -static -o freq_rx src/freq_rx.c
gcc -O2 -Wall -Wextra -Werror -static -o hcall_bench src/hcall_bench.c -lpthread
gcc -O2 -Wall -Wextra -Werror -static -o avx_count src/avx_count.c

# in dom0: create the two qubes and copy the probes into them
bash src/setup_qubes.sh
bash src/install_bins.sh freq_rx avx_count

# a boot with one extra Xen option, then reboot
bash src/oneshot.sh set b1 "spec-ctrl=eager-fpu=0"

# the sets run on each boot
bash src/xin_set.sh s0; bash src/hwp_arms.sh s0; bash src/duty_arms.sh s0; bash src/fhwp_arms.sh s0; bash src/cost_arms.sh s0
bash src/b1_set.sh b1    # eager FPU off: FPU set and cost set
bash src/b2_set.sh b2    # HDC off: frequency sets, turbo off, first record's pair
bash src/cost_arms.sh b3 # lock hardening
bash src/b4_set.sh b4    # eager FPU off again: FPU sets
bash src/b5_set.sh b5    # stock again: all sets

# rebuild the tables from the logs
python3 src/make_tables.py logs .
```

I built the first record's frequency pair from its two `hwp_*.c` sources with the flags its README gives. In the qubes they are `f_hwp_rx` and `f_hwp_tx`.

Models used: measurements, decoder, source reading and text by Claude Opus 5.5, with a source check by Claude Fable 5.2. The first record's measurements and its 150 ms receiver were by Gemini 4 Neon.

<!-- models: QubesOS/qubes-issues#11369 -->
## Models used for each step of QubesOS/qubes-issues#11369

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json) |
| verification | first version: unknown (attribution); figures in this body: re-check measurements and source reading by Claude Opus 5.5, first measurements by Gemini 4 Neon, source check by Claude Fable 5.2 (model line of the re-check README at 16daf53b) |
| review | earlier: Gemini 4 Neon and Claude Opus 5.5 (JQ-11369, attribution); this text: GPT 6.3 Astra (council rounds 1 to 3) |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py; writer.log model=claude-opus-5-5), cut-only edits by GPT 6.3 Astra (council rounds 2 and 3), fact sheet, plan and restorations by Claude Opus 5.5 (this lane; from round 3 on through the ai-gateway-anthropic route of the same model); the title stays as first written by Gemini 4 Neon (attribution) |
| kind judgement | unchanged [feat:mid]; kept by Claude Opus 5.5 in this lane with the reason in notes; no earlier kind-judge record (attribution has none) |
<!-- /models: QubesOS/qubes-issues#11369 -->
