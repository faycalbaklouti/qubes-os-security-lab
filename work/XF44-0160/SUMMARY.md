# Summary — Chunk X44-0160 (`xen/drivers/passthrough/pci.c:1-1485`)

## Function Counts (`LEDGER.tsv`)
- Total functions: 45 (all `built=yes`)
- `clean`: 13 (`pcidevs_lock_unsafe`, `pcidevs_unlock`, `get_pseg`, `pci_get_ro_map`, `pci_remove_device`, `deassign_device`, `pci_release_devices`, `pdev_type`, `hest_match_pci`, `hest_match_type`, `hest_source_is_pcie_aer`, `aer_hest_parse`, `pcie_aer_get_firmware_first`)
- `lead`: 5 (`pci_get_real_pdev`, `pci_get_pdev`, `pci_add_device`, `find_upstream_bridge`, `pci_check_disable_device`) — 6 distinct defects recorded in `FINDINGS.md` (`pci_add_device` has two separate defects)
- `unreachable`: 27 (`pcidevs_locked`, `pcidevs_trylock_unsafe`, `pci_known_segment`, `alloc_pseg`, `pci_segments_iterate`, `pci_add_segment`, `parse_phantom_dev`, `parse_pci_param`, `check_pdev`, `apply_quirks`, `alloc_pdev`, `free_pdev`, `_pci_hide_device`, `pci_hide_device`, `pci_ro_device`, `pci_enable_acs`, `pci_size_mem_bar`, `pci_check_extcfg`, `pci_device_detect`, `_scan_pci_devices`, `scan_pci_devices`, `setup_one_hwdom_device`, `_setup_hwdom_pci_devices`, `setup_hwdom_pci_devices`, `_dump_pci_devices`, `dump_pci_devices`, `setup_dump_pcidevs`)
- `not-built`: 0
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0160 LEDGER.tsv` -> `OK X44-0160 rows=45`

## Leads by Confidence and Threat-Model Relevance

### Driver-domain / stub-domain reachable
1. **`X44-0160-01` (`xen/drivers/passthrough/pci.c:541`, `pci_get_real_pdev`)** — `defect: high`, `trigger under Qubes defaults: low`
   - Regression introduced by upstream commit `f5234f3633`: mutating `sbdf.devfn &= ~stride` and checking `stride != pdev->phantom_stride` causes `pci_get_real_pdev()` to return `NULL` for 5 of 17 valid phantom function combinations (`fn=4` for `real_fn=0, stride=2`; `fn=5` for `real_fn=1, stride=2`; `fn=2,4,6` for `real_fn=0, stride=1`). A driver domain with a phantom-capable PCIe device (`phantom_stride` 1 or 2) issuing faulting DMA from those phantom functions bypasses `pci_check_disable_device()` Bus Master throttling. Unfixed in `r43`, `r44`, and upstream `119f9b8f47`.
2. **`X44-0160-02` (`xen/drivers/passthrough/pci.c:1205`, `pci_check_disable_device`)** — `defect: high`, `trigger under Qubes defaults: low`
   - Use-after-free: dereferences `pdev->sbdf` twice (`:1205-1206`) after releasing `pcidevs_unlock()` (`:1198`), racing with concurrent dom0 `pci_remove_device()` -> `free_pdev()` -> `xfree(pdev)` during hot-unplug or SR-IOV teardown under a driver-domain DMA fault flood. Unfixed in `r43`, `r44`, and upstream `119f9b8f47`.
3. **`X44-0160-04` (`xen/drivers/passthrough/pci.c:1148`, `find_upstream_bridge`)** — `defect: medium`, `trigger under Qubes defaults: low`
   - Unlocked TOCTOU pre-check (`if ( !pseg->bus2bridge[*bus].map ) return 0;`) paired with `ret = 1` default (`:1138`): when called from `set_msi_source_id()` without `pcidevs_lock()` (via stubdom `PHYSDEVOP_map_pirq` for a legacy PCI/PCI2PCIe device behind a bridge) concurrently with dom0 `free_pdev()` clearing `bus2bridge[*bus].map`, the `while` loop runs 0 times and returns `1` with `*secbus` uninitialized and `*bus`/`*devfn` unchanged. Unfixed in `r43`, `r44`, and upstream `119f9b8f47`.

### Dom0-only clear hypervisor bugs (outside untrusted-guest threat model)
4. **`X44-0160-03` (`xen/drivers/passthrough/pci.c:567`, `pci_get_pdev`)** — `defect: high`, `trigger under Qubes defaults: low` (dom0-only)
   - When `is_hardware_domain(d)` is true (`:560-571`), `pci_get_pdev()` walks `pseg->alldevs_list` (protected only by `pcidevs_lock()`) even though callers `physdev_map_pirq()` (`arch/x86/physdev.c:125`) -> `map_domain_pirq()` (`arch/x86/irq.c:2260`) and `vpci_{read,write}()` (`drivers/vpci/vpci.c:495,619`) hold only `d->pci_lock`, racing with concurrent `pci_add_device()`/`pci_remove_device()` mutations and `xfree(pdev)`. Unfixed in `r43`, `r44`, and upstream `119f9b8f47`.
5. **`X44-0160-05` (`xen/drivers/passthrough/pci.c:714`, `pci_add_device`)** — `defect: high`, `trigger under Qubes defaults: low` (dom0-only)
   - Past `xsm_resource_plug_pci(XSM_PRIV)` (`:683`), if `alloc_pdev()` returns an already-existing assigned `pdev` and `info->is_virtfn` names a missing PF, line 701 overwrites `pdev->info` and line 714 calls `free_pdev(pseg, pdev)` without unlinking `pdev->domain_list`, tearing down vPCI/MSI/IOMMU, or checking active VFs — leaving a freed `pdev` on `domain->pdev_list`. (Also lacks `pf_pdev != pdev` check before `list_add(&pdev->vf_list, &pf_pdev->vf_list)` at `:726`.) Unfixed in `r43`, `r44`, and upstream `119f9b8f47`.
6. **`X44-0160-06` (`xen/drivers/passthrough/pci.c:821`, `pci_add_device`)** — `defect: medium`, `trigger under Qubes defaults: low` (dom0-only)
   - Dereferences `pdev->sbdf` and `pdev->phantom_stride` (`:821-824`) after `pcidevs_unlock()` (`:818`), racing with concurrent dom0 `pci_remove_device()` -> `free_pdev()` -> `xfree(pdev)`. Unfixed in `r43`, `r44`, and upstream `119f9b8f47`.

## Reachability Audit Against `scope.tsv`
`scope.tsv` classifies `xen/drivers/passthrough/pci.c` as class `G` with note: *"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"*.
- **Confirmed for lines `1-1485`:** Class `G` is accurate. Driver-domain (`sys-net`/`sys-usb`) DMA faults reach `pci_check_disable_device()` -> `pci_get_real_pdev()` -> `pci_get_pdev()` -> `get_pseg()` (`vtd_fault_tasklet` / `amd_iommu_irq_tasklet`), and PV64 stub-domain PIRQ/MSI binding reaches `pci_get_pdev()`, `find_upstream_bridge()`, `pdev_type()`, `pcidevs_lock_unsafe()`, and `pcidevs_unlock()`.
- **Missed in `scope.tsv`:** PV64 stub domains also reach `pci_add_device()` (up to `XSM_PRIV` at `:683`), `pci_remove_device()` (`get_pseg()` at `:836` up to `XSM_PRIV` at `:840`), and `pcidevs_lock()`/`pci_get_pdev(NULL, sbdf)`/`get_pseg()`/`pcidevs_unlock()` via `PHYSDEVOP_restore_msi` and `PHYSDEVOP_restore_msi_ext` (`arch/x86/physdev.c:569-588`, whose pre-XSM lookup is already tracked in `X44-0011-04`).
- **Overstated in `scope.tsv` for lines `1-1485`:** Neither `PHYSDEVOP_eoi` nor MSI-X table writes from an HVM qube call into `xen/drivers/passthrough/pci.c:1-1485`; 27 of the 45 functions in this chunk are `__init`, `__hwdom_init`, debug-`ASSERT`-only (`pcidevs_locked`), kexec crash-only (`pcidevs_trylock_unsafe`), debug-keyhandler-only, or behind `XSM_PRIV` dom0-only gates.

## Model Record (from transcript `out.jsonl`)
- Source review & per-function ledgering (`LEDGER.tsv`, `LEDGER.times`): `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`, no refusal fallbacks)
- Bug-class checklist (`CHECKLIST.md`) & lead analysis (`FINDINGS.md`): `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`, no refusal fallbacks)
- Duplicate checks (`git log -L` on upstream `xen`, tracker grep), `r43` comparison, `xenidx.py` variant searches, and `ledger_check.py` verification: `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`, no refusal fallbacks)
- Summary & status (`SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (`reasoning: xhigh`, no refusal fallbacks)
