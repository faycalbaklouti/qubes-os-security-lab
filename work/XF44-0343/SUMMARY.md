# Summary for lane XF44-0343 (chunk X44-0343)

- **Chunk:** `X44-0343` | tree `r44` | original class `BOOT` | `xen/arch/x86/spec_ctrl.c:1451-2528` (1,078 lines, 9 functions)
- **Ledger gate:** `OK X44-0343 rows=9` (`ledger_check.py X44-0343 LEDGER.tsv`)

## Counts

- **Functions reviewed:** 9
  - `clean`: 0
  - `lead`: 2 functions (`cpu_has_gds`, `init_speculation_mitigations`), covering 3 distinct defects
  - `unreachable`: 6 (`tsa_calculations`, `gds_calculations`, `cpu_has_bug_bhi`, `bhi_calculations`, `its_calculations`, `spec_ctrl_init_domain`)
  - `not-built`: 1 (`build_assertions`, `built=no`)
- **Leads:** 3
  - `X44-0343-01` (`xen/arch/x86/spec_ctrl.c:2149`): BSP `cpu_info.xen_spec_ctrl` omits `SPEC_CTRL_BHI_DIS_S` because `init_shadow_spec_ctrl_state()` runs before `bhi_calculations()` (`defect: high`, `trigger under Qubes defaults: high`)
  - `X44-0343-02` (`xen/arch/x86/spec_ctrl.c:2378`): `opt_verw_mmio` (`spec-ctrl=unpriv-mmio`) sets `X86_FEATURE_SC_VERW_IDLE` and suppresses TAA automatic TSX disable under `smt=off`, leaving non-IOMMU guests with TSX enabled and `SCF_verw == 0` (`defect: high`, `trigger under Qubes defaults: medium`)
  - `X44-0343-03` (`xen/arch/x86/spec_ctrl.c:1559`): `cpu_has_gds()` omits ESU Skylake client models `0x4e` and `0x5e`, skipping AVX disable and falsely synthesizing `GDS_NO` (`defect: medium`, `trigger under Qubes defaults: medium`)
- **Class changes:** 1
  - `spec_ctrl_init_domain` (`xen/arch/x86/spec_ctrl.c:1847-1869`): `BOOT` -> `D0` (runtime dom0-only via `XEN_DOMCTL_createdomain` gated by `XSM_PRIV`)

## Model record (from session transcript)

- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; all assistant turns in session `01a29785-e21f-790e-8fa6-a027d1d3d0c4`, zero refusal fallbacks)
- **Steps:**
  - Source audit, class check, reachability trace, XSA/upstream/tracker duplicate checks, variant search (`xenidx.py`), and internal lane notes (`LEDGER.tsv`, `LEDGER.times`, `FINDINGS.md`, `CLASS.md`, `CHECKLIST.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`). No fix code or public prose written.
