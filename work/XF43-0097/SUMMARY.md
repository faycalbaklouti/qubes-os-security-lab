# Summary for lane XF43-0097 (chunk X43-0097)

- **Chunk:** `X43-0097` | tree `r43` (Xen 4.19.6 + Qubes release4.3 rel 9) | class `D0` | `xen/include/xen/vpci.h:1-317`
- **Functions reviewed:** 11 / 11
  - `clean`: 0
  - `lead`: 0
  - `unreachable`: 5 (`vpci_add_register`, `vmsix_table_base`, `vmsix_table_addr`, `vmsix_table_size`, `vmsix_entry_nr`) — all PVH dom0 only (`has_vpci()` gated, restricted by `emulation_flags_ok()`, and Qubes OS 4.3 boots dom0 as PV)
  - `not-built`: 6 (`vpci_assign_device`, `vpci_deassign_device`, `vpci_dump_msi`, `vpci_read`, `vpci_write`, `vpci_process_pending`) — `#else /* !CONFIG_HAS_VPCI */` stubs inactive under `CONFIG_HAS_VPCI=y`
- **Leads:** 0
- **Class changes:** 0 (chunk remains `D0`)
- **Gate check:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0097 LEDGER.tsv` -> `OK X43-0097 rows=11`

## Models used (from session transcript)

- Class check, source review, upstream/XSA cross-check, ledger generation, and lane notes: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, all assistant turns; no refusal fallbacks occurred).
