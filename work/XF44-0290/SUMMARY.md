# Summary — XF44-0290 (Chunk X44-0290, tree r44)

## Counts

- Functions audited: 21 (plus 61-line compat macro wrapper `xen/arch/x86/x86_64/platform_hypercall.c`, which lists 0 functions in `chunks/X44-0290.tsv`)
- `clean`: 9 (`get_virt`, `pci_dev_base`, `pci_mmcfg_read`, `pci_mmcfg_write`, `pci_conf_read8`, `pci_conf_read16`, `pci_conf_read32`, `pci_conf_write16`, `pci_conf_write32`)
- `lead`: 0
- `unreachable`: 12 (`xlat_malloc`, `copy_from_compat_state`, `compat_set_cx_pminfo`, `compat_set_px_pminfo`, `compat_set_cppc_pminfo`, `mcfg_ioremap`, `pci_mmcfg_arch_enable`, `pci_mmcfg_arch_disable`, `pci_mmcfg_decode`, `pci_ro_mmcfg_decode`, `pci_mmcfg_arch_init`, `pci_conf_write8`)
- `not-built`: 0
- Ledger check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0290 LEDGER.tsv` -> `OK X44-0290 rows=21` (exit 0)

## Leads by confidence

- High: 0
- Medium: 0
- Low: 0

No security leads were found. Full bug-class coverage (a–l) is recorded in `CHECKLIST.md`, and the rationale plus non-security/dom0-only notes and `r43` comparison are recorded in `FINDINGS.md`.

## `scope.tsv` reachability review

- `xen/arch/x86/x86_64/platform_hypercall.c` (`G`): accurate (HVM32/PVH32 guests reach `copy_from_guest` and `interface_version` check before `xsm_platform_op(XSM_PRIV)`).
- `xen/arch/x86/x86_64/cpu_idle.c` (`D0`): accurate (all 3 functions behind `xsm_platform_op(XSM_PRIV)`).
- `xen/arch/x86/x86_64/cpufreq.c` (`D0`): accurate (both functions behind `xsm_platform_op(XSM_PRIV)`).
- `xen/arch/x86/x86_64/mmconfig_64.c` (`D0` in `scope.tsv`): **wrong — should be `G`**. `get_virt`, `pci_dev_base`, `pci_mmcfg_read`, and `pci_mmcfg_write` are reachable by PV64 stub domains (`PHYSDEVOP_map_pirq`/`unmap_pirq` -> `msi.c` -> `x86_64/pci.c`) and HVM driver domains (`sys-net`, `sys-usb` via `msixtbl_write`/EOI -> `msi.c` -> `x86_64/pci.c`) when `sbdf.seg != 0` or `reg > 255`.
- `xen/arch/x86/x86_64/pci.c` (`D0` in `scope.tsv`): **wrong — should be `G`**. `pci_conf_read8/16/32` and `pci_conf_write16/32` are reachable by PV64 stub domains and HVM driver domains via `xen/arch/x86/msi.c` and `xen/drivers/pci/pci.c`.

## Model record (from session transcript)

- Source audit, caller tracing, bug-class checklist, r43 comparison, and lane notes (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- Refusal fallbacks: none (all assistant turns ran on `ai-gateway/gemini/gemini-4-neon`).
- Public prose / submitted patches written: none (defensive source-review lane only).
