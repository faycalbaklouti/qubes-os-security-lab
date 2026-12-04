# Repair Summary — `11331c-linux-xen-gntdev.patch` (`gntdev_get_unmapped_area()` Index-Reuse Bypass)

## 1. Defect Repaired (`neon-80-patch-review/report.md` Section 3.7)

In the prior `11331c-linux-xen-gntdev.patch` (`f47e44d8406db59f3f87320776bdb9a524d96d5b208d7826fc8256179d151f56`), `gntdev_get_unmapped_area()` rejected `mremap()` relocations before `move_vma()` / `move_page_tables()` by looking up `(pgoff, count)` in `priv->maps` and rejecting any map with `atomic_read(&map->in_use) != 0`.

However, a caller could bypass that pre-flight check with the 5-step sequence:

1. `IOCTL_GNTDEV_MAP_GRANT_REF(count=1)` -> allocates `map1` at `index = 0` (`in_use = 0`).
2. `mmap(..., offset=0)` -> creates `vma1` (`vm_pgoff = 0`, `map1->in_use = 1`, `map1->users = 2`).
3. `IOCTL_GNTDEV_UNMAP_GRANT_REF(index=0, count=1)` -> unlinks `map1` from `priv->maps` while `vma1` remains mapped (`map1->users = 1`).
4. `IOCTL_GNTDEV_MAP_GRANT_REF(count=1)` -> `gntdev_add_map()` saw `priv->maps` empty and reassigned `index = 0` to a fresh `map2` (`map2->in_use = 0`).
5. `mremap(vma1, 4096, 4096, MREMAP_MAYMOVE | MREMAP_FIXED, new_addr)` -> `vrm_set_new_addr()` called `gntdev_get_unmapped_area(filp, new_addr, 4096, pgoff=0, ...)`, which matched `map2` (`in_use == 0`) instead of `map1` and succeeded, allowing execution to enter `move_page_tables()` / `gntdev_invalidate()` on `map1` before `gntdev_vma_mremap()` returned `-EINVAL`.

## 2. Summary of Fix

- **`drivers/xen/gntdev-common.h` & `drivers/xen/gntdev.c`:**
  - Added `struct list_head reapable_maps` to `struct gntdev_priv` (protected by `priv->lock`) and `unsigned int vma_count`, `bool reap_linked`, and `struct list_head reap_node` to `struct gntdev_grant_map`.
  - Tracked live VMAs per `gntdev_grant_map` across `gntdev_mmap()` (including `out_unlock_put` and `out_put_map` error unwinds), `gntdev_vma_open()` (`fork()`), and `gntdev_vma_close()`.
  - Updated `gntdev_ioctl_unmap_grant_ref()` so that unlinking a `grant_map` with `map->vma_count > 0` parks it in sorted `index` order on `priv->reapable_maps` (`gntdev_add_reapable_map()`) until the final VMA closes in `gntdev_vma_close()` (with defensive cleanup in `gntdev_release()`).
  - Updated `gntdev_add_map()` to perform a linear sorted walk across **both** `priv->maps` and `priv->reapable_maps` (with 64-bit `INT_MAX` overflow protection returning `-ENOSPC`), guaranteeing no `[index, index + count)` range can be reused while any VMA for an unlinked `grant_map` remains alive, while immediately reclaiming the index range once the last VMA closes.
  - Hardened `gntdev_get_unmapped_area()` and `gntdev_ioctl_unmap_grant_ref()` page-alignment/bounds checks and widened `map->index << PAGE_SHIFT` shifts to `uint64_t`.
  - Preserved all existing `11331c` fixes intact (`map->unmap_data[count]` pre-allocation, `map->lock` synchronization, `.may_split`, `.mremap`, `gntdev_vma_find_normal_page()` bounds checks, and `gntdev-dmabuf` export/import race fixes).

## 3. Verification Results

| Check | Artifact / Log | Result |
|---|---|---|
| **Updated Patch** | `11331c-linux-xen-gntdev.patch` (`SHA-256: a1d115bc02b31dd8f84764b9ad0fe7411d39a1e871599a45a3adeae9c282372f`) | Exported cleanly from `qubes-r4.3-base` (`ba4fc73ae2d24f6bd2fcec46b8ca72945379c246`) |
| **Standalone Apply (`-F0` & `git am`)** | `git-am-series.log` | `patch --dry-run -p1 -F0`, `git apply --check --whitespace=error`, `git am --whitespace=error`, and `git apply -R --check` **PASS** |
| **14-Patch Series (Forward & Reverse)** | `git-am-series.log` | All 14 `linux-kernel/*.patch` apply cleanly via `git am --whitespace=error` in **both forward and reverse order** with identical resulting tree `f697b3966da5c1b8e3d494bb65109eda1c511cd6` (**PASS**) |
| **Strict Kbuild (`-Wall -Wextra -Wno-unused-parameter -Werror`)** | `11331c-kbuild.log`, `mod-obj/xen-gntdev.ko` (`SHA-256: 29adf4fc4be0f92e37b33761a804f5b2c9f6d9e35a5c32f60327a84345a5c344`) | `gntdev.o`, `gntdev-dmabuf.o`, and `xen-gntdev.ko` built against Linux `6.18.65+` with zero warnings/errors (**PASS**) |
| **Existing Wave 3 ASan/UBSan/LSan Suite** | `11331c-asan.log` (Suite 1: `test_11331c.c`) | Unmodified harness: `PRE-FIX exit=1` -> `POST-FIX exit=0` (**PASS**) |
| **Existing Adversarial Round 1 PoC** | `11331c-asan.log` (Suite 2: `poc_11331c_mremap_pv.c`) | Unmodified PoC: `destroyed_old_vma=0, pv_pte_crash=0`, `exit=0` (**PASS**) |
| **New Index-Reuse Differential ASan/UBSan/LSan Test** | `11331c-asan.log` (Suite 3: `test_11331c_mremap_index_reuse.c`) | Identical C harness (`Zero #ifdef/-D`): **PRE-REPAIR (`f47e44d8...`) `exit=1`** (`mreq2.index=0x0`, `destroyed_vma1_grants=1`, `pv_pte_crash=1`) -> **POST-REPAIR (`a1d115bc...`) `exit=0`** (`mreq2.index=0x1000`, `mremap` rejected with `-EINVAL` before `gntdev_invalidate()`, fork/multipage/failed-`mmap` unwind & post-`munmap` index reclamation verified, zero ASan/UBSan/LSan errors) (**PASS**) |
