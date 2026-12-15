## Boots

| Boot | Extra Xen option | boot_id | KSM (dom0 `ksm/run`) |
|---|---|---|---|
| s0 | stock | `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d` | 0 |
| b1 | `spec-ctrl=eager-fpu=0` | `874d3696-9835-4111-a2a2-15ed3cb0a91c` | 0 |
| b2 | `cpufreq=hwp:verbose,hdc=no` | `d3c6fe00-50cf-403b-9d6d-c32d3dd54cfd` | 0 |
| b3 | `spec-ctrl=lock-harden` | `26c1e968-e3bf-45f7-9703-1489a1144768` | 0 |
| b4 | `spec-ctrl=eager-fpu=0` | `4e216aac-a548-4b51-9dc3-d2a27c063fc5` | 0 |
| b5 | stock | `7824a2b8-eb42-41a8-83e8-a7c58072aefd` | 0 |

## Lazy FPU: receiver and sender on one core

| Boot | Run | Reads with AVX state in use | Decoded |
|---|---|---|---|
| s0 | covert-10 | 0 of 345,882,098 | no signal |
| s0 | covert-20 | 0 of 424,242,361 | no signal |
| s0 | covert-5 | 0 of 264,474,363 | no signal |
| s0 | covert-50 | 0 of 624,698,520 | no signal |
| s0 | covert-50-int | 0 of 566,057,394 | no signal |
| s0 | passive-avx2 | 0 of 566,287,780 | no signal |
| s0 | passive-sha512 | 0 of 566,062,376 | no signal |
| b1 | covert-10 | 12,550,313 of 346,021,883 | 24/64 |
| b1 | covert-20 | 36,595,635 of 423,581,101 | 61/64 |
| b1 | covert-5 | 2,975,140 of 264,319,942 | 38/64 |
| b1 | covert-50 | 99,606,219 of 622,836,612 | 64/64 |
| b1 | covert-50-int | 105,796,097 of 566,459,271 | 64/64 |
| b1 | passive-avx2 | 90,286,183 of 565,965,011 | 20/20 (false positives 0) |
| b1 | passive-sha512 | 88,519,063 of 566,372,768 | 20/20 (false positives 0) |
| b4 | covert-10 | 14,687,266 of 348,578,161 | 55/64 |
| b4 | covert-10-int | 21,089,136 of 335,489,772 | 64/64 |
| b4 | covert-20 | 37,733,651 of 423,270,962 | 60/64 |
| b4 | covert-20-int | 42,264,374 of 392,619,912 | 64/64 |
| b4 | covert-5 | 2,692,848 of 264,248,060 | 18/64 |
| b4 | covert-5-int | 10,475,441 of 258,121,792 | 60/64 |
| b4 | covert-5-int-b | 10,240,696 of 258,097,997 | 62/64 |
| b4 | covert-50 | 100,291,388 of 622,662,492 | 64/64 |
| b4 | covert-50-int | 105,244,847 of 566,485,479 | 64/64 |
| b4 | passive-avx2 | 91,252,676 of 566,558,039 | 20/20 (false positives 0) |
| b4 | passive-sha512 | 87,679,965 of 566,320,728 | 20/20 (false positives 0) |
| b5 | covert-10 | 0 of 346,940,725 | no signal |
| b5 | covert-10-int | 0 of 335,247,390 | no signal |
| b5 | covert-20 | 0 of 423,422,554 | no signal |
| b5 | covert-20-int | 0 of 392,813,476 | no signal |
| b5 | covert-5 | 0 of 264,494,518 | no signal |
| b5 | covert-5-int | 0 of 258,128,743 | no signal |
| b5 | covert-5-int-b | 0 of 258,078,035 | no signal |
| b5 | covert-50 | 0 of 623,230,693 | no signal |
| b5 | covert-50-int | 0 of 564,266,118 | no signal |
| b5 | passive-avx2 | 0 of 562,956,934 | no signal |
| b5 | passive-sha512 | 0 of 567,331,399 | no signal |

## Frequency: sender and receiver on separate cores (5 bit/s, 64-bit payload)

| Boot | HWP setting | Receiver that sleeps between short reads: decoded (busy minus idle clock, MHz) | Receiver that averages 150 ms windows |
|---|---|---|---|
| s0 | stock (EPP 128) | 64/64 (+3463), 64/64 (+3483), 64/64 (+3452) | 63/64 (+315.5) |
| s0 | `performance` preset | 64/64 (+894), 64/64 (+376), 59/64 (+344) | 34/64 (+13.8) |
| s0 | `desired:35` | 30/64 (-3), 29/64 (-2), 32/64 (-0) | 28/64 (+7.9) |
| s0 | stock again | 64/64 (+3337), 64/64 (+3410), 63/64 (+3282) | 62/64 (+333.7) |
| b2 | stock (EPP 128) | 64/64 (+3420), 64/64 (+3468), 64/64 (+3493) | 64/64 (+359.4) |
| b2 | `performance` preset | 64/64 (+1126), 64/64 (+613), 64/64 (+719) | 34/64 (+0.5) |
| b2 | `desired:35` | 26/64 (-2), 42/64 (+1), 28/64 (+1) | 29/64 (-6.4) |
| b2 | stock again | 64/64 (+3467), 64/64 (+3452), 63/64 (+3363) | 59/64 (+308.9) |
| b2 | turbo off (EPP 128) | 64/64 (+2275), 62/64 (+2126), 64/64 (+2256) | not run |
| b5 | stock (EPP 128) | 64/64 (+3473), 64/64 (+3425), 64/64 (+3442) | not run |
| b5 | `performance` preset | 64/64 (+1039), 64/64 (+575), 64/64 (+678) | not run |
| b5 | `desired:35` | 29/64 (+2), 25/64 (+0), 33/64 (-1) | not run |
| b5 | stock again | 64/64 (+3369), 63/64 (+3193), 64/64 (+3405) | not run |

## Cost (seven runs per hypercall loop: fastest / median / slowest)

| Boot | HWP | `sched_yield` 1 thread, ns | `sched_yield` 4 threads, ns | `EVTCHNOP_status` 1 thread, ns | `EVTCHNOP_status` 4 threads, ns | `XENVER_version`, ns | qrexec call, ms (90) | 1 GiB over qrexec, MB/s (5) | qube start, ms (3) |
|---|---|---|---|---|---|---|---|---|---|
| s0 | stock | 2514.9 / 2520.2 / 2734.5 | 618.6 / 619.6 / 619.8 | 2287.2 / 2288.2 / 2314.9 | 587.4 / 588.2 / 593.1 | 2255.4 / 2261.9 / 2371.5 | 137.0 / 159.4 / 323.0 | 1142 / 1166 / 1183 | 7055 / 7089 / 7192 |
| s0 | `performance` | 2511.1 / 2513.8 / 2518.8 | 615.0 / 616.2 / 617.4 | 2295.4 / 2297.3 / 2303.2 | 584.0 / 585.8 / 586.7 | 2240.5 / 2250.6 / 2258.3 | 132.0 / 140.6 / 303.3 | 1184 / 1193 / 1202 | 6655 / 6707 / 6760 |
| b1 | stock | 2493.4 / 2496.3 / 2501.4 | 624.0 / 625.2 / 625.9 | 2283.7 / 2284.6 / 2287.1 | 589.2 / 589.9 / 592.8 | 2239.7 / 2246.6 / 3493.0 | 133.7 / 163.9 / 353.7 | 1150 / 1208 / 1234 | 7011 / 7859 / 8147 |
| b1 | `performance` | 2488.5 / 2515.4 / 2524.8 | 625.5 / 626.4 / 638.3 | 2280.2 / 2284.3 / 2323.1 | 588.2 / 589.4 / 595.1 | 2234.2 / 2238.3 / 2299.0 | 128.4 / 137.6 / 301.3 | 1209 / 1230 / 1257 | 6474 / 6524 / 6633 |
| b3 | stock | 2515.9 / 2522.7 / 2525.1 | 627.5 / 629.0 / 634.6 | 2289.5 / 2290.5 / 2295.9 | 585.4 / 586.3 / 588.8 | 2235.9 / 2236.8 / 2240.0 | 135.3 / 163.3 / 384.9 | 1092 / 1147 / 1172 | 6878 / 7063 / 7173 |
| b3 | `performance` | 2510.3 / 2521.4 / 2527.7 | 631.4 / 633.7 / 636.2 | 2285.6 / 2293.3 / 2304.5 | 591.5 / 592.2 / 593.8 | 2229.7 / 2236.0 / 2254.4 | 130.3 / 138.8 / 306.7 | 1193 / 1211 / 1219 | 6504 / 6582 / 6627 |
| b5 | stock | 2485.1 / 2494.8 / 2502.5 | 627.7 / 629.0 / 629.3 | 2278.7 / 2283.1 / 2292.0 | 589.5 / 591.3 / 591.6 | 2234.2 / 2236.2 / 3250.3 | 132.2 / 161.7 / 381.0 | 1053 / 1201 / 1230 | 6898 / 6982 / 7251 |
| b5 | `performance` | 2475.4 / 2495.6 / 2511.1 | 613.9 / 616.4 / 617.5 | 2280.6 / 2287.0 / 2289.7 | 583.9 / 584.4 / 585.4 | 2236.3 / 2240.7 / 2250.1 | 127.1 / 136.6 / 299.7 | 1223 / 1233 / 1241 | 6407 / 6452 / 6498 |

| Boot | Two qubes running AVX2 on one core for 10 s: blocks done, per trial |
|---|---|
| s0 | 42,227,618, 41,656,833, 41,648,028 |
| b1 | 41,650,509, 41,618,999, 41,663,786 |
| b3 | 42,359,270, 41,648,047, 41,634,305 |
| b5 | 42,424,953, 41,683,639, 41,677,869 |
