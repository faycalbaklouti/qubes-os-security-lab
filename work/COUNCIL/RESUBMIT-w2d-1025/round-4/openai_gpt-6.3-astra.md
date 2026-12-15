BLOCKING: none

NON-BLOCKING:
- Smallest fix: skip the creator's features when the named qube no longer exists, in both handlers. The diff does only that. | Keep both guards.
- `AdminExtension.on_tag_add()` owns tag propagation at `qubes/ext/admin.py:231-238`. `GUI.set_guivm_on_created_by()` owns GUI assignment at `qubes/ext/gui.py:216-222`. Both already resolved the creator independently on [the parent tree](https://github.com/QubesOS/qubes-core-admin/tree/a9419362d5b9acfb72f855c8037f8d7323180505). Removing either guard makes both regression tests fail. | Keep the lookup local to each handler.
- I searched for `created-by-`, both feature names, creator lookup helpers and `VMCollection` methods. `VMCollection.__getitem__()` raises `KeyError` for absent names (`qubes/app.py:841-845`); there is no shared optional lookup. Both tests reuse `TC_00_VMs` and `call_mgmt_func()`. | No helper or fixture change.
- Neither test merely exercises a guard. `qubes/tests/api_admin.py:3922-3928` checks successful tag assignment and saving. Lines 4899-4913 check disposable creation, template identity, tag inheritance and saving. The assertion at line 4912 prevents dropping the inherited tag from passing as a fix. | Delete no hunks, branches or tests.
- No operators, defaults, permissions, tag copying or existing tests change. A missing configured GUI qube still raises at `qubes/ext/gui.py:222`. The supplied live runs confirm existing creators still propagate both features on the 4.3.53 backport. | Keep that second lookup outside the exception handler.

CHOICE: n/a
VERDICT: ship
