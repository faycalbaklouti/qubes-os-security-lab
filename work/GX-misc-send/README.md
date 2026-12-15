# Linux Xen fixes: xen/gntalloc page leak and x86/xen discontig frames free order (end-to-end tests)

Two small Linux fixes, each tested on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off) in a throwaway guest, with
the unpatched and the patched kernel built from the same sources and config (torvalds/linux `c7e6e95444f8`).

| Patch | What breaks without it | Unpatched | Patched | Details |
|---|---|---|---|---|
| `xen/gntalloc: fix page leak and gref_size underflow in add_grefs()` | Each `IOCTL_GNTALLOC_ALLOC_GREF` that fails part way leaks one page and leaves the driver's count one too low; once the failures outnumber the grefs in use, every later gntalloc allocation in the guest fails with `ENOSPC` | PVH guest, 6 grefs in use: 7 failed requests, 7 pages leaked, then every allocation refused | 40 failed requests, 0 pages leaked, allocations keep working | [xen-2/README.md](xen-2/README.md) |
| `x86/xen: free the unused discontig frames array with its own order` | **Latent today**: no in-tree caller can trigger it. Two racing callers with different orders above 9 make the loser free its array with the wrong (larger) order | PV guest, race driven by a test module: wrong order in 29 of 47 boots (24x `BUG: Bad page state`, 3x `kernel BUG` + panic) | right order in 16 of 30 boots, no errors | [xen-1/README.md](xen-1/README.md) |

Neither patch claims a security impact. Untested scope: the gntalloc `alloc_page()` failure path was not triggered
(only the grant-failure path), and for x86/xen Xen refused the memory exchange itself, so only the array handling
before the exchange ran.

## Files

- `kits/xen-gntalloc/`, `kits/xen-x86/`: the patches as mailed, except that the proof link in each points here.
- `xen-2/`: gntalloc test program, driver script, per-guest libvirt override, raw logs.
- `xen-1/`: discontig race test module, driver script, per-boot console logs (`logs/console-by-boot/`, also the
  whole console in `logs/console-all-e2e-gx-pv.log`), `logs/boots.tsv`.
- `kernels/`: how the KASAN-free test kernels were built and installed, and why the KASAN builds were not used.
