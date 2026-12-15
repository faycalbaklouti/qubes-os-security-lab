1. Catch `KeyError` and return early on the creator lookup (`vm.app.domains[tag.partition("created-by-")[2]]`) in `AdminExtension.on_tag_add` (`qubes/ext/admin.py`) and `GUI.set_guivm_on_created_by` (`qubes/ext/gui.py`). Yes: outside those two guards and their one-line comments, the diff (`0d9fbc20c210b57359aa05e9193cc815bc16ff1b`, tree `5faa45102323a06f4dcb519afae1453f47b8c6f8`, +34 -2 across 3 files) adds only two regression tests in `qubes/tests/api_admin.py` covering the two user-visible Admin API paths named in the commit message.

2. `Tags` (`qubes/vm/__init__.py:209`) owns the tag set and emits `domain-tag-add:<tag>`, and `VMCollection` (`qubes/app.py:741`) owns the domain map; each extension owns its own side effect on `domain-tag-add:created-by-*`: `AdminExtension.on_tag_add` (`qubes/ext/admin.py:228`) owns `tag-created-vm-with` propagation, and `GUI.set_guivm_on_created_by` (`qubes/ext/gui.py:211`) owns `set-created-guivm` assignment. Every place in the diff that performs the creator lookup and handles a missing creator:
- `qubes/ext/admin.py:231-235` (`AdminExtension.on_tag_add`)
- `qubes/ext/gui.py:216-220` (`GUI.set_guivm_on_created_by`)
Neither site can be deleted (`unit-three-arms.log` shows removing either guard alone causes both `test_563` and `test_644` to fail with `KeyError`), and the lookup already existed inline at both sites on `main` (`6f87f310` in `qubes/ext/admin.py`, `9639ca59` in `qubes/ext/gui.py`) with no cross-import between the two modules.

3. Searched `qubes/app.py` (`VMCollection`, lines 741-936), all 16 files in `qubes/ext/` (including `qubes/ext/__init__.py`, `qubes/ext/utils.py`, `qubes/ext/pci.py`, `qubes/ext/audio.py`), `qubes/utils.py`, `qubes/device_protocol.py`, `qubes/tests/api_admin.py`, `qubes/tests/ext_admin.py`, `qubes/tests/ext_gui.py`, and `qubes/tests/vm/dispvm.py`, plus repo-wide `git grep` for `created-by`, `domain-tag-add`, `app.domains[`, `domains.get`, `except KeyError`, `partition(`, and `removeprefix`.
- Safe domain lookup / tag parser: none exists in `qubes/app.py`, `qubes/ext/`, or `qubes/utils.py`. `VMCollection` has `__getitem__` and `__contains__` but no `.get()` (`domains.get_blind` in `qubes/device_protocol.py:326` is client-side `qubesadmin`). `qubes/ext/utils.py` holds device helpers only (imported only by `qubes/ext/block.py`). The existing repo idiom is inline `try` / `except KeyError` on `domains[...]` (`qubes/ext/utils.py:132-135`, `qubes/ext/pci.py:128-132`, `qubes/api/admin.py:2426,2442` from `6dbce825`, `qubes/app.py:1960`, `qubes/vm/__init__.py:747`).
- Constant: `PROTECTED_TAG_PREFIXES` at `qubes/ext/admin.py:53` is a 4-tuple for `startswith`, not a single-prefix constant for `partition` and not imported by `qubes/ext/gui.py`.
- Test fixture: `AdminAPITestCase` and `TC_00_VMs` in `qubes/tests/api_admin.py` (`call_mgmt_func`, `dummy_coro`, real loaded extensions) already exist and are reused directly by both added tests beside `test_560_tag_set` and `test_640_vm_create_disposable`.

4. None.
- Neither `qubes/ext/admin.py:231-235` nor `qubes/ext/gui.py:216-220` can be removed without reintroducing `KeyError` on both tested API calls (`unit-three-arms.log`). The one-line comments at `qubes/ext/admin.py:234` and `qubes/ext/gui.py:219` match `qubes/ext/pci.py:131` and marmarek's guidance on https://github.com/QubesOS/qubes-core-admin/pull/876.
- Neither test exercises a guard in isolation instead of a behaviour: `test_563_tag_set_created_by_removed_vm` (`qubes/tests/api_admin.py:3922-3928`) drives `admin.vm.tag.Set` (#9256), and `test_644_vm_create_disposable_creator_removed` (`qubes/tests/api_admin.py:4899-4913`) drives `admin.vm.CreateDisposable` (#8618, #9963) from a template whose creator existed when tagged and was then deleted so `main` fails inside `CreateDisposable` rather than during setup. Both use `call_mgmt_func` with real extensions, assert user-visible outcomes (including tag preservation on `dispvm` at line 4912 so the test stays on the `domain-tag-add:created-by-*` path), and add no new test class or `setUp`.

5. None.
- Operators and defaults: unchanged; the second lookup `vm.app.domains[created_guivm]` (`qubes/ext/gui.py:222`) stays outside the `try` block, so a missing configured `set-created-guivm` target still fails as on `main`.
- Public behaviour: unchanged when the creator exists; `DispVM.__init__` tag copying (`qubes/vm/dispvm.py:451`) and non-`dom0` tag restrictions (`qubes/ext/admin.py:113-123`) are untouched.
- Existing tests: none modified or removed.

BLOCKING: none

NON-BLOCKING: none

CHOICE: n/a

VERDICT: ship
