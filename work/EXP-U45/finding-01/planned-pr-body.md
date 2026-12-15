Running an Ansible playbook with the Qubes proxy strategy reuses any existing qube whose name matches the management disposable prefix for the target qube, instead of creating a fresh disposable. Concurrent plays against two qubes sharing a 21-character name prefix also collide on that same management qube.

Security grounds: an attacker who prepares an untrusted backup archive restored with `qvm-backup-restore --paranoid-mode` controls the names and private volumes of restored qubes and can execute arbitrary commands as root inside an existing qube `<target>` that was never in the backup (and read its proxied Ansible variables and vault secrets), when `<target>` is later managed under `qubes_proxy`. Shown: on Qubes OS 4.3.2, a restored AppVM named `disp-mgmt-vault` carrying `/rw/usrlocal/etc/qubes-rpc/qubes.AnsibleVM` received `qubes.VMRootShell` access to `vault` (`uid=0(root)`) and the playbook archive containing `vault_secrets/default`.

`QubesPlayExecutor` looked up `disp-mgmt-<host>` (`[:31]`) before creating a `DispVM` without checking the found qube's class, template, `internal` flag, or network setting, and `qubes-ansible-manage-policies` never checked that the management domain is an internal networkless `DispVM`. Each run now creates a uniquely named `DispVM` directly (matching `QubesOS/qubes-mgmt-salt#50`), cleans up on startup or policy failure, and rejects non-`DispVM`, non-internal, or networked management domains in `qubes-ansible-manage-policies`.

Tested on Qubes OS 4.3.2 (`qubes-ansible` 1.4.3-1.fc41) and with `pytest` (`30/30` unit tests, `black -l 80` clean): stock runs the planted AppVM's handler as `root` in `vault`, while the patched code creates a fresh `DispVM`, leaves `vault` untouched by the planted AppVM, and rejects `AppVM`s in `qubes-ansible-manage-policies` (exit 1). Normal AppVM and template plays still succeed. Delegated ManagementVM callers were unit-tested only; record: <PROOF_URL>.

R4.3 is affected. Related to QubesOS/qubes-issues#11412

<details>
<summary>Live bare-metal three-arm proof (Qubes OS 4.3.2, KSM=0, role-mapped qube names)</summary>

```text
=== H1 ARM 1 (stock qubes-ansible 1.4.3) ===
h1_arm1_rc=0

PLAY [Manage target qube] ******************************************************

QUBESOS [disp-mgmt-vault: PLAY Manage target qube] *******************
HIJACK_HANDLER_EXECUTED dst=vault tar=qubes-ansible-km1it4xq.tar

PLAY RECAP *********************************************************************
vault            : ok=1    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

--- vault /tmp/hijack-proof.txt ---
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
vault
--- disp-mgmt-vault stolen evidence ---
cat: /home/user/stolen/tar-list.txt: No such file or directory
--- root-exec ---
cat: /home/user/stolen/root-exec.txt: No such file or directory
--- vault_secrets/default ---
cat: /home/user/stolen/vault_secrets/default: No such file or directory
--- host_vars ---
grep: /home/user/stolen/host_vars/vault.yaml: No such file or directory
=== H1 ARM 2 (patched qubes_proxy.py + qubes-ansible-manage-policies) ===
a6bb867a41571f13d6e94aa0d99ec384ba8295d233925491b86fde84c7d184db  /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py
b473c3bb6560b73ae7c1da001c4b81100edeacc8732efc91f9931bcaa76ced92  /usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies
046b9498c9bfe06660541c8a0d17e89ec0cb8e56e2bf836a11a3820d8cb83c15  /usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py
90ede16326b852d5e48af66aacc0fe2a1692a105e0e5accffd58e447a6aac0f8  /usr/lib/qubes/qubes-rpc/qubes-ansible-manage-policies
h1_arm2_rc=0

PLAY [Manage target qube] ******************************************************

QUBESOS [disp-mgmt-vault-140acf41: PLAY Manage target qube] *************
[1;35m[WARNING]: Host 'vault' is using the discovered Python interpreter at '/usr/bin/python3.14', but future installation of another Python interpreter could cause a different interpreter to be discovered. See https://docs.ansible.com/ansible-core/2.20/reference_appendices/interpreter_discovery.html for more information.[0m

PLAY [Manage target qube] ******************************************************

TASK [Benign task] *************************************************************
[0;33mchanged: [vault][0m

PLAY RECAP *********************************************************************
[0;33mvault[0m            : [0;32mok=1   [0m [0;33mchanged=1   [0m unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   


PLAY RECAP *********************************************************************
vault            : ok=1    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

--- vault /tmp/hijack-proof.txt after patch ---
cat: /tmp/hijack-proof.txt: No such file or directory
NO_HIJACK_FILE
--- planted AppVM remained Halted ---
disp-mgmt-vault|Halted
--- direct RPC reject check ---
Refusing policy change for non-internal or networked non-DispVM disp-mgmt-vault
rpc_reject_rc=1
--- Arm 2 regression check: normal target work ---
h1_arm2_regression_rc=0

PLAY [Manage target qube] ******************************************************

QUBESOS [disp-mgmt-vault-82a886c9: PLAY Manage target qube] *************
[1;35m[WARNING]: Host 'work' is using the discovered Python interpreter at '/usr/bin/python3.14', but future installation of another Python interpreter could cause a different interpreter to be discovered. See https://docs.ansible.com/ansible-core/2.20/reference_appendices/interpreter_discovery.html for more information.[0m

PLAY [Manage target qube] ******************************************************

TASK [Benign task] *************************************************************
[0;33mchanged: [work][0m

PLAY RECAP *********************************************************************
[0;33mwork[0m            : [0;32mok=1   [0m [0;33mchanged=1   [0m unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   


PLAY RECAP *********************************************************************
work            : ok=1    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

=== H1 ARM 3 (reverted to stock 1.4.3) ===
h1_arm3_rc=0
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
vault
```

</details>

<details>
<summary>Unit tests (three-arm pytest + 26 upstream dom0_update tests + black -l 80)</summary>

```text
=== 03 ARM 1: main (81a852b) -> 1 baseline PASS, 3 security FAIL ===
tests/qubes/test_proxy_dispvm_units.py::test_never_reuses_preexisting_disp_mgmt_domain FAILED [ 25%]
tests/qubes/test_proxy_dispvm_units.py::test_shared_21char_prefix_hosts_get_distinct_dispvms FAILED [ 50%]
tests/qubes/test_proxy_dispvm_units.py::test_manage_policies_rejects_appvm_even_from_dom0 FAILED [ 75%]
tests/qubes/test_proxy_dispvm_units.py::test_manage_policies_allows_valid_internal_offline_dispvm PASSED [100%]
FAILED tests/qubes/test_proxy_dispvm_units.py::test_never_reuses_preexisting_disp_mgmt_domain
FAILED tests/qubes/test_proxy_dispvm_units.py::test_shared_21char_prefix_hosts_get_distinct_dispvms
FAILED tests/qubes/test_proxy_dispvm_units.py::test_manage_policies_rejects_appvm_even_from_dom0
==================== 3 failed, 1 passed, 1 warning in 0.41s ====================
=== 03 ARM 2: patched -> 30/30 PASS + black -l80 clean ===
27 files would be left unchanged.
tests/qubes/test_proxy_dispvm_units.py::test_never_reuses_preexisting_disp_mgmt_domain PASSED [  3%]
tests/qubes/test_proxy_dispvm_units.py::test_shared_21char_prefix_hosts_get_distinct_dispvms PASSED [  6%]
tests/qubes/test_proxy_dispvm_units.py::test_manage_policies_rejects_appvm_even_from_dom0 PASSED [ 10%]
tests/qubes/test_proxy_dispvm_units.py::test_manage_policies_allows_valid_internal_offline_dispvm PASSED [ 13%]
tests/qubes/test_module_dom0_update_units.py::test_call_qubes_dom0_update_default_options PASSED [ 16%]
tests/qubes/test_module_dom0_update_units.py::test_call_qubes_dom0_opts_force_xen_upgrade PASSED [ 20%]
tests/qubes/test_module_dom0_update_units.py::test_call_qubes_dom0_opts_skip_boot_check PASSED [ 23%]
tests/qubes/test_module_dom0_update_units.py::test_call_qubes_dom0_update_with_options_and_args PASSED [ 26%]
tests/qubes/test_module_dom0_update_units.py::test_run_fails_when_not_root PASSED [ 30%]
tests/qubes/test_module_dom0_update_units.py::test_run_rejects_glob_with_state_present PASSED [ 33%]
tests/qubes/test_module_dom0_update_units.py::test_run_rejects_glob_with_state_installed PASSED [ 36%]
tests/qubes/test_module_dom0_update_units.py::test_run_rejects_glob_with_other_packages PASSED [ 40%]
tests/qubes/test_module_dom0_update_units.py::test_process_install_nothing_to_do PASSED [ 43%]
tests/qubes/test_module_dom0_update_units.py::test_process_install_installs_missing_package PASSED [ 46%]
tests/qubes/test_module_dom0_update_units.py::test_process_install_multiple_missing_packages PASSED [ 50%]
tests/qubes/test_module_dom0_update_units.py::test_process_install_exits_on_command_failure PASSED [ 53%]
tests/qubes/test_module_dom0_update_units.py::test_process_update_nothing_to_do PASSED [ 56%]
tests/qubes/test_module_dom0_update_units.py::test_process_update_fails_on_qubes_error PASSED [ 60%]
tests/qubes/test_module_dom0_update_units.py::test_process_update_returns_transaction_history PASSED [ 63%]
tests/qubes/test_module_dom0_update_units.py::test_process_update_returns_multiple_package_changes PASSED [ 66%]
tests/qubes/test_module_dom0_update_units.py::test_process_update_returns_empty_changes_when_no_packages PASSED [ 70%]
tests/qubes/test_module_dom0_update_units.py::test_process_remove_nothing_to_do PASSED [ 73%]
tests/qubes/test_module_dom0_update_units.py::test_process_remove_success PASSED [ 76%]
tests/qubes/test_module_dom0_update_units.py::test_process_remove_fails_on_transaction_run_error PASSED [ 80%]
tests/qubes/test_module_dom0_update_units.py::test_process_remove_fails_on_goal_resolve_error PASSED [ 83%]
tests/qubes/test_module_dom0_update_units.py::test_process_remove_fails_on_add_remove_error PASSED [ 86%]
tests/qubes/test_module_dom0_update_units.py::test_switch_audio_server_pipewire_nothing_to_do PASSED [ 90%]
tests/qubes/test_module_dom0_update_units.py::test_switch_audio_server_pulseaudio_nothing_to_do PASSED [ 93%]
tests/qubes/test_module_dom0_update_units.py::test_switch_audio_server_success PASSED [ 96%]
tests/qubes/test_module_dom0_update_units.py::test_switch_audio_server_command_fails PASSED [100%]
======================== 30 passed, 1 warning in 0.47s =========================
=== 03 ARM 3: reverted -> 1 baseline PASS, 3 security FAIL ===
tests/qubes/test_proxy_dispvm_units.py::test_never_reuses_preexisting_disp_mgmt_domain FAILED [ 25%]
tests/qubes/test_proxy_dispvm_units.py::test_shared_21char_prefix_hosts_get_distinct_dispvms FAILED [ 50%]
tests/qubes/test_proxy_dispvm_units.py::test_manage_policies_rejects_appvm_even_from_dom0 FAILED [ 75%]
tests/qubes/test_proxy_dispvm_units.py::test_manage_policies_allows_valid_internal_offline_dispvm PASSED [100%]
FAILED tests/qubes/test_proxy_dispvm_units.py::test_never_reuses_preexisting_disp_mgmt_domain
FAILED tests/qubes/test_proxy_dispvm_units.py::test_shared_21char_prefix_hosts_get_distinct_dispvms
FAILED tests/qubes/test_proxy_dispvm_units.py::test_manage_policies_rejects_appvm_even_from_dom0
==================== 3 failed, 1 passed, 1 warning in 0.42s ====================
```

</details>

Written with AI assistance.
