1. The smallest fix is to make the two `domain-tag-add:created-by-*` handlers return when the named qube is gone. The diff does only that, plus one test for each reported entry point. Both guards are needed. Both handlers listen to the same event, so with either guard taken out, both new tests fail again (`unit-three-arms.log`, arms 3 and 4).

2. No single function owns this state. The lookup `vm.app.domains[tag.partition("created-by-")[2]]` is the only code in qubesd that reads a `created-by-*` tag, and on `main` it is written twice: `AdminExtension.on_tag_add` (`qubes/ext/admin.py:231`) and `GUI.set_guivm_on_created_by` (`qubes/ext/gui.py:216`). The diff touches only those two places, at `qubes/ext/admin.py:231-235` and `qubes/ext/gui.py:216-220`. Nothing else computes, filters or schedules the same thing:
   - `DispVM.__init__` (`qubes/vm/dispvm.py:451`) only copies tags. The diff leaves it alone.
   - `vm_tag_set` (`qubes/api/admin.py:834-840`) only adds a tag.
   - `qubes/api/admin.py:1734` and `1782-1783` only write the tag.

3. No existing helper does any of this.
   - **Shared helper:** `VMCollection` has no `get()`, and `qubes/ext/utils.py` holds device helpers only. Neither extension imports the other.
   - **Inline idiom:** the same inline `try`/`except KeyError` around a `domains[...]` lookup is at `qubes/ext/utils.py:133`, `qubes/ext/pci.py:129`, `qubes/api/admin.py:2426` and `2442`, and `qubes/vm/__init__.py:747`.
   - **Tests:** no existing test covers `tag-created-vm-with` or `set-created-guivm`. `qubes/tests/ext_admin.py:60` `test_000_tags_permission` covers only the permission check, and the diff doesn't touch it.
   - **Fixtures:** the new tests reuse `call_mgmt_func`, `dummy_coro` and the `test_640` pattern.
   - **What I searched:** `git grep` for `created-by`, `tag-created-vm-with` and `set-created-guivm` across `qubes/` and `qubes/tests`, the list of `VMCollection` methods, the functions in `qubes/ext/utils.py`, and `evidence-inline-guards.txt`, which I checked against the tree.

4. I would delete no hunk and no guard.
   - **Tests that exercise a guard instead of a behaviour:** none. `test_563` and `test_644` both go through the real Admin API and event path, and each covers one reported symptom (`admin.vm.tag.Set`, `admin.vm.CreateDisposable`).
   - **Creator setup in `test_644`:** creating the creator and then deleting it is needed. Tagging `test-vm1` directly would raise on `main` at the `tags.add` line, before `CreateDisposable` runs.
   - **The new tag assertion in `test_644`:** it stays. It keeps the test on the copied-tag path.
   - **Removable line:** `self.assertEqual(dispvm.template, self.vm)` at `qubes/tests/api_admin.py:4911` only repeats `test_640`. That is optional and doesn't block.

5. Nothing changes beyond the bug.
   - **Existing creator:** when the creator still exists, the code path is identical. The live run confirms its features still apply.
   - **Unchanged:** permission checks, tag copying and policy matching. The second lookup `vm.app.domains[created_guivm]` also stays unguarded.
   - **Existing tests and defaults:** no existing test changes and no default changes.
   - **Silent skip:** a removed creator's features are now skipped without a log line. That is the intended behaviour.

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/api_admin.py:4911` `self.assertEqual(dispvm.template, self.vm)` only repeats `test_640` and says nothing about this bug | It can be dropped if the test should be as small as possible. Keeping it matches the neighbouring tests, so this is optional.
- `cherry-pick-4.3.log` shows conflicts in `qubes/ext/gui.py` and `qubes/tests/api_admin.py` on `release4.3`, and that run used the older commit `8ec6103d`, not `0d9fbc20` | Say in the PR that the 4.3 backport needs a hand-resolved cherry-pick (the live package was built from `f0b98799`). Don't add a second commit to this PR.

CHOICE: n/a

VERDICT: ship
