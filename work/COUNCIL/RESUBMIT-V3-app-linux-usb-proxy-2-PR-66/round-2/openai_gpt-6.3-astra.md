BLOCKING: none

NON-BLOCKING:
- Smallest fix | Validate each nonempty interface before constructing `DeviceInterface`, substituting `unknown()` for malformed entries while preserving valid siblings. The diff does this in the loader alone.
- State ownership | `USBDevice._load_interfaces_from_qubesdb()` owns the cache. `qubesusbproxy/core3ext.py:115` defines the format, `:257-261` validates and converts each entry, and `:263-264` retains the existing split and empty-entry filter. No duplicate validation or scheduling.
- Existing helpers | I searched `core3ext.py`, `utils.py`, `tests.py` and core-admin’s `device_protocol.py` for interface validators, sanitizers and fixtures. `_sanitize()` at `core3ext.py:329-365` can produce invalid underscores. `DeviceInterface.unknown()` and `usb_device_with_desc()` at `tests.py:1038` already supply the fallback and fixture. Keep both.
- Deletions | None. `qubesusbproxy/tests.py:1049-1063` checks public interface values and device IDs, including preservation of a valid sibling. No case merely exercises a guard. The recorded reverted run failed all five cases.
- Scope | The stricter format also changes previously accepted uppercase, short and overlong encodings to `?******`. This goes beyond preventing `ProtocolError`, but matches the stated agent format. Valid lowercase values, missing-value defaults, cache behavior and existing tests remain unchanged.

CHOICE: n/a

VERDICT: ship
