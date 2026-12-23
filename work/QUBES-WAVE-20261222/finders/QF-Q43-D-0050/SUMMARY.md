# Audit Summary — Chunk Q43-D-0050

- **Chunk:** `Q43-D-0050` | tree `r43` | class `R43D` | `qubes-core-admin/qubes/log.py:1-77;qubes-core-admin/qubes/utils.py:1-532` (609 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Ledger Counts
- **Total functions:** 30
- **clean:** 24
- **lead:** 3 ledger rows (`path_to_sbdf`, `sbdf_to_path`, `is_pci_path`) corresponding to **2 distinct leads** in `FINDINGS.md`
- **unreachable:** 3 (`mbytes_to_kmg`, `kbytes_to_kmg`, `bytes_to_kmg` — dead helpers with no callers outside `utils.py` in `r43`, removed in `r44`)
- **not-built:** 0

## Leads Grouped by Confidence

### High Confidence (0)
- None.

### Medium Confidence (1)
- **`LEAD Q43-D-0050-01`** (`qubes-core-admin/qubes/utils.py:454`, `path_to_sbdf` + `is_pci_path`): Missing PCI bridge sysfs parentage, `subordinate_bus_number`, root-bus, and canonicalization checks allow arbitrary cross-bridge PCI device aliasing (verified on Qubes' `tests-data/sysfs/sys`: `00_08.1-c4_00.0` resolves across root complexes to `0000:c6:00.0`, `00_08.1-bf_00.0` bypasses broken `0xff` bridge to `0000:c1:00.0`, and raw BDFs/`0000_` prefixes alias canonical paths), bypassing per-port qrexec `deny` rules and `DeviceAlreadyAttached` for delegated `admin.vm.device.pci.*` callers and risking wrong-device PCI passthrough after hotplug bus renumbering. Identical in `r44`; new vs `history.tsv`.

### Low Confidence (1)
- **`LEAD Q43-D-0050-02`** (`qubes-core-admin/qubes/utils.py:394`, `sbdf_to_path` + `is_pci_path` via `qubes/vm/__init__.py:508`): Uncaught `ValueError` from `sbdf_to_path` in `LocalVM.load_extras()` persistently crashes `qubesd` on startup when a non-BDF `port_id` is saved via `admin.vm.device.pci.Assign+dom0+<invalid>+_` (which skips `PCIDevice` validation and has no `device-pre-assign:pci` handler), or when a valid saved multi-hop PCI path belongs to a root bus absent at boot (`is_pci_path` depends on live `/sys/devices/pci*`). Identical in `r44`; new vs `history.tsv`.
