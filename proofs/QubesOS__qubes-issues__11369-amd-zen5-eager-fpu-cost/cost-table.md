| Workload | Governor | Unit | Lazy boots: mean per boot | Eager boots: mean per boot | Eager minus lazy, boot means, 95% interval | Eager minus lazy, all runs pooled, 95% interval |
|---|---|---|---|---|---|---|
| qube-to-qube qrexec ping-pong, both vCPUs on one pCPU, mean round trip | ondemand | us | 119.9, 121.1, 121.0 | 117.2, 117.5 | -3.32 (-2.75%), -4.79 to -1.85 | -3.32 (-2.75%), -3.73 to -2.92 |
| same, 99th percentile of the 20,000 round trips of a run | ondemand | us | 137.7, 148.3, 139.3 | 134.6, 136.0 | -6.52 (-4.60%), -19.95 to 6.91 | -6.52 (-4.60%), -8.61 to -4.43 |
| qube-to-qube qrexec ping-pong, unpinned, mean round trip | ondemand | us | 79.17, 79.53, 79.05 | 79.00, 79.01 | -0.248 (-0.31%), -0.861 to 0.365 | -0.248 (-0.31%), -0.549 to 0.0539 |
| ping-pong on one pCPU, mean round trip | performance | us | 119.6, 120.5, 120.9 | 117.2, 117.2 | -3.12 (-2.59%), -4.77 to -1.47 | -3.12 (-2.59%), -3.37 to -2.87 |
| ping-pong unpinned, mean round trip | performance | us | 79.57, 79.79, 79.94 | 79.49, 79.41 | -0.32 (-0.40%), -0.731 to 0.0918 | -0.32 (-0.40%), -0.692 to 0.0529 |
| qrexec call from dom0 (`qvm-run -p qube true`) | ondemand | ms | 138.4, 136.0, 136.0 | 137.7, 137.2 | 0.619 (+0.45%), -2.48 to 3.72 | 0.619 (+0.45%), -2.88 to 4.11 |
| 1 GiB from a qube to dom0 over qrexec | ondemand | MB/s | 1,037, 1,022, 1,043 | 1,042, 1,034 | 4.06 (+0.39%), -19.64 to 27.77 | 4.06 (+0.39%), -9.69 to 17.81 |
| qube start (`qvm-start`, PVH) | ondemand | ms | 6,104, 6,147, 6,166 | 6,104, 6,137 | -18.61 (-0.30%), -98.27 to 61.05 | -18.61 (-0.30%), -69.14 to 31.92 |
| dom0 `SCHEDOP_yield` hypercall, 1 thread | ondemand | ns | 1,367, 1,372, 1,380 | 1,381, 1,370 | 2.84 (+0.21%), -24.68 to 30.35 | 2.84 (+0.21%), -1.35 to 7.02 |
| dom0 `EVTCHNOP_status` hypercall, 1 thread | ondemand | ns | 1,227, 1,230, 1,240 | 1,240, 1,233 | 4.12 (+0.33%), -13.63 to 21.86 | 4.12 (+0.33%), 0.493 to 7.74 |
| AVX2 loop alone on its pCPU, blocks in 10 s | ondemand | M | 27.00, 26.99, 26.91 | 27.02, 26.99 | 0.0367 (+0.14%), -0.0648 to 0.138 | 0.0367 (+0.14%), -0.0165 to 0.0899 |
| AVX-512 loop alone on its pCPU, blocks in 10 s | ondemand | M | 26.74, 27.01, 26.94 | 27.04, 27.01 | 0.13 (+0.48%), -0.202 to 0.463 | 0.13 (+0.48%), -0.0689 to 0.329 |
| two AVX2 loops sharing one pCPU, blocks of both in 10 s | ondemand | M | 26.76, 26.45, 26.33 | 26.61, 26.62 | 0.103 (+0.39%), -0.452 to 0.659 | 0.103 (+0.39%), -0.478 to 0.684 |
| two AVX-512 loops sharing one pCPU, blocks of both in 10 s | ondemand | M | 26.66, 26.64, 26.55 | 26.84, 26.80 | 0.202 (+0.76%), 0.0835 to 0.321 | 0.202 (+0.76%), 0.148 to 0.256 |
| two AVX-512 loops sharing one pCPU, blocks of both in 10 s | performance | M | 26.63, 26.62, 26.56 | 26.80, 26.79 | 0.193 (+0.73%), 0.106 to 0.28 | 0.193 (+0.73%), 0.164 to 0.222 |
| AVX-512 loop next to a qube that sleeps 20 us in a loop, blocks in 10 s | ondemand | M | 26.64, 26.60, 26.50 | 26.63, 26.59 | 0.0301 (+0.11%), -0.134 to 0.194 | 0.0301 (+0.11%), -0.476 to 0.536 |
| same, wakeups of the sleeping qube in 10 s | ondemand | k | 2.36, 2.48, 2.47 | 2.45, 2.48 | 0.0286 (+1.17%), -0.111 to 0.169 | 0.0286 (+1.17%), -2.35 to 2.41 |
| AVX-512 loop next to a qube that sleeps 20 us in a loop, blocks in 10 s | performance | M | 26.90, 26.90, 26.79 | 26.94, 26.91 | 0.0594 (+0.22%), -0.088 to 0.207 | 0.0594 (+0.22%), 0.0158 to 0.103 |
| same, wakeups of the sleeping qube in 10 s | performance | k | 1.07, 1.07, 1.07 | 1.07, 1.08 | 0.00367 (+0.34%), -0.0202 to 0.0275 | 0.00367 (+0.34%), -0.0343 to 0.0416 |
