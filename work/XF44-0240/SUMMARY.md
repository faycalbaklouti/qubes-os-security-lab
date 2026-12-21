# Summary — XF44-0240 (Chunk `X44-0240`, `tools/libs/light/libxl_pci.c:1-1465`, tree `r44`)

## Counts
- Functions reviewed: 38 / 38 (`ledger_check.py`: `OK X44-0240 rows=38`)
- `clean`: 34
- `lead`: 4
- `unreachable`: 0
- `not-built`: 0

## Leads by confidence

### High defect, high trigger under Qubes defaults
- `X44-0240-01` (`tools/libs/light/libxl_pci.c:1172`, `pci_add_qmp_device_add_cb`): Registers `&pas->timeout_retries` on a QMP error reply without calling `libxl__ev_qmp_dispose(gc, qmp)` or checking `libxl__ev_time_isregistered`. Because `qmp_ev_handle_message` leaves `qmp` in `qmp_state_connected` with `POLLIN` active, a compromised PV64 Linux stub domain can send a QMP error followed by disconnect (`POLLHUP`) or unexpected JSON within 1 s to re-enter `pci_add_qmp_device_add_cb` and double-register `&pas->timeout_retries`, self-looping `root->abortables` and `CTX->etimes` (permanent `CTX_LOCK` hang in dom0 `libvirtd`/`xl`) and orphaning an `osevent_hook_nexus` (`assert()` abort in `libxl__ev_qmp_send` or heap use-after-free + indirect `ev->func` call in dom0 `libvirtd`). Same code in `r43` (`1264-1297`) and `dev-qubes` `119f9b8f47`.

### High defect, medium trigger under Qubes defaults
- `X44-0240-02` (`tools/libs/light/libxl_pci.c:1352`, `pci_add_dm_done`): Grants Xen hypervisor `xc_domain_ioport_permission`, `xc_domain_iomem_permission`, `xc_physdev_map_pirq`, `xc_domain_irq_permission`, and `pciback/allow_interrupt_control` to a PV64 stubdomain before `libxl__device_pci_add_xenstore` (`1458`) and downstream stubdom/QMP steps, with zero error-path rollback (`device_pci_add_done:1778` only deletes `/libxl/pci/<bdf>/domid`). A compromised stubdomain can force live PCI hot-plug (`qvm-pci attach`) to fail via `libxl__wait_for_backend` timeout (`libxl_pci.c:166`) or QMP rejection while permanently retaining hypervisor BAR `iomem`/`ioport`/`irq` permissions on a PCI device now marked free for reassignment to another qube or dom0 (same privilege-leak class as XSA-476). Same code in `r43` (`1417-1560`) and `dev-qubes` `119f9b8f47`.

### High defect, low trigger under Qubes defaults
- `X44-0240-03` (`tools/libs/light/libxl_pci.c:250`, `libxl__device_pci_remove_xenstore`): Relies on untrusted PV frontend transitions to `XenbusStateReconfiguring`->`Connected` (the only trigger for `xen_pcibk_remove_device` in Linux `xen-pciback`) and has no `force` cleanup path, while caller `pci_remove_done:2216` discards its return value. A compromised PV stubdomain or PV guest can either refuse reconfiguration (10 s timeout returns `ERROR_FAIL` before `retry_transaction2`/`libxl__device_destroy`, ignored by caller) or, when `num >= 2`, jump `fe_path/state` straight to `Connected` without entering `Reconfiguring` so `libxl` deletes `dev-<i>` and returns `0` cleanly while `xen-pciback` still exports the PCI device. Trigger under Qubes defaults is `low` because `libxl_pci.c:1457` / `qubes/ext/pci.py:502-513` (`EXP-U18-04`) currently exits early on live HVM `qvm-pci detach`, and domain destroy tears down the stubdomain immediately after `libxl__device_pci_destroy_all`. Same code in `r43` (`226-350`) and `dev-qubes` `119f9b8f47`.

### Medium defect, low trigger under Qubes defaults
- `X44-0240-04` (`tools/libs/light/libxl_pci.c:1271`, `pci_add_qmp_query_pci_cb`): Accepts arbitrary QMP `function` into `pci->vdevfn = PCI_DEVFN(dev_slot, dev_func)` without checking it against `0` or requested `vdevfn & 0x7`. When `!libxl_get_stubdom_id(CTX, domid)` (non-stubdom HVM with `dm_restrict=1`), setting `(vdevfn & 0x7) != 0` persists to backend xenstore `vdevfn-<n>` and causes `pci_remove_detached:2167` to skip `libxl__device_pci_reset()` on detach/destroy. Under default Qubes HVM-with-stubdomain, `pci_add_dm_done:1457` skips `libxl__device_pci_add_xenstore` for the HVM domain and discards `pas->pci.vdevfn`. Same code in `r43` (`1308-1397`) and `dev-qubes` `119f9b8f47`.

## `scope.tsv` reachability note check
- Class `G` is accurate due to QMP parsing from stubdomains (`1157`, `1201`) and indirect `xen-pciback` state waits driven by stubdomain/PV `fe_path/state` (`166`, `244`, `251`, `282`).
- In `r44`, `libxl_pci.c:1-1465` does **not** read `device-model/<id>/` xenstore nodes (`qemu-xen-traditional` was removed between `r43` and `r44`), does **not** read any driver-domain backend tree (`backend_domid` is hardcoded to `0`), and does **not** directly read guest-writable nodes under `/local/domain/<id>/`.

## Model record
- Source review, ledger generation, bug-class pass, duplicate/r43/variant checks, and report drafting (all assistant turns in session transcript): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).
- Note: Source review only; no patches, PRs, issues, or public prose were written or queued.
