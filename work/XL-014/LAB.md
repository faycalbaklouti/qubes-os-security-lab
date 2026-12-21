# XL-014 lab results: X44-0134-01 (and duplicate X44-0137-02)

Summary of outcome:
- `X44-0134-01` (`xen/common/page_alloc.c:1106` in `r44`, line `1045` in `r43`, and its duplicate lead `X44-0137-02` at `xen/include/xen/mm.h:606`): **reproduced 3/3 on both `xen44` (`r44`, Xen 4.22.0-1) and `xen43` (`r43`, Xen 4.19.6-9) release builds** using read-only hypervisor diagnostic instrumentation (no fix, no exploit code).
- During domain creation (`!d->creation_finished`), `populate_physmap()` sets `MEMF_no_tlbflush`, causing `alloc_heap_pages()` to skip `accumulate_tlbflush()` and immediately execute `init_free_page_fields()`, which writes `u.inuse.type_info = 0` over the overlapping `union u` field `u.free.need_tlbflush`.
- Across all 181 deferred `populate_physmap()` calls on `xen44` (458,752 pages; 392,770 entering `alloc_heap_pages()` with `u.free.need_tlbflush == 1`) and all 173 deferred calls on `xen43` (458,752 pages; 393,431 entering with `u.free.need_tlbflush == 1`), `init_free_page_fields()` cleared every single flag (`noflush_post_need = 0`), `populate_physmap()` saw `pop_deferred_saw_need = 0`, and `filtered_flush_tlb_mask()` at `xen/common/memory.c:421` (`:307` in `r43`) ran **0 times**.
- When a benign live PV64 domain (`xl014-balloon`, pinned to pCPU 1 with `Domain-0` pinned to `0,2-3`) freed 512 unused, unmapped RAM frames (`0x27b400..0x27b5ff`) via `XENMEM_decrease_reservation` while dom0 concurrently created stock `test-hvm64-example`, Xen's own `tlbflush_filter()` confirmed pCPU 1 had a pending TLB shootdown (`filter_mask=0x2`) on exact reallocated MFNs (`0x27b5e2`, `0x27b5da` on `r44`, 45 pages/run across 3/3 runs; `0x27b5fa`, `0x27b5f2` on `r43`, 21 pages/run across 3/3 runs), yet `populate_physmap()` sent **0 flushes**.
- Normal-use check passed 3/3 on both `xen44` and `xen43`: stock `test-pv64-example` and `test-hvm64-example` both succeeded, and post-creation `XENMEM_populate_physmap` (`creation_finished == 1`, `MEMF_no_tlbflush` clear) saw `u.free.need_tlbflush == 1` in `alloc_heap_pages()` and executed `filtered_flush_tlb_mask()` (`normal_flushes = 848`, `normal_flushes_active = 3` on `r44`; `normal_flushes = 338`, `normal_flushes_active = 3` on `r43`).

## Shared lab environment and kit differences from Qubes OS

| Item | Value |
|---|---|
| Nested KVM host (`aws`) | Intel Xeon 6975P-C (32 vCPUs), `boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `/sys/kernel/mm/ksm/run = 0` |
| Nested Xen kit (`xenlab` on `aws`) | `/srv/qubes-lab/xenlab` (`mem-merge=off`, 4 vCPUs, 8191 MiB RAM, `noreboot`), Debian 13.8 dom0 (`Linux 6.12.122+deb13-amd64`), `gcc (Debian 14.2.0-19) 14.2.0`, XTF `453490df6f65` |
| `XL-014-r44` (`xen44` release) | Built from `/srv/lanes/xenwave/trees/r44` (`RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` `9b0525df4bcc` patches, `CONFIG_DEBUG=n`). Stock `build_id`: `4d65352013e26a85327393fa0e6cd257e0600d1b` (`boot_id` `0a33178f-09ae-4522-bb3d-95aa50630578`). Instrumented read-only diag `build_id`: `aa704c595bfef5157181c0c0cffa8136fdc467aa`, dom0 `boot_id` `de42cacb-1f57-46b2-a1aa-c98de5552f3e`, KSM `0`. (`rpm -q xen-hypervisor` is N/A on Debian kit dom0.) |
| `XL-014-r43` (`xen43` release) | Built from `/srv/lanes/xenwave/trees/r43` (`RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` `60777e871b5a` rel 9 patches, `CONFIG_DEBUG=n`). Instrumented read-only diag `build_id`: `1d1bac7fccdea75e8f34301614fd954271758aa2`, dom0 `boot_id` `f7329e2c-37b1-41a2-9d09-fc219b80c9c8`, KSM `0`. (`rpm -q xen-hypervisor` is N/A on Debian kit dom0.) |
| Shipped Qubes Fedora 41 builds & bare-metal Qubes OS 4.3.2 (read-only) | `XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms` (`sha256` `1ff7ff89abc5bdf963fc6b2a17d37353b0d4f1348c8a9178b54bcfdaa64c4392`, Fedora 41 `gcc 14.3.1-4.fc41`) and `build-r43/xen/xen-syms` (`sha256` `776543ed42845caacf460ebb716b5e8d54457dae80ba893d9aa0c0df55cf5d72`). Bare-metal `perf2bm` (`boot_id` `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM `0`): `rpm -q xen-hypervisor` -> `xen-hypervisor-4.19.6-9.fc41.x86_64` (matches `r43`, `build_id` `893686539984cf2275dd415f89754cb2c87dede0`, `gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`). Bare-metal `perf3bm` (`boot_id` `7824a2b8-eb42-41a8-83e8-a7c58072aefd`, KSM `0`): `xen-hypervisor-4.19.6-7.fc41.x86_64` (`build_id` `0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`). No bare-metal state or `/root/e2e/LOCK` was touched. |
| Kit differences vs Qubes OS | Nested KVM on `aws`; Debian 13 dom0 with `xl` rather than Qubes `qubesd`/`libvirt`; Debian GCC 14.2.0 vs Fedora GCC 14.3.1 (cross-checked via `objdump -d` on the Fedora 41 `build-r44` and `build-r43` `xen-syms`); benign XTF PV64 domain in place of a Qubes PV64 stubdomain (both call the identical `XENMEM_decrease_reservation` -> `free_domheap_pages` -> `mark_page_free` path, and `xl create` calls the identical `XENMEM_populate_physmap` path while `!d->creation_finished`). |
| Cleanup | Both VMs started by this lane (`XL-014-r44` and `XL-014-r43`) were stopped via `xenlab stop` and their `disk.qcow2` overlays deleted (`xenlab list`: `running 0/8; MemAvailable 73 GB`, `logs/cleanup.log`). |

---

## LAB X44-0134-01: reproduced

Also covers duplicate lead `X44-0137-02` (`xen/include/xen/mm.h:606`, `accumulate_tlbflush()` called on the already-zeroed `page->u.free.need_tlbflush`), treated as one per `R/XV-014/VERIFY.md`.

### Where it ran

- Live pre-fix instrumented hypervisor runs: `XL-014-r44` (`xen44` release) and `XL-014-r43` (`xen43` release) via `xenlab` on `aws`.
- Shipped binary codegen checks (read-only): Fedora 41 `build-r44/xen/xen-syms` and `build-r43/xen/xen-syms` on `aws` (`logs/codegen-shipped-xen-syms.log`).
- Bare-metal Qubes OS 4.3.2 version and KSM verification (read-only): `perf2bm` and `perf3bm` (`logs/baremetal-r43-version-check.log`).

### Versions

- `XL-014-r44` (`xen44` release, read-only diagnostic instrumentation):
  - `xen_version : 4.22.0`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : aa704c595bfef5157181c0c0cffa8136fdc467aa`
  - `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`
  - `xen_commandline : placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`
  - `rpm -q xen-hypervisor`: N/A (Debian 13.8 kit dom0, `Linux 6.12.122+deb13-amd64`)
- `XL-014-r43` (`xen43` release, read-only diagnostic instrumentation):
  - `xen_version : 4.19.6`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 1d1bac7fccdea75e8f34301614fd954271758aa2`
  - `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `nr_cpus : 4`, `total_memory : 8191`
  - `rpm -q xen-hypervisor`: N/A (Debian 13.8 kit dom0, `Linux 6.12.122+deb13-amd64`)
- Bare-metal Qubes OS 4.3.2 matching `r43` (`perf2bm`, read-only):
  - `rpm -q xen-hypervisor`: `xen-hypervisor-4.19.6-9.fc41.x86_64`
  - `xen_version : 4.19.6`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id : 893686539984cf2275dd415f89754cb2c87dede0`

### KSM state

- Nested KVM host `aws` (`/sys/kernel/mm/ksm/run`): `0` (and `xenlab` QEMU uses `mem-merge=off`)
- `XL-014-r44` dom0 (`/sys/kernel/mm/ksm/run`): `0`
- `XL-014-r43` dom0 (`/sys/kernel/mm/ksm/run`): `0`
- Bare-metal `perf2bm` and `perf3bm` (`/sys/kernel/mm/ksm/run`): `0`

### Test design (read-only diagnostic instrumentation, no fix, no exploit code)

- `scripts/xl014-diag-r44.patch` and `scripts/xl014-diag-r43.patch` add read-only counters, `printk` logging, and Xen debug key `'L'` (`xl debug-keys L`) to `xen/common/page_alloc.c` and `xen/common/memory.c` without changing any allocation, scrubbing, page-field, or TLB-flush behavior:
  - In `alloc_heap_pages()` under `MEMF_no_tlbflush` (for `d && d->domain_id > 0`), records `pg[i].u.free.need_tlbflush` before (`noflush_pre_need`) and immediately after (`noflush_post_need`) `init_free_page_fields(&pg[i])`, and runs a read-only `tlbflush_filter(&pre_mask, pg[i].tlbflush_timestamp)` against `cpu_online_map` (`noflush_pre_pending`, `filter_mask`) to check whether any live pCPU actually needed a TLB shootdown before the flag was cleared.
  - In `alloc_heap_pages()` without `MEMF_no_tlbflush`, counts `normal_pages`, `normal_pre_need`, `normal_flushes`, and `normal_flushes_active` (non-empty `tlbflush_filter` mask right before `filtered_flush_tlb_mask()`).
  - In `populate_physmap()`, counts `pop_deferred_calls`, `pop_deferred_pages`, `pop_deferred_saw_need` (checked right before `accumulate_tlbflush()` at `memory.c:402` in `r44` / `:288` in `r43`), and `pop_deferred_flushes` (at `memory.c:421` / `:307`), while matching the exact sampled MFN from `alloc_heap_pages()`.
- `scripts/xl014-balloon/{Makefile,main.c}` is a benign PV64 XTF fixture performing standard memory operations only (no page-table tricks, no stale-TLB access, no cross-domain memory reads or writes):
  1. Releases 512 unused, unmapped RAM frames at the top of its allocation via `XENMEM_decrease_reservation`.
  2. Busy-waits ~2.5 s on its pCPU so dom0 can concurrently create stock `test-hvm64-example` via `xl create`.
  3. Allocates 64 frames post-creation (`creation_finished == 1`) via `XENMEM_populate_physmap` to exercise the normal non-`MEMF_no_tlbflush` path.
- `scripts/run-xl014-test.sh` runs three scenarios on each booted VM:
  - **Scenario A (3 runs):** Unmodified upstream XTF `test-pv64-example` followed by `test-hvm64-example`.
  - **Scenario B (3 runs):** Live `xl014-balloon` pinned to pCPU 1 (`Domain-0` pinned to `0,2-3`, restored on exit) with concurrent `test-hvm64-example` creation and post-creation `XENMEM_populate_physmap`.
  - **Scenario C (1 run):** Unpinned Credit2 variation (`Domain-0` and `xl014-balloon` unpinned across all 4 vCPUs).

### Commands

Pre-fix reproduction on `aws` (run separately for `xen44` with `xl014-diag-r44.patch` / `/usr/src/xen-4.22.0` / `/boot/xen-4.22.0.gz` and `xen43` with `xl014-diag-r43.patch` / `/usr/src/xen-4.19.6` / `/boot/xen-4.19.6.gz`):

```bash
# On aws (example for xen44; replace 4.22.0 / r44 / xen44 with 4.19.6 / r43 / xen43 for r43):
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 10
xenlab start XL-014-r44 xen44 release
xenlab copy XL-014-r44 /srv/qubes-lab/runs/completion-20261212/XL-014/scripts/xl014-diag-r44.patch /root/xl014-diag-r44.patch
xenlab copy XL-014-r44 /srv/qubes-lab/runs/completion-20261212/XL-014/scripts/xl014-balloon /opt/xtf/tests/xl014-balloon
xenlab copy XL-014-r44 /srv/qubes-lab/runs/completion-20261212/XL-014/scripts/run-xl014-test.sh /root/run-xl014-test.sh
xenlab ssh XL-014-r44 "set -euo pipefail
cd /usr/src/xen-4.22.0
patch -p1 --fuzz=0 < /root/xl014-diag-r44.patch
make -C xen O=/usr/src/xen-build/release -j4
cp /usr/src/xen-build/release/xen.gz /boot/xen-4.22.0.gz
make -C /opt/xtf -j4
" < /dev/null
xenlab reboot XL-014-r44 release
xenlab ssh XL-014-r44 "bash /root/run-xl014-test.sh" < /dev/null
xenlab stop XL-014-r44
```

Commands for a fix lane to verify a fix (e.g., upstream XSA-511 `ed7e656e6c18`, `stable-4.22` `7c95e794d9`, `stable-4.19` `6dd278418c`, which removes `MEMF_no_tlbflush` and runs `accumulate_tlbflush()` + `filtered_flush_tlb_mask()` unconditionally in `alloc_heap_pages()` ahead of scrubbing):

```bash
# 1. Start a fresh xenlab VM (xen44 release or xen43 release) and apply the candidate fix patch
#    to /usr/src/xen-4.22.0 (or /usr/src/xen-4.19.6).
# 2. Add the same read-only counter in alloc_heap_pages() around filtered_flush_tlb_mask()
#    (recording calls where d && d->domain_id > 0 && !d->creation_finished and whether
#    tlbflush_filter(&cpu_online_map, tlbflush_timestamp) is non-empty before the flush).
# 3. Rebuild /boot/xen-<ver>.gz, build /opt/xtf/tests/xl014-balloon, reboot with xenlab reboot,
#    and execute bash /root/run-xl014-test.sh.
# Expected post-fix result:
#   - With XSA-511 applied, MEMF_no_tlbflush is gone and alloc_heap_pages() flushes directly during
#     !d->creation_finished: in Scenario B (3/3 runs), filtered_flush_tlb_mask() runs with a non-empty
#     cpumask containing pCPU 1 (0x2) during test-hvm64-example creation, instead of 0 flushes.
#   - With a patch that preserves need_tlbflush across init_free_page_fields() instead of removing
#     MEMF_no_tlbflush, pop_deferred_saw_need equals noflush_pre_need and pop_deferred_flushes > 0.
#   - Stock test-pv64-example, test-hvm64-example, and xl014-balloon continue to pass SUCCESS.
```

### Decisive lines verbatim

#### 1. `xen44` (`r44`, Xen 4.22.0-1 release, `logs/xen44-release-live.log`)

Initial zeroed counters after boot (`dom0_boot_id: de42cacb-1f57-46b2-a1aa-c98de5552f3e`, `dom0_ksm_run: 0`):
```
(XEN) [   20.409528] XL014 SUMMARY: noflush_pages=0 noflush_pre_need=0 noflush_pre_pending=0 noflush_post_need=0 | pop_deferred_calls=0 pop_deferred_pages=0 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=0 normal_pre_need=0 normal_flushes=0 normal_flushes_active=0 | pop_normal_calls=0 pop_normal_pages=0
```

Scenario A (unmodified upstream XTF, cumulative after runs 1, 2, 3 — every page with `pre_need=1` zeroed before `populate_physmap` checks it, 0 deferred flushes):
```
(XEN) [   21.796207] XL014 SUMMARY: noflush_pages=65536 noflush_pre_need=32270 noflush_pre_pending=0 noflush_post_need=0 | pop_deferred_calls=24 pop_deferred_pages=65536 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=395 normal_pre_need=1 normal_flushes=1 normal_flushes_active=0 | pop_normal_calls=0 pop_normal_pages=0
(XEN) [   23.174045] XL014 SUMMARY: noflush_pages=131072 noflush_pre_need=97551 noflush_pre_pending=0 noflush_post_need=0 | pop_deferred_calls=51 pop_deferred_pages=131072 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=790 normal_pre_need=205 normal_flushes=205 normal_flushes_active=0 | pop_normal_calls=0 pop_normal_pages=0
(XEN) [   24.496640] XL014 SUMMARY: noflush_pages=196608 noflush_pre_need=162955 noflush_pre_pending=0 noflush_post_need=0 | pop_deferred_calls=74 pop_deferred_pages=196608 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=1185 normal_pre_need=337 normal_flushes=337 normal_flushes_active=0 | pop_normal_calls=0 pop_normal_pages=0
```

Scenario B (3/3 runs — live benign PV64 `xl014-balloon` on dedicated pCPU 1 freeing `0x27b400..0x27b5ff` while dom0 concurrently creates stock `test-hvm64-example`; exact same MFNs `0x27b5e2` and `0x27b5da` show `pre_need=1`, `filter_mask=0x2`, `post_need=0`, `pop_need=0`, `flush=0`; +45 pending pages/run skipped):
```
[2026-12-21 11:38:07] XL014-PV: decrease_reservation nr=512 rc=512 first_mfn=0x27b400 last_mfn=0x27b5ff
(XEN) [   24.955308] XL014 pop_deferred d8 order=0 pages=319 saw_need=0 flush=0 sample_mfn=0x273cff pre_need=1 post_need=0 pop_need=0 ts=0x28740 now=0x28b3d filter_mask=0x2
(XEN) [   25.091582] XL014 pop_deferred d8 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5e2 pre_need=1 post_need=0 pop_need=0 ts=0x28740 now=0x28b6c filter_mask=0x2
(XEN) [   25.107803] XL014 pop_deferred d8 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5da pre_need=1 post_need=0 pop_need=0 ts=0x28740 now=0x28b71 filter_mask=0x2
(XEN) [   27.413861] XL014 pop_normal d7 order=0 pages=64 creation_finished=1 cum_normal_pre_need=475 cum_normal_flushes=475 cum_normal_active=1
(XEN) [   27.455819] XL014 SUMMARY: noflush_pages=262144 noflush_pre_need=196552 noflush_pre_pending=45 noflush_post_need=0 | pop_deferred_calls=99 pop_deferred_pages=262144 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=1644 normal_pre_need=475 normal_flushes=475 normal_flushes_active=1 | pop_normal_calls=1 pop_normal_pages=64

(XEN) [   28.289218] XL014 pop_deferred d10 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5e2 pre_need=1 post_need=0 pop_need=0 ts=0x2a4ff now=0x2a980 filter_mask=0x2
(XEN) [   28.305986] XL014 pop_deferred d10 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5da pre_need=1 post_need=0 pop_need=0 ts=0x2a4ff now=0x2a985 filter_mask=0x2
(XEN) [   30.363293] XL014 pop_normal d9 order=0 pages=64 creation_finished=1 cum_normal_pre_need=589 cum_normal_flushes=589 cum_normal_active=2
(XEN) [   30.404992] XL014 SUMMARY: noflush_pages=327680 noflush_pre_need=261958 noflush_pre_pending=90 noflush_post_need=0 | pop_deferred_calls=130 pop_deferred_pages=327680 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=2103 normal_pre_need=589 normal_flushes=589 normal_flushes_active=2 | pop_normal_calls=2 pop_normal_pages=128

(XEN) [   31.231868] XL014 pop_deferred d12 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5e2 pre_need=1 post_need=0 pop_need=0 ts=0x2c519 now=0x2c9a7 filter_mask=0x2
(XEN) [   31.248405] XL014 pop_deferred d12 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5da pre_need=1 post_need=0 pop_need=0 ts=0x2c519 now=0x2c9ac filter_mask=0x2
(XEN) [   33.372949] XL014 pop_normal d11 order=0 pages=64 creation_finished=1 cum_normal_pre_need=704 cum_normal_flushes=704 cum_normal_active=3
(XEN) [   33.419149] XL014 SUMMARY: noflush_pages=393216 noflush_pre_need=327364 noflush_pre_pending=135 noflush_post_need=0 | pop_deferred_calls=157 pop_deferred_pages=393216 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=2562 normal_pre_need=704 normal_flushes=704 normal_flushes_active=3 | pop_normal_calls=3 pop_normal_pages=192
```

Scenario C (unpinned Credit2 variation — same MFNs `0x27b5e2`/`0x27b5da`/`0x27b5d0` reused with `pre_need=1 post_need=0 pop_need=0 flush=0`; `filter_mask=0` because dom0 vCPUs ran on the PV64 guest's pCPU during the ~200 ms build window in this 4-vCPU VM) and final `xen44` totals:
```
(XEN) [   34.153847] XL014 pop_deferred d14 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5e2 pre_need=1 post_need=0 pop_need=0 ts=0x2e3cc now=0x2e775 filter_mask=0
(XEN) [   36.391541] XL014 SUMMARY: noflush_pages=458752 noflush_pre_need=392770 noflush_pre_pending=135 noflush_post_need=0 | pop_deferred_calls=181 pop_deferred_pages=458752 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=3021 normal_pre_need=848 normal_flushes=848 normal_flushes_active=3 | pop_normal_calls=4 pop_normal_pages=256
```

#### 2. `xen43` (`r43`, Xen 4.19.6-9 release, `logs/xen43-release-live.log`)

Initial zeroed counters after boot (`dom0_boot_id: f7329e2c-37b1-41a2-9d09-fc219b80c9c8`, `dom0_ksm_run: 0`):
```
(XEN) [   13.977445] XL014 SUMMARY: noflush_pages=0 noflush_pre_need=0 noflush_pre_pending=0 noflush_post_need=0 | pop_deferred_calls=0 pop_deferred_pages=0 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=0 normal_pre_need=0 normal_flushes=0 normal_flushes_active=0 | pop_normal_calls=0 pop_normal_pages=0
```

Scenario A (unmodified upstream XTF, 3 runs):
```
(XEN) [   14.981177] XL014 SUMMARY: noflush_pages=65536 noflush_pre_need=32248 noflush_pre_pending=0 noflush_post_need=0 | pop_deferred_calls=22 pop_deferred_pages=65536 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=395 normal_pre_need=1 normal_flushes=1 normal_flushes_active=0 | pop_normal_calls=0 pop_normal_pages=0
(XEN) [   15.961998] XL014 SUMMARY: noflush_pages=131072 noflush_pre_need=97657 noflush_pre_pending=0 noflush_post_need=0 | pop_deferred_calls=45 pop_deferred_pages=131072 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=790 normal_pre_need=83 normal_flushes=83 normal_flushes_active=0 | pop_normal_calls=0 pop_normal_pages=0
(XEN) [   16.922160] XL014 SUMMARY: noflush_pages=196608 noflush_pre_need=163193 noflush_pre_pending=0 noflush_post_need=0 | pop_deferred_calls=69 pop_deferred_pages=196608 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=1185 normal_pre_need=85 normal_flushes=85 normal_flushes_active=0 | pop_normal_calls=0 pop_normal_pages=0
```

Scenario B (3/3 runs — live benign PV64 `xl014-balloon` on dedicated pCPU 1 freeing `0x27b400..0x27b5ff` while dom0 concurrently creates stock `test-hvm64-example`; exact MFNs `0x27b5fa` and `0x27b5f2` show `pre_need=1`, `filter_mask=0x2`, `post_need=0`, `pop_need=0`, `flush=0`; +21 pending pages/run skipped) and final `xen43` totals:
```
[2026-12-21 11:39:46] XL014-PV: decrease_reservation nr=512 rc=512 first_mfn=0x27b400 last_mfn=0x27b5ff
(XEN) [   17.520152] XL014 pop_deferred d8 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5fa pre_need=1 post_need=0 pop_need=0 ts=0x25ded now=0x2624c filter_mask=0x2
(XEN) [   17.537242] XL014 pop_deferred d8 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5f2 pre_need=1 post_need=0 pop_need=0 ts=0x25ded now=0x26252 filter_mask=0x2
(XEN) [   19.834864] XL014 pop_normal d7 order=0 pages=64 creation_finished=1 cum_normal_pre_need=181 cum_normal_flushes=181 cum_normal_active=1
(XEN) [   19.871884] XL014 SUMMARY: noflush_pages=262144 noflush_pre_need=196863 noflush_pre_pending=21 noflush_post_need=0 | pop_deferred_calls=92 pop_deferred_pages=262144 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=1644 normal_pre_need=181 normal_flushes=181 normal_flushes_active=1 | pop_normal_calls=1 pop_normal_pages=64

(XEN) [   20.640680] XL014 pop_deferred d10 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5fa pre_need=1 post_need=0 pop_need=0 ts=0x27275 now=0x27705 filter_mask=0x2
(XEN) [   20.655307] XL014 pop_deferred d10 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5f2 pre_need=1 post_need=0 pop_need=0 ts=0x27275 now=0x27709 filter_mask=0x2
(XEN) [   22.814156] XL014 SUMMARY: noflush_pages=327680 noflush_pre_need=262398 noflush_pre_pending=42 noflush_post_need=0 | pop_deferred_calls=120 pop_deferred_pages=327680 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=2103 normal_pre_need=215 normal_flushes=215 normal_flushes_active=2 | pop_normal_calls=2 pop_normal_pages=128

(XEN) [   23.661853] XL014 pop_deferred d12 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5fa pre_need=1 post_need=0 pop_need=0 ts=0x287ca now=0x28c17 filter_mask=0x2
(XEN) [   23.679119] XL014 pop_deferred d12 order=0 pages=8 saw_need=0 flush=0 sample_mfn=0x27b5f2 pre_need=1 post_need=0 pop_need=0 ts=0x287ca now=0x28c20 filter_mask=0x2
(XEN) [   25.793678] XL014 SUMMARY: noflush_pages=393216 noflush_pre_need=327933 noflush_pre_pending=63 noflush_post_need=0 | pop_deferred_calls=150 pop_deferred_pages=393216 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=2562 normal_pre_need=243 normal_flushes=243 normal_flushes_active=3 | pop_normal_calls=3 pop_normal_pages=192

(XEN) [   28.724939] XL014 SUMMARY: noflush_pages=458752 noflush_pre_need=393431 noflush_pre_pending=63 noflush_post_need=0 | pop_deferred_calls=173 pop_deferred_pages=458752 pop_deferred_saw_need=0 pop_deferred_flushes=0 | normal_pages=3021 normal_pre_need=338 normal_flushes=338 normal_flushes_active=3 | pop_normal_calls=4 pop_normal_pages=256
```

#### 3. Shipped Qubes Fedora 41 `xen-syms` codegen (`logs/codegen-shipped-xen-syms.log`)

Both `build-r44/xen/xen-syms` (`alloc_heap_pages` + inlined `populate_physmap` in `do_memory_op`) and `build-r43/xen/xen-syms` (`alloc_heap_pages` + `populate_physmap`) compile the exact zeroing store before the deferred read:
```
# r44 alloc_heap_pages:
ffff82d04023603f: and    $0x40,%r10d            # MEMF_no_tlbflush (1<<6)
ffff82d040236063: movq   $0x0,0x10(%rax)        # init_free_page_fields(): zeroes union u (0x10..0x17, incl. need_tlbflush at 0x14)
ffff82d04023609f: test   %r10d,%r10d
ffff82d0402360a2: jne    ffff82d040236060       # skips 0x14(%rax) check under MEMF_no_tlbflush, jumps straight to zeroing
ffff82d0402360a4: movzbl 0x14(%rax),%edx
# r44 do_memory_op (inlined populate_physmap):
ffff82d04023338b: movzbl 0x14(%rax),%r9d        # reads already-zeroed page[j].u.free.need_tlbflush
ffff82d040233390: test   %r9b,%r9b
ffff82d040233393: je     ffff82d040233405

# r43 alloc_heap_pages:
ffff82d040232b3b: and    $0x40,%r8d             # MEMF_no_tlbflush (1<<6)
ffff82d040232b53: movq   $0x0,0x10(%rax)        # init_free_page_fields(): zeroes union u (0x10..0x17)
ffff82d040232b8f: test   %r8d,%r8d
ffff82d040232b92: jne    ffff82d040232b50       # skips 0x14(%rax) check under MEMF_no_tlbflush
ffff82d040232b94: movzbl 0x14(%rax),%edx
```

### Normal-use check

- On both `XL-014-r44` and `XL-014-r43`, every unmodified upstream `test-pv64-example` (3/3), `test-hvm64-example` (7/7), and benign `xl014-balloon` (4/4) run booted and exited with `Test result: SUCCESS`.
- On the same booted hypervisors, allocations without `MEMF_no_tlbflush` — specifically the post-creation `XENMEM_populate_physmap` calls (`creation_finished=1`) from `xl014-balloon` as well as other post-creation guest allocations — observed `u.free.need_tlbflush == 1` in `alloc_heap_pages()` and invoked `filtered_flush_tlb_mask()` (`normal_flushes=848`, `normal_flushes_active=3` on `xen44`; `normal_flushes=338`, `normal_flushes_active=3` on `xen43`). This confirms that `mark_page_free()`, `accumulate_tlbflush()`, and `filtered_flush_tlb_mask()` work normally when `MEMF_no_tlbflush` is not set, and that the zero flushes during `!d->creation_finished` are caused solely by `init_free_page_fields()` wiping `u.free.need_tlbflush`.

### Evidence tier and scope notes

- **Live pre-fix instrumented hypervisor reproduction (`xen44` release and `xen43` release, `CONFIG_DEBUG=n`, KSM off):** directly proves the `X44-0134-01` / `X44-0137-02` defect 3/3 on both `r44` and `r43`, including 3/3 runs where Xen's own `tlbflush_filter()` confirmed pCPU 1 (`filter_mask=0x2`) required a hardware TLB shootdown on exact reallocated PV64 pages and 0 flushes were performed.
- **Shipped binary codegen check (`objdump`):** confirms the identical unpatched code sequence in the Fedora 41 Qubes builds `build-r44/xen/xen-syms` and `build-r43/xen/xen-syms`, matching `xen-hypervisor-4.19.6-9.fc41.x86_64` installed on bare-metal Qubes OS 4.3.2 (`perf2bm`).
- **Not exercised in this lane:** No cross-domain stale-TLB memory-read/write exploit guest was written or run (by lane scope and `XV-014/VERIFY.md` guidance); Consequence 2 (`stash_allocation()` preemption path in `r44`) was not separately triggered; and in the unpinned 4-vCPU Credit2 run (`Scenario C`), dom0 vCPUs ran on the PV64 guest's pCPU during domain creation (`filter_mask=0`), whereas keeping pCPU 1 dedicated away from dom0 (`Scenario B`) consistently reproduced `filter_mask=0x2` across all 3 runs on both trees.
