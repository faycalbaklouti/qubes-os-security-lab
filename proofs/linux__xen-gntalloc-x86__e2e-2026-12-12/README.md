# Linux xen/gntalloc page leak and x86/xen discontig free order: tests on bare-metal Qubes OS

Two small Linux Xen fixes, each tested in a throwaway guest on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off). Both kernels were built from the same sources and config (torvalds/linux `c7e6e95444f8`). Without the gntalloc fix, failed allocations leak pages until the guest refuses every new gntalloc allocation. The x86/xen bug is latent: no in-tree caller can trigger it, so a test module drove the race.

Both patches were sent as anonymous `[RFC PATCH]` submissions on 12 December 2026 to the Xen maintainers, xen-devel and LKML, and the x86/xen one also to the x86 maintainers. Neither patch claims a security impact.

## Result

| Fix | Unpatched | Patched |
|---|---|---|
| gntalloc, PVH guest with 6 grefs in use | 7 failed requests leaked 7 pages, then every allocation was refused | 40 failed requests leaked 0 pages, allocations kept working |
| x86/xen, PV guest, race driven by a test module | wrong order in 29 of 47 boots: 24x `BUG: Bad page state`, 3x `kernel BUG` + panic | right order in 16 of 30 boots, no errors |

Setup, commands and raw logs: [xen-2/README.md](xen-2/README.md) for gntalloc and [xen-1/README.md](xen-1/README.md) for x86/xen.

## What each patch fixes

`xen/gntalloc: fix page leak and gref_size underflow in add_grefs()`: each `IOCTL_GNTALLOC_ALLOC_GREF` that fails part way leaks one page and leaves the driver's count one too low. Once the failures outnumber the grefs in use, every later gntalloc allocation in the guest fails with `ENOSPC`.

`x86/xen: free the unused discontig frames array with its own order`: Two racing callers with different orders above 9 make the loser free its array with the wrong (larger) order.

## Not covered

The gntalloc `alloc_page()` failure path was not triggered, only the grant-failure path. For x86/xen, Xen refused the memory exchange itself, so only the array handling before the exchange ran.

## Files

- `kits/xen-gntalloc/`, `kits/xen-x86/`: the patches as mailed, except that the proof link in each points here.
- `xen-2/`: gntalloc test program, driver script, per-guest libvirt override, raw logs.
- `xen-1/`: discontig race test module, driver script, per-boot console logs ([`logs/console-by-boot/`](xen-1/logs/console-by-boot/)) and [`logs/boots.tsv`](xen-1/logs/boots.tsv). The guest's whole console log, which the x86 record also lists, is not in the published folder.
- `kernels/`: how the KASAN-free test kernels were built and installed, and why the KASAN builds were not used.

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
