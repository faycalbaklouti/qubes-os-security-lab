BLOCKING: none

NON-BLOCKING:
- The smallest fix is to skip creator-specific features when the named qube no longer exists. | The diff does only that.
- `AdminExtension.on_tag_add()` owns the extra tags (`qubes/ext/admin.py:231-238`), and `GUI.set_guivm_on_created_by()` owns the interface qube assignment (`qubes/ext/gui.py:216-222`). | Keep both guards. Both handlers independently resolve the creator, and either unguarded lookup would still fail.
- I searched for `created-by-`, both feature names, `VMCollection` lookup methods and sibling exception handlers. | No shared creator lookup exists. `VMCollection.__getitem__()` raises `KeyError` (`qubes/app.py:837-845`). The same lookup pattern appears in `qubes/ext/utils.py:132-135` and `qubes/ext/pci.py:128-132`.
- `qubes/tests/api_admin.py:3922-3928,4899-4913` reuse `call_mgmt_func`, `dummy_coro` and the existing storage mock pattern. | Keep both tests. One checks tag acceptance and saving; the other checks disposable creation and tag inheritance after creator removal. Neither merely exercises a guard.
- No operators, defaults, permissions, tag inheritance rules or existing tests change. | Keep the configured interface qube lookup outside the exception handler (`qubes/ext/gui.py:222`). A missing configured interface qube remains an error.

CHOICE: n/a

VERDICT: ship
