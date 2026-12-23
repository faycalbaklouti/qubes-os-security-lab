# Audit Summary — Chunk Q44-G-0111

- **Chunk:** `Q44-G-0111` (`tree: r44`, `class: G`, 690 lines)
- **Files audited:**
  - `qubes-core-admin/qubes/ext/pci.py:1-594` (26 functions)
  - `qubes-core-admin/qubes/ext/r3compatibility.py:1-96` (3 functions)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 29
- **clean:** 23
- **lead:** 6 (spanning 3 distinct leads in `FINDINGS.md`)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md` — 3 distinct leads)

### High confidence (1)
- **LEAD Q44-G-0111-01** (`qubes-core-admin/qubes/ext/pci.py:516`, `PCIDeviceExtension.on_device_pre_detached_pci`): `guest -> dom0` — Compromised PCI-holding guest (`sys-net`/`sys-usb` under Qubes OS defaults) can OOM-kill dom0 `qubesd` via unbounded stdout/stderr buffering in `run_service_for_stdio("qubes.DetachPciDevice")`, hang hot-detach indefinitely (no timeout), or veto detachment via non-zero exit status. Present in both `r44` and `r43`.

### Medium confidence (2)
- **LEAD Q44-G-0111-02** (`qubes-core-admin/qubes/ext/pci.py:394`, `PCIDeviceExtension.on_device_get_pci`, `PCIDevice.__init__`, `PCIDeviceExtension.on_device_pre_attached_pci`, `PCIDeviceExtension.on_domain_pre_start`): `GuiVM / delegated mgmtvm -> dom0` — Missing `vm.qid != 0` check in `on_device_get_pci` / `on_domain_pre_start` / `on_device_pre_attached_pci` and non-canonical BDF/segment aliasing in `PCIDevice.__init__` allow bypassing argument-based qrexec policies (`+dom0+*` or canonical PCI path deny rules) to bind and pass through dom0's physical PCI hardware. Present in both `r44` and `r43`.
- **LEAD Q44-G-0111-03** (`qubes-core-admin/qubes/ext/pci.py:587`, `_cache_get` via `on_device_get_pci`): `GuiVM / delegated mgmtvm -> dom0` — Unbounded `@functools.lru_cache(maxsize=None)` in `_cache_get`, invoked from `QubesAdminAPI.load_device_info` before `fire_event_for_permission`, permanently caches `UnknownDevice` and non-root `PCIDevice` entries for arbitrary caller-supplied `port_id`s and retains strong references to deleted `QubesVM` objects until `qubesd` exits. Present in both `r44` and `r43`.

### Low confidence (0)
- None.

## Notable Non-Security / Functional Defects Observed
- `pci.py:521-529`: `on_device_pre_detached_pci` renders `libvirt/devices/pci.xml` without `options={}`, raising `jinja2.exceptions.UndefinedError` under `StrictUndefined` (previously noted in tracker `ADV:42`, still unfixed in `r44` and `r43`).
- `pci.py:508-510`: `xl pci-list` regex `r"^(\d+.\d+)\s+{}$"` fails to match hex virtual slots `0a.0`-`1f.7` and leaves `.` unescaped.
- `pci.py:428-442`: `on_device_list_attached` catches `DeviceNotFound` but not `UnsupportedDevice`, crashing if a bridged PCI device disappears from sysfs while attached.
- `pci.py:295-313`: `PCIDevice.device_id` `if self._product_id is None:` sanitization block is dead code on first call because `_load_desc()` populates `self._product_id` during the `vendor_id` fetch (safe in practice because libvirt formats PCI product IDs as 16-bit hex `0xXXXX`).
- `qubes-core-admin/qubes/ext/r3compatibility.py`: all 3 functions (`on_domain_qdb_create`, `on_domain_load`, `write_services`) are clean.
