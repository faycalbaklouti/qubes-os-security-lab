# Findings for Chunk Q44-G-0083

## LEAD Q44-G-0083-01 | qubes-vmm-xen-stubdom-linux/qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch:44 | Early return on `was_dma` omits `pentry == NULL`, leaking chained foreign DMA mappings and interacting with chained lock-underflow paths

- **Trust boundary & call chain**:
  - Boundary: `guest -> stubdom` (untrusted HVM guest triggering DMA on emulated devices -> Linux stubdomain `qemu-system-i386`).
  - Call chain: HVM guest DMA submission on an emulated PCI/USB/IDE/NIC device (for example `usb-ehci` + `usb-tablet`, `nec-usb-xhci`, `piix3-ide`, `rtl8139`, or `e1000`) -> `dma_memory_map()` -> `address_space_map()` -> `xen_map_cache(..., lock=true, dma=true)` -> `xen_map_cache_unlocked()` (allocates a chained `MapCacheEntry` when the bucket head is locked or lacks a valid page); upon DMA completion -> `address_space_unmap()` -> `xen_invalidate_map_cache_entry()` -> `xen_invalidate_map_cache_entry_unlocked()` (`hw/xen/xen-mapcache.c:558-615`, patched by `qubes-vmm-xen-stubdom-linux/qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch:23-51`).

- **Attacker-controlled inputs, vulnerable code, and failure mode**:
  - The HVM guest controls DMA guest physical addresses (`paddr_index`), DMA transfer lengths (`size`), concurrent in-flight DMA counts (e.g., scatter-gather descriptors or NAKed USB transfers holding bucket heads locked), and its own physmap state (`XENMEM_decrease_reservation` / `XENMEM_populate_physmap`).
  - Verbatim code (`0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch:35-51`):
    ```c
    +    was_dma = reventry->dma;
         QTAILQ_REMOVE(&mc->locked_entries, reventry, next);
         g_free(reventry);
     
    @@ -601,6 +603,12 @@ static void xen_invalidate_map_cache_entry_unlocked(MapCache *mc,
             return;
         }
     
    +    /* Keep valid foreign DMA mappings available for subsequent requests. */
    +    if (was_dma && !(entry->flags & (XEN_MAPCACHE_ENTRY_GRANT |
    +                                     XEN_MAPCACHE_ENTRY_DUMMY))) {
    +        return;
    +    }
    +
         ram_block_notify_remove(entry->vaddr_base, entry->size, entry->size);
         if (entry->flags & XEN_MAPCACHE_ENTRY_GRANT) {
             rc = xengnttab_unmap(xen_region_gnttabdev, entry->vaddr_base,
    ```
  - What goes wrong:
    1. Line `49` (`ram_block_notify_remove` followed by `xengnttab_unmap`/`munmap` and unlinking) is the unmap path executed when `entry->lock == 0` for chained bucket entries (`pentry != NULL`, as well as bucket heads in QEMU 11.x). Because `0003:44-47` returns early whenever `was_dma` is set without checking `pentry == NULL`, every chained foreign DMA entry (`pentry != NULL`) stays permanently linked in `mc->entry[bucket]->next` and mapped in QEMU's virtual address space (`xenforeignmemory_map2`) instead of being unlinked, unmapped, and freed.
    2. By triggering `K` concurrent colliding DMA transfers in bucket `i` and releasing them, then repeating across buckets `0 .. nr_buckets - 1`, a guest can accumulate up to `K * nr_buckets` permanently cached foreign DMA mappings (bypassing `mc->max_mcache_size`), consuming Linux VMAs, page tables, `MapCacheEntry` structs, and `valid_mapping` bitmaps inside the ~144 MiB stubdomain. When bucket heads are unlocked (`head->lock == 0`), subsequent single DMA requests remap the head slot without reusing or pruning the `K - 1` unlocked chained entries behind it.
    3. In upstream QEMU `hw/xen/xen-mapcache.c` (verified in tracker `03-xen-mapcache-chained-address-match.diff:704-730` and `v-w2-qstub-verdict.json:103` on QEMU 9.0.2 and QEMU master `7223ad1c9ba3` / `11.1.92`), `xen_invalidate_map_cache_single()` iterates only bucket heads `&mc->entry[i]` and never walks `entry->next`. Chained foreign DMA entries retained by `0003` therefore survive `xen_invalidate_map_cache()` (`IOREQ_TYPE_INVALIDATE` / ballooning / OOM flush), keeping old guest GFNs pinned in Xen and leaving stale foreign mappings cached until stubdomain teardown.
    4. Retaining released DMA entries at `lock == 0` also interacts with upstream QEMU's `(paddr_index, size)`-only entry matching (`QSTUB-03`): if bucket-head `entry0` is released first (kept cached at `lock == 0` by `0003`) and chained `entry1` with identical `(paddr_index, size)` is released next, `xen_invalidate_map_cache_entry_unlocked()` matches `entry0` first and decrements `entry0->lock` from `0` to `UINT32_MAX` (unsigned underflow) while leaking `entry1` at `lock == 1`.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: Any default R4.4 HVM qube using `qubes-vmm-xen-stubdom-linux` (QEMU `11.1.3` with `0003` applied first in `qemu/patches/series:1`) with any DMA-capable emulated device (`usb-ehci` + `usb-tablet`, `rtl8139`, `piix3-ide`, or `nec-usb-xhci` in `-full`). Effects remain within the qube's own `<qube>-dm` stubdomain (stubdom OOM / stale DMA / Xen page pinning until stubdom exit).
  - Unverified assumptions (the upstream QEMU `11.1.3` tarball is not unpacked in `/srv/lanes/qubeswave/trees/r44`): confirm directly in QEMU `11.1.3`'s `hw/xen/xen-mapcache.c` whether (a) `xen_invalidate_map_cache_single()` still skips `entry->next`, (b) `xen_invalidate_map_cache_entry_unlocked()` still omits `vaddr_base` range checks, and (c) `xen_map_cache_unlocked()` stops at unlocked bucket heads without pruning unlocked chained entries.

- **Decisive verification observation**:
  - In a QEMU `11.1.3` build with Patch `0003` applied, map two or more concurrent locked foreign DMA regions that hash to the same bucket (creating chained `MapCacheEntry` entries with `pentry != NULL`), release all of them via `xen_invalidate_map_cache_entry()`, and then invoke `xen_invalidate_map_cache()`. Inspect the bucket chain and process mappings: with the bug, chained entries (`mc->entry[b].next != NULL`) remain linked and mapped (`mincore()` / VMA count does not return to baseline) across both unlock and full mapcache invalidation; restricting the early return in `0003:44` to `pentry == NULL` unlinks and unmaps them immediately on unlock.

- **Duplicate check**:
  - **New with respect to Patch `0003`**: `/srv/lanes/qubeswave/ref/tracker/audit/tcb/linux-xen-vchan-qemu-tcb.md:244` previously reviewed Patch `0003` and marked it clean based on the `GRANT`/`DUMMY` exclusion while assuming `xen_invalidate_map_cache()` unmaps unlocked foreign DMA entries. Related upstream QEMU `xen-mapcache.c` bugs (missing `vaddr_base` match and head-only `xen_invalidate_map_cache_single()`) were previously tracked in `history.tsv` (`QubesOS/qubes-issues#11326`, `ADV:RETRACTED-00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf`, `v-w2-qstub-verdict.json` `QSTUB-03`, `03-xen-mapcache-chained-address-match.diff`), which did not flag `0003`'s missing `pentry == NULL` check.

- **Other tree (`r43`) comparison**:
  - **Absent in `r43`**: `0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch` exists only in `r44` (QEMU `11.1.3`); `r43` uses QEMU `9.0.2` without this patch.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-vmm-xen-stubdom-linux/qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch:<patch:hw/xen/xen-mapcache.c>` and `qubesidx.py query "xen mapcache chained entry unlock leak foreign memory mapping unmap"`.
  - Checked hits:
    - `qubes-gui-daemon/gui-daemon/xside.c:release_mapped_mfns` (3963-3971): unconditionally calls `xcb_shm_detach()` and clears `vm_window->shmseg = QUBES_NO_SHM_SEGMENT`; clean.
    - `qubes-gui-daemon/shmoverride/shmoverride.c:mmap_mfns` (91-113) and `mmap_grant_refs` (115-123): frees temporary `pfntable` immediately after `xc_map_foreign_pages()`; no chained cache retention; clean.
    - `qubes-vmm-xen-stubdom-linux/qemu/patches/0006-Do-not-access-dev-mem-in-MSI-X-PCI-passthrough-on-Xe.patch` (35-165): removes `/dev/mem` mappings rather than caching them; clean.
  - No cross-repo variant found.

- **Confidence**: `medium` — the missing `pentry == NULL` guard at `0003:44-47` is directly visible in the patch and unconditionally catches chained entries flowing into `ram_block_notify_remove()`, but exact `xen_invalidate_map_cache_single()` and `xen_map_cache_unlocked()` behavior in QEMU `11.1.3` must be confirmed against the unpacked upstream QEMU `11.1.3` source.

---

## LEAD Q44-G-0083-02 | qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:167 | Unfreed `surface->xen_refs` heap leak, guest-reachable `assert(data != NULL)` abort, and unchecked `NULL` `surface->image` dereference

- **Trust boundary & call chain**:
  - Boundary: `guest -> stubdom` (untrusted HVM guest programming VGA/Bochs VBE registers -> Linux stubdomain `qemu-system-i386`).
  - Call chain: HVM guest VGA/VBE register writes -> `qubesgui_pv_refresh()` (30 ms display timer) -> `qemu_console_hw_update()` -> `vga_update_display()` -> `vga_draw_graphic()` (`0004-QubesGUI-display-options.patch:25-30`, forces `allocate_surface = true`) -> `qemu_create_displaysurface()` -> `qemu_create_displaysurface_from()` (`ui/display-surface.c:47`, patched by `qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:167-175`).

- **Attacker-controlled inputs, vulnerable code, and failure mode**:
  - The HVM guest controls display `width`, `height`, bit depth (via Bochs VBE `VBE_DISPI_INDEX_XRES`/`YRES`/`BPP`), and display mode-switch frequency.
  - Verbatim code (`0004-QubesGUI-display-options.patch:167-176`):
    ```c
    +        data = qubesgui_alloc_surface_data(width, height, &surface->xen_refs);
    +        assert(data != NULL);
    +        surface->image = pixman_image_create_bits(format,
    +                                                  width, height,
    +                                                  (void *)data, linesize);
    +        pixman_image_set_destroy_function(surface->image,
    +                                          qubesgui_free_image_data,
    +                                          NULL);
             surface->flags = QEMU_ALLOCATED_FLAG;
         }
    ```
  - What goes wrong:
    1. **Heap leak (`surface->xen_refs`) leading to stubdom OOM**: `qubesgui_alloc_surface_data(width, height, &surface->xen_refs)` allocates `*refs = calloc(pages, sizeof(uint32_t))` (up to 16 KiB per 16 MiB surface) and stores it in `surface->xen_refs`, but `0004:172-174` passes `NULL` instead of `surface->xen_refs` as `destroy_data` to `pixman_image_set_destroy_function()`. Neither `qubesgui_free_image_data()` nor `qemu_free_displaysurface()` frees `surface->xen_refs`. Repeated guest VGA/VBE mode switches leak heap continuously until the ~144 MiB stubdomain OOM-kills QEMU.
    2. **Deterministic guest-triggered `assert(data != NULL)` stubdom abort**: `0004:168` aborts QEMU (`SIGABRT`) whenever `qubesgui_alloc_surface_data()` returns `NULL`. A guest configuring Bochs VBE 4bpp `16000x2097` requests `16000 * 2097 * 4 = 128 MiB` (32,768 Xen grant pages), exceeding the ~102 MiB available RAM in a 144 MiB stubdomain so `xengntshr_share_pages()` fails, returning `NULL` and tripping `assert(data != NULL)`.
    3. **Unchecked `NULL` return from `pixman_image_create_bits()` passed to `pixman_image_set_destroy_function()` (new in `r44`)**: Unlike upstream QEMU's `qemu_pixman_image_new_shareable(..., &error_abort)`, `pixman_image_create_bits()` (`0004:169-171`) returns `NULL` on failure (such as heap exhaustion induced by defect #1, invalid `linesize` not divisible by 4, or stride overflow). Line `172` passes `surface->image` directly to `pixman_image_set_destroy_function()` without a `NULL` check, causing an immediate `NULL` pointer dereference (`SIGSEGV`) and leaking both the grant-shared `data` buffer and `surface->xen_refs`.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: Any default R4.4 HVM qube (including `sys-net` and `sys-usb`, because `qubesgui_pv_refresh()` drives `vga_update_display()` on a 30 ms timer even when no GUI viewer is connected, per `v-w2-qstub-verdict.json:50`).
  - Threat-model scope: Impact stays inside the attacker's own `<qube>-dm` stubdomain (self-stubdom OOM / `SIGABRT` / `SIGSEGV`), without crossing into dom0 or another qube.
  - Unverified assumption: `qemu/gui-agent` submodule (`qubes-gui-agent-xen-hvm-stubdom`) is empty in `/srv/lanes/qubeswave/trees/r44`; `qubesgui_alloc_surface_data()` / `qubesgui_free_image_data()` behavior is corroborated by `ref/tracker/audit/tcb/linux-xen-vchan-qemu-tcb.md:175` and `v-w2-qstub-verdict.json:153`, and `0004:174` visibly passes `NULL` so `qubesgui_free_image_data()` cannot receive `surface->xen_refs` via `destroy_data`.

- **Decisive verification observation**:
  - (1) Switch VGA/VBE display resolutions repeatedly in an HVM guest and observe QEMU RSS / Valgrind/LSan heap allocations for `calloc(pages, sizeof(uint32_t))` growing monotonically while `surface->xen_refs` is never freed.
  - (2) Program Bochs VBE 4bpp `16000x2097` and observe `qubesgui_alloc_surface_data()` returning `NULL` and tripping `assert(data != NULL)` (`SIGABRT`).
  - (3) Trigger a `NULL` return from `pixman_image_create_bits()` (via heap exhaustion or invalid stride) and observe `SIGSEGV` inside `pixman_image_set_destroy_function(NULL, ...)`.

- **Duplicate check**:
  - Defect #1 (`xen_refs` leak via `NULL` destroy_data): previously documented in `/srv/lanes/qubeswave/ref/tracker/audit/tcb/linux-xen-vchan-qemu-tcb.md:168-179` (`LXV-05`), still unfixed in `r44`.
  - Defect #2 (`assert(data != NULL)` VBE 4bpp 128 MiB abort): previously documented in `history.tsv` (`ADV:30-MEDIUM-UPSTREAM-qemu-lsi-unplug-uaf-xen-pt-and-qubes-gui-stubdom`, `v-w2-qstub-verdict.json` `QSTUB-05`), still unfixed in `r44` and `r43`.
  - Defect #3 (unchecked `NULL` `surface->image` dereference in `pixman_image_set_destroy_function()`): **new in `r44`** (not present in `r43`'s `0004`, not listed in `history.tsv` or `ref/tracker`).

- **Other tree (`r43`) comparison**:
  - `r43/qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch` patches `ui/console.c` (QEMU `9.0.2`). It shares defect #2 (`assert(data != NULL)` at `r43/0004:152`) and lacks `pixman_image_set_destroy_function()` altogether (leaking both grant pages and `xen_refs`, tracked in `ADV:38`). Defect #3 (`pixman_image_set_destroy_function(surface->image, ...)` without a `NULL` check) is specific to `r44`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:<patch:ui/display-surface.c>` and `qubesidx.py query "pixman_image_create_bits destroy function xen_refs leak assert NULL display surface"`.
  - Checked hits:
    - `qubes-gui-daemon/gui-daemon/xside.h:put_shm_image` (317-347): validates `ASSERT_WIDTH`/`ASSERT_HEIGHT` before `xcb_shm_put_image()`; no pixman destroy callback; clean.
    - `qubes-gui-daemon/gui-daemon/trayicon.c:fill_tray_bg_and_update` (45-129) and `qubes-gui-daemon/gui-daemon/xside.c:handle_shmimage` (3227-3244): separate X11 SHM paths without `pixman_image_set_destroy_function()`.
  - No cross-repo variant found.

- **Confidence**: `high` — all three defects (`assert(data != NULL)`, `NULL` `destroy_data`, and unchecked `surface->image` into `pixman_image_set_destroy_function()`) are directly visible in `0004:167-174`.

---

## LEAD Q44-G-0083-03 | qubes-vmm-xen-stubdom-linux/qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch:51 | Signed `1 << 32` UB, unaligned `emul_mask` offset mismatch, unbounded save-back length, and `write_val >>= 32` UB in `xen_pt_pci_write_config()`

- **Trust boundary & call chain**:
  - Boundary: `guest -> stubdom` (untrusted HVM guest with a passthrough PCI device, such as default `sys-net` or `sys-usb` -> Linux stubdomain `qemu-system-i386`).
  - Call chain: HVM guest PCI configuration-space write (`0xCF8`/`0xCFC` or ECAM) -> Xen IOREQ -> QEMU `pci_host_config_write_common()` -> `xen_pt_pci_write_config(PCIDevice *d, uint32_t addr, uint32_t val, int len)` (`hw/xen/xen_pt.c:255-419`, patched by `qubes-vmm-xen-stubdom-linux/qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch:31-79`).

- **Attacker-controlled inputs, vulnerable code, and failure mode**:
  - The HVM guest controls the PCI config register offset `addr`, write width `len` (`1`, `2`, or `4` bytes), and 32-bit write value `val`.
  - Verbatim code (`0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch:51-77`):
    ```c
    +            emul_mask |= ( (1 << (reg->size * 8) ) - 1 ) << ((find_addr & 3) * 8);
    ...
         /* need to shift back before passing them to xen_host_pci_set_block. */
         val >>= (addr & 3) << 3;
     
    +    /* store emulated registers after calling their handlers */
    +    write_val = val;
    +    for (index = 0; index < len; index += emul_len) {
    +        emul_len = 0;
    +        while (emul_mask & 0xff) {
    +            emul_len++;
    +            emul_mask >>= 8;
    +        }
    +        if (emul_len) {
    +            uint32_t mask = ((1L << (emul_len * 8)) - 1);
    +            pci_default_write_config(d, addr + index, write_val & mask, emul_len);
    +        } else {
    +            emul_mask >>= 8;
    +            emul_len = 1;
    +        }
    +        write_val >>= emul_len * 8;
    +    }
    ```
  - What goes wrong:
    1. **Signed 32-bit left-shift UB (`1 << 32`) at `0005:51`**: For every 4-byte emulated PCI register (`reg->size == 4`, including all six BARs `0x10..0x24` and the expansion ROM BAR `0x30`), `reg->size * 8 == 32`. Shifting 32-bit signed `int` `1` left by `32` is C undefined behavior; on x86_64 (`shl eax, cl` masks count mod 32), `(1 << 32) - 1` evaluates to `0`, leaving `emul_mask == 0`. Consequently `pci_default_write_config()` is never called for 4-byte emulated registers, so `d->config` is never updated and `pci_update_mappings()` never remaps guest BARs.
    2. **Missing `(addr & 3) << 3` right-shift on `emul_mask` (`0005:51` vs `0005:58-76`)**: Line `51` places mask bits at dword byte offset `(find_addr & 3) * 8`, and line `58` shifts `val` right by `(addr & 3) << 3`, but `emul_mask` is never shifted right before the `index = 0..len-1` loop. Any guest write with `(addr & 3) != 0` (for example 2-byte writes at `0x06` or capability control words at `cap + 2`, or 1-byte writes at `addr & 3 != 0`) either skips declared registers or writes guest bytes to the wrong PCI config offset `addr + index`.
    3. **Unbounded `while (emul_mask & 0xff)` save-back length (`0005:64-70`)**: `emul_len` is not bounded by `index + emul_len < len`. If a narrow write (`len == 1` or `2`) touches a wider emulated register (`reg->size > len`), `pci_default_write_config(d, addr + index, write_val & mask, emul_len)` overwrites adjacent bytes in `d->config` past `addr + len` with zeroes from the upper bits of `write_val`.
    4. **32-bit right-shift UB (`write_val >>= 32`) at `0005:75`** (and `1L << 32` UB on 32-bit `long` at `0005:69`): When `emul_len == 4`, shifting `uint32_t write_val` right by `32` is C undefined behavior.
    5. **Raw shifted guest `val` passed back instead of `ro_mask`-sanitized `d->config` bytes (`0005:61, 70`)**: Passing guest-supplied `write_val` into `pci_default_write_config()` after XenPT custom handlers run can overwrite `ro_mask`-enforced bits or trigger unintended `d->w1cmask` clearing.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: Any default Qubes OS HVM qube with a passed-through PCI device (`sys-net`, `sys-usb`). Directly triggerable at runtime by guest kernel/root via PCI config writes.
  - Security scope: All writes remain within the 4096-byte PCI configuration buffer `d->config` of the guest's own passthrough device inside its own stubdomain (no cross-domain memory corruption); primary impacts are guest-triggered C UB, broken BAR remapping (`pci_update_mappings()` skipped), and corrupted emulated PCI config state.

- **Decisive verification observation**:
  - Compile stubdom QEMU with `-fsanitize=undefined` and perform (a) a 4-byte guest PCI config write to a passthrough device BAR (`0x10..0x24`): observe UBSan `shift exponent 32 is too large for 32-bit type 'int'` at `xen_pt.c` (`0005:51`), `emul_mask == 0`, and stale BAR MMIO address in guest; (b) a 2-byte write at `(addr & 3) == 2` (`PCI_STATUS` or capability register): observe `emul_mask` bits sitting in bytes `2..3` while the loop exits at `index == 2` without calling `pci_default_write_config()`; (c) a 1-byte write to a 2-byte emulated register: observe `emul_len == 2 > len` overwriting byte `addr + 1`.

- **Duplicate check**:
  - **Already reported (partially) & still unfixed**: `QubesOS/qubes-issues#11403` (*"PCI device in an HVM qube answers at the old address after a BAR write"*, `bug:low`, open; listed in `ref/tracker/docs/submissions.md:200`) reports the `1 << 32` BAR save-back bug, and `ref/tracker/docs/audits/exp-u47-2026-12-14.md:79` + `ref/tracker/proofs/t6-live__stubdom-xen-pt-patch0005/xen_pt-patch0005-fix.diff` document the misalignment, `index + emul_len < len`, `write_val >>= 32`, and `d->config`/`w1cmask` defects. None are fixed in `r44` or `r43`.

- **Other tree (`r43`) comparison**:
  - **Identical in `r43`**: `r43-delta.tsv` confirms `r43/qubes-vmm-xen-stubdom-linux/qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch` is byte-for-byte identical to `r44`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r44:qubes-vmm-xen-stubdom-linux/qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch:<patch:hw/xen/xen_pt.c>` and `qubesidx.py query "PCI config write bitmask shift undefined behavior 1 << 32 misaligned register save back"`.
  - Checked hits:
    - `qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch` (`xen_pt_pm_ctrl_reg_init_off`/`on`, lines 21-76): static 16-bit register descriptors only, no dynamic bitmask shifts; clean.
    - `qubes-vmm-xen-stubdom-linux/qemu/patches/0008-xen-round-pci-region-sizes.patch` (18-53): 64-bit `XC_PAGE_MASK` rounding on host-provided BAR size; clean.
    - `qubes-app-linux-input-proxy/src/input-proxy-receiver.c:long_set_bit` (51-56): uses `1UL << (bit & (BITS_PER_LONG - 1))`, preventing shift >= width.
  - No cross-repo variant of the `emul_mask` save-back loop found.

- **Confidence**: `high` — all five defects are directly visible in `0005:51-76`, and defect #1 is independently corroborated by a live proof in `ref/tracker/proofs/t6-live__stubdom-xen-pt-patch0005/`.
