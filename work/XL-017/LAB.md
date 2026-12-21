# XL-017 lab results: X44-0122-04

LAB X44-0122-04: reproduced

## Summary

`X44-0122-04` (`xen/arch/x86/mm/p2m-pod.c:679-682`, non-preemptible `p2m_pod_set_cache_target(p2m, p2m->pod.entry_count, 0)` inside `decrease_reservation()`) reproduced on both target Xen trees:

- **r44 (Xen 4.22.0, `xenlab` on `aws`, release `debug=n` and debug `debug=y`):** reproduced 3/3 at 4 GiB PVH (`100.330–100.900 ms` guest hypercall time, `100.456–101.002 ms` co-pinned vCPU scheduling blackout on pCPU 2, `1,047,552` pages freed in one 4 KiB call with `rdi_out=0x1` and zero continuations), plus 1/1 at 4 GiB HVM with QEMU device model (`101.318 ms` / `101.576 ms`, `1,045,504` pages freed), plus linearity sweep from 256 MiB to 4 GiB (`~25.0 ms/GiB`) and verbatim `xentrace`/`xenalyze` trace on `xen44 debug` confirming zero scheduling or preemption events between `TRC_MEM_DECREASE_RESERVATION` and `sched_switch` (`56,475.933 us` uninterrupted run for 2 GiB against a `1000.0 us` timeslice).
- **r43 (bare-metal KSM-free Qubes OS 4.3.2 `perf2bm`, `xen-hypervisor-4.19.6-9.fc41`, exact r43 rel 9 match, Intel Xeon E-2386G @ 3.50 GHz):** reproduced cleanly across 256 MiB to 24 GiB (`~21–23 ms/GiB`, `80–88 ns/page`), including 3/3 at 4 GiB (`91.947–92.098 ms`), 3/3 at 8 GiB (`181.069–181.399 ms`), 3/3 at 16 GiB (`343.206–343.489 ms`), and 1/1 at 24 GiB (`504.895 ms` guest hypercall duration, `505.053 ms` co-pinned vCPU blackout on pCPU 2, `6,290,432` pages freed in one 4 KiB call — 24x XSA-27's 262,144-page bound). By contrast, a normal 4 KiB `XENMEM_decrease_reservation` on a 4 GiB PoD domain with no gap (`pod.entry_count >= pod.count`) took `0.009 ms` (9 us) on bare metal (`0.188 ms` on `xen44`).
- **Empirical check of all four gap-opening paths (correcting earlier static notes):**
  - **`GNTTABOP_map_grant_ref` (works unconditionally on default PoD HVM and PVH domains):** an unprivileged guest needs no peer domain and no `max_pages > memory`. Self-granting 1 populated page to its own numeric `domid`, keeping 1 mapping pinned (`keep_gfn`) so `active_grant_entry->mfn` stays cached, and mapping/unmapping batches of 64 over PoD GFNs drives `pod.entry_count` down to `1` while `pod.count` stays intact (`~memory`), using zero extra host RAM.
  - **`XENMEM_populate_physmap` without `XENMEMF_populate_on_demand` (works when `d->max_pages` is raised to `maxmem`):** under bare `xl create` defaults, `d->max_pages` is `memory + 1 MiB`, capping `populate_physmap` to `242` pages (not enough to cross `pod.count`). When `d->max_pages` equals `maxmem` (e.g., `xl mem-max`, `maxmem >= 2 * memory`), decreasing excess PoD entries down to `pod.count` and then calling `XENMEM_populate_physmap` over the remaining PoD GFNs opens a full cache-size gap and produces the identical non-preemptible drain (`91.943 ms` / `91.936 ms` probe for 4 GiB on `perf2bm`; `26.826 ms` / `26.935 ms` probe for 1 GiB on `xen44`).
  - **`XENMEM_exchange` (does NOT work on HVM/PVH):** fails unconditionally with `-95` (`-EOPNOTSUPP`) on both `r44` and `r43`, because `steal_page()` (`xen/arch/x86/mm.c:4391-4392`) rejects `paging_mode_external(d)`. Both `FINDINGS.md` and `VERIFY.md` mistakenly listed it as reachable.
  - **`XENMEM_add_to_physmap(XENMAPSPACE_gmfn)` (does NOT open a gap):** `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2063`) calls `get_gfn()` (`P2M_ALLOC`), which demand-populates each destination PoD GFN before removing it, lowering `pod.entry_count` and `pod.count` together (`66048 -> 64000` and `65024 -> 62976`, gap = 0). `FINDINGS.md` listed it; `VERIFY.md` omitted it.

---

## Environments, Versions, and KSM State

### 1. Nested `xen44` (`r44`, Xen 4.22.0) via `/srv/qubes-lab/xenlab` on `aws`

| Item | Value |
|---|---|
| Lab host | `aws`, `boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, `/sys/kernel/mm/ksm/run = 0` |
| Lab kit | `/srv/qubes-lab/xenlab`, `xen44` image built from `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches); Debian 13.8 dom0 (`6.12.122+deb13-amd64`), GCC 14.2.0, XTF `453490df6f65`, 4 vCPUs, 8191 MiB RAM, `mem-merge=off` |
| `XL-017-r44` release boot | `xen_version : 4.22.0`, `debug=n`, `build_id : 4d65352013e26a85327393fa0e6cd257e0600d1b`, `cpu_mhz : 2699.988`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `dom0_boot_id : e6f81dfc-b678-460a-be1b-100d1d12574d`, dom0 KSM `/sys/kernel/mm/ksm/run = 0` (`rpm -q xen-hypervisor` N/A on Debian xenlab dom0) |
| `XL-017-r44` debug boot | `xen_version : 4.22.0`, `debug=y` (`CONFIG_DEBUG=y`, `CONFIG_TRACEBUFFER=y`), `build_id : 930a217ceee2de29a78de8cd4b6787ac827c89ee`, `cpu_mhz : 2699.962`, `dom0_boot_id : ce6c23fe-a290-436e-aab0-e611000593b4`, dom0 KSM `0` |
| `XL-017-trc` debug boot (`xentrace`) | `xen_version : 4.22.0`, `debug=y`, `build_id : 930a217ceee2de29a78de8cd4b6787ac827c89ee`, `cpu_mhz : 2699.909`, `dom0_boot_id : c029b968-90ca-478a-8c49-617db7c00b93`, dom0 KSM `0` |
| Xen command line | `placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` |
| Kit differences vs Qubes OS | Nested KVM/VMX on `aws` (timing carries nested-virtualization overhead, so bare-metal `perf2bm` was used for hardware timing); Debian 13 dom0 with `xl` rather than Qubes `libvirt`/`qubesd`; QEMU device model in dom0 rather than stubdom; no IOMMU; GCC 14.2.0 vs Fedora GCC 14.3.1. None of these change the `p2m-pod.c` `decrease_reservation()` path tested here. |

### 2. Bare-metal Qubes OS 4.3.2 (`r43`, `xen-hypervisor-4.19.6-9.fc41`) on `perf2bm`

| Item | Value |
|---|---|
| Host | Bare-metal Intel Xeon E-2386G @ 3.50 GHz (`6` physical cores, `smt=off`, `32658` MiB total, `28248` MiB free), `perf2bm` (`hostname: dom0`), `boot_id`: `e9a577f1-113b-43c8-89f9-a1968ce39ff8` |
| Package & Xen info | `rpm -q xen-hypervisor`: `xen-hypervisor-4.19.6-9.fc41.x86_64` (exact match to `r43` rel 9); `xen_version : 4.19.6`, `debug=n`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`, `cpu_mhz : 3504.029`, `xen_scheduler : credit2`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`, `# CONFIG_TRACEBUFFER is not set`, `# CONFIG_DEBUG is not set`, dom0 kernel `6.18.66-2.qubes.fc41.x86_64` |
| Xen command line | `placeholder console=com1,vga com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off` |
| KSM state | `/sys/kernel/mm/ksm/run = 0` (KSM-free bare-metal dom0) |
| Locking & hygiene | Held `/root/e2e/LOCK` via `flock` for all runs; zero dom0 package swaps or configuration changes; prebuilt static XTF HVM64 ELF binaries ran as `type="pvh"` domains pinned to pCPU 2 (`cpus = "2"`), exercising the exact `is_hvm_domain(d)` + HAP/EPT + `p2m-pod.c` path. |

---

## Test Design and Evidence Tier

- **Evidence tier:** Live pre-fix effect on bare-metal KSM-free Qubes OS 4.3.2 (`r43` release, `xen-hypervisor-4.19.6-9.fc41`) and nested Xen 4.22.0 (`r44` release and debug, PVH and HVM), cross-verified by four independent observables:
  1. Guest-side `lfence; rdtsc` bracketing the single 4 KiB `HYPERVISOR_memory_op(XENMEM_decrease_reservation, ...)` call (`nr_extents=1`, `extent_order=0`), plus return value (`rc=1`) and post-call `rdi` (`0x1` on release, proving no `-ERESTART` continuation).
  2. Co-pinned 1-vCPU XTF scheduling-latency probe (`xl017-sched-probe`) pinned to the exact same pCPU (`cpus = "2"`), running a tight `lfence; rdtsc` loop with zero xenstore/hypercall blocking during the measurement window to record the uninterrupted scheduling blackout (`PROBE_GAP`).
  3. Dom0 `xl debug-keys q` snapshots before (`PRE_MEASURE`) and immediately after (`POST_MEASURE`) the single hypercall, showing `PoD entries` and `cachesize` both dropping from full start memory to `0` (or remaining low-memory entries for HVM) in one call.
  4. Hypervisor `xentrace` (`-e 0x0012f000 -c 2`, `TRC_SCHED | TRC_MEM`) decoded with `xenalyze --dump-all` on `xen44 debug`, showing `decrease_reservation d1 o0 g 80200` followed by zero events on pCPU 2 until `sched_switch` `56.476 ms` later.
- **Test sources:** `scripts/xl017-pod-bench/` (`Makefile`, `extra.cfg.in`, `main.c`), `scripts/xl017-sched-probe/` (`Makefile`, `extra.cfg.in`, `main.c`), and `scripts/run_pod_test.sh`.
- **Raw logs:** `logs/xen44-release.log`, `logs/xen44-debug.log`, `logs/xen44-debug-xentrace.log`, `logs/perf2bm-r43-part1.log`, `logs/perf2bm-r43-part2.log`, and `logs/serial/` (`serial.log`, `XL-017-trc.serial.log`).

---

## Scaling Results

### Bare-metal `perf2bm` (`r43`, `xen-hypervisor-4.19.6-9.fc41`, KSM=0, Intel Xeon E-2386G @ 3.50 GHz)

| Domain config (`type=pvh`, pCPU 2) | Mode | PoD cache freed in 1 call | Guest hypercall time | Co-pinned probe blackout (`PROBE_GAP`) | `rdi_out` | ns / page |
|---|---|---:|---:|---:|---|---:|
| 4096M / 4100M | `control` (no gap) | 0 | `0.009 ms` (9 us) | `1.322 ms` (0 >10 ms) | `0x1` | — |
| 256M / 260M | `grant` | `64,512` (252 MiB) | `6.733 ms` | `5.909 ms` | `0x1` | 104.4 |
| 1024M / 1028M | `grant` | `261,120` (1020 MiB) | `22.921 ms` | `22.911 ms` | `0x1` | 87.8 |
| 2048M / 2052M | `grant` | `523,264` (2044 MiB) | `46.221 ms` | `46.216 ms` | `0x1` | 88.3 |
| 4096M / 4100M (Run 1) | `grant` | `1,047,552` (4092 MiB) | `92.098 ms` | `92.088 ms` | `0x1` | 87.9 |
| 4096M / 4100M (Run 2) | `grant` | `1,047,552` (4092 MiB) | `91.947 ms` | `91.941 ms` | `0x1` | 87.8 |
| 4096M / 4100M (Run 3) | `grant` | `1,047,552` (4092 MiB) | `91.994 ms` | `91.985 ms` | `0x1` | 87.8 |
| 4096M / 8196M (`xl mem-max`) | `pop_dec` | `1,047,553` (4092 MiB) | `91.943 ms` | `91.936 ms` | `0x1` | 87.8 |
| 8192M / 8196M (Run 1) | `grant` | `2,096,128` (8188 MiB) | `181.374 ms` | `181.368 ms` | `0x1` | 86.5 |
| 8192M / 8196M (Run 2) | `grant` | `2,096,128` (8188 MiB) | `181.069 ms` | `181.063 ms` | `0x1` | 86.4 |
| 8192M / 8196M (Run 3) | `grant` | `2,096,128` (8188 MiB) | `181.399 ms` | `181.559 ms` | `0x1` | 86.5 |
| 16384M / 16388M (Run 1) | `grant` | `4,193,280` (16380 MiB) | `343.315 ms` | `343.476 ms` | `0x1` | 81.9 |
| 16384M / 16388M (Run 2) | `grant` | `4,193,280` (16380 MiB) | `343.206 ms` | `343.198 ms` | `0x1` | 81.8 |
| 16384M / 16388M (Run 3) | `grant` | `4,193,280` (16380 MiB) | `343.489 ms` | `343.650 ms` | `0x1` | 81.9 |
| 24576M / 24580M (Run 1) | `grant` | `6,290,432` (24572 MiB) | `504.895 ms` | `505.053 ms` | `0x1` | 80.3 |
| 256M / 260M | `exchange` | 0 (`tail_rc=-95`, `-EOPNOTSUPP`) | `0.003 ms` | — | `0x1` | — |
| 256M / 260M | `xatp` | 0 (demand-populated, gap=0) | `0.011 ms` | — | `0x1` | — |

### Nested `xen44` (`r44`, Xen 4.22.0 release `debug=n` and debug `debug=y` on `aws`, KSM=0)

| Build & domain config (pCPU 2) | Mode | PoD cache freed in 1 call | Guest hypercall time | Co-pinned probe blackout (`PROBE_GAP`) | `rdi_out` |
|---|---|---:|---:|---:|---|
| release, PVH 4096M / 4100M | `control` | 0 | `0.188 ms` | `7.625 ms` (0 >10 ms) | `0x1` |
| release, PVH 256M / 260M | `grant` | `64,512` (252 MiB) | `11.656 ms` | `8.324 ms` | `0x1` |
| release, PVH 1024M / 1028M | `grant` | `261,120` (1020 MiB) | `27.075 ms` | `27.306 ms` | `0x1` |
| release, PVH 1024M / 2052M (`xl mem-max`) | `pop_dec` | `261,121` (1020 MiB) | `26.826 ms` | `26.935 ms` | `0x1` |
| release, PVH 2048M / 2052M | `grant` | `523,264` (2044 MiB) | `52.055 ms` | `52.007 ms` | `0x1` |
| release, PVH 4096M / 4100M (Run 1) | `grant` | `1,047,552` (4092 MiB) | `100.832 ms` | `100.931 ms` | `0x1` |
| release, PVH 4096M / 4100M (Run 2) | `grant` | `1,047,552` (4092 MiB) | `100.330 ms` | `100.456 ms` | `0x1` |
| release, PVH 4096M / 4100M (Run 3) | `grant` | `1,047,552` (4092 MiB) | `100.900 ms` | `101.002 ms` | `0x1` |
| release, **HVM** 4096M / 4100M | `grant` | `1,045,504` (4084 MiB) | `101.318 ms` | `101.576 ms` | `0x1` |
| release, PVH 256M / 260M (default `max_pages`) | `populate` | 0 (`pop_pages=242`, capped at `max_pages`) | `0.205 ms` | — | `0x1` |
| release, PVH 256M / 260M | `exchange` | 0 (`tail_rc=-95`, `-EOPNOTSUPP`) | `0.133 ms` | — | `0x1` |
| release, PVH 256M / 260M | `xatp` | 0 (`entries 66048->64000`, `cache 65024->62976`) | `0.245 ms` | — | `0x1` |
| debug, PVH 1024M / 1028M | `control` | 0 | `0.188 ms` | `4.253 ms` (0 >10 ms) | `0xdeadbeefdeadf00d` (debug clobber) |
| debug, PVH 256M / 260M | `grant` | `64,512` (252 MiB) | `13.606 ms` | `8.994 ms` | `0xdeadbeefdeadf00d` |
| debug, PVH 1024M / 1028M | `grant` | `261,120` (1020 MiB) | `29.535 ms` | `29.670 ms` | `0xdeadbeefdeadf00d` |
| debug, PVH 2048M / 2052M | `grant` | `523,264` (2044 MiB) | `59.108 ms` | `59.235 ms` | `0xdeadbeefdeadf00d` |
| debug (`XL-017-trc`), PVH 2048M / 2052M (`xentrace`) | `grant` | `523,264` (2044 MiB) | `57.194 ms` | `57.282 ms` | `0xdeadbeefdeadf00d` |

---

## Decisive Lines, Verbatim

### 1. Bare-metal `perf2bm` (`r43`, `xen-hypervisor-4.19.6-9.fc41`, KSM=0)

Control (`logs/perf2bm-r43-part1.log`, 4096M domain, no gap):
```text
=== POD_STATE PRE_MEASURE domid=883 ===
(XEN)     nr_pages=1048590 xenheap_pages=2 dirty_cpus={2} max_pages=1048832
(XEN)     PoD entries=1049088 cachesize=1048064
=== POD_STATE POST_MEASURE domid=883 ===
(XEN)     nr_pages=1048590 xenheap_pages=2 dirty_cpus={} max_pages=1048832
(XEN)     PoD entries=1049087 cachesize=1048064
[2026-12-21 14:11:30] MEASURE_DONE mode=control gfn=0x104200 rc=1 rdi_out=0x1 tsc=34038 us=9 ms=0.009 pre_res=1048590 post_res=1048590 freed_pages=0
[2026-12-21 14:11:31] PROBE_SUMMARY iters=123509133 max_gap_us=1322 max_gap_ms=1.322 over_10ms=0 over_50ms=0
```

4 GiB x3 and `pop_dec` 4 GiB (`logs/perf2bm-r43-part1.log`):
```text
=== BM 4096M RUN 1 ===
(XEN)     PoD entries=1 cachesize=1047552
(XEN)     PoD entries=0 cachesize=0
[2026-12-21 14:11:43] MEASURE_DONE mode=grant gfn=0x104200 rc=1 rdi_out=0x1 tsc=322715368 us=92098 ms=92.098 pre_res=1048589 post_res=1037 freed_pages=1047552
[2026-12-21 14:11:43] PROBE_GAP elapsed_ms=112 gap_us=92088 gap_ms=92.088 tsc=322681958

=== BM 4096M RUN 2 ===
[2026-12-21 14:11:49] MEASURE_DONE mode=grant gfn=0x104200 rc=1 rdi_out=0x1 tsc=322186946 us=91947 ms=91.947 pre_res=1048589 post_res=1037 freed_pages=1047552
[2026-12-21 14:11:49] PROBE_GAP elapsed_ms=112 gap_us=91941 gap_ms=91.941 tsc=322164018

=== BM 4096M RUN 3 ===
[2026-12-21 14:11:55] MEASURE_DONE mode=grant gfn=0x104200 rc=1 rdi_out=0x1 tsc=322351520 us=91994 ms=91.994 pre_res=1048589 post_res=1037 freed_pages=1047552
[2026-12-21 14:11:55] PROBE_GAP elapsed_ms=102 gap_us=91985 gap_ms=91.985 tsc=322319106

=== BM ALT PATH: pop_dec 4096M/8196M (raise_maxmem=1) ===
(XEN)     PoD entries=512 cachesize=1048064
(XEN)     PoD entries=511 cachesize=511
[2026-12-21 14:11:57] MEASURE_DONE mode=pop_dec gfn=0x204200 rc=1 rdi_out=0x1 tsc=322172878 us=91943 ms=91.943 pre_res=2097678 post_res=1050125 freed_pages=1047553
[2026-12-21 14:11:57] PROBE_GAP elapsed_ms=112 gap_us=91936 gap_ms=91.936 tsc=322146848
```

8 GiB x3, 16 GiB x3, and 24 GiB (`logs/perf2bm-r43-part2.log`):
```text
=== BM 8192M RUN 1 ===
[2026-12-21 14:12:27] MEASURE_DONE mode=grant gfn=0x204200 rc=1 rdi_out=0x1 tsc=635542230 us=181374 ms=181.374 pre_res=2097165 post_res=1037 freed_pages=2096128
[2026-12-21 14:12:27] PROBE_GAP elapsed_ms=201 gap_us=181368 gap_ms=181.368 tsc=635522094
=== BM 8192M RUN 2 ===
[2026-12-21 14:12:36] MEASURE_DONE mode=grant gfn=0x204200 rc=1 rdi_out=0x1 tsc=634473590 us=181069 ms=181.069 pre_res=2097165 post_res=1037 freed_pages=2096128
[2026-12-21 14:12:36] PROBE_GAP elapsed_ms=201 gap_us=181063 gap_ms=181.063 tsc=634451166
=== BM 8192M RUN 3 ===
[2026-12-21 14:12:46] MEASURE_DONE mode=grant gfn=0x204200 rc=1 rdi_out=0x1 tsc=635630148 us=181399 ms=181.399 pre_res=2097165 post_res=1037 freed_pages=2096128
[2026-12-21 14:12:46] PROBE_GAP elapsed_ms=201 gap_us=181559 gap_ms=181.559 tsc=636188752

=== BM 16384M RUN 1 ===
[2026-12-21 14:13:02] MEASURE_DONE mode=grant gfn=0x404200 rc=1 rdi_out=0x1 tsc=1202988654 us=343315 ms=343.315 pre_res=4194317 post_res=1037 freed_pages=4193280
[2026-12-21 14:13:02] PROBE_GAP elapsed_ms=363 gap_us=343476 gap_ms=343.476 tsc=1203552612
=== BM 16384M RUN 2 ===
[2026-12-21 14:13:18] MEASURE_DONE mode=grant gfn=0x404200 rc=1 rdi_out=0x1 tsc=1202603830 us=343206 ms=343.206 pre_res=4194317 post_res=1037 freed_pages=4193280
[2026-12-21 14:13:18] PROBE_GAP elapsed_ms=363 gap_us=343198 gap_ms=343.198 tsc=1202577674
=== BM 16384M RUN 3 ===
[2026-12-21 14:13:34] MEASURE_DONE mode=grant gfn=0x404200 rc=1 rdi_out=0x1 tsc=1203595446 us=343489 ms=343.489 pre_res=4194317 post_res=1037 freed_pages=4193280
[2026-12-21 14:13:34] PROBE_GAP elapsed_ms=364 gap_us=343650 gap_ms=343.650 tsc=1204159816

=== BM 24576M RUN 1 ===
(XEN)     PoD entries=1 cachesize=6290432
(XEN)     PoD entries=0 cachesize=0
[2026-12-21 14:13:57] MEASURE_DONE mode=grant gfn=0x604200 rc=1 rdi_out=0x1 tsc=1769167678 us=504895 ms=504.895 pre_res=6291469 post_res=1037 freed_pages=6290432
[2026-12-21 14:13:57] PROBE_GAP elapsed_ms=525 gap_us=505053 gap_ms=505.053 tsc=1769721720
```

### 2. Nested `xen44` release (`r44`, Xen 4.22.0, `debug=n`, `logs/xen44-release.log`)

```text
=== 4096M RUN 1: pvh grant 4096M/4100M ===
(XEN) [ 2448.673807]     PoD entries=1 cachesize=1047552
(XEN) [ 2449.487313]     PoD entries=0 cachesize=0
[2026-12-21 14:06:28] MEASURE_DONE mode=grant gfn=0x104200 rc=1 rdi_out=0x1 tsc=272245438 us=100832 ms=100.832 pre_res=1048589 post_res=1037 freed_pages=1047552
[2026-12-21 14:06:28] PROBE_GAP elapsed_ms=169 gap_us=100931 gap_ms=100.931 tsc=272512536

=== 4096M RUN 2: pvh grant 4096M/4100M ===
[2026-12-21 14:06:40] MEASURE_DONE mode=grant gfn=0x104200 rc=1 rdi_out=0x1 tsc=270890730 us=100330 ms=100.330 pre_res=1048589 post_res=1037 freed_pages=1047552
[2026-12-21 14:06:40] PROBE_GAP elapsed_ms=165 gap_us=100456 gap_ms=100.456 tsc=271232264

=== 4096M RUN 3: pvh grant 4096M/4100M ===
[2026-12-21 14:06:52] MEASURE_DONE mode=grant gfn=0x104200 rc=1 rdi_out=0x1 tsc=272430188 us=100900 ms=100.900 pre_res=1048589 post_res=1037 freed_pages=1047552
[2026-12-21 14:06:52] PROBE_GAP elapsed_ms=165 gap_us=101002 gap_ms=101.002 tsc=272705826

=== HVM 4096M: hvm grant 4096M/4100M ===
(XEN) [ 2555.385831]     PoD entries=427 cachesize=1045930
(XEN) [ 2556.312956]     PoD entries=426 cachesize=426
[2026-12-21 14:08:15] MEASURE_DONE mode=grant gfn=0x10fa00 rc=1 rdi_out=0x1 tsc=273558638 us=101318 ms=101.318 pre_res=1048574 post_res=3070 freed_pages=1045504
[2026-12-21 14:08:15] PROBE_GAP elapsed_ms=149 gap_us=101576 gap_ms=101.576 tsc=274256416

=== ALT PATH 3: exchange 256M/260M ===
[2026-12-21 14:08:22] PREP_DONE mode=exchange ord9=0 ord0=0 fail=127 tail_rc=-95 tail_exch=0 prep_ms=32 cur_res=65550

=== ALT PATH 4: xatp 256M/260M ===
(XEN) [ 2564.797680]     PoD entries=66048 cachesize=65024
(XEN) [ 2565.637424]     PoD entries=64000 cachesize=62976
[2026-12-21 14:08:24] PREP_DONE mode=xatp moved=2047 first_err=0 cur_res=63503
```

### 3. Hypervisor `xentrace`/`xenalyze` confirmation (`logs/xen44-debug-xentrace.log`, `xen44 debug`, 2048M PVH on pCPU 2)

```text
[2026-12-21 14:14:52] MEASURE_DONE mode=grant gfn=0x80200 rc=1 rdi_out=0xdeadbeefdeadf00d tsc=154420264 us=57194 ms=57.194 pre_res=524301 post_res=1037 freed_pages=523264
[2026-12-21 14:14:52] PROBE_GAP elapsed_ms=178 gap_us=57282 gap_ms=57.282 tsc=154657342

   0.022856377   x d1v0 decrease_reservation d1 o0 g 80200
   0.085380479   x d1v0 csched2:schedule cpu 2, rq# 0, busy, not tickled
   0.085380554   x d1v0 csched2:burn_credits d1v0, credit = -10000000, delta = 56475933
   0.085380884   x d1v0 csched2:runq_cand_check d2v0
   0.085381125   x d1v0 csched2:runq_candidate d2v0, credit = 373661, no cpu was tickled
   0.085381499   x d1v0 sched_switch prev d1v0, run for 56475.933us
   0.085381595   x d1v0 sched_switch next d2v0, was runnable for 56416.570us, next slice 1000.0us
   0.085381662   x d1v0 sched_switch prev d1v0 next d2v0
   0.085381907   x d1v0 runstate_change d1v0 running->runnable
   0.085381983   x d?v? runstate_change d2v0 runnable->running
```

---

## Normal-Use Checks

- `xen44 release`: `test-hvm64-example` passed (`SUCCESS`); 4096M PoD `control` (`XENMEM_decrease_reservation` with `entry_count >= count`) freed `0` cache pages in `0.188 ms` with probe `max_gap_ms=7.625` (`over_10ms=0`).
- `xen44 debug`: `test-hvm64-example` passed (`SUCCESS`); 1024M PoD `control` completed in `0.188 ms` with probe `max_gap_ms=4.253` (`over_10ms=0`).
- Bare-metal `perf2bm` (`r43`): `test-hvm64-example` under `type="pvh"` with `memory=64, maxmem=68` passed (`SUCCESS`); 4096M PoD `control` completed in `0.009 ms` (9 us) with probe `max_gap_ms=1.322` (`over_10ms=0`); every `grant` run also verified an in-domain pre-gap `CTRL_DECREASE` (`20–28 us` typical).

---

## Commands to Reproduce and Verify a Fix

### On `xen44` (`r44` via `xenlab` on `aws`)

```sh
R=/srv/qubes-lab/runs/completion-20261212/XL-017
xenlab start XL-FIX-pod xen44 release
xenlab copy XL-FIX-pod "$R/scripts/xl017-pod-bench" /opt/xtf/tests/xl017-pod-bench
xenlab copy XL-FIX-pod "$R/scripts/xl017-sched-probe" /opt/xtf/tests/xl017-sched-probe
xenlab copy XL-FIX-pod "$R/scripts/run_pod_test.sh" /root/run_pod_test.sh
xenlab ssh XL-FIX-pod 'chmod +x /root/run_pod_test.sh && make -C /opt/xtf -j4' < /dev/null
# Control (no gap):
xenlab ssh XL-FIX-pod '/root/run_pod_test.sh pvh control 4096 4100 2 1 0 1500 0' < /dev/null
# Pre-fix reproducer (4 GiB PVH and HVM):
xenlab ssh XL-FIX-pod '/root/run_pod_test.sh pvh grant 4096 4100 2 1 0 2000 0' < /dev/null
xenlab ssh XL-FIX-pod '/root/run_pod_test.sh hvm grant 4096 4100 2 1 0 2000 0' < /dev/null
xenlab stop XL-FIX-pod
```

For hypervisor `xentrace` verification, boot `xen44 debug` and run with `trace=1` (`TRC_SCHED | TRC_MEM` = `0x0012f000` on pCPU 2):
```sh
xenlab ssh XL-FIX-pod '/root/run_pod_test.sh pvh grant 2048 2052 2 1 0 3000 1' < /dev/null
```

With a fix that either preempts the PoD cache drain or shrinks/prevents the excess PoD cache incrementally when `p2m_add_page()` replaces PoD entries, `PROBE_GAP` on pCPU 2 should stay at normal `credit2` scheduling slices (~1–10 ms) rather than growing linearly (`~23 ms/GiB` bare metal, `~25 ms/GiB` nested) with start memory, and `xentrace` should show no multi-tens-of-milliseconds uninterrupted `decrease_reservation` span.

---

## Cleanup

- Stopped and deleted overlays for both `xenlab` VMs (`XL-017-r44` and `XL-017-trc`); `xenlab list` shows both `stopped` (`running 1/8`, only unrelated `XL-006-a` untouched).
- Removed all temporary files on `aws` (`/tmp/xl017-*`) and `perf2bm` (`/tmp/xl017-bm`, `/tmp/xl017-run`, `/var/log/xen/console/guest-xl017-*.log`); `perf2bm` verified at `Domain-0` only, `free_memory : 28248`, and `/root/e2e/LOCK` free.
