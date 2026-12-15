1. Drop the existing-domain lookup in `QubesPlayExecutor._start_mgmt_disp_vm()` so every host run creates, uses, and stops a fresh management `DispVM` with a random name suffix. Yes: the diff on commit `03c1ea11e126d17d503e6327ab64a3c25faec543`, tree `556e3130667b8ff311649dbd40667568057969b7`, does that and moves `QubesPlayExecutor.run()` teardown onto `contextlib.ExitStack` so a setup failure after `dispvm.start()` stops the newly created `DispVM` instead of leaking an additional running `DispVM` on each failed run (`qubes_proxy.py` shrinks by 6 lines overall; `git diff -w` is +20/-26).

2. `QubesPlayExecutor._start_mgmt_disp_vm()` (`ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:444-464`) owns naming, creating, configuring, and starting the management `DispVM`, and `QubesPlayExecutor.run()` (`ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:466-546`) owns its per-run lifetime and associated resources (RPC policies, temporary directory, playbook archive). Every place in the diff that computes, filters, or schedules the same thing:
- Management `DispVM` name computation: 1 production site at `ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:448-451` (replacing `dispvm_mgmt_name` on base; `ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:543` passes `dispvm.name` directly, and `tests/qubes/test_proxy.py:292` builds the old deterministic name only to create the colliding AppVM for the regression test).
- Existing management `DispVM` lookup (`app.domains.get`): 0 sites (removed from `_start_mgmt_disp_vm()`).
- Resource teardown scheduling: 1 site per resource in `QubesPlayExecutor.run()` — stopping the `DispVM` at `ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:476-477`, removing RPC policies at `ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:480` (registered after `dispvm.kill` so LIFO teardown still runs `check_tag()` in `qubes-rpc/qubes-ansible-manage-policies:30-42` before the `DispVM` is destroyed), removing `self.temp_dir` at `ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:483`, and unlinking `self.tar_file_path` at `ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:485`.

3. Searched the repository for `disp-mgmt`, `dispvm_mgmt`, `_dispvm_initially_running`, `DISPVM_NAME_MAXLEN`, `management_dispvm`, `add_new_vm`, `ExitStack`, `secrets`, `CreateManagementPolicies`, `RemoveManagementPolicies`, and test helpers across `ansible_collections/`, `plugins/`, `qubes-rpc/`, `ci/`, and `tests/`. Existing items already doing part of this and reused by the patch:
- `DISPVM_NAME_MAXLEN` (`ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:87`), `_add_rpc_policies()` (`:352`), and `_remove_rpc_policies()` (`:439`). (`QubesHelper.create_vm` in `ansible_collections/qubesos/core/plugins/module_utils/qubes_helper.py` targets Ansible module status reporting rather than returning a `DispVM` object to strategy plugins.)
- `contextlib.ExitStack`, already used in `tests/qubes/test_module_dom0_update_units.py:19,98`.
- `run_module_qubesos_core_qube_main as run_module` (`tests/qubes/ansible_test_utils.py:58`), `vm` and `request.node.mark_vm_created` (`tests/qubes/conftest.py:42,122`), `run_playbook` (`tests/qubes/test_proxy.py:170`), and the in-process `QubesPlayExecutor` unit-test structure (`tests/qubes/test_proxy.py:681-773`).

4. None: every hunk in `qubes_proxy.py` either removes the lookup/reuse state (`_dispvm_initially_running`, `dispvm_mgmt_name`, `domains.get`, conditional `start`/`kill`) or registers per-step LIFO cleanup for the newly created `DispVM`, and both tests cover distinct behaviours named in the commit message rather than input guards (`tests/qubes/test_proxy.py:287-302` exercises end-to-end playbook execution when a same-named AppVM exists; `tests/qubes/test_proxy.py:305-323` exercises `DispVM` teardown when `_add_rpc_policies()` fails before policy and directory creation).

5. Beyond refusing to reuse an existing `disp-mgmt-<target>` qube:
- Public behaviour and operators: the management `DispVM` name in the `QUBESOS [<dispvm>: PLAY <play>]` banner, `-vvv` output, `qvm-ls`, and per-qube dom0 logs changes from `disp-mgmt-<target[:21]>` to `disp-mgmt-<target[:12]>-<8hex>` (new name and log set per run; custom scripts or policies matching literal `disp-mgmt-<target>` rather than `@tag:created-by-<mgmtvm>` stop matching; parallel targets sharing a 21-character prefix no longer collide).
- Pre-existing or leftover running/halted `disp-mgmt-*` qubes are neither reused nor left running/stopped by later runs.
- Setup failure after `dispvm.start()` (such as `_add_rpc_policies()` or `temp_dir.mkdir()` failing) now kills the `DispVM` and unwinds completed steps, and an exception in one cleanup callback no longer skips the remaining cleanup callbacks.
- Internal attributes `QubesPlayExecutor.dispvm_mgmt_name` and `QubesPlayExecutor._dispvm_initially_running` are removed (no callers outside `qubes_proxy.py`).
- Defaults, plugin options, packaging manifests, and existing tests are unchanged.

BLOCKING: none

NON-BLOCKING:
- Tree `556e3130667b8ff311649dbd40667568057969b7` (commit `03c1ea11e126d17d503e6327ab64a3c25faec543`) | No changes requested.

CHOICE: n/a

VERDICT: ship
