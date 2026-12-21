# Summary — XF44-0346 (Chunk X44-0346)

- **Chunk:** `X44-0346` | tree `r44` | initial class `BOOT` | 877 lines | 21 functions
- **Files:**
  - `xen/arch/x86/x86_64/acpi_mmcfg.c:1-114` (2 functions)
  - `xen/arch/x86/x86_64/mmconf-fam10h.c:1-201` (3 functions)
  - `xen/arch/x86/x86_64/mmconfig-shared.c:1-483` (10 functions)
  - `xen/arch/x86/x86_64/mmconfig.h:1-79` (6 functions)

## Counts

| Metric | Count |
|---|---:|
| Total functions | 21 |
| `clean` | 5 |
| `lead` | 1 (0 security, 1 dom0-only `code-note`) |
| `unreachable` | 15 (13 `BOOT`, 2 `D0`) |
| `not-built` | 0 |
| Class changes | 8 (5 `BOOT -> G`, 3 `BOOT -> D0`) |

## Key Results

- **Class changes (`CLASS.md`):**
  - 5 functions in `mmconfig.h` (`mmio_config_readb`, `mmio_config_readw`, `mmio_config_readl`, `mmio_config_writew`, `mmio_config_writel`) moved `BOOT -> G` because PV64 stub domains (`PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq` / `XEN_DOMCTL_{bind,unbind}_pt_irq` under `XSM_DM_PRIV`) and HVM driver domains (`msixtbl_write` / `PHYSDEVOP_eoi`) reach `pci_conf_{read,write}*` -> `pci_mmcfg_{read,write}` -> `mmio_config_*` on non-zero PCI segments or extended config space (`reg > 255`, e.g., SR-IOV extended capabilities even on segment 0). All 5 passed the full bug-class checklist (`a`-`l`) and are `clean`.
  - 3 functions moved `BOOT -> D0`: `mmio_config_writeb` (dom0 `pv_ro_page_fault` -> `mmcfg_intercept_write`), `pci_mmcfg_reserved` (dom0 `PHYSDEVOP_pci_mmcfg_reserved`, `XSM_PRIV`), and `fam10h_check_enable_mmcfg` (dom0 `XENPF_enter_acpi_sleep` / `XENPF_cpu_online`, `XSM_PRIV`).
  - The remaining 13 functions are `__init` boot/firmware functions and stay `BOOT` (`unreachable`).
- **Leads (`FINDINGS.md`):**
  - `LEAD X44-0346-01` (`code-note`, not security; `defect: medium`, `trigger under Qubes defaults: low`): `pci_mmcfg_reserved()` (`xen/arch/x86/x86_64/mmconfig-shared.c:478`) invokes `pci_mmcfg_arch_enable()` / `pci_mmcfg_arch_disable()` without locking or RCU synchronization against lockless concurrent `pci_mmcfg_read()` / `pci_mmcfg_write()` or concurrent `PHYSDEVOP_pci_mmcfg_reserved` calls, allowing use-after-unmap hypervisor `#PF`. Present in `r44`, `r43`, and upstream HEAD `119f9b8f47`.
- **Gate verification:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0346 LEDGER.tsv` -> `OK X44-0346 rows=21` (exit 0).

## Models Used (from session transcript)

- Inspection, caller/class analysis, function-by-function audit, bug-class checklist, upstream/XSA/tracker/variant checks, and internal lane notes: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript; no refusal fallback used).
