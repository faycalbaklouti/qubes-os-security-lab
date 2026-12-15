# EXP-U36 Finding 02 — Maintainer-View Patch Specification (for Fable 5.2 Writer / Tracker Note)

Per the 14 Dec rule, non-security findings become tracker notes (not upstream PRs), and patches are authored by Claude Fable 5.2 rather than Gemini.

## Required code change in `QubesOS/qubes-core-admin` (`main`)

1. **`qubes/vm/appvm.py:124-130` (`AppVM.active_template`) and `qubes/vm/dispvm.py:280-286` (`DispVM.active_template`):**
   - Pass `clone=False` to both `qubes.VMProperty("active_template", ..., clone=False, ...)` definitions (matching `dispid` at `dispvm.py:292` and client-side `qubesadmin/utils/__init__.py:136`).
   - When `DispVM.__init__` clones properties from a running `AppVM` disposable template (`dispvm.py:425-439`), `proplist` already filters `if prop.clone and prop.__name__ not in ["template"]`; with `clone=False`, `active_template` stays at its default (`self.template`, i.e. the `AppVM` disposable template itself), while `DispVM`'s `root` volume snapshots `template.volumes["root"].source` (the disposable template's currently active root volume).
2. **Unit test (`qubes/tests/vm/dispvm.py`):**
   - Start a disposable template `appvm`, assign `appvm.template = alt_template` so `appvm.active_template` becomes non-default (`orig_template`), create a `DispVM` from `appvm`, and assert `dispvm.active_template == appvm`, `dispvm.property_is_default("active_template") is True`, and reloading `Qubes(store=...)` from saved XML succeeds cleanly.
