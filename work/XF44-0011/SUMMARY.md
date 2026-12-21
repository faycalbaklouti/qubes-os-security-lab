# Summary: XF44-0011 (Chunk X44-0011)

- **Chunk:** `X44-0011` (`r44`, class `G`, `xen/arch/x86/physdev.c:1-670`)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; used for all steps: reading, caller/callee tracing, bug-class pass, duplicate checks, and writing deliverables; no refusal fallbacks)

## Function Counts

| Metric | Count |
|---|---:|
| Functions | 5 |
| clean | 0 |
| lead | 4 |
| unreachable | 1 |
| not-built | 0 |

## Scope Check (`scope.tsv`)

- Class `G` is accurate.
- Under Qubes OS defaults (`CONFIG_COMPAT=y`, `CONFIG_PV32=n`, `CONFIG_XSM=n`, `libxl_create.c:365` setting `u.hvm.pirq = false`), newly created HVM and PVH qubes have `!has_pirq(d)` and reach only `PHYSDEVOP_map_pirq`/`PHYSDEVOP_unmap_pirq` (via `do_physdev_op` for 64-bit and `compat_physdev_op` for 32-bit HVM guests). PV64 Linux stub domains reach all `do_physdev_op` cases directly and pass `XSM_DM_PRIV` for their target HVM domain in `physdev_map_pirq()` and `physdev_unmap_pirq()`. `physdev_check_pci_extcfg()` is hardware-domain/dom0-only (`unreachable`).

## Leads by Confidence

- **High defect / High Qubes trigger (new):**
  - `X44-0011-02` (`xen/arch/x86/physdev.c:126`): Stub domain (`XSM_DM_PRIV`) calling `PHYSDEVOP_map_pirq` (`MAP_PIRQ_TYPE_MSI` with `index = -1`, or `MAP_PIRQ_TYPE_MULTI_MSI`) on an already-mapped target `pirq` permanently leaks global host IRQs and x86 interrupt vectors (`irq.c:3036,3064,3070,2209-2215`), surviving domain destruction.
- **High defect / High Qubes trigger (duplicate):**
  - `X44-0011-03` (`xen/arch/x86/physdev.c:161`): `physdev_unmap_pirq()` / `physdev_map_pirq()` unlink and `xfree()` `msi_desc` under `pcidevs_lock`/`d->pci_lock` + `d->event_lock` without RCU sync against `vmsi.c:216` `msixtbl_addr_to_desc()`. Duplicate of existing tracker advisory `advisories/02-outside-threat-model-worth-fixing/85-MEDIUM-xen-msix-descriptor-race-crashes-host.md` (`EXP-U55-01` / `H3/p1-0013`).
- **Medium defect / High Qubes trigger (new):**
  - `X44-0011-04` (`xen/arch/x86/physdev.c:570`): `PHYSDEVOP_restore_msi` (`:569-573`) and `PHYSDEVOP_restore_msi_ext` (`:585-588`) acquire global `pcidevs_lock()` and call `pci_get_pdev(NULL, sbdf)` (`-ENODEV`) before `pci_restore_msi_state()` checks `xsm_resource_setup_pci(XSM_PRIV)` (`-EPERM`), giving any PV64 stub domain a host-wide PCI BDF enumeration oracle and unprivileged global lock contention.
- **Medium defect / Low Qubes trigger (new):**
  - `X44-0011-01` (`xen/arch/x86/physdev.c:63`): `physdev_hvm_map_pirq()` indexes `hvm_irq_dpci->girq[*index]` without `array_index_nospec()` after bounds check at `:48`; blocked by default on newly created Qubes HVM domains (`u.hvm.pirq = false`).

## Verification

- `ledger_check.py X44-0011 LEDGER.tsv`: `OK X44-0011 rows=5` (5 sequential timestamps recorded in `LEDGER.times`).
- All 4 `## LEAD` headers in `FINDINGS.md` verified against `wave_status.py` `LEAD_RE`.
