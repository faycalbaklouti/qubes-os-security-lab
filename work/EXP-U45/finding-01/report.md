# EXP-U45-01: `qubes-ansible` reuses any pre-existing qube named `disp-mgmt-<target>` without checking class, template, `internal`, or network

`QubesPlayExecutor._start_mgmt_disp_vm()` (`ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py:366-384`) looks up `self.app.domains.get(f"disp-mgmt-{self.host_name}"[:31])` and reuses whatever qube already carries that name without verifying `klass == "DispVM"`, `template == self.vm.management_dispvm`, `features.get("internal")`, `netvm is None`, or running state. In parallel, `/usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies` skips validation for `dom0` callers and never checks `klass == "DispVM"`, `internal`, or `netvm is None` for any caller.

| Field | Value |
|---|---|
| Repository | `QubesOS/qubes-ansible` (`main` `81a852b5e8b4`) |
| Shipped R4.3.2 packages | `qubes-ansible-1.4.3-1.fc41.noarch` (`dom0`), `qubes-ansible-vm-1.4.3-1.fc44.noarch` (`fedora-44-xfce`) |
| Security grounds | **Attacker:** creator of an untrusted backup archive restored via `qvm-backup-restore --paranoid-mode` (controls restored qube names and `/rw/usrlocal/etc/qubes-rpc/qubes.AnsibleVM`). **Boundary crossed:** untrusted restored backup AppVM -> `root` (`qubes.VMRootShell`) inside an existing `<target>` qube never in the backup + theft of `<target>`'s proxied `host_vars` and Ansible Vault secrets. **Precondition:** user restores an untrusted backup in `--paranoid-mode` and later runs `ansible-playbook` under `qubes_proxy` targeting `<target>`. **Shown:** live bare-metal Qubes OS 4.3.2 (`KSM=0`) three-arm proof: planted AppVM wrote `/tmp/hijack-proof.txt` as `uid=0(root)` inside `vault` on stock `1.4.3` and after revert, and was untouched after patching. |
| Severity / proposed tag | **Medium** (`[sec:mid]`, opt-in Ansible + paranoid backup restore; Ansible twin of `QubesOS/qubes-issues#11412` / `QubesOS/qubes-mgmt-salt#50`) |
| Evidence tier | Live bare-metal Qubes OS 4.3.2 (`Xen 4.19.6`, `KSM=0`, `perf3bm`, `boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`) + three-arm `pytest` (`30/30` passing) + `black -l 80` clean |
| Artifacts | `patch/03-qubes-ansible-disp-mgmt-hijack.patch`, `patch/qubes-ansible-unique-mgmt-dispvm.bundle`, `poc/test_proxy_dispvm_units.py`, `poc/pytest-three-arm.log`, `planned-pr-title.txt`, `planned-pr-body.md`, `c12-maintainer-note.md` |

## Root Cause

1. `qubes_proxy.py:175,366-384`: `dispvm_mgmt_name` returns a deterministic, truncated `f"disp-mgmt-{self.host_name}"[:31]` name (also colliding for concurrent targets sharing a 21-character prefix, noted in `s5a`), and `_start_mgmt_disp_vm()` reuses `self.app.domains.get(self.dispvm_mgmt_name)` if present. If the pre-existing VM is already running, `_dispvm_initially_running` is `True` and `finally:` skips `dispvm.kill()`.
2. `qubes_proxy.py:394-398,456-463`: `_add_rpc_policies()` and `temp_dir.mkdir()` execute outside `try:`, and an exception in `_remove_rpc_policies()` skips wiping `tar_file_path` (which may contain vault secrets) and killing `dispvm`.
3. `qubes-rpc/qubes-ansible-manage-policies:32-43,89-99`: `check_tag()` returns early when `QREXEC_REMOTE_DOMAIN == "dom0"`, and never verifies that `target_mgmt_dispvm` is an `internal`, networkless `DispVM` (`klass == "DispVM"`), nor validates `target` before writing `qubes.VMRootShell` and `qubes.Filecopy` allow lines to `/run/qubes/policy.d/30-qubes-ansible.policy`.
4. Under `85-admin-backup-restore.policy`, `qvm-backup-restore --paranoid-mode` permits creating hidden (`internal=1`) `AppVM`s with attacker-controlled private volumes, where `/rw/usrlocal/etc/qubes-rpc/qubes.AnsibleVM` takes precedence over `/etc/qubes-rpc/qubes.AnsibleVM` in `qubes-rpc-multiplexer`.

## Fix & Verification

Branch `fix/unique-mgmt-dispvm` on `81a852b5` (two commits per C4.3: Commit 1 `4e5186f5` adds the baseline-passing `test_manage_policies_allows_valid_internal_offline_dispvm` unit test; Commit 2 `68df91ec` applies the fix and 3 failing-before tests):
- Generates `disp-mgmt-<host[:12]>-<8hex>` (`secrets.token_hex(4)`) once in `QubesPlayExecutor.__init__`, calls `self.app.add_new_vm("DispVM", ...)` directly without lookup/reuse, cleans up on feature/start error, and wraps policy creation + cleanup inside resilient `try`/`finally`.
- Enforces `dom.klass == "DispVM"`, `bool(dom.features.get("internal", False))`, `dom.netvm is None`, and valid target name in `qubes-ansible-manage-policies` for all callers (including `dom0`), while preserving `created-by-<remote_domain>` enforcement for delegated ManagementVMs.
- **Bare-metal 3-arm proof (`proof-for-publish/QubesOS__qubes-ansible__unique-mgmt-dispvm/`):**
  - Arm 1 (stock `1.4.3-1.fc41`): `HIJACK_HANDLER_EXECUTED dst=e2e-exp-u45-tgt`, `/tmp/hijack-proof.txt` written inside target as `uid=0(root)`.
  - Arm 2 (patched): fresh `DispVM` `disp-mgmt-e2e-exp-u45--140acf41` created, target has `NO_HIJACK_FILE`, planted `AppVM` stayed `Halted`, `qubes-ansible-manage-policies` refused the `AppVM` (`rc=1`), and clean target regression (`e2e-exp-u45-cln`) passed (`rc=0`).
  - Arm 3 (reverted): `/tmp/hijack-proof.txt` written as `uid=0(root)` again.
- **Unit tests & lint:** `pytest --noconftest` went `1 passed, 3 failed` (base) -> `27 passed` (Commit 1) -> `30 passed` (Commit 2, including all 26 upstream `dom0_update` tests) -> `1 passed, 3 failed` (reverted); `black -l 80 --check .` clean (`27 files would be left unchanged`).
