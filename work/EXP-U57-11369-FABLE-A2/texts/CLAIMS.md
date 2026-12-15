# Claims in comment.md and reply.md, and where each is shown

"Fold F", "Fold L" and "Fold C" are the comment's three `<details>` blocks (frequency, lazy FPU, lock-hardening cost). Each is the verbatim output of the commands it shows, run in the publish folder with `tools/folds.py` (C locale). "README" is the publish folder's README.md, the page PROOF_URL points to. "Source" is Xen at tag RELEASE-4.19.6 or RELEASE-4.22.0. "sources.md" holds the external quotes (Qubes OS Data leaks page, Wikipedia).

## comment.md (replaces comment 7690500383)

| # | Claim | Shown by |
|---|---|---|
| 1 | Two cooperating qubes on separate cores can still pass data through clock changes with `cpufreq=hwp:hdc=no` and with `performance`, on this Xeon | Fold F: boot b2 (`hdc=no`) b2-dstock 64, 64, 64, b2-dstock2 64, 64, 63, b2-dperf 64, 64, 64; *-dperf on all boots 59 to 64 in 9 runs; README frequency section |
| 3 | Table, default row: 63 or 64 in 18 runs; 59 to 64 in 4 runs | Fold F: 18 lines *-dstock-*, *-dstock2-* on s0, b2, b5; b2-fstock 64, s0-fstock 63, b2-fstock2 59, s0-fstock2 62 |
| 4 | Table, `performance` row: 59 to 64 in 9 runs; 34 in 2 runs | Fold F: nine *-dperf-* lines; b2-fperf 34, s0-fperf 34 |
| 5 | Table, `desired:35` row: 25 to 33 in 8 runs, 42 in 1; 28 and 29 | Fold F: ddes35 26, 42, 28, 29, 25, 33, 30, 29, 32; fdes35 29 and 28 |
| 6 | Each row pools the stock boots (two for the sleeping receiver, one for the busy one) and one boot with `cpufreq=hwp:hdc=no`, which made no consistent difference | Fold F legend and run names (s0, b5 stock; b2 `hdc=no`): the `-d` runs ran on s0, b5 and b2, the `-f` runs on s0 and b2 only. Sleeping receiver: b2 64, 64, 64, 64, 64, 63 (default), 64, 64, 64 (`performance`), 26, 42, 28 (`desired:35`) against s0 and b5 64 or 63, 59 to 64, 25 to 33. Busy receiver: b2 64 and 59 against s0 63 and 62 (default), 34 and 34, 29 and 28. No direction holds across rows: b2 is higher in some and lower in others (busy receiver, default: 64 and 59 against 63 and 62), and its one clear outlier is the `desired:35` run at 42 |
| 7 | Only a fixed `desired:35` kept both receivers from decoding the payload; chance is 32 of 64 | rows 3 to 5 |
| 8 | No other fixed level tried, no power measurement | README "Not covered" |
| 9 | The Qubes OS documentation says Qubes OS can't prevent cooperative covert channels like this one | README "How the probes work" (a cooperating sender and receiver); sources.md: "Qubes cannot prevent ... leaking data via cooperative covert channels" |
| 10 | Not tested: whether a qube can tell from its own clock when another, non-cooperating qube is busy | README "Not covered" |
| 11 | Setup: bare-metal Xeon E-2386G, `smt=off`, Qubes OS 4.3.2, `xen-hypervisor-4.19.6-7.fc41`, KSM off in dom0, two throwaway PVH qubes | README Setup and boot tables; every logs/*.meta |
| 12 | The probes read no memory contents or keys | README "How the probes work": `xin_rx.c` reads only the XINUSE bitmap, `freq_rx.c` only its own timing |
| 13 | With lazy FPU switching a qube can see when another qube on the same physical core uses AVX registers, not what they hold | Fold L passive lines (b1, b4); README "How the probes work" (XGETBV with ECX=1 returns the in-use bitmap) |
| 14 | Xen switches eagerly by default on this CPU; turned off with `spec-ctrl=eager-fpu=0` | Fold L: EAGER_FPU in the HVM support line on s0 and b5, absent on b1 and b4; README "Lazy FPU" (`Unrecognised CPU model 0xa7 - assuming vulnerable to LazyFPU`) |
| 15 | An observing qube classified all 20 windows of each run correctly as busy or idle, for AVX2 loops and for OpenSSL SHA-512 | Fold L: four lines decoded=20/20 false_positives=0; legend: 20 windows of 200 ms, half with work |
| 16 | PKRU state didn't stop the signal: the observing qube had it enabled in its XCR0 in all 18 runs with lazy switching | Fold L: 18 xcr0=0x2e7 in the receiver logs of b1 and b4, the 4 passive and 14 covert runs (bit 9 is PKRU) |
| 17 | Two cooperating qubes: 64 of 64 bits at 20 bit/s in four runs; at 200 bit/s 60 and 62 of 64 with a sender that stays busy for a 0 bit, 38 and 18 with one that sleeps | Fold L covert lines: b1-xin-covert-50, -50-int and b4-xin-covert-50, -50-int all 64/64; b4-xin-covert-5-int 60/64, -5-int-b 62/64; b1-xin-covert-5 38/64, b4-xin-covert-5 18/64; legend for `-int`; README FPU table |
| 18 | Eager on: no read showed AVX state in use, out of 7.95 billion in 18 runs | Fold L: "18 runs: 0 of 7954615477" |
| 19 | Turning eager switching off saved no measurable time | Fold C: b1 rows against s0 and b5 (hypercall loops, qrexec, qube starts) and the SHARE lines; README cost table |
| 20 | Xen 4.19.6 in R4.3 switches lazily by default on AMD, Intel outside family 6, some Atom and Knights models; no AMD machine | Source `should_use_eager_fpu()`; README "What the Xen source says" and "Not covered" |
| 21 | qubes-vmm-xen `main` builds Xen 4.22, which has no lazy mode and rejects `spec-ctrl=eager-fpu=1` | qubes-vmm-xen `main` 9b0525d `version` 4.22.0; upstream 70a6abd2cd17 "x86: Always use eager-fpu"; README source table |
| 22 | Lock hardening measured for cost only, comparing the fastest of seven hypercall-loop runs per boot | Fold C summary and cost_summary lines (n=7 per loop); README cost section |
| 23 | Default HWP, one thread: 1.2% longer with lock hardening than on a fresh stock boot | Fold C: b3 hwpstock yield_1t min 2515.9 against b5 2485.1 (1.012); b3 and b5 dom0_uptime 88.79 s and 304.61 s |
| 24 | A second stock boot was as slow, after 21 hours of uptime with an idle qube from another test; so the runs can't separate a cost of that size from differences between boots | Fold C: s0 yield_1t min 2514.9, dom0_uptime 78682.48 s; README boot table and cost paragraph (other-qube in the s0 logs) |
| 25 | Four threads: the fastest lock-hardened run between the two stock boots with the default request; 2.7 to 2.9% longer than both under `performance` | Fold C: b3 hwpstock yield_4t min 627.5 against s0 618.6 and b5 627.7; b3 hwpperf 631.4 against s0 615.0 and b5 613.9 (1.027, 1.029) |
| 25a | The boot with `spec-ctrl=eager-fpu=0` and no lock hardening was also 1.7 to 1.9% slower than both stock boots in that four-thread `performance` test | Fold C: b1 hwpperf yield_4t min 625.5 against s0 615.0 and b5 613.9 (1.017, 1.019); b1's Other line has no LOCK_HARDEN |
| 26 | No consistent change in qrexec calls or qube start times | Fold C: b3 qrexec 'true' ranges overlap s0 and b5 under both HWP requests; qube starts overlap both stock boots with the default request and fall between them under `performance` |
| 27 | No Intel hybrid CPU for the E-core item | README "Not covered" |

## reply.md (new comment answering @ryrona2)

| # | Claim | Shown by |
|---|---|---|
| 1 | No test for the laptop yet | comment claim 27; no command in the record reads leaf 0x1F or the L2 sharing (README "CPU topology") |
| 2 | I corrected my comment above. `performance` doesn't close the clock channel. With the default HWP request, the lock-hardening cost given before can't be separated from differences between boots | comment claims 1, 23 to 25, against the original comment ("closes it", "+1.2%", "+1.4%", measured with the default request: "default HWP `EPP=128` caused clock dips in 3 of 5 clean-stock runs"). The 2.7 to 2.9% of comment claim 25 is under `performance`, outside that cost |
| 3 | I'd wall off CPU features that qubes share when they're risky for side channels, for the same reason Qubes OS keeps `smt=off` by default | an opinion, stated as one: the account owner's framing (user-steer.md: "It basically just comes to complete the rationale behind keeping smt=off by default. It makes sense to me"); the issue body's proposal |
| 6 | The Qubes OS documentation says Qubes OS can't prevent all leaks between qubes (now the paragraph's first sentence; the stance of claim 3 follows with "So") | sources.md: cooperative covert channels "Qubes cannot prevent"; "neither ... guaranteed to protect against leaks of types 1 and 2" |
| 4 | Microcode updates are the better fix for CPU bugs, but this issue asks whether Xen can limit what qubes learn from the CPU resources they share | the account owner's framing (user-steer.md: "even though microcode fixes are preferable for actual issues"); the issue body's proposal (Xen settings and CPU pools); a judgement, not a measurement. It makes no claim about whether a CPU defect is involved |
| 5 | My comment above describes two such leaks: the load on one core changes the clock of another core, tested only between two cooperating qubes; lazy FPU switching in Xen lets a qube see whether the qube before it used AVX registers | comment claims 1 and 13; README "How the probes work" and "What the Xen source says" |
| 5a | I tested only qubes under Xen, not processes on a regular operating system | README setup: every run is between two qubes on Qubes OS 4.3.2 (Xen 4.19.6); no run on another system |
| 7 | Eager is the default on the tested Xeon, so lazy switching was turned on for the test | comment claim 14 |
| 8 | Two cooperating qubes on one core: 64 of 64 bits at 20 bit/s in four runs; 60 and 62 of 64 at 200 bit/s with a sender that stayed busy during each 0 bit | comment claim 17 |
| 9 | A qube could also tell when another qube on that core was running AVX2 or OpenSSL SHA-512 work and when it was idle | comment claims 13 and 15 (the passive runs) |
| 10 | Eager switching removed the FPU signal, at no measurable cost on that Xeon | comment claims 18 and 19 |
| 11 | Xen 4.19.6 in R4.3 also switches eagerly by default on 12th-gen hybrid Intel Core CPUs; Xen 4.22, on the development branch, has no lazy mode; so the FPU item is about R4.3 on AMD and some other CPUs | README source table ("family-6 models the list doesn't name, such as this Xeon and the 12th-gen hybrid Core models, get eager FPU"); comment claims 20 and 21 |
| 12 | The E-cores in your laptop share an L2 cache within each cluster; `smt=off` doesn't stop two qubes from running on one cluster at the same time, so that shared cache is probably another risk area | issue body ("all 4 E-cores per shared-L2 cluster", "`smt=off` keeps all 4 E-cores per shared-L2 cluster in the default Credit2 pool"); README "Not covered"; marked as an inference. No independent page could be fetched on 15 Dec (sources.md) |
| 13 | Some newer chips have E-cores but no Hyper-Threading at all: Lunar Lake and Arrow Lake outside its U series. On those, `smt=off` has nothing to turn off | sources.md (Wikipedia, both linked in the text): SMT removed from the Lion Cove P-cores of Lunar Lake and Arrow Lake; "Arrow Lake-U ... still supports HyperThreading while the rest of the Arrow Lake product line does not" |
| 14 | Your laptop has E-cores ("The E-cores in your laptop") | @ryrona2's comment: a 12th-gen Intel laptop "with performance and efficiency cores"; issue body (12th to 15th gen hybrid CPUs) |
| 15 | Nothing measured on E-cores yet | comment claim 27 |
