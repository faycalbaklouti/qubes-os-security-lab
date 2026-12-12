# x86/xen: `alloc_discontig_frames()` frees the unused array with the wrong order (end-to-end test)

Patch: `kits/xen-x86/0001-x86-xen-free-the-unused-discontig-frames-array-with-.patch`
(split out of the former `xen` series, patch 1/3).

**Result.** On the unpatched kernel, when two callers race into `alloc_discontig_frames()` and the one with the
larger order installs its array first, the other one frees its order-1 array as order 2. That happened in 29 of
47 boots. In 24 of them the kernel logged `BUG: Bad page state` from `alloc_discontig_frames()` right away, and in 3
more the guest kernel hit `kernel BUG` in the page allocator about a second later and panicked. On the patched
kernel the same case happened in 16 of 30 boots, every time with the right order and with no error.

**Scope.** No in-tree caller can produce this race today. On x86 the only caller that can grow the array,
`xen_swiotlb_alloc_coherent()`, allocates its region with `__get_free_pages()` first, so it never asks for more
than `MAX_PAGE_ORDER` (10). Two callers that both ask for order 10 free correctly. The test therefore calls the
real, unexported `xen_create_contiguous_region()` of the running kernel directly from a test module, with orders 10
and 11. This is a latent bug fix with no user-visible impact today.

## Setup

| Item | Value |
|---|---|
| Host | bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), Intel Xeon E-2386G, 6 pCPUs, SMT off, KSM off (`/sys/kernel/mm/ksm/run` = 0), dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da` |
| Guest | throwaway AppVM `e2e-gx-pv` (template `fedora-44-xfce`), `virt_mode=pv`, 2 vCPUs, 1000 MB, `maxmem=0`, no network, GUI off |
| Unpatched kernel | `7.4.0-rc6-gxnkstock`, torvalds/linux `c7e6e95444f8ce006354c276220cbcf1948d086a` |
| Patched kernel | `7.4.0-rc6-gxnkpatched`, `d6c58c1e348661eaee7801c45b444697946e2ab8` (base + the six GX patches; this one is `bdf9a1cc52b0`) |
| Config | Qubes kernel config (`qubes-linux-kernel` `e5a69ec5ac2d`) + `CONFIG_DEBUG_VM=y`, `CONFIG_KPROBES=y`, `CONFIG_PAGE_OWNER=y`, `CONFIG_DEBUG_KMEMLEAK=y`; identical for both kernels apart from `LOCALVERSION` (`../kernels/`) |

The shared GX kernels (`7.4.0-rc6-gx{stock,patched}`) have `CONFIG_KASAN=y` and do not boot as Xen guests (PV:
page fault in `xen_start_kernel` on a KASAN shadow address; PVH: triple fault in `xen_pvh_init`;
`../kernels/smoke-kasan-gxstock/`). The kernels used here are the same sources and config with KASAN switched off
(`../kernels/build_nk.sh`, `../kernels/config-diff-vs-gx.config.txt`). They were installed as Qubes VM kernels with
`qubes-prepare-vm-kernel` and selected with `qvm-prefs e2e-gx-pv kernel <kver>`.

## Test

`test/discontig_race.c` (built against each kernel's build tree) and `test/run_a.sh` (dom0 driver).

- `mode=race`: two kthreads bound to vCPU 0 and vCPU 1 spin on a barrier, then call
  `xen_create_contiguous_region()` with order 11 (thread A) and order 10 (thread B) on regions the module allocated
  (adjacent order-10 blocks for A). Both are above the boot-time array (order 9), so both may enter
  `alloc_discontig_frames()`. B allocates its array with order 10 - 9 = 1. A kprobe on `free_pages()` records the
  order each test thread frees with. The array only grows, so there is one race per boot.
- Result per boot: `B_FIRST` (B installed first, A replaced it: no bug possible), `B_LOST_WRONG_ORDER` (B freed its
  order-1 array as order 2), `B_LOST_RIGHT_ORDER` (B freed it as order 1).

```
dom0# bash run_a.sh 7.4.0-rc6-gxnkstock   nkstock   30
dom0# bash run_a.sh 7.4.0-rc6-gxnkpatched nkpatched 30
```

## Results

Counted per guest boot from the console log (`logs/boots.tsv`, one file per boot in `logs/console-by-boot/`):

| Kernel | Race boots | B lost the race | B freed with | then `Bad page state` | then `kernel BUG` + panic | no message |
|---|---|---|---|---|---|---|
| unpatched (`logs/a-nkstock-run1`, `logs/a-nkstock`) | 47 (17 + 30) | 29 | order 2 (all 29) | 24 | 3 | 2 |
| patched (`logs/a-nkpatched`) | 30 | 16 | order 1 (all 16) | 0 | 0 | 16 |

In the other boots B installed first (19 unpatched, 14 patched), where the bug can't happen. The 3 panics
(console boots 16, 62, 75) came within about a second of the wrong free, in other tasks freeing memory:

```
discontig_race: RESULT B_LOST_WRONG_ORDER (B allocated its array with order 1, freed with order 2)
page dumped because: VM_BUG_ON_PAGE(pfn & ((1 << order) - 1))
kernel BUG at mm/page_alloc.c:950!
Oops: invalid opcode: 0000 [#1] SMP NOPTI
RIP: e030:__free_one_page+0x5ec/0x6f0
Kernel panic - not syncing: Fatal exception
```

Unpatched (`logs/console-by-boot/`, verbatim, module list trimmed):

```
BUG: Bad page state in process dcrace-B  pfn:162ea
page: refcount:1 mapcount:0 mapping:0000000000000000 index:0x0 pfn:0x162ea
flags: 0xfffffc0000000(node=0|zone=1|lastcpupid=0x1fffff)
page dumped because: nonzero _refcount
CPU: 1 UID: 0 PID: 647 Comm: dcrace-B Tainted: G        W  OE       7.4.0-rc6-gxnkstock #1 PREEMPT(full)
Call Trace:
 <TASK>
 dump_stack_lvl+0x64/0x80
 bad_page+0x62/0x80
 __free_frozen_pages+0x74d/0x800
 ? free_pages+0x9/0x70
 ? __pfx_worker+0x10/0x10 [discontig_race]
 alloc_discontig_frames+0x88/0xf0
 xen_create_contiguous_region+0x188/0x1b0
 ? __schedule+0x2c8/0x720
 ? __pfx_worker+0x10/0x10 [discontig_race]
 worker+0x6d/0x130 [discontig_race]
 kthread+0xe9/0x120
 ...
discontig_race: mode=race thread=A cpu=0 order=11 rc=-12 frees=1
discontig_race:   thread=A free_pages(order=0)
discontig_race: mode=race thread=B cpu=1 order=10 rc=-12 frees=1
discontig_race:   thread=B free_pages(order=2)
discontig_race: RESULT B_LOST_WRONG_ORDER (B allocated its array with order 1, freed with order 2)
```

Patched (`logs/a-nkpatched/race-1.txt`, verbatim):

```
discontig_race: mode=race thread=A cpu=0 order=11 rc=-12 frees=1
discontig_race:   thread=A free_pages(order=0)
discontig_race: mode=race thread=B cpu=1 order=10 rc=-12 frees=1
discontig_race:   thread=B free_pages(order=1)
discontig_race: RESULT B_LOST_RIGHT_ORDER (B allocated its array with order 1, freed with order 1)
```

## Normal use (both kernels, first boot of each run in `run.log`)

| Check | Unpatched | Patched |
|---|---|---|
| PV boot, `systemctl is-system-running` | `running` | `running` |
| `qvm-run` (qrexec) as user and root | OK | OK |
| single thread, order 9 (no array growth) | no free, `rc=-12` | no free, `rc=-12` |
| single thread, order 10 (grows the array once) | old array freed with order 0, `rc=-12` | same |
| warnings other than the two boot ones below | none | none |

## Not covered, caveats

- The memory exchange itself (`XENMEM_exchange`) failed in this domU on both kernels for every order tried (9, 10,
  11), so `xen_create_contiguous_region()` returned `-ENOMEM` each time and the regions were remapped to their
  original frames. Only the array handling before the exchange was exercised, never a successful exchange.
- The race is driven by a test module that calls an unexported function with an order (11) no in-tree caller uses.
- Both kernels log the same two warnings at boot, unrelated to this change:
  `WARNING: include/linux/pgtable.h:363 at xen_end_context_switch+0x4c/0x50` and
  `WARNING: include/linux/pgtable.h:320 at xen_start_context_switch+0x62/0x70`.
- PV dom0 (where this code also runs) was not tested; the code path is the same in a PV domU.
- Other lanes swapped `qubes-core-dom0` (qubesd) on the host during these runs; this only caused retried qube
  starts (`logs/aborted-a-nkpatched-qubesd-restarts`, and boots 18 to 30 of `logs/a-nkstock-run1`, which used an
  earlier `run_a.sh` without retries). It does not touch the guest kernels.

## Files

- `test/discontig_race.c`, `test/Makefile`, `test/run_a.sh`
- `logs/a-nk*/run.log` (dom0 driver output), `logs/a-nk*/race-N.txt` (module output per boot)
- `logs/console-all-e2e-gx-pv.log` (the qube's whole Xen console log, all boots of both kernels),
  `logs/console-by-boot/NN-<kernel>.log` (the same split per boot), `logs/boots.tsv` (per-boot summary)
- `../kernels/` (build script, config, KASAN smoke failure)
