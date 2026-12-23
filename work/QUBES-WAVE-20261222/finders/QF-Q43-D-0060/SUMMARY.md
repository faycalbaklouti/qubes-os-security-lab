# Audit Summary — Q43-D-0060 (`qubes-core-admin/qubes/ext/pci.py:1-584`)

- **Chunk**: `Q43-D-0060` (`tree: r43`, `class: R43D`, `584` lines, `26` functions)
- **Target file**: `qubes-core-admin/qubes/ext/pci.py:1-584`
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0060 LEDGER.tsv` -> `OK Q43-D-0060 rows=26` (exit `0`)

## Function Counts (`LEDGER.tsv`)
- **Total functions**: `26`
- **clean**: `21`
- **lead**: `5` (`on_device_get_pci`, `on_device_pre_attached_pci`, `on_device_pre_detached_pci`, `on_domain_pre_start`, `_cache_get`) -> `3` distinct leads in `FINDINGS.md`
- **unreachable**: `0`
- **not-built**: `0`

## Leads Grouped by Confidence (`FINDINGS.md`)

### High (1)
- **LEAD Q43-D-0060-01** (`qubes-core-admin/qubes/ext/pci.py:507`, `PCIDeviceExtension.on_device_pre_detached_pci`): Compromised PCI-holding guest controls `qubes.DetachPciDevice` via unbounded `run_service_for_stdio` (`stdout=PIPE, stderr=PIPE`, no timeout, re-raised `CalledProcessError`), enabling dom0 `qubesd` OOM DoS, infinite detach hang, and live PCI detach veto. Also present in `r44`, with cross-repo variants in `qubes/storage/__init__.py:709`, `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:744,786`, and `qubes-desktop-linux-common/qubesappmenusext/__init__.py:74,81,100,107`. (Note: on stock R4.3, HVM domains exit early at `xl pci-list` before line 507, so live reachability today is for PV PCI qubes.)

### Medium (2)
- **LEAD Q43-D-0060-02** (`qubes-core-admin/qubes/ext/pci.py:390`, `:435`, `:530`; `on_device_get_pci`, `on_device_pre_attached_pci`, `on_domain_pre_start`): Missing `vm.qid == 0` / `device.backend_domain.qid == 0` checks allow any non-dom0 `backend_domain` name to resolve, bind, and attach dom0 physical PCI devices, bypassing `+dom0+*` qrexec policy restrictions as well as `DeviceAlreadyAttached` and `required` detach checks. Present in both `r43` and `r44` (`Assign` + `on_domain_pre_start` + `xen.xml` remains active in `r44`). Requires opt-in delegated Admin API / GUI domain access to `admin.vm.device.pci.{Attach,Assign}`.
- **LEAD Q43-D-0060-03** (`qubes-core-admin/qubes/ext/pci.py:577`, `_cache_get`): Unbounded `@functools.lru_cache(maxsize=None)` permanently caches `UnknownDevice` for arbitrary attacker-chosen nonexistent PCI paths (before `fire_event_for_permission` on `admin.vm.device.pci.{Detach,Attach,Assign}`) and pins deleted `QubesVM` instances in dom0 `qubesd` memory, enabling memory exhaustion by delegated Admin API callers. Present identically in `r44`.

### Low (0)
- None.

## Non-Security / Already-Known Defects Noted
- `pci.py:513-520`: `on_device_pre_detached_pci` omits `options={}` when rendering `libvirt/devices/pci.xml` under `jinja2.StrictUndefined`, raising `UndefinedError` on live detach (already documented in tracker proof `QubesOS__qubes-core-admin__pci-live-detach`, still unpatched in `r43` and `r44`).
- `pci.py:497`: `^(\d+.\d+)` regex misses hex virtual slots `0a.0`-`1f.7`, and `xl pci-list` is empty for HVM stubdomain qubes (documented in `pci-live-detach`).
- `pci.py:129-130,352-353`: `attached_devices` slices fixed `"0000:"` and keys by BDF instead of PCI path, breaking `PCIDevice.frontend_domain` for bridged/non-0000 devices (unused helper).
- `pci.py:297`: `_load_desc()` populates `self._product_id`, skipping line 297's `allowed_chars` sanitization (no untrusted input; libvirt PCI product IDs are hex `0xXXXX`).
- `pci.py:154` vs `r44:161`: `r43` lacks `SUPPORTED_ASSIGNMENT_MODES = frozenset({AssignmentMode.REQUIRED})`, allowing `auto-attach`/`ask-to-attach` PCI assignments that `on_domain_pre_start` unbinds to `pciback` without attaching in `xen.xml`.
