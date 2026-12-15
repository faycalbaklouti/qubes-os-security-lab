# EXP-U36 Finding 05 — Maintainer-View Patch Specification (for Fable 5.2 Writer / Tracker Note)

Per the 14 Dec rule, non-security findings become tracker notes and patches are authored by Claude Fable 5.2 rather than Gemini.

## Required code changes in `QubesOS/qubes-core-admin` (`main`)

1. **`SystemInfoCache` (`qubes/api/internal.py:41-66`) or `DispVM` (`qubes/vm/dispvm.py:941-960`):**
   - Add `"property-set:template"` and `"property-reset:active_template"` (plus `"property-set:active_template"`) to `SystemInfoCache.vm_events` in `qubes/api/internal.py` (or fire `property-reset:default_dispvm` on `DispVM` when `property_is_default("default_dispvm")` and its active template changes) so `SystemInfoCache` never serves a stale `default_dispvm` for a named `DispVM`.
2. **`QubesMiscAPI.qubes_notify_updates` (`qubes/api/misc.py:140-146`):**
   - Use `self.enforce(untrusted_update_count.isascii() and untrusted_update_count.isdigit() and len(untrusted_update_count) <= 10, ...)` (or `bool(int(...))` after bounding length / `any(c != ord('0') for c in ...)` since only `update_count > 0` vs `0` is used) so oversized or non-ASCII digit strings return `ProtocolError` cleanly instead of raising an unhandled `ValueError`.
   - Optionally bound `len(untrusted_value) <= 19` in `QubesHost.get_vm_stats` `query_xs_memory()` (`qubes/app.py:602`, matching `verify_uint_value` in `qubes/api/__init__.py:376`) so guests cannot broadcast 2,000-digit numbers to `vm-stats` clients.
