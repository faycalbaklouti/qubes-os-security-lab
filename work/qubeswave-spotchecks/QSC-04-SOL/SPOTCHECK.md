# QSC-04 code-correctness spot check

All 32 functions were checked against the `r44` source snapshot. This pass agrees with 19 clean verdicts, records 6 caveats, and finds 7 functions with defects under the code-correctness scope. The first pass already noted the store-load cleanup gap and the virtual-device constructor bug but classified them as clean under its scope.

| Verdict | Count |
|---|---:|
| `agree` | 19 |
| `clean-with-note` | 6 |
| `missed-defect` | 7 |

`SPOTCHECK.tsv` preserves manifest order and line ranges. I checked every function body and read related callers and tests where the verdict depended on them. Isolated checks ran selected source methods with in-memory fixtures; no live Qubes tests were run.

## Missed defects

### `Qubes._migrate_labels`: rewrites a custom label

`qubes-core-admin/qubes/app.py:1435-1437` selects the first label with the old gray color, regardless of its name or index. The label creation API allows custom labels with that same color (`qubes-core-admin/qubes/api/admin.py:1191-1216`). An in-memory XML check confirmed that the migration recolors the custom label even when the built-in gray label is already correct.

### `Qubes.create_empty_store`: the existing-store check can go stale

`qubes-core-admin/qubes/app.py:1698-1704` checks for an existing file before initializing the app and calling `save()`. The lock is acquired in `save()` (`qubes-core-admin/qubes/app.py:1548-1549`). The save path opens or creates, rather than exclusively creating, the store (`qubes-core-admin/qubes/app.py:1619-1623`). It has no prior timestamp to compare for a fresh instance. If another initializer finishes after the check and before this save, the second save can replace its store. This is a source-level finding; concurrent initialization was not run.

### `Qubes.load`: releases the store lock only on success

`qubes-core-admin/qubes/app.py:1447-1448` acquires the store lock before parsing, but the `lock=False` release at `qubes-core-admin/qubes/app.py:1505-1506` follows all initialization steps. An XML parse failure skipped the release in an isolated check. If the caller keeps the instance, it retains the open handle; another `load()` on it hits the double-lock assertion at `qubes-core-admin/qubes/app.py:1617`.

### `Backup.__init__`: two backup objects can get the same ID

`qubes-core-admin/qubes/backup.py:367-371` says the ID must be unique per user, but constructs it from a timestamp with one-second resolution and the process ID. The Admin API prevents overlaps only for the same profile (`qubes-core-admin/qubes/api/admin.py:2535-2540`). Two objects with different destinations got the same ID in an isolated check with a fixed clock. No backup or restore outcome was tested.

### `VirtualDevice.__init__`: the default `port=None` raises

`qubes-core-admin/qubes/device_protocol.py:413-418` assigns `self.port` before `_device_id`. When the caller omits the port, the setter reads `self.device_id`, whose getter reads the unset field (`qubes-core-admin/qubes/device_protocol.py:436-453`). An isolated check confirmed `AttributeError` both with and without an explicit device ID. This finding concerns the constructor's declared default, not a demonstrated failure in a current caller.

### `Rule.__hash__`: time alone can change a rule's hash

`qubes-core-admin/qubes/firewall.py:442` hashes `api_rule`, which changes from rule text to `None` on expiry (`qubes-core-admin/qubes/firewall.py:386-389`). Changing only the expiry fixture's state changed the hash in an isolated check. A rule already stored in a set or used as a dictionary key can become unfindable. No such use in the reviewed call paths was identified.

### `sbdf_to_path`: an absent root-bus device can get a path

`qubes-core-admin/qubes/utils.py:421-425` returns a path if the root bus is present, without checking the device. This differs from both the documented `None` result for absent devices and the non-root path at `qubes-core-admin/qubes/utils.py:430-433`. A mock sysfs check returned a path for a missing root-bus device and `None` for a missing device off the root bus.

## Clean with notes

### `Qubes.on_property_set_default_dispvm`: preload exceptions are not observed

The tasks scheduled at `qubes-core-admin/qubes/app.py:2120-2135` aren't awaited or retained. The preload handler can raise if the new template lacks a required service (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:550-555`). The default can change even though the follow-up preload work stops with an exception.

### `DeviceAssignment.options`: nonempty options are shared with a clone

`qubes-core-admin/qubes/device_protocol.py:1491` returns the stored dictionary. The clone passes it through (`qubes-core-admin/qubes/device_protocol.py:1325-1336`), and the constructor keeps the same object if nonempty (`qubes-core-admin/qubes/device_protocol.py:1298`). In an isolated check, editing the clone's options in place changed the original's. No existing caller was shown to depend on independent dictionaries.

### `DeviceInfo.product`: the base getter can't return an empty string

`qubes-core-admin/qubes/device_protocol.py:1005` lists an empty string as a possible result. The base getter maps any empty value to `"unknown"` at `qubes-core-admin/qubes/device_protocol.py:1009-1011`.

### `Comment.__init__`: empty comments don't round-trip

`qubes-core-admin/qubes/firewall.py:254-259` accepts an empty comment. The formatter emits `comment=` at `qubes-core-admin/qubes/firewall.py:267`, but the parser omits the empty comment at `qubes-core-admin/qubes/firewall.py:412-413`. The isolated check confirmed the textual mismatch; empty and omitted comments have the same filtering behavior.

### `systemd_notify`: failures skip the explicit socket close

A connect or send exception at `qubes-core-admin/qubes/utils.py:193-194` skips `close()` at `qubes-core-admin/qubes/utils.py:195`. A mocked connect failure confirmed the skipped call. The current daemon caller does not catch the exception (`qubes-core-admin/qubes/tools/qubesd.py:97-102`), so this check did not show a persistent descriptor leak.

### `AbstractQubesAPI.list_all_methods`: callers can mutate the cached registry

`qubes-core-admin/qubes/api/__init__.py:245-260` returns the cached dictionary and nested lists directly. The current caller only reads them, but it independently caches the derived method list (`qubes-core-admin/qubes/api/__init__.py:262-277`). An isolated check confirmed that mutating the registry can leave a previously cached lookup out of sync.
