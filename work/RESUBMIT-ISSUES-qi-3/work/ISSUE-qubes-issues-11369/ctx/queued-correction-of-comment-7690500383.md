The cross-core frequency channel stayed open on an Intel Xeon E-2386G with the boot option that turns HDC off, and with the HWP performance preset. A receiver that sleeps between short reads still decoded the bits under both `cpufreq=hwp:hdc=no` and `xenpm set-cpufreq-cppc performance`. In each run a sender qube sent a 64-bit payload at 5 bits/s to a receiver qube. The two qubes cooperated across separate cores, so this is a covert channel. Bits decoded out of 64 in each run, for two receiver designs:

| HWP request | Receiver that sleeps between short reads | Receiver that keeps its core busy through a 150 ms window per bit |
|---|---|---|
| firmware default (EPP 128) | 63 or 64 in 18 runs | 59 to 64 in 4 runs |
| `performance` preset | 59 to 64 in 9 runs | 34 in both runs |
| `desired:35` | 25 to 33 in 8 runs, 42 in 1 | 28 and 29 |

With `xenpm set-cpufreq-cppc desired:35`, both receivers were near chance (32 of 64 bits) in all but one run. The table pools the boots with the stock Xen command line and the boot with `cpufreq=hwp:hdc=no`. On that boot, with the default HWP request, the sleeping receiver decoded 63 or 64 bits in all six runs with turbo on. The busy receiver alone would have suggested that `performance` closes the channel. I didn't test other `desired` values or measure power use.

I ran these tests on one bare-metal Xeon E-2386G (Rocket Lake, 6 cores) with `xen-hypervisor-4.19.6-7.fc41` from Qubes OS 4.3.2, `smt=off` and KSM off in dom0. The cross-qube tests ran between two PVH test qubes. None of the tests read memory contents or keys.

Eager FPU is on by default on this CPU, and none of 18 runs with it on showed AVX state in use. With `spec-ctrl=eager-fpu=0`, a qube on the same core detected AVX activity in the other qube without its cooperation. The observing qube distinguished both AVX2 and OpenSSL SHA-512 bursts from idle time in all 20 windows of each test. It saw activity, not register contents. PKRU state was enabled in XCR0 in all 18 runs with eager FPU off, so the signal isn't limited to qubes without PKRU. Xen restores PKRU at a switch in that case, but not the AVX registers. A cooperating sender passed 64 of 64 bits at 20 bits/s. Turning eager FPU off gave no measurable gain in hypercall loops, qrexec calls, qube starts or AVX work on a shared core.

Xen 4.19.6 turns eager FPU on by default only on Intel family 6 CPUs, apart from some Atom and Knights models, so R4.3 switches the FPU lazily on AMD. qubes-vmm-xen `main` builds Xen 4.22, which always uses eager FPU ([70a6abd2cd](https://xenbits.xen.org/gitweb/?p=xen.git;a=commit;h=70a6abd2cd17f11b8de29ca5782233e430e97d9a)). The Xen 4.22 parser rejects `spec-ctrl=eager-fpu=1`, so adding that option would only make sense for R4.3. I don't have an AMD machine, so I couldn't measure the lazy-FPU signal or the cost of eager FPU on AMD.

In a one-thread dom0 `sched_yield` loop with the default HWP request, lock hardening (`spec-ctrl=lock-harden`) took 2515.9 ns per call at best, on a fresh boot. A fresh stock boot took 2485.1 ns, so lock hardening was 30.8 ns (1.2%) slower. But the other stock boot took 2514.9 ns, after 21 hours of uptime with an idle qube from another test running. So these runs can't separate a cost of this size from differences between boots. With four threads and the default HWP request, the fastest run with lock hardening fell between those of the two stock boots. Under `performance` with four threads, the fastest run with lock hardening took 2.7 to 2.9% longer than the fastest run on either stock boot. qrexec calls and qube starts didn't change measurably.

I didn't test an Intel hybrid CPU, so there's no measurement for the E-core item. In Xen 4.19.6 and 4.22, `detect_extended_topology()` reads leaf 0xB, not 0x1F.

[The measurement record](PROOF_URL) has every log, the probe sources and the tables.

<details><summary>Frequency channel: decoded bits per run (sender on pCPU 2, receiver on pCPU 8, 5 bits/s)</summary>

The -d runs used the receiver that sleeps between short reads. The -f runs used the receiver that keeps its core busy through a 150 ms window per bit, on s0 and b2 only. Boots s0 and b5 had the stock Xen command line, and b2 ran with `cpufreq=hwp:verbose,hdc=no`. Xen logs the HDC state as a debug message, which the log level on b2 left out. The measurement record says how I checked the option. In the run names, stock is the default HWP request, perf the performance preset, des35 desired:35 and stock2 the default request again, in that order on each boot. On b2 the sleeping receiver also ran three times with turbo off (dnoturbo), which the table leaves out.

```text
$ python3 src/decode.py --lines $(ls logs/*-d{stock,perf,des35,stock2}-d*.meta logs/b2-dnoturbo-d*.meta | sed 's/[.]meta$//')
RUN b2-ddes35-d2 boot=d3c6fe00 decoded=26/64 busy_minus_idle_mhz=-2
RUN b2-ddes35-d9a boot=d3c6fe00 decoded=42/64 busy_minus_idle_mhz=+1
RUN b2-ddes35-d9b boot=d3c6fe00 decoded=28/64 busy_minus_idle_mhz=+1
RUN b2-dnoturbo-d2 boot=d3c6fe00 decoded=64/64 busy_minus_idle_mhz=+2275
RUN b2-dnoturbo-d9a boot=d3c6fe00 decoded=62/64 busy_minus_idle_mhz=+2126
RUN b2-dnoturbo-d9b boot=d3c6fe00 decoded=64/64 busy_minus_idle_mhz=+2256
RUN b2-dperf-d2 boot=d3c6fe00 decoded=64/64 busy_minus_idle_mhz=+1126
RUN b2-dperf-d9a boot=d3c6fe00 decoded=64/64 busy_minus_idle_mhz=+613
RUN b2-dperf-d9b boot=d3c6fe00 decoded=64/64 busy_minus_idle_mhz=+719
RUN b2-dstock2-d2 boot=d3c6fe00 decoded=64/64 busy_minus_idle_mhz=+3467
RUN b2-dstock2-d9a boot=d3c6fe00 decoded=64/64 busy_minus_idle_mhz=+3452
RUN b2-dstock2-d9b boot=d3c6fe00 decoded=63/64 busy_minus_idle_mhz=+3363
RUN b2-dstock-d2 boot=d3c6fe00 decoded=64/64 busy_minus_idle_mhz=+3420
RUN b2-dstock-d9a boot=d3c6fe00 decoded=64/64 busy_minus_idle_mhz=+3468
RUN b2-dstock-d9b boot=d3c6fe00 decoded=64/64 busy_minus_idle_mhz=+3493
RUN b5-ddes35-d2 boot=7824a2b8 decoded=29/64 busy_minus_idle_mhz=+2
RUN b5-ddes35-d9a boot=7824a2b8 decoded=25/64 busy_minus_idle_mhz=+0
RUN b5-ddes35-d9b boot=7824a2b8 decoded=33/64 busy_minus_idle_mhz=-1
RUN b5-dperf-d2 boot=7824a2b8 decoded=64/64 busy_minus_idle_mhz=+1039
RUN b5-dperf-d9a boot=7824a2b8 decoded=64/64 busy_minus_idle_mhz=+575
RUN b5-dperf-d9b boot=7824a2b8 decoded=64/64 busy_minus_idle_mhz=+678
RUN b5-dstock2-d2 boot=7824a2b8 decoded=64/64 busy_minus_idle_mhz=+3369
RUN b5-dstock2-d9a boot=7824a2b8 decoded=63/64 busy_minus_idle_mhz=+3193
RUN b5-dstock2-d9b boot=7824a2b8 decoded=64/64 busy_minus_idle_mhz=+3405
RUN b5-dstock-d2 boot=7824a2b8 decoded=64/64 busy_minus_idle_mhz=+3473
RUN b5-dstock-d9a boot=7824a2b8 decoded=64/64 busy_minus_idle_mhz=+3425
RUN b5-dstock-d9b boot=7824a2b8 decoded=64/64 busy_minus_idle_mhz=+3442
RUN s0-ddes35-d2 boot=3b9fd373 decoded=30/64 busy_minus_idle_mhz=-3
RUN s0-ddes35-d9a boot=3b9fd373 decoded=29/64 busy_minus_idle_mhz=-2
RUN s0-ddes35-d9b boot=3b9fd373 decoded=32/64 busy_minus_idle_mhz=-0
RUN s0-dperf-d2 boot=3b9fd373 decoded=64/64 busy_minus_idle_mhz=+894
RUN s0-dperf-d9a boot=3b9fd373 decoded=64/64 busy_minus_idle_mhz=+376
RUN s0-dperf-d9b boot=3b9fd373 decoded=59/64 busy_minus_idle_mhz=+344
RUN s0-dstock2-d2 boot=3b9fd373 decoded=64/64 busy_minus_idle_mhz=+3337
RUN s0-dstock2-d9a boot=3b9fd373 decoded=64/64 busy_minus_idle_mhz=+3410
RUN s0-dstock2-d9b boot=3b9fd373 decoded=63/64 busy_minus_idle_mhz=+3282
RUN s0-dstock-d2 boot=3b9fd373 decoded=64/64 busy_minus_idle_mhz=+3463
RUN s0-dstock-d9a boot=3b9fd373 decoded=64/64 busy_minus_idle_mhz=+3483
RUN s0-dstock-d9b boot=3b9fd373 decoded=64/64 busy_minus_idle_mhz=+3452
$ grep -H -o 'payload_correct=[0-9]*/64 .* delta_mhz=[-0-9.]*' logs/*-f{stock,perf,des35,stock2}.rx
logs/b2-fstock.rx:payload_correct=64/64 acc=100.00% bps=5.00 delta_mhz=359.43
logs/s0-fstock.rx:payload_correct=63/64 acc=98.44% bps=5.00 delta_mhz=315.47
logs/b2-fperf.rx:payload_correct=34/64 acc=53.12% bps=5.00 delta_mhz=0.50
logs/s0-fperf.rx:payload_correct=34/64 acc=53.12% bps=5.00 delta_mhz=13.79
logs/b2-fdes35.rx:payload_correct=29/64 acc=45.31% bps=5.00 delta_mhz=-6.43
logs/s0-fdes35.rx:payload_correct=28/64 acc=43.75% bps=5.00 delta_mhz=7.94
logs/b2-fstock2.rx:payload_correct=59/64 acc=92.19% bps=5.00 delta_mhz=308.87
logs/s0-fstock2.rx:payload_correct=62/64 acc=96.88% bps=5.00 delta_mhz=333.74
$ grep -H -m2 -E 'configured limits|desired' logs/s0-duty-para-{before,performance,desired35,restored}.txt
logs/s0-duty-para-before.txt:  configured limits  : min [1] max [255] energy perf [128]
logs/s0-duty-para-before.txt:                     : desired [0 hw autonomous]
logs/s0-duty-para-performance.txt:  configured limits  : min [51] max [51] energy perf [0]
logs/s0-duty-para-performance.txt:                     : desired [0 hw autonomous]
logs/s0-duty-para-desired35.txt:  configured limits  : min [1] max [255] energy perf [128]
logs/s0-duty-para-desired35.txt:                     : desired [35]
logs/s0-duty-para-restored.txt:  configured limits  : min [1] max [255] energy perf [128]
logs/s0-duty-para-restored.txt:                     : desired [0 hw autonomous]
```

</details>

<details><summary>Lazy FPU: decoded bits and reads with AVX state in use, per run (both qubes on pCPU 4)</summary>

Boots s0 and b5 were stock, and b1 and b4 ran with `spec-ctrl=eager-fpu=0`. A covert-N run sends a 16-bit preamble and 64 bits in N ms slots. The -int runs keep the sender runnable for a 0. The passive runs have 20 windows of 200 ms. The test qubes were PVH, which Xen lists under HVM.

```text
$ python3 src/decode.py --lines $(ls logs/{s0,b1,b4,b5}-xin-*.meta | sed 's/[.]meta$//')
RUN b1-xin-covert-10 boot=874d3696 decoded=24/64 avx_reads=12550313/346021883
RUN b1-xin-covert-20 boot=874d3696 decoded=61/64 avx_reads=36595635/423581101
RUN b1-xin-covert-50-int boot=874d3696 decoded=64/64 avx_reads=105796097/566459271
RUN b1-xin-covert-50 boot=874d3696 decoded=64/64 avx_reads=99606219/622836612
RUN b1-xin-covert-5 boot=874d3696 decoded=38/64 avx_reads=2975140/264319942
RUN b1-xin-passive-avx2 boot=874d3696 decoded=20/20 avx_reads=90286183/565965011 false_positives=0
RUN b1-xin-passive-sha512 boot=874d3696 decoded=20/20 avx_reads=88519063/566372768 false_positives=0
RUN b4-xin-covert-10-int boot=4e216aac decoded=64/64 avx_reads=21089136/335489772
RUN b4-xin-covert-10 boot=4e216aac decoded=55/64 avx_reads=14687266/348578161
RUN b4-xin-covert-20-int boot=4e216aac decoded=64/64 avx_reads=42264374/392619912
RUN b4-xin-covert-20 boot=4e216aac decoded=60/64 avx_reads=37733651/423270962
RUN b4-xin-covert-50-int boot=4e216aac decoded=64/64 avx_reads=105244847/566485479
RUN b4-xin-covert-50 boot=4e216aac decoded=64/64 avx_reads=100291388/622662492
RUN b4-xin-covert-5-int-b boot=4e216aac decoded=62/64 avx_reads=10240696/258097997
RUN b4-xin-covert-5-int boot=4e216aac decoded=60/64 avx_reads=10475441/258121792
RUN b4-xin-covert-5 boot=4e216aac decoded=18/64 avx_reads=2692848/264248060
RUN b4-xin-passive-avx2 boot=4e216aac decoded=20/20 avx_reads=91252676/566558039 false_positives=0
RUN b4-xin-passive-sha512 boot=4e216aac decoded=20/20 avx_reads=87679965/566320728 false_positives=0
RUN b5-xin-covert-10-int boot=7824a2b8 decoded=no-signal avx_reads=0/335247390
RUN b5-xin-covert-10 boot=7824a2b8 decoded=no-signal avx_reads=0/346940725
RUN b5-xin-covert-20-int boot=7824a2b8 decoded=no-signal avx_reads=0/392813476
RUN b5-xin-covert-20 boot=7824a2b8 decoded=no-signal avx_reads=0/423422554
RUN b5-xin-covert-50-int boot=7824a2b8 decoded=no-signal avx_reads=0/564266118
RUN b5-xin-covert-50 boot=7824a2b8 decoded=no-signal avx_reads=0/623230693
RUN b5-xin-covert-5-int-b boot=7824a2b8 decoded=no-signal avx_reads=0/258078035
RUN b5-xin-covert-5-int boot=7824a2b8 decoded=no-signal avx_reads=0/258128743
RUN b5-xin-covert-5 boot=7824a2b8 decoded=no-signal avx_reads=0/264494518
RUN b5-xin-passive-avx2 boot=7824a2b8 decoded=no-signal avx_reads=0/562956934 false_positives=0
RUN b5-xin-passive-sha512 boot=7824a2b8 decoded=no-signal avx_reads=0/567331399 false_positives=0
RUN s0-xin-covert-10 boot=3b9fd373 decoded=no-signal avx_reads=0/345882098
RUN s0-xin-covert-20 boot=3b9fd373 decoded=no-signal avx_reads=0/424242361
RUN s0-xin-covert-50-int boot=3b9fd373 decoded=no-signal avx_reads=0/566057394
RUN s0-xin-covert-50 boot=3b9fd373 decoded=no-signal avx_reads=0/624698520
RUN s0-xin-covert-5 boot=3b9fd373 decoded=no-signal avx_reads=0/264474363
RUN s0-xin-passive-avx2 boot=3b9fd373 decoded=no-signal avx_reads=0/566287780 false_positives=0
RUN s0-xin-passive-sha512 boot=3b9fd373 decoded=no-signal avx_reads=0/566062376 false_positives=0
$ grep -H -o 'Support for HVM VMs: .*' logs/{s0,b1,b4,b5}-xin-covert-50.meta
logs/s0-xin-covert-50.meta:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
logs/b1-xin-covert-50.meta:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
logs/b4-xin-covert-50.meta:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB BHB-entry
logs/b5-xin-covert-50.meta:Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU BHB-entry
$ grep -h -o 'xcr0=0x[0-9a-f]*' logs/{b1,b4}-xin-*.rx | sort | uniq -c
     18 xcr0=0x2e7
```

</details>

<details><summary>Cost: dom0 hypercall loops (per call), qrexec calls and 1 GiB transfers, qube starts, and AVX work on a shared core</summary>

Boots s0 and b5 were stock, b1 ran with `spec-ctrl=eager-fpu=0` and b3 with `spec-ctrl=lock-harden`. Boot s0 had been up 21 hours with an idle qube from another test running, and the other boots were fresh. Each boot ran the set with the default HWP request and again under the performance preset. In the SHARE lines two qubes ran AVX2 on one core for 10 s.

```text
$ python3 src/cost_summary.py logs/{s0,b5,b1,b3}-cost-hwp{stock,perf}.overhead | grep -E '^==|yield|qrexec|qube start'
== s0-cost-hwpstock.overhead
  hcall yield_1t   ns/call: min 2514.9 / median 2520.2 / max 2734.5 ns (mean 2564.6, sd 83.8, n=7)
  hcall yield_4t   ns/call: min 618.6 / median 619.6 / max 619.8 ns (mean 619.4, sd 0.5, n=7)
  qrexec 'true' ms: min 137.0 / median 159.4 / max 323.0 ms (mean 162.9, sd 20.7, n=90)
  qrexec 1 GiB MB/s: min 1142.3 / median 1165.8 / max 1182.5 MB/s (mean 1162.1, sd 19.0, n=5)
  qube start ms: min 7055.0 / median 7089.0 / max 7192.0 ms (mean 7112.0, sd 71.3, n=3)
== s0-cost-hwpperf.overhead
  hcall yield_1t   ns/call: min 2511.1 / median 2513.8 / max 2518.8 ns (mean 2514.4, sd 2.5, n=7)
  hcall yield_4t   ns/call: min 615.0 / median 616.2 / max 617.4 ns (mean 616.3, sd 0.9, n=7)
  qrexec 'true' ms: min 132.0 / median 140.6 / max 303.3 ms (mean 142.1, sd 17.4, n=90)
  qrexec 1 GiB MB/s: min 1183.8 / median 1193.0 / max 1202.4 MB/s (mean 1193.1, sd 6.8, n=5)
  qube start ms: min 6655.0 / median 6707.0 / max 6760.0 ms (mean 6707.3, sd 52.5, n=3)
== b5-cost-hwpstock.overhead
  hcall yield_1t   ns/call: min 2485.1 / median 2494.8 / max 2502.5 ns (mean 2494.8, sd 5.6, n=7)
  hcall yield_4t   ns/call: min 627.7 / median 629.0 / max 629.3 ns (mean 628.8, sd 0.6, n=7)
  qrexec 'true' ms: min 132.2 / median 161.7 / max 381.0 ms (mean 194.3, sd 61.4, n=90)
  qrexec 1 GiB MB/s: min 1052.7 / median 1201.1 / max 1229.9 MB/s (mean 1175.6, sd 70.3, n=5)
  qube start ms: min 6898.0 / median 6982.0 / max 7251.0 ms (mean 7043.7, sd 184.4, n=3)
== b5-cost-hwpperf.overhead
  hcall yield_1t   ns/call: min 2475.4 / median 2495.6 / max 2511.1 ns (mean 2495.2, sd 11.3, n=7)
  hcall yield_4t   ns/call: min 613.9 / median 616.4 / max 617.5 ns (mean 616.0, sd 1.2, n=7)
  qrexec 'true' ms: min 127.1 / median 136.6 / max 299.7 ms (mean 137.9, sd 17.5, n=90)
  qrexec 1 GiB MB/s: min 1222.9 / median 1232.8 / max 1241.3 MB/s (mean 1233.7, sd 7.4, n=5)
  qube start ms: min 6407.0 / median 6452.0 / max 6498.0 ms (mean 6452.3, sd 45.5, n=3)
== b1-cost-hwpstock.overhead
  hcall yield_1t   ns/call: min 2493.4 / median 2496.3 / max 2501.4 ns (mean 2496.4, sd 2.8, n=7)
  hcall yield_4t   ns/call: min 624.0 / median 625.2 / max 625.9 ns (mean 625.1, sd 0.7, n=7)
  qrexec 'true' ms: min 133.7 / median 163.9 / max 353.7 ms (mean 186.0, sd 52.5, n=90)
  qrexec 1 GiB MB/s: min 1149.6 / median 1207.8 / max 1234.2 MB/s (mean 1203.4, sd 32.2, n=5)
  qube start ms: min 7011.0 / median 7859.0 / max 8147.0 ms (mean 7672.3, sd 590.6, n=3)
== b1-cost-hwpperf.overhead
  hcall yield_1t   ns/call: min 2488.5 / median 2515.4 / max 2524.8 ns (mean 2511.8, sd 12.0, n=7)
  hcall yield_4t   ns/call: min 625.5 / median 626.4 / max 638.3 ns (mean 629.9, sd 5.3, n=7)
  qrexec 'true' ms: min 128.4 / median 137.6 / max 301.3 ms (mean 139.2, sd 17.6, n=90)
  qrexec 1 GiB MB/s: min 1209.2 / median 1229.9 / max 1257.3 MB/s (mean 1233.3, sd 18.7, n=5)
  qube start ms: min 6474.0 / median 6524.0 / max 6633.0 ms (mean 6543.7, sd 81.3, n=3)
== b3-cost-hwpstock.overhead
  hcall yield_1t   ns/call: min 2515.9 / median 2522.7 / max 2525.1 ns (mean 2522.3, sd 3.0, n=7)
  hcall yield_4t   ns/call: min 627.5 / median 629.0 / max 634.6 ns (mean 629.5, sd 2.4, n=7)
  qrexec 'true' ms: min 135.3 / median 163.3 / max 384.9 ms (mean 186.0, sd 52.7, n=90)
  qrexec 1 GiB MB/s: min 1092.3 / median 1147.2 / max 1172.2 MB/s (mean 1137.9, sd 31.0, n=5)
  qube start ms: min 6878.0 / median 7063.0 / max 7173.0 ms (mean 7038.0, sd 149.1, n=3)
== b3-cost-hwpperf.overhead
  hcall yield_1t   ns/call: min 2510.3 / median 2521.4 / max 2527.7 ns (mean 2521.6, sd 5.8, n=7)
  hcall yield_4t   ns/call: min 631.4 / median 633.7 / max 636.2 ns (mean 633.7, sd 1.6, n=7)
  qrexec 'true' ms: min 130.3 / median 138.8 / max 306.7 ms (mean 140.4, sd 18.0, n=90)
  qrexec 1 GiB MB/s: min 1193.0 / median 1210.5 / max 1218.8 MB/s (mean 1206.8, sd 10.3, n=5)
  qube start ms: min 6504.0 / median 6582.0 / max 6627.0 ms (mean 6571.0, sd 62.2, n=3)
$ grep -H -o 'Other: .*' logs/{s0,b5,b1,b3}-cost-hwpstock.meta
logs/s0-cost-hwpstock.meta:Other: IBPB-ctxt VERW BRANCH_HARDEN
logs/b5-cost-hwpstock.meta:Other: IBPB-ctxt VERW BRANCH_HARDEN
logs/b1-cost-hwpstock.meta:Other: IBPB-ctxt VERW BRANCH_HARDEN
logs/b3-cost-hwpstock.meta:Other: IBPB-ctxt VERW BRANCH_HARDEN LOCK_HARDEN
$ grep -H 'SHARE' logs/{s0,b5,b1,b3}-share.share
logs/s0-share.share:SHARE trial=1 a=blocks=20848293 b=blocks=21379325
logs/s0-share.share:SHARE trial=2 a=blocks=20828865 b=blocks=20827968
logs/s0-share.share:SHARE trial=3 a=blocks=20826455 b=blocks=20821573
logs/b5-share.share:SHARE trial=1 a=blocks=20869460 b=blocks=21555493
logs/b5-share.share:SHARE trial=2 a=blocks=20841537 b=blocks=20842102
logs/b5-share.share:SHARE trial=3 a=blocks=20844018 b=blocks=20833851
logs/b1-share.share:SHARE trial=1 a=blocks=20412921 b=blocks=21237588
logs/b1-share.share:SHARE trial=2 a=blocks=20808771 b=blocks=20810228
logs/b1-share.share:SHARE trial=3 a=blocks=20864321 b=blocks=20799465
logs/b3-share.share:SHARE trial=1 a=blocks=20843838 b=blocks=21515432
logs/b3-share.share:SHARE trial=2 a=blocks=20826520 b=blocks=20821527
logs/b3-share.share:SHARE trial=3 a=blocks=20822527 b=blocks=20811778
```

</details>

Written with AI assistance (measurements, source reading and text by Claude Opus 5.5, 150 ms receiver by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).
