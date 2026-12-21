# Summary for XF44-0312 (Chunk X44-0312)

- **Chunk:** `X44-0312` | tree `r44` | class `D0` | 933 lines | 29 functions (`xen/drivers/vpci/rebar.c:1-176`, `xen/drivers/vpci/vpci.c:1-757`)
- **Model (from session transcript):** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, all 26 logged model entries; no refusal fallback)

## Counts

- Total functions: 29
- `clean`: 0
- `lead`: 2 (both `code-note`, dom0-only memory-safety defects; 0 security leads)
- `unreachable`: 26 (all dom0 only under Qubes OS defaults)
- `not-built`: 1 (`assign_virtual_sbdf`, guarded by unset `CONFIG_HAS_VPCI_GUEST_SUPPORT`)
- Class changes (`D0` -> `G`): 0

## Leads summary

- `X44-0312-01` (`code-note`, `xen/drivers/vpci/vpci.c:90`, `vpci_deassign_device`): Does not clear pending `v->vpci.pdev` pointers across `pdev->domain`'s vCPUs before `pci_remove_device()` calls `free_pdev()` -> `xfree(pdev)`, leading to a heap use-after-free of `struct pci_dev` in `vpci_process_pending()` (`xen/drivers/vpci/header.c:179,188`). Present in `r44`, `r43`, and upstream `HEAD` (`119f9b8f47`). `defect: high`, `trigger under Qubes defaults: low` (PVH dom0 + `XSM_PRIV` only).
- `X44-0312-02` (`code-note`, `xen/drivers/vpci/vpci.c:340`, `vpci_remove_registers`): Concurrent `PHYSDEVOP_pci_mmcfg_reserved` (`vpci_reinit_ext_capabilities()` in `cap.c:392`, holding only `pcidevs_lock()`) and `PHYSDEVOP_pci_device_reset` (`drivers/pci/physdev.c:106`, releasing `pcidevs_lock()` before `vpci_deassign_device()` frees `pdev->vpci` under `d->pci_lock`) race without a common lock, causing a heap use-after-free / NULL dereference of `pdev->vpci`. Present in `r44` and upstream `HEAD` (`119f9b8f47`); absent from `r43`. `defect: high`, `trigger under Qubes defaults: low` (PVH dom0 + `XSM_PRIV` only).

## Non-lead observation

- `rebar_ctrl_write()` (`xen/drivers/vpci/rebar.c:19`): `PCI_REBAR_CTRL_SIZE(val)` (`xen/include/xen/pci_regs.h:559`) computes `1ULL << (MASK_EXTR(val, PCI_REBAR_CTRL_BAR_SIZE) + 20)`. Because `PCI_REBAR_CTRL_BAR_SIZE` is a 6-bit field (0..63), values 44..63 produce a shift count of 64..83 (C undefined behavior). On x86-64 the shift wraps modulo 64, triggers only a warning log on line 38, and does not cause any out-of-bounds access or memory corruption; only PVH dom0 can reach it. Not reported as a lead.

## Validation

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0312 LEDGER.tsv`: `OK X44-0312 rows=29` (exit 0).
- `LEDGER.times` records per-function UTC timestamps for all 29 rows.
