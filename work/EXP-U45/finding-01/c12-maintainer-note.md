# EXP-U45-01 (`QubesOS/qubes-ansible`): C1.2 Maintainer Note, Hunk Reasons (C0.1), and C8 Check

## C1.2 Maintainer-View Three-Line Note
1. **Owning layer & trust domain:** `dom0` (or the delegated ManagementVM) in `QubesPlayExecutor._start_mgmt_disp_vm()` (`ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py`) and `dom0`'s RPC policy helper `/usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies` own management-disposable creation and temporary policy grants before any untrusted domain receives `qubes.VMRootShell` or `qubes.Filecopy`.
2. **Existing helpers & idioms:** `secrets.token_hex(4)` (standard library, matching `QubesOS/qubes-mgmt-salt#50`'s `disp-mgmt-<12chars>-<8hex>` fix for `QubesOS/qubes-issues#11412`), `self.app.add_new_vm("DispVM", ...)`, `QubesProxyError`, and `qubesadmin.exc.{QubesVMNotStartedError,QubesVMNotFoundError}`.
3. **Sibling handling:** `qubes-mgmt-salt` (`ManageVM.salt_call()`) had the identical `disp-mgmt-<target>[:31]` lookup-and-reuse pattern (`#11412`); creating a fresh uniquely named `DispVM` per executor run and checking `dom.klass == "DispVM"`, `dom.features.get("internal")`, and `dom.netvm is None` in `qubes-ansible-manage-policies` fixes both pre-planted backup-restore hijacks and 21-character prefix collisions in one place.

## C0.1 One-Sentence Reason Per Hunk
1. `qubes_proxy.py` (`import secrets`, `__init__`, `dispvm_mgmt_name`): Generates a unique `disp-mgmt-<host[:12]>-<8hex>` name (`<= 31` chars) once per executor so neither a pre-existing qube nor a concurrent host sharing a 21-character prefix can collide on the management DispVM name.
2. `qubes_proxy.py` (`_start_mgmt_disp_vm`): Fails cleanly with `QubesProxyError` when `management_dispvm` is unset, always creates a fresh internal offline `DispVM` via `add_new_vm()` instead of reusing `app.domains.get(...)`, and deletes the new domain if feature assignment or startup fails.
3. `qubes_proxy.py` (`run` `try`/`finally`): Moves `_add_rpc_policies()` and `temp_dir.mkdir()` inside `try:` and isolates cleanup errors in `finally:` so temporary policy removal failure or early startup failure cannot strand the vault-secret tarball or leave the `DispVM` running.
4. `qubes-rpc/qubes-ansible-manage-policies` (`validate_dispvm`, `main`): Validates target name syntax and enforces in `dom0` (for both `dom0` and delegated ManagementVM callers) that `CreateManagementPolicies` only grants `qubes.VMRootShell`/`qubes.Filecopy` to an existing, `internal`, networkless `DispVM`.
5. `tests/qubes/test_proxy_dispvm_units.py` (split into Commit 1 baseline test + Commit 2 security regression tests per C4.3): Verifies valid `DispVM` policy lifecycle on `main` (Commit 1) and proves pre-existing `disp-mgmt-<target>` domains are never reused, 21-char prefix hosts get distinct names, and `qubes-ansible-manage-policies` rejects `AppVM`s (Commit 2).

## Must-Keep-Working List (C1.4)
- Normal `qubes_proxy` plays from `dom0` targeting `AppVM`s and `TemplateVM`s still create an internal networkless `DispVM`, copy the playbook archive, run `qubes.AnsibleVM`, clean up `/run/qubes/policy.d/30-qubes-ansible.policy`, and destroy the `DispVM`.
- `localhost` / `dom0` plays still execute locally via `LinearStrategyModule` without spawning a `DispVM`.
- Delegated ManagementVM callers still have `created-by-<remote_domain>` enforced by `qubes-ansible-manage-policies`.
- `RemoveManagementPolicies` still removes policy lines cleanly even if the auto-cleanup `DispVM` has already disappeared from `app.domains`.
- Existing unit suite (`test_module_dom0_update_units.py`, 26 tests) continues to pass (`30/30` total).

## Non-Test Diff Size (C3.1)
`git diff --numstat origin/main..HEAD -- ':!tests/'`: `64` insertions, `26` deletions across 2 files (`qubes_proxy.py`: +43/-21; `qubes-ansible-manage-policies`: +21/-5). Over 30 lines because fixing the flaw at both trust boundaries (`QubesPlayExecutor` controller creation/cleanup in `qubes_proxy.py` and `dom0`'s `qubes-ansible-manage-policies` RPC handler, which is separately callable over qrexec from delegated ManagementVMs) plus isolating `finally:` secret/DispVM cleanup requires changes in both files.
