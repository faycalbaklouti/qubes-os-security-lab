# Summary — X43-0080 (`tools/libs/light/libxl_pci.c:1416-2769`, r43)

## Counts
- Total functions: 38
- `clean`: 32
- `lead`: 6 (covering 5 distinct leads in `FINDINGS.md`)
- `unreachable`: 0
- `not-built`: 0

## Leads by Confidence

### High defect / High trigger under Qubes defaults
- `X43-0080-04` (`tools/libs/light/libxl_pci.c:2584`, `libxl__device_pci_destroy_all`): returns early on every stubdom-backed HVM domain (`sys-net`, `sys-usb`) because `pci_add_dm_done:1552` never populates `backend/pci/<domid>/0`, leaving PCI devices assigned in the IOMMU when `xc_domain_destroy()` enters Xen `domain_kill()` (contradicting prior `EXP-U67-ver`/`XV-011` pre-deassignment assumptions). Present in `r44` and newest upstream.

### High defect / Medium trigger under Qubes defaults
- `X43-0080-01` (`tools/libs/light/libxl_pci.c:1850`, `device_pci_add_done`): hotplug failure induced by a compromised stubdomain (pciback timeout or QMP error) after stubdom attach clears `/libxl/pci/<bdf>/domid` and reports failure without rolling back stubdom IOMEM/IOPORT/IRQ grants or `xen-pciback` export. Present in `r44` and newest upstream.

### High defect / Low trigger under Qubes defaults
- `X43-0080-02` (`tools/libs/light/libxl_pci.c:1958`, `qemu_pci_remove_xenstore`): missing `NULL` check on stubdom-writable `device-model/<domid>/state` before `strlen(state)` causes `SIGSEGV` in dom0 `libxl`. Non-default in Qubes 4.3 (`QEMU_XEN_TRADITIONAL`); removed in `r44`.
- `X43-0080-03` (`tools/libs/light/libxl_pci.c:2373`, `pci_remove_done` and `pci_remove_stubdom_done`): discards `libxl__device_pci_remove_xenstore()` error and `stubdom_aodev->rc`, returning `0` while `xen-pciback` still exports the device to a refusing PV/stubdom. Overlaps `XF44-0241-02`; present in `r44`.
- `X43-0080-05` (`tools/libs/light/libxl_pci.c:2685`, `libxl__grant_igd_opregion_permission`, Qubes patch `1017`): dead `fread() < 0` check leaves `igd_host_opregion` uninitialized on short read, unvalidated `0xfc` (`ASLS`) grants 3 host MMIO pages, and missing `stubdom_domid != 0` guard targets dom0. Overlaps `08-LOW` item 6 and `XF44-0241-04`; present in `r44`.

## Notable Dom0-Only Bugs (Not Security Issues Under Threat Model)
- `libxl__is_insecure_pv_passthrough_enabled` (`1601-1607`, patch `1014`): `fopen("/proc/cmdline", "r")` runs before cached `is_enabled != -1` return, leaking an FD on repeat calls (also non-thread-safe `strtok`).
- `libxl__device_pci_remove_common` (`2396-2409`): `name2bdf()` failure jumps to `device_pci_remove_common_next` before `xswait`/`qmp`/timers initialization.
- `libxl__grant_legacy_vga_permissions` (`2612-2659`, patch `1017`): missing `stubdom_domid != 0` guard targets dom0 when no stubdomain exists.
- `libxl__device_pci_from_xs_be` (`2514-2548`): missing `NULL` checks on `dev-%d` read and `strtok_r()` option values (dom0-owned xenstore).
- `device_pci_add_done` (`1873`): deletes `/libxl/pci/<bdf>/domid` even on early `xc_test_assign_device` failure (`1708`).

## `scope.tsv` Reachability Check
- Class `G` is accurate, but `scope.tsv`'s note is imprecise for this chunk: `/local/domain/<id>/target`, `image/device-model-domid`, and `/local/domain/0/backend/pci/<id>/0/` are dom0-owned, not guest- or driver-domain-writable. Real untrusted surfaces here are stubdomain QMP replies/timeouts, stubdomain/PV `xen-pcifront` state transitions, legacy `device-model/<id>/state` under `QEMU_XEN_TRADITIONAL`, and host IGD config `0xfc` under prior permissive passthrough.

## Model Record
- Analysis, ledger, checklist, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no refusal fallbacks occurred).
