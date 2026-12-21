# Summary - XF44-0319-R (Chunk X44-0319 Redo)

## Scope and Counts

- **Chunk:** `X44-0319` (`tree r44`, `class BOOT`, 664 lines, 14 functions: `xen/arch/x86/boot/reloc.c:1-381`, `xen/arch/x86/boot/trampoline.S:1-283`)
- **Total functions audited:** 14 (`8` in `reloc.c`, `6` in `trampoline.S`)
- **Ledger verdicts:**
  - `clean`: 0
  - `lead`: 3 functions (`alloc_mem`, `mbi_reloc`, `mbi2_reloc`) covering 5 distinct `code-note` memory-safety leads (`X44-0319R-01` through `X44-0319R-05`)
  - `unreachable`: 10 functions (4 in `reloc.c`, 6 in `trampoline.S`; boot-only / dom0-only AP bringup with no memory-safety bug)
  - `not-built`: 1 function (`pvh_info_reloc`, dead-code-eliminated because `CONFIG_XEN_GUEST` / `CONFIG_PVH_GUEST` is not set in Qubes `r44` `xen/.config`)
- **Class changes:** 0 (all 14 functions remain `BOOT`; no guest, stub domain, or driver domain reachability exists)
- **Ledger gate (`ledger_check.py`):** `OK X44-0319 rows=14`

## Leads Summary (`code-note`, not security)

| Lead ID | Location | Function | Defect Rating | Trigger Under Qubes Defaults | Summary |
|---|---|---|---:|---:|---|
| `X44-0319R-01` | `xen/arch/x86/boot/reloc.c:258` | `mbi2_reloc` | high | low | Unsigned integer underflow on truncated `MULTIBOOT2_TAG_TYPE_MMAP` tag (`tag->size < 16`) causes ~4 GiB OOB read/write |
| `X44-0319R-02` | `xen/arch/x86/boot/reloc.c:204` | `mbi2_reloc` | medium | low | Missing tag-header, `tag->size`, per-tag struct size (up to 784 B `VBE`), and string NUL-termination checks cause OOB reads, unbounded string copy, and infinite loop |
| `X44-0319R-03` | `xen/arch/x86/boot/reloc.c:220` | `mbi2_reloc` | medium | low | 32-bit multiplication overflow in `(mbi_out->mods_count + 1) * sizeof(*mbi_out_mods)` causes undersized allocation and OOB writes |
| `X44-0319R-04` | `xen/arch/x86/boot/reloc.c:75` | `alloc_mem` | high | low | Downward trampoline-heap bump allocator has no lower-bound check and wraps `ROUNDUP(bytes, 16)` to 0 for `bytes > 0xfffffff0` |
| `X44-0319R-05` | `xen/arch/x86/boot/reloc.c:155` | `mbi_reloc` | medium | low | 32-bit multiplication overflow in `mbi_out->mods_count * sizeof(module_t)` and signed `int i` loop index cause OOB read/write |

## Cross-Cutting Notes

- **Upstream freshness:** Both `reloc.c` (`sha256: c677f771...`) and `trampoline.S` (`sha256: 812511a5...`) in `r44` are byte-identical to newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`). All five leads also exist in `r43` (Xen 4.19.6-9).
- **XSA history:** `xsa-history.tsv` lists no XSAs for `reloc.c` and `XSA-254` (`7c508612f7a5`, Spectre v2 indirect thunks) for `trampoline.S`. In `trampoline.S`, the `jmpq *%rdi` at `start64` (`trampoline.S:116`) jumps to link-time constant `__high_start` before any guest runs (or on AP bringup before CET/IBT is enabled in `__high_start`), and `trampoline.S` has no memory-safety defects; all `bootsym_rel`/`bootsym_segrel` offsets, GDT entries, and `early_boot_opts` layout match their consumers (`reloc-trampoline.c`, `cmdline.c`, `head.S`, `xen.lds.S`).
- **Scope note on `pvh_info_reloc`:** `pvh_info_reloc()` (`reloc.c:110-138`) is not compiled into Qubes `r44` (`CONFIG_XEN_GUEST` is unset, so `CONFIG_PVH_GUEST` is off). If enabled in a non-Qubes PVH-guest Xen build, it carries the same 32-bit multiplication overflow pattern (`out->nr_modules * sizeof(struct hvm_modlist_entry)` at `reloc.c:126`) and reads 56 bytes even for version-0 `hvm_start_info`.

## Model Record (from transcript)

- **Session file:** `/root/.omo/agent/sessions/--srv-lanes-XF44-0319-R--/2026-12-21T08-28-21-547Z_01a297b7-4aab-740f-9ec7-18f6a508f686.jsonl`
- **All steps (setup, class check, source review of all 14 functions, variant/upstream duplicate checks, ledger validation, and internal lane notes):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns; no refusal fallbacks occurred.
- **No submitted code or public prose written:** Source audit and internal lane notes only.
