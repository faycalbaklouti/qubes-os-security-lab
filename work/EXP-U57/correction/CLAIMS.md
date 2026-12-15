# Claims in comment.md (round 10) and their evidence

Every visible claim of `comment.md`, with the place that shows it. "Fold 1/2/3" are the three `<details>` blocks of the comment, which are verbatim output of the commands they show, run in the published proof folder (`folds.json`). `README` is `proof-for-publish/QubesOS__qubes-issues__11369-recheck/README.md` (the page PROOF_URL points to); `SR` is `source-review.md` in this lane dir. Counts were rechecked against the fold output on 15 Dec at about 06:00 UTC.

| # | Claim | Evidence |
|---|---|---|
| 1 | The channel stayed open with `cpufreq=hwp:hdc=no` and with the `performance` preset | Fold 1: `b2-dstock*` 64, 64, 64, 64, 64, 63; `*-dperf-*` 64, 64, 64 (b2), 64, 64, 64 (b5), 64, 64, 59 (s0) |
| 2 | With `desired:35` both receivers were near chance in all but one run | Fold 1: `*-ddes35-*` 26, 42, 28, 29, 25, 33, 30, 29, 32; `*-fdes35.rx` 29 and 28 |
| 3 | Two cooperating qubes on separate cores, 64-bit payload at 5 bits/s | Fold 1 summary (sender pCPU 2, receiver pCPU 8, 5 bits/s); `bps=5.00` in every `.rx` line; README "How the probes work" |
| 4 | Table row "firmware default": sleeping receiver 63 or 64 in 18 runs, busy receiver 59 to 64 in 4 runs | Fold 1: `*-dstock-*` and `*-dstock2-*` on s0, b5, b2 (18 runs, 63 to 64); `*-fstock.rx` and `*-fstock2.rx` 64, 63, 59, 62 |
| 5 | Row `performance`: 59 to 64 in 9 runs; busy receiver 34 in both runs | Fold 1: nine `*-dperf-*` lines; `b2-fperf.rx` and `s0-fperf.rx` 34/64 |
| 6 | Row `desired:35`: 25 to 33 in 8 runs, 42 in 1; busy receiver 28 and 29 | as claim 2 |
| 7 | The table pools s0 and b5 (stock command line) with b2 (`hdc=no`) | Fold 1 intro and run names; boot ids in each `RUN` line |
| 8 | On b2 with the default request the sleeping receiver got 63 or 64 in all six runs with turbo on | Fold 1: `b2-dstock-*` and `b2-dstock2-*` (the three `b2-dnoturbo-*` runs had turbo off) |
| 9 | Hardware and software: Xeon E-2386G, 6 cores, `xen-hypervisor-4.19.6-7.fc41`, Qubes OS 4.3.2, `smt=off`, KSM off in dom0 | README "Setup" table; every `logs/*.meta` (CPU model, `rpm -q`, Xen command line, `/sys/kernel/mm/ksm/run`) |
| 10 | Cross-qube tests between two PVH qubes | README "Setup" table, Qubes row ("two throwaway PVH qubes"); Fold 2 grep of the HVM support line |
| 11 | No test read memory contents or keys | `src/` (the probes read only `XGETBV(1)` in-use bits, TSC timing and clock counters); README "How the probes work" and its line 13 |
| 12 | Eager FPU is on by default on this CPU; none of 18 runs with it on showed AVX state in use | Fold 2: s0 (7 runs) and b5 (11 runs), every one `avx_reads=0/...`; `EAGER_FPU` in the HVM support line of s0 and b5; `logs/b5-xen-dmesg-fpu.txt` "Unrecognised CPU model 0xa7 - assuming vulnerable to LazyFPU" |
| 13 | With `spec-ctrl=eager-fpu=0` the observing qube told AVX2 and OpenSSL SHA-512 bursts from idle time in all 20 windows of each test | Fold 2: `b1-xin-passive-avx2`, `b1-xin-passive-sha512`, `b4-xin-passive-avx2`, `b4-xin-passive-sha512`, each `decoded=20/20 ... false_positives=0` |
| 14 | It saw activity, not register contents | `src/xin_rx.c`: `XGETBV` with ECX=1 returns the in-use bitmap only; README "How the probes work" |
| 15 | PKRU state was enabled in XCR0 in all 18 runs with eager FPU off | Fold 2: `18 xcr0=0x2e7` (b1 7 runs, b4 11 runs; bit 9 is PKRU) |
| 16 | Xen restores PKRU at a switch in that case, but not the AVX registers | SR: 4.19.6 `xstate.c:978-979` (`nonlazy_xstate_used` from XCR0), `i387.c:222-237`, `xstate.h:125-135` (`xstate_all()` needs a compacted area, which guests never get); README "What the Xen source says" |
| 17 | A cooperating sender passed 64 of 64 bits at 20 bits/s | Fold 2: `b1-xin-covert-50`, `b1-xin-covert-50-int`, `b4-xin-covert-50`, `b4-xin-covert-50-int`, each 64/64 (50 ms slots) |
| 18 | Turning eager FPU off gave no measurable gain (hypercall loops, qrexec calls, qube starts, AVX work on a shared core) | Fold 3: b1 against s0 and b5 in every metric (no b1 value better than both stock boots beyond their spread); `SHARE` lines (AVX2 blocks done in 10 s) b1 against s0 and b5 |
| 19 | Xen 4.19.6: eager FPU by default only on Intel family 6, apart from some Atom and Knights models, so lazy on AMD | SR: `spec_ctrl.c:964-1035` `should_use_eager_fpu()` (`:970-972` non-Intel and non-family-6 return false) |
| 20 | qubes-vmm-xen `main` builds Xen 4.22, which always uses eager FPU (70a6abd2cd) | SR: packaging `main` `9b0525d` (version 4.22.0, rel 1); upstream `70a6abd2cd17` "x86: Always use eager-fpu" in `RELEASE-4.22.0` |
| 21 | The Xen 4.22 parser rejects `spec-ctrl=eager-fpu=1` | SR: 4.22.0 `parse_spec_ctrl()` falls through to `rc = -EINVAL`, passed on by `parse_params()` (`xen/common/kernel.c:118-150`) |
| 22 | One thread, default HWP request: lock hardening 2515.9 ns per call at best, on a fresh boot; a fresh stock boot 2485.1 ns, so 30.8 ns (1.2%) slower | Fold 3: `b3-cost-hwpstock` `yield_1t` min 2515.9, `b5-cost-hwpstock` 2485.1 (2515.9/2485.1 = 1.012); b3 `dom0_uptime=88.79` and b5 `dom0_uptime=304.61` in `logs/b3-cost-hwpstock.meta` and `logs/b5-cost-hwpstock.meta` |
| 23 | The other stock boot took 2514.9 ns, after 21 hours of uptime with an idle qube from another test running; so these runs can't separate a cost of this size from differences between boots | Fold 3: `s0-cost-hwpstock` `yield_1t` min 2514.9; `logs/s0-cost-hwpstock.meta`: `dom0_uptime=78682.48` and `other-qube` in the `xl list` lines; README boot table ("stock, up 21 h") and cost paragraph; the two stock boots differ by 29.8 ns, as much as the 30.8 ns |
| 24 | Four threads, default HWP request: the fastest run with lock hardening fell between those of the two stock boots | Fold 3: `b3-cost-hwpstock` `yield_4t` min 627.5; stock 618.6 (s0) and 627.7 (b5) |
| 25 | Four threads under `performance`: the fastest run with lock hardening took 2.7 to 2.9% longer than the fastest run on either stock boot | Fold 3: `b3-cost-hwpperf` `yield_4t` min 631.4; stock 615.0 (s0) and 613.9 (b5): 631.4/615.0 = 1.027, 631.4/613.9 = 1.029 |
| 26 | Lock hardening: qrexec calls and qube starts didn't change measurably | Fold 3: `b3-*` qrexec `'true'` and qube start ranges overlap both stock boots under both HWP settings |
| 27 | Xen 4.19.6 and 4.22: `detect_extended_topology()` reads leaf 0xB, not 0x1F | SR: 4.19.6 `common.c:660-717`, 4.22.0 `common.c:667-724`; no `cpuid_count(0x1f, ...)` under `xen/arch/x86` |
| 28 | Untested: other `desired` values, power use, AMD, Intel hybrid CPUs | scope statements; SUMMARY.md "Needs hardware we don't have" |
| 29 | Fold 1: the -f runs were on s0 and b2 only | Fold 1 grep output lists `s0-f*.rx` and `b2-f*.rx` only |
| 30 | Fold 1: stock, perf, des35, stock2 in that order on each boot | `date_utc` in each run's log: s0 03:20 to 03:23 (-d) and 03:34 to 03:35 (-f); b2 03:53 to 03:56 (-d), 03:57 (dnoturbo), 03:57 to 03:58 (-f); b5 04:25 to 04:28 |
| 31 | Fold 1: b2 had three turbo-off runs, which the table leaves out | Fold 1: `b2-dnoturbo-d2`, `-d9a`, `-d9b` (64, 62, 64 of 64) |
| 32 | Fold 3: boot s0 had been up 21 hours with an idle qube from another test running; the other boots were fresh | `dom0_uptime` in the cost logs: s0 78682 s, b1 156 s, b3 89 s, b5 305 s; `xl list` in the s0 logs shows other-qube, the other boots only the two test qubes |
