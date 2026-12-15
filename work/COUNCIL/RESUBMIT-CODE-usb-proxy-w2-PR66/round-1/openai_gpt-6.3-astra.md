BLOCKING: none

NON-BLOCKING:
- Smallest fix | Replace each malformed nonempty interface token with `DeviceInterface.unknown()` where the backend data enters dom0, preserving valid neighbours. The diff does that in one pass.
- Ownership | `USBDevice._load_interfaces_from_qubesdb()` owns the list and cache. `qubesusbproxy/core3ext.py:115` defines the format, `:257-261` validates and converts each token, and `:263-264` retains the existing split and empty-token filter. The fallback at `:248` handles missing data. No duplicate parser or scheduling change.
- Reuse | I searched the supplied extension, protocol implementation and fixtures for `DeviceInterface`, `_sanitize`, `hexdigits`, existing USB regexes and interface readers. `_sanitize()` can produce `_`, which the constructor rejects. No existing regex checks this format. Keep the existing `unknown()` helper and `usb_device_with_desc()` fixture at `qubesusbproxy/tests.py:1038`.
- Deletions | None. `qubesusbproxy/tests.py:1049-1063` checks public interface values, device IDs and preservation of a valid neighbouring interface. No test exercises only a guard. The supplied runs show five failures without the fix and 16 passing tests with it.
- Scope | The exact match also rejects uppercase, short, overlong and escaped encodings that the old parser could accept. The supplied producer uses six lowercase hexadecimal digits. Keep that restriction. No changes to defaults, assignment operators, empty-token handling or existing tests.
- `commit-msg.txt:6-7` | Drop “every”. The recorded live run establishes that an assigned qube failed to start, without establishing that all assignment configurations fail.

CHOICE: n/a
VERDICT: ship
