1. Handle `clone-properties` in `qubes/ext/gui.py` and `qubes/ext/audio.py` by delegating to each extension's existing tag-sync method (while skipping `set_qubesdb_audiovm` on `clone-properties` in `audio.py`), plus regression tests in `qubes/tests/app.py`. Commit `cd7808edd23591d342de2ca208d856d4c64628fe` (tree `6481b6cfc5c12111088e94703c57c7fae01bc475`) does only that.

2. `GUI.on_property_set` (`qubes/ext/gui.py:121-137`) owns `guivm-*` tags and `AUDIO.set_tag_and_qubesdb_entry` (`qubes/ext/audio.py:56-71`) owns `audiovm-*` tags and the audio QubesDB entry. In the diff:
- `qubes/ext/audio.py:70` adds `"clone-properties"` to the existing `event not in (...)` filter inside `AUDIO.set_tag_and_qubesdb_entry` (the single place that guards `set_qubesdb_audiovm` against pre-ready domains, avoiding a libvirt `lookupByUUID` call during `DispVM.__init__`).
- `qubes/ext/audio.py:95-102` (`AUDIO.on_clone_properties`) only checks `hasattr(vm, "audiovm")` and delegates to `AUDIO.set_tag_and_qubesdb_entry`; it duplicates no tag logic and avoids `AUDIO.on_property_set`'s dynamic stubdom switching.
- `qubes/ext/gui.py:109-114` (`GUI.on_clone_properties`) only checks `hasattr(vm, "guivm")` and delegates to `GUI.on_property_set`; it duplicates no tag logic.
- `qubes/tests/app.py:1304` and `qubes/tests/app.py:1318` filter `dispvm.tags` by prefix (`guivm-`, `audiovm-`) in test assertions only.

3. Searched `qubes/` for `clone[_-]properties`, `(guivm|audiovm|relayvm)-`, `domain-(init|load)`, `(has|get)attr.*(guivm|audiovm)`, `is_running`, and `@qubes.ext.handler`, and inspected `qubes/ext/gui.py`, `qubes/ext/audio.py`, `qubes/ext/relay.py`, `qubes/ext/admin.py`, `qubes/ext/__init__.py`, `qubes/__init__.py`, `qubes/vm/dispvm.py`, `qubes/vm/qubesvm.py`, `qubes/vm/adminvm.py`, `qubes/tests/app.py`, `qubes/tests/ext_gui.py`, `qubes/tests/ext_audio.py`, `qubes/tests/vm/dispvm.py`, and `qubes/tests/vm/__init__.py`.
- Already reused by the diff: the `clone-properties` event fired by `PropertyHolder.clone_properties` (`qubes/__init__.py:789`), `GUI.on_property_set` (`qubes/ext/gui.py:121`), `AUDIO.set_tag_and_qubesdb_entry` (`qubes/ext/audio.py:56`), and `TC_90_Qubes` with its prebuilt `self.app`, `self.appvm`, and `self.appvm_alt` fixtures (`qubes/tests/app.py:651-695`, next to `test_112_default_guivm`–`test_115_audiovm`).
- Existing handlers that cannot replace the new ones: `GUI.on_domain_init_load` (`qubes/ext/gui.py:177-183`) and `AUDIO.on_domain_init_load` (`qubes/ext/audio.py:87-93`) both return early when `guivm`/`audiovm` is `None` (so they cannot clear a stale default tag) and do not accept `src`/`proplist`; `qubes/tests/vm/dispvm.py` uses `qubes.tests.vm.TestApp` without extensions, and `qubes/tests/ext_gui.py`/`ext_audio.py` mock VMs rather than running `DispVM.__init__`.

4. None. Every hunk, branch, and test is required:
- `qubes/ext/audio.py:70` prevents `set_qubesdb_audiovm` from querying `vm.is_running()` / `libvirt_domain` on a domain still in `__init__`.
- `if hasattr(vm, "audiovm")` (`qubes/ext/audio.py:99`) and `if hasattr(vm, "guivm")` (`qubes/ext/gui.py:113`) are required because `@qubes.ext.handler("clone-properties")` binds to `qubes.vm.LocalVM` (`qubes/ext/__init__.py:99`), which includes `AdminVM` (`qubes/vm/adminvm.py:67`) without those properties.
- `self.appvm_alt.guivm = "dom0"` (`qubes/tests/app.py:1294`) is required by `GUI.on_property_pre_set_default_guivm` (`qubes/ext/gui.py:81-93`) to avoid a self-loop error, while the unneeded audio analogue was already removed.
- None of the four subtests (`qubes/tests/app.py:1293-1320`) exercises a guard instead of a behaviour: each subtest exercises a distinct user-visible case named in the commit message (different non-default value vs `None`, for `guivm` and `audiovm`) and all four fail on unmodified `main`.

5. No operators, defaults, or existing tests change. Beyond `DispVM.__init__`, any other caller of `LocalVM.clone_properties()` (currently only integration/storage test helpers such as `qubes/tests/integ/basic.py:70` and `qubes/tests/storage_lvm.py:1455`) now also gets `guivm-*` and `audiovm-*` tags synced to the cloned properties, which matches the `clone-properties` event contract.

BLOCKING: none
NON-BLOCKING: none
CHOICE: n/a
VERDICT: ship
