# Audit Summary — Chunk Q44-G-0109

- **Chunk:** `Q44-G-0109` (`r44`, class `G`)
- **File:** `qubes-core-admin/qubes/ext/block.py:1-697` (697 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)

## Function Ledger Counts (`LEDGER.tsv`)

| Metric | Count |
|---|---:|
| Total functions | 34 |
| `clean` | 27 |
| `lead` | 7 |
| `unreachable` | 0 |
| `not-built` | 0 |

The 7 functions marked `lead` in `LEDGER.tsv` (`BlockDevice.parent_device`, `BlockDevice.device_id`, `BlockDeviceExtension.on_qdb_change`, `BlockDeviceExtension.get_device_attachments`, `BlockDeviceExtension.device_get`, `BlockDeviceExtension.on_device_list_block`, and `BlockDeviceExtension.on_domain_start`) map to **4 distinct security leads** documented in `FINDINGS.md`.

## Leads Grouped by Confidence (`FINDINGS.md`)

### High Confidence (3)
- `LEAD Q44-G-0109-01` (`qubes-core-admin/qubes/ext/block.py:270`): Cyclic or long `/qubes-block-devices/*/parent` causes `RecursionError` (and `O(N^2)` acyclic chain IPC exhaustion) in dom0 `qubesd`, wedging `devices_cache` via `admin.Events`, blocking `qvm-block detach`/`attach`/`Available`/`Attached`, and killing starting victim VMs with non-required block assignments via `on_domain_start`. (Functions: `BlockDevice.device_id`, `BlockDevice.parent_device`, `BlockDeviceExtension.on_domain_start`.)
- `LEAD Q44-G-0109-02` (`qubes-core-admin/qubes/ext/block.py:401`): Unbounded `parent_ident` length from untrusted QubesDB passed into `device_get` exceeds `QDB_MAX_PATH` (64 bytes), causing `qdb_list()` to fail `verify_path()` and raise unhandled `qubesdb.Error` in dom0 `qubesd` (with confirmed sibling variant in `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:622`). (Functions: `BlockDevice.parent_device`, `BlockDeviceExtension.device_get`.)
- `LEAD Q44-G-0109-04` (`qubes-core-admin/qubes/ext/block.py:356`): Unthrottled guest writes to `/qubes-block-devices` trigger `O(running_VMs)` synchronous libvirt `XMLDesc()` RPCs and `lxml` parses plus `O(N^2)` `qubesdb.list()` scans and unbounded warning logs inside dom0 `qubesd`'s single-threaded asyncio event loop. (Functions: `BlockDeviceExtension.on_qdb_change`, `BlockDeviceExtension.get_device_attachments`, `BlockDeviceExtension.on_device_list_block`.)

### Medium Confidence (1)
- `LEAD Q44-G-0109-03` (`qubes-core-admin/qubes/ext/block.py:277`): Unhandled `KeyError: 'usb'` in `BlockDevice.device_id` when untrusted `parent` contains `:` and `qubes-usb-proxy-dom0` is not installed (despite `parent_device:233` explicitly catching that `KeyError`). Rated medium because default Qubes desktop installs include `qubes-usb-proxy-dom0`. (Functions: `BlockDevice.parent_device`, `BlockDevice.device_id`.)

### Low Confidence (0)
- None.

## Notes on Verified Non-Leads / Existing Tracker Items
- Libvirt XML injection via `templates/libvirt/devices/block.xml` is prevented by `jinja2.Environment(..., autoescape=True)` in `qubes/app.py:1394`.
- Read-only enforcement bypass for `required` block devices in `templates/libvirt/xen.xml:165-169` is already tracked in `QubesOS/qubes-core-admin#1021`.
- All 4 leads are new (not in `history.tsv` or `ref/tracker/`) and also exist in `r43`.
