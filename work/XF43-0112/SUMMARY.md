# Summary for lane XF43-0112 (chunk X43-0112)

- **Chunk:** `X43-0112` | tree `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9) | original class `BOOT` | `xen/arch/x86/spec_ctrl.c:1474-2661` (1,188 lines, 11 functions)
- **Ledger gate:** `OK X43-0112 rows=11` (`python3 /srv/lanes/xenwave/ledger_check.py X43-0112 LEDGER.tsv`)

## Counts

- **Functions reviewed:** 11
  - `clean`: 0
  - `lead`: 2 functions (`cpu_has_gds`, `init_speculation_mitigations`), covering 3 distinct defects
  - `unreachable`: 8 (`rfds_calculations`, `tsa_sq_l1_calculations`, `tsa_fill_calculations`, `gds_calculations`, `cpu_has_bug_bhi`, `bhi_calculations`, `its_calculations`, `spec_ctrl_init_domain`)
  - `not-built`: 1 (`build_assertions`, `built=no`)
- **Leads:** 3
  - `X43-0112-01` (`xen/arch/x86/spec_ctrl.c:2280`): BSP `cpu_info.xen_spec_ctrl` omits `SPEC_CTRL_BHI_DIS_S` because `init_shadow_spec_ctrl_state()` runs before `bhi_calculations()` (`defect: high`, `trigger under Qubes defaults: high`; same upstream root cause as `r44` `X44-0343-01`, still present in upstream HEAD `119f9b8f47`)
  - `X43-0112-02` (`xen/arch/x86/spec_ctrl.c:2511`): `opt_verw_mmio` (`spec-ctrl=unpriv-mmio`) sets `X86_FEATURE_SC_VERW_IDLE` and suppresses TAA automatic TSX disable under `smt=off`, leaving non-IOMMU guests with TSX enabled and `SCF_verw == 0` (`defect: high`, `trigger under Qubes defaults: medium`; same upstream root cause as `r44` `X44-0343-02`, still present in upstream HEAD `119f9b8f47`)
  - `X43-0112-03` (`xen/arch/x86/spec_ctrl.c:1688`): `cpu_has_gds()` omits ESU Skylake client models `0x4e` and `0x5e`, skipping AVX disable and falsely synthesizing `GDS_NO` (`defect: medium`, `trigger under Qubes defaults: medium`; same upstream root cause as `r44` `X44-0343-03`, still present in upstream HEAD `119f9b8f47`)
- **Class changes:** 1
  - `spec_ctrl_init_domain` (`xen/arch/x86/spec_ctrl.c:1978-1996`): `BOOT` -> `D0` (runtime dom0-only via `do_domctl(XEN_DOMCTL_createdomain)` gated by `xsm_domctl(XSM_PRIV)` under `CONFIG_XSM=n`, plus boot `create_dom0()`)
- **Qubes `release4.3` patches checked (`0504`, `0505`, `0506`):** `tsa_sq_l1_calculations()` (`:1557-1625`), `tsa_fill_calculations()` (`:1632-1652`), and `init_speculation_mitigations()` (`:2394-2395`) verified complete and consistent with upstream Xen XSA-525 commits (`85b6ec84e7`, `c8cb3beaa7`, `d44b131ce9`) and `linux-next`.

## Model record (from session transcript)

- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; all assistant messages in session `01a297a6-ecd2-76e0-876c-103522ad877a`, zero refusal fallbacks)
- **Steps:**
  - Source audit, class check, caller/XSM reachability trace, Qubes patch 504-506 audit, XSA/upstream/`linux-next`/tracker duplicate checks, `xenidx.py` variant search, `ledger_check.py` validation, and internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CLASS.md`, `FINDINGS.md`, `CHECKLIST.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`xhigh`). No fix code or public prose written.
