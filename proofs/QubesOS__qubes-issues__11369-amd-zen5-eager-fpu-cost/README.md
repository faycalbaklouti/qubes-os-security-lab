# Cost of `spec-ctrl=eager-fpu=1` for qubes on a real AMD Zen 5 CPU

Two qube loads ran faster with eager FPU switching than with Xen's lazy default on a bare-metal AMD Ryzen 7 9700X. For every other load the 95% interval of the difference includes zero. Eager switching is the option that removes the [lazy FPU signal](../QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu/README.md) on AMD. The [review of 16 and 17 December](../../docs/audits/xen-cpu-mitigations-review-2026-12-16.md) listed its cost as unmeasured on AMD, where the Qubes OS default would change. The runs compare boots of the same Qubes OS 4.3.2 host with Xen 4.19.6-9, with and without the option, and the numbers are given without a conclusion beyond them.

## Results

| Workload | Governor | Unit | Lazy boots | Eager boots | Eager minus lazy, 95% interval between boots |
|---|---|---|---|---|---|
| qube-to-qube qrexec ping-pong, both vCPUs on one pCPU, mean round trip | ondemand | us | 119.9, 121.1, 121.0 | 117.2, 117.5 | -3.32 (-2.75%), -4.79 to -1.85 |
| same, 99th percentile of the 20,000 round trips of a run | ondemand | us | 137.7, 148.3, 139.3 | 134.6, 136.0 | -6.52 (-4.60%), -19.95 to 6.91 |
| qube-to-qube qrexec ping-pong, unpinned, mean round trip | ondemand | us | 79.17, 79.53, 79.05 | 79.00, 79.01 | -0.248 (-0.31%), -0.861 to 0.365 |
| ping-pong on one pCPU, mean round trip | performance | us | 119.6, 120.5, 120.9 | 117.2, 117.2 | -3.12 (-2.59%), -4.77 to -1.47 |
| ping-pong unpinned, mean round trip | performance | us | 79.57, 79.79, 79.94 | 79.49, 79.41 | -0.32 (-0.40%), -0.731 to 0.0918 |
| qrexec call from dom0 (`qvm-run -p qube true`) | ondemand | ms | 138.4, 136.0, 136.0 | 137.7, 137.2 | 0.619 (+0.45%), -2.48 to 3.72 |
| 1 GiB from a qube to dom0 over qrexec | ondemand | MB/s | 1,037, 1,022, 1,043 | 1,042, 1,034 | 4.06 (+0.39%), -19.64 to 27.77 |
| qube start (`qvm-start`, PVH) | ondemand | ms | 6,104, 6,147, 6,166 | 6,104, 6,137 | -18.61 (-0.30%), -98.27 to 61.05 |
| dom0 `SCHEDOP_yield` hypercall, 1 thread | ondemand | ns | 1,367, 1,372, 1,380 | 1,381, 1,370 | 2.84 (+0.21%), -24.68 to 30.35 |
| dom0 `EVTCHNOP_status` hypercall, 1 thread | ondemand | ns | 1,227, 1,230, 1,240 | 1,240, 1,233 | 4.12 (+0.33%), -13.63 to 21.86 |
| AVX2 loop alone on its pCPU, blocks in 10 s | ondemand | M | 27.00, 26.99, 26.91 | 27.02, 26.99 | 0.0367 (+0.14%), -0.0648 to 0.138 |
| AVX-512 loop alone on its pCPU, blocks in 10 s | ondemand | M | 26.74, 27.01, 26.94 | 27.04, 27.01 | 0.13 (+0.48%), -0.202 to 0.463 |
| two AVX2 loops sharing one pCPU, blocks of both in 10 s | ondemand | M | 26.76, 26.45, 26.33 | 26.61, 26.62 | 0.103 (+0.39%), -0.452 to 0.659 |
| two AVX-512 loops sharing one pCPU, blocks of both in 10 s | ondemand | M | 26.66, 26.64, 26.55 | 26.84, 26.80 | 0.202 (+0.76%), 0.0835 to 0.321 |
| two AVX-512 loops sharing one pCPU, blocks of both in 10 s | performance | M | 26.63, 26.62, 26.56 | 26.80, 26.79 | 0.193 (+0.73%), 0.106 to 0.28 |
| AVX-512 loop next to a qube that sleeps 20 us in a loop, blocks in 10 s | ondemand | M | 26.64, 26.60, 26.50 | 26.63, 26.59 | 0.0301 (+0.11%), -0.134 to 0.194 |
| same, wakeups of the sleeping qube in 10 s | ondemand | k | 2.36, 2.48, 2.47 | 2.45, 2.48 | 0.0286 (+1.17%), -0.111 to 0.169 |
| AVX-512 loop next to a qube that sleeps 20 us in a loop, blocks in 10 s | performance | M | 26.90, 26.90, 26.79 | 26.94, 26.91 | 0.0594 (+0.22%), -0.088 to 0.207 |
| same, wakeups of the sleeping qube in 10 s | performance | k | 1.07, 1.07, 1.07 | 1.07, 1.08 | 0.00367 (+0.34%), -0.0202 to 0.0275 |

In two loads the interval between boots excludes zero: the ping-pong between two qubes on one CPU, under both governors, and two AVX-512 loops sharing one CPU, under both governors. In both, the eager boots were the faster ones. For every other load the interval includes zero. [cost-table.md](cost-table.md) also gives the narrower interval over all runs pooled, and [cost.json](cost.json) the spread of every boot.

Each boot ran the same set once: first the dom0 and qrexec loads of the [16 December re-check](../QubesOS__qubes-issues__11369-recheck/README.md), then the qube-to-qube and FPU loads below. The interval treats each boot as one measurement: a Welch interval over the three lazy and the two eager boot means. So it includes the differences between boots of the same setting, which the re-check found as large as 1% on its Xeon.

## The workloads

| Workload | What runs | Repetitions per boot |
|---|---|---|
| qube-to-qube ping-pong | one byte back and forth between two qubes over a qrexec service (`qrexec-client-vm` to a service that runs `cat`), 2,000 round trips of warm-up, then 20,000 timed; once with both vCPUs pinned to one physical CPU, once unpinned | 10 runs each |
| qrexec call from dom0 | `qvm-run -p qube true` | 90 calls |
| bulk qrexec | 1 GiB from a qube to dom0 | 5 transfers |
| qube start | `qvm-start` of a PVH qube | 3 starts |
| dom0 hypercalls | `SCHEDOP_yield` and `EVTCHNOP_status` from dom0 through privcmd, one million calls per run | 7 runs |
| AVX2 or AVX-512 alone | a loop of 1,024 integer adds per block on 256-bit or 512-bit registers, counting blocks in 10 s, in one qube on its own physical CPU | 5 runs each |
| two AVX loops on one CPU | the same loop in both qubes at once, both pinned to one physical CPU, so every switch between them moves vector state | 5 runs each |
| AVX-512 next to a waking qube | the AVX-512 loop in one qube and, on the same physical CPU, a qube that sleeps 20 us in a loop and counts its wakeups | 5 runs |

The qube-to-qube and FPU loads also ran under the `performance` cpufreq governor, which keeps the CPU at its highest P-state, to remove frequency changes from the comparison. On this host Xen uses the powernow driver and the `ondemand` governor with two P-states, 3.0 and 3.8 GHz. The script set the governor back after each set and checked it on every CPU.

## Setup

| Part | Details |
|---|---|
| Host | a rented bare-metal server: AMD Ryzen 7 9700X (Zen 5), microcode `0x0b40403b`, `smt=off`, 8 CPUs |
| Xen | `xen-hypervisor-4.19.6-9.fc41`, build-id `893686539984cf2275dd415f89754cb2c87dede0`; the Qubes OS default command line, plus `spec-ctrl=eager-fpu=1` on the eager boots, set as a one-time GRUB entry |
| dom0 and VM kernel | `6.18.66-2.qubes.fc41` |
| Qubes | two throwaway PVH qubes from `fedora-44-xfce`, 1 vCPU, 800 MiB, no net qube |
| Memory merging | KSM, which merges identical memory pages and changes timing, was off in dom0 on every boot (`/sys/kernel/mm/ksm/run` was 0) |
| Other load | none: dom0 and the two test qubes only |

| Boot | Xen option | boot_id | Notes |
|---|---|---|---|
| lazy | none | `c7005865-6c32-4b5a-98f1-3b6940a6eca7` | dom0 up about 70 minutes before the set |
| eager | `spec-ctrl=eager-fpu=1` | `1eae1072-7fc0-4785-804e-4432ec2bd13b` | |
| lazy | none | `f8bc13c0-12d5-43bc-93db-9deede44d493` | |
| lazy | none | `7fec2931-e651-448c-bda7-bcfb985ae35b` | after the host reset itself (see the [USB qube record](../QubesOS__qubes-issues__amd-zen5-xhci-usb-qube/README.md)) |
| eager | `spec-ctrl=eager-fpu=1` | `906edb3a-c51c-49d9-82bd-4c6122346434` | |

Each `*-boot.txt` in [logs/](logs/) records the command line, the boot_id, the boot summary of Xen and the GRUB state at the start of the set. The second to fifth boots ran the set within a few minutes of booting.

## Not measured

- Qubes with more than one vCPU, and loads with many qubes at once.
- Power use.
- Other AMD generations. The cost of eager switching depends on how often a switch moves vector state, so it can differ there.

## Reproduce

In dom0, with the scripts and binaries of [src/](src/) in one directory (shown as `<lab>` in them) and the two qubes from `setup_qubes.sh`, run the set on each boot. Boot E1 and the other eager boots once with `spec-ctrl=eager-fpu=1` (`oneshot.sh set E1 "spec-ctrl=eager-fpu=1"` and a reboot):

```sh
bash boot_set.sh L0
bash boot_set.sh E1
python3 cost_stats.py logs L0,L1,L2 E1,E2 > cost.json
python3 cost_table.py cost.json
```

## Independent check

The check on 18 December 2026 found that the statistics script uses a series to approximate the Student t quantile. Where the degrees of freedom are smallest, about 1.1 for the 99th percentile of the unpinned ping-pong, the exact interval is up to 9% wider. Exact quantiles didn't change which of the 37 intervals between boots in [cost.json](cost.json) include zero.

Under ondemand, the fifth run of the load next to the waking qube had 7,285 to 7,909 wakeups, against 1,039 to 1,273 in the first four runs. Its AVX-512 loop counted 1.2 to 1.5 M fewer blocks. This happened on every lazy and eager boot, favouring neither setting. It explains why the pooled intervals of that load are much wider than its intervals between boots.

## Files

- [cost.json](cost.json): every metric per boot, with mean, standard deviation, 95% interval, minimum, median and maximum, and both comparisons.
- [cost-table.md](cost-table.md): the table above with the interval over all runs pooled.
- [logs/](logs/): the raw output of every run.
- [src/](src/): the scripts, the probe sources and the statistics scripts as run.
- [host-changes.txt](host-changes.txt): every change made to the host for this work, with the boot_id of each boot.

Models used: the test setup, all runs, the statistics scripts and this text by Claude Opus 5.5, the independent check by Gemini 4 Neon, and the note on that check by Claude Opus 5.5.

Written with AI assistance: Claude Opus 5.5 ran the measurements on the host and wrote this page, and every number above is in the logs and in cost.json.
