Commit `03c1ea11e126d17d503e6327ab64a3c25faec543`, tree `556e3130667b8ff311649dbd40667568057969b7`.

1. Remove the `app.domains.get` lookup in `QubesPlayExecutor._start_mgmt_disp_vm()` and always create a uniquely named `DispVM` per run. The diff does that and also replaces `run()`'s `try`/`finally` cleanup with `contextlib.ExitStack` so that a failure in `_add_rpc_policies()` or `temp_dir.mkdir()` stops the newly created DispVM instead of leaking a fresh running DispVM on every failed run; that cleanup change is directly coupled to creating a new DispVM per run and makes `qubes_proxy.py` 6 lines shorter than `main` (`git diff -w`: +20/-26; full diff +33/-39 due to de-indenting the creation block).

2. `QubesPlayExecutor` owns the management DispVM state: `_start_mgmt_disp_vm()` owns creation and startup, and `run()` owns resource lifetime and teardown. Every place in the diff computing, filtering, or scheduling the same thing:
- Management DispVM name generation (1 place in production): `ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:448-451` (plus `tests/qubes/test_proxy.py:292`, which computes the old deterministic name only to create the colliding decoy AppVM in the regression test).
- Existing management DispVM lookup: 0 places (removed from `_start_mgmt_disp_vm()`).
- Teardown scheduling (1 place per resource, all in `run()`): `dispvm.kill` and its log line at `ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:476-477`, `_remove_rpc_policies` at `:480`, `shutil.rmtree(self.temp_dir)` at `:483`, and `self.tar_file_path.unlink` at `:485`. No duplicate lookup, name builder, or cleanup path exists in the diff.

3. Existing helpers, constants, and fixtures reused (and what was searched across `qubes-ansible` via `git grep` and by reading `qubes_proxy.py`, `qubes_helper.py`, `qubes-rpc/qubes-ansible-manage-policies`, `qubes-rpc/qubes.AnsibleVM`, `ci/install_mgmtvm.sh`, `README.md`, `tests/qubes/conftest.py`, `tests/qubes/ansible_test_utils.py`, `tests/qubes/test_proxy.py`, and `tests/qubes/test_module_qube.py`):
- `DISPVM_NAME_MAXLEN` (`qubes_proxy.py:87`): reused at `qubes_proxy.py:450` and `tests/qubes/test_proxy.py:292`.
- `self.app.add_new_vm("DispVM", ...)` with `self.vm.management_dispvm` and its label (`qubes_proxy.py:453-458`): kept; `QubesHelper.create`/`create_or_clone` in `qubes_helper.py` is an Ansible-module wrapper requiring a `module` object and cannot replace it, and `DispVM.from_appvm` (`admin.vm.CreateDisposable`) is not granted by `ci/install_mgmtvm.sh` or `README.md`.
- `contextlib.ExitStack`: already used in `tests/qubes/test_module_dom0_update_units.py:19,98`.
- Test fixtures: `run_playbook`, `vm`, `request.node.mark_vm_created`, `run_module_qubesos_core_qube_main` (`tests/qubes/ansible_test_utils.py:56`), `Mock`, and `monkeypatch` are all reused from the existing test suite; `git grep` confirmed no other caller of `dispvm_mgmt_name`, `_dispvm_initially_running`, or `disp-mgmt` exists in the repository.

4. None. Every hunk in `qubes_proxy.py` is either removing dead reuse state (`_dispvm_initially_running`, `dispvm_mgmt_name`), generating the unique name and always calling `add_new_vm`/`start()`, unwinding acquired resources via `ExitStack`, or returning `dispvm.name` to `collect_result`. Neither test exercises a guard instead of a behaviour: `test_proxy_ignores_existing_qube_named_as_mgmt_dispvm` (`tests/qubes/test_proxy.py:287-302`) exercises end-to-end proxy execution with a colliding pre-existing qube, and `test_executor_stops_mgmt_dispvm_when_policy_setup_fails` (`tests/qubes/test_proxy.py:305-323`) exercises the failure-unwind behaviour claimed in paragraph 3 of the commit message (verifying `dispvm.kill()` runs and `_remove_rpc_policies()` does not when `_add_rpc_policies()` raises).

5. Changes beyond the security bug itself:
- Public/observable naming change: the management DispVM name changes from deterministic `disp-mgmt-<target>` (truncated to 31 chars) to `disp-mgmt-<up to 12 chars of target>-<8 hex digits>`, which also appears in the `QUBESOS [<dispvm>: PLAY ...]` banner and avoids name collisions between targets sharing a 21-character prefix; `README.md` and `ci/install_mgmtvm.sh` match management DispVMs by `@tag:created-by-mgmtvm`, not by name.
- Removed class members on `QubesPlayExecutor`: `dispvm_mgmt_name` property and `_dispvm_initially_running` attribute (no callers outside `qubes_proxy.py`).
- Cleanup order and failure handling in `run()`: `tar_file_path.unlink` and `shutil.rmtree(self.temp_dir)` now run before `_remove_rpc_policies(dispvm.name)` (which still runs before `dispvm.kill()`, preserving `check_tag()` in `qubes-rpc/qubes-ansible-manage-policies`), and each registered cleanup runs even if an earlier cleanup callback fails.
- No defaults, operators, CLI options, packaging files, docs, or existing tests were changed; `black -l80` and `style_check.py` (shape and commit-msg) report 0 failures.

BLOCKING: none

NON-BLOCKING: none

CHOICE: n/a

VERDICT: ship
