# Summary — XF43-0079 (Chunk `X43-0079`, `tools/libs/light/libxl_pci.c:1-1415`, tree `r43`)

## Counts
- Functions reviewed: 41 / 41 (`ledger_check.py`: `OK X43-0079 rows=41`)
- `clean`: 34
- `lead`: 6
- `unreachable`: 1 (`libxl__device_from_pci`, referenced only via `libxl__pci_devtype.to_device` and never invoked; also has a dead `void`-vs-`int` function-pointer type mismatch)
- `not-built`: 0

Note on dom0-only non-security bugs observed:
- `do_pci_add` (`libxl_pci.c:1179-1185`): `default: rc = ERROR_INVAL; break;` is immediately overwritten by `rc = 0;` at line `1185` (only reachable via dom0-private `/libxl/<domid>/dm-version`).

## Leads by confidence

### High defect, high trigger under Qubes defaults
- `X43-0079-01` (`tools/libs/light/libxl_pci.c:1279`, `pci_add_qmp_device_add_cb`): Leaves `pas->qmp` in `qmp_state_connected` with `POLLIN` active after a QMP error reply while registering `&pas->timeout_retries`. A compromised PV64 Linux stub domain can send a QMP error reply followed by socket close (`POLLHUP`) or an unexpected JSON message within 1 s to re-enter `pci_add_qmp_device_add_cb` and double-register `&pas->timeout_retries`, creating self-loops in `CTX->etimes` and `root->abortables` (permanent `CTX_LOCK` hang in dom0 `libvirtd`/`xl`) and orphaning an `osevent_hook_nexus` (`NULL` function pointer call in `time_occurs`, `assert()` abort in `libxl__ev_qmp_send:1886`, or heap UAF on freed `GCNEW(pas)` in dom0 `libvirtd`). Same code in `r44` (`1157-1190`) and `dev-qubes` `119f9b8f47`; also found in `r44` by `XF44-0240` (`X44-0240-01`).

### High defect, low trigger under Qubes defaults
- `X43-0079-02` (`tools/libs/light/libxl_pci.c:246`, `libxl__device_pci_remove_xenstore`): Relies on untrusted PV frontend transitions (`fe_path/state` -> `XenbusStateReconfiguring` -> `XenbusStateConnected`, the only path calling `xen_pcibk_remove_device()` in Linux `xen-pciback`) and has no `force` teardown path, while caller `pci_remove_done:2373` discards its return value. A compromised PV stub domain or PV driver domain can refuse reconfiguration (10 s timeout skips `retry_transaction2`/`libxl__device_destroy`, ignored by caller) or, when `num >= 2`, jump `fe_path/state` back to `Connected` without entering `Reconfiguring` so `libxl` removes `dev-i` and returns `0` while `xen-pciback` still exports the detached PCI device. Same code in `r44` (`230-354`) and `dev-qubes` `119f9b8f47`; also found in `r44` by `XF44-0240` (`X44-0240-03`) and `XF44-0241`.
- `X43-0079-04` (`tools/libs/light/libxl_pci.c:1074`, `qemu_pci_add_xenstore`, **`r43`-only**): Reads stubdom-writable xenstore `device-model/<domid>/state` (`1053`) and `/parameter` (`1070`) without `NULL` checks and dereferences them in `sscanf(vdevfn, ...)` (`1074`) and `strlen(state)` (`1078`), causing immediate `SIGSEGV` in dom0 `libxl`/`libvirtd` under non-default `qemu-xen-traditional` (`linux-stubdom=False`). Removed in `r44` / `dev-qubes` by `19ab8356ab`; not previously reported in the tracker. Variant `qemu_pci_remove_xenstore` (`libxl_pci.c:1938,1958`) has the same `strlen(state)` `NULL` dereference in `r43`.
- `X43-0079-05` (`tools/libs/light/libxl_pci.c:1036`, `pci_ins_check`, **`r43`-only**): Dereferences unchecked `NULL` `orig_state` (`priv`) in `strcmp(state, orig_state)` (`1036`) if a `qemu-xen-traditional` stub domain removes `device-model/<domid>/state` before `qemu_pci_add_xenstore:1053` reads it and then writes a non-terminal state, causing `SIGSEGV` in dom0 `libxl`/`libvirtd`. Removed in `r44` / `dev-qubes` by `19ab8356ab`; not previously reported in the tracker.

### Medium defect, low trigger under Qubes defaults
- `X43-0079-03` (`tools/libs/light/libxl_pci.c:910`, `libxl__device_pci_assignable_remove`): Calls `xc_deassign_device(DOMID_IO)` (`910`, returning the PCI device from XSA-302 quarantine back into dom0's IOMMU) **before** `pciback_dev_unassign()` (`921`), ignores `pciback_dev_unassign()` failure, and performs no reset after unbinding. Composes with `X43-0079-02` to expose dom0's IOMMU to a still-attached PV stub domain during (or persistently after a failed) unbind when dom0 manually reclaims a device via `xl pci-assignable-remove` / `virNodeDeviceReAttach`. Same code in `r44` (`899-956`) and `dev-qubes` `119f9b8f47`; not previously reported in the tracker.
- `X43-0079-06` (`tools/libs/light/libxl_pci.c:1378`, `pci_add_qmp_query_pci_cb`): Accepts arbitrary untrusted QMP `function` into `pci->vdevfn = PCI_DEVFN(dev_slot, dev_func)` without validating it against `0` or requested `PCI_FUNC(pci->vdevfn)`. In non-stubdom restricted QEMU setups (`!libxl_get_stubdom_id` with `dm_restrict=1`), setting `(vdevfn & 0x7) != 0` persists to backend xenstore and causes `pci_remove_detached:2324` to skip `libxl__device_pci_reset()`. Under Qubes default HVM-with-stubdomain, `pci_add_dm_done:1552` skips `libxl__device_pci_add_xenstore` and discards `pas->pci.vdevfn`. Same code in `r44` (`1201-1290`) and `dev-qubes` `119f9b8f47`; also found in `r44` by `XF44-0240` (`X44-0240-04`).

## `scope.tsv` reachability note check
- Class `G` is accurate: `libxl_pci.c:1-1415` handles QMP replies/disconnects from PV64 Linux stub domains (`1264,1308`), waits on `xen-pciback` state transitions driven by PV stubdom/guest frontends (`162,247,278`), and in `r43` reads stubdom-writable `device-model/<id>/{state,parameter}` nodes on the non-default `qemu-xen-traditional` path (`1028-1212`).
- Inaccuracies in `scope.tsv`: `libxl_pci.c:1-1415` never reads any driver-domain backend (`backend_domid` is hardcoded to `0` at `76,98,152,233`) and never directly reads guest-writable nodes under `/local/domain/<id>/`.

## Model record
- Source review, incremental ledger generation, bug-class pass, XSA/duplicate/`r44`/variant checks, and report drafting (all assistant turns in session transcript): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; zero refusal fallbacks occurred).
- Source review only: no patches, PRs, issues, or public posts were written or queued.
