# Summary for Lane XF44-0344 (Chunk X44-0344)

## Scope

- **Chunk:** `X44-0344` (`r44`, originally classed `BOOT`, 1,420 lines, 40 functions)
- **Files:**
  - `xen/arch/x86/srat.c:1-356` (14 functions)
  - `xen/arch/x86/tboot.c:1-538` (14 functions)
  - `xen/arch/x86/traps-setup.c:1-526` (12 functions)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 40 |
| `clean` | 1 |
| `lead` | 4 (1 security `G`-class, 3 `code-note` memory-safety) |
| `unreachable` | 34 |
| `not-built` | 1 (`traps-setup.c:build_assertions`) |
| Class changes (`BOOT -> G`) | 2 (`srat.c:pxm_to_node`, `srat.c:node_found`) |

## Class Changes (`CLASS.md`)

- `xen/arch/x86/srat.c:pxm_to_node` (`40-52`): `BOOT -> G`
- `xen/arch/x86/srat.c:node_found` (`34-38`): `BOOT -> G`
- Reason: Under Qubes defaults, PV64 stub domains reach `do_physdev_op(PHYSDEVOP_pci_device_add, ...)` directly (bypassing `hvm_physdev_op()`), and `xen/drivers/pci/physdev.c:46-49` copies an attacker-controlled `uint32_t pxm` and invokes `pxm_to_node(pxm)` -> `node_found(pxm, pxm)` before `pci_add_device()` enforces `xsm_resource_plug_pci(XSM_PRIV, ...)`.

## Leads (`FINDINGS.md`)

1. **`X44-0344-01`** (`xen/arch/x86/srat.c:44`, security / `G`-class): `pxm_to_node()` reached pre-XSM by PV64 stub domains with attacker-controlled `pxm`, indexing `pxm2node[pxm]` without `array_index_nospec()` (`defect: low`, `trigger under Qubes defaults: high`).
2. **`X44-0344-02`** (`xen/arch/x86/tboot.c:158`, `code-note`): `update_iommu_mac()` omits `dma_pte_superpage()` check and `PADDR_MASK` in `dma_pte_addr()`, causing wild directmap dereference on `DMA_PTE_CONTIG_MASK` bits 52-55 and arbitrary physical/MMIO reads on 2M/1G VT-d superpages during tboot S3 (`defect: high`, `trigger under Qubes defaults: low`).
3. **`X44-0344-03`** (`xen/arch/x86/srat.c:346`, `code-note`): `__node_distance()` reads `acpi_slit->entry[]` out of bounds past its `vmap_contig` allocation when a node's PXM >= `acpi_slit->locality_count` (e.g. via dom0 `XENPF_cpu_hotadd` or sparse SRAT/SLIT); `slit_valid()` also omits `header.length` checks (`defect: medium`, `trigger under Qubes defaults: low`).
4. **`X44-0344-04`** (`xen/arch/x86/tboot.c:282`, `code-note`): `tboot_gen_frametable_integrity()` truncates 64-bit frametable span to 32-bit `unsigned int mbytes` in `vmac_update()` / `vhash_update()`, triggering `i--` underflow to `-1` and a 512 GiB OOB read crash on 512 GiB contiguous PDX hosts under tboot S3 (`defect: medium`, `trigger under Qubes defaults: low`).

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0344 LEDGER.tsv` passed: `OK X44-0344 rows=40` (exit 0).
- All 4 `## LEAD` lines verified against `wave_status.py`'s `LEAD_RE` regex.
- Duplicate checks performed against newest upstream `xen` (`119f9b8f47` on `aws`), `xsa-history.tsv`, `/srv/qubes-lab/tracker`, and `r43`.

## Model Record (from session transcript)

- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0344--/2026-12-21T07-39-49-583Z_01a2978a-dbcf-7d8a-b049-481da59d3bf1.jsonl`
- Analysis, class check, ledger authoring, duplicate/variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns, no refusal fallback). No submitted code or public prose was written.
