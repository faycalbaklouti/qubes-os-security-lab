# Summary for Chunk Q44-G-0083

- **Chunk**: `Q44-G-0083` (`r44`, class `G`, 8 patch files under `qubes-vmm-xen-stubdom-linux/qemu/patches/`, 697 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon (reasoning=xhigh)`
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0083 LEDGER.tsv` -> `OK Q44-G-0083 rows=30` (exit `0`)

## Function Verdict Counts

| Metric | Count |
|---|---:|
| Total functions | 30 |
| `clean` | 26 |
| `lead` | 3 |
| `unreachable` | 0 |
| `not-built` | 1 |

## Leads Grouped by Confidence

### High Confidence (2)
1. **LEAD Q44-G-0083-02** — `qubes-vmm-xen-stubdom-linux/qemu/patches/0004-QubesGUI-display-options.patch:167` (`guest -> stubdom`): `pixman_image_set_destroy_function()` passes `NULL` instead of `surface->xen_refs` (guest-triggerable heap OOM leak; prior `LXV-05`, still unfixed), `assert(data != NULL)` aborts stubdom on 128 MiB VBE 4bpp modes (prior `ADV:30` / `QSTUB-05`, still unfixed), and `r44` newly passes the unchecked `pixman_image_create_bits()` return directly into `pixman_image_set_destroy_function()` (`NULL` dereference + grant/heap leak).
2. **LEAD Q44-G-0083-03** — `qubes-vmm-xen-stubdom-linux/qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch:51` (`guest -> stubdom`): signed `1 << 32` UB drops all 4-byte BAR/register save-backs (`qubes-issues#11403`, still unfixed in `r44` and `r43`), missing `emul_mask >>= (addr & 3) << 3` drops or misaligns non-dword-aligned register writes, unbounded `while (emul_mask & 0xff)` can overwrite bytes past `addr + len`, `write_val >>= 32` is UB, and raw guest `val` is passed instead of `d->config` bytes.

### Medium Confidence (1)
1. **LEAD Q44-G-0083-01** — `qubes-vmm-xen-stubdom-linux/qemu/patches/0003-xen-mapcache-Keep-released-DMA-mappings-cached.patch:44` (`guest -> stubdom`, `r44`-only): early return on `was_dma` omits `pentry == NULL`, preventing chained foreign DMA entries from being unlinked/unmapped on unlock; combined with bucket-head-only invalidation in `xen_invalidate_map_cache_single()` this leaks chained foreign mappings past `mc->max_mcache_size` across `IOREQ_TYPE_INVALIDATE` and interacts with upstream chained `(paddr_index, size)` lock-underflow paths. (New with respect to Patch `0003`; upstream QEMU `11.1.3` surrounding `xen-mapcache.c` functions should be verified against the unpacked tarball.)

### Low Confidence (0)
- None.

## Notes on Non-Lead Items
- `0007-Conditionally-disable-MSI-X-cap.patch` (`<patch:hw/xen/xen_pt_config_init.c>`): marked `not-built` because `#ifdef CONFIG_STUBDOM` is never defined in `Makefile.stubdom`, `xen-hvm-stubdom-linux.spec.in`, or QEMU Meson config (harmless on Xen 4.19+, which always advertises `XENFEAT_dm_msix_all_writes`).
- `0006`, `0008`, `0009`, `0011`, and all 11 diff-header hunks + non-surface `0004` hunks: `clean` (defense-in-depth observation on `0011` missing `pidfd_open`/`pidfd_getfd`/mount-API syscalls noted in `CHECKLIST.md`).
