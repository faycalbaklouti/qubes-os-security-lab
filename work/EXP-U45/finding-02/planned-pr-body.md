Configuring Split GPG with the setup collection's split-GPG playbook lets every listed client qube import arbitrary public keys into the GPG vault keyring without any confirmation prompt in dom0 or the vault.

Security grounds: a compromised client qube configured by the split-GPG playbook controls public-key bundles sent over `qubes.GpgImportKey` and can silently inject attacker keys into the shared vault keyring across the client-to-vault qrexec boundary, when two or more clients share a Split-GPG vault (such as the documented two-client setup). Shown: on Qubes OS 4.3.2, `personal` ran `qubes-gpg-import-key` with exit code 0 and no prompt, changing `work`'s `qubes-gpg-client --verify` result on an attacker-signed file from `NO_PUBKEY` (exit 2) to `GOODSIG` (exit 0), and to `TRUST_ULTIMATE` when combined with `--trusted-key` (`QubesOS/qubes-issues#11398`).

Unlike `qubes.Gpg` (which prompts with `zenity` inside the vault), `qubes.GpgImportKey` runs `gpg2 --no-tty --import` directly, so `qubes-app-linux-split-gpg` sets its default dom0 policy to `ask`. The playbook template wrote `allow` for both services; changing `qubes.GpgImportKey` to `ask target={{ vault }}` restores the dom0 confirmation prompt locked to that vault while keeping `qubes.Gpg` at `allow`.

Tested on Qubes OS 4.3.2 (`qubes-gpg-split` 2.0.87, `qubes-core-qrexec` 4.3.15): the rendered policy passes `qubes-policy-lint`, resolves `qubes.GpgImportKey` to `ask` restricted to the configured vault, blocks unattended `qubes-gpg-import-key` from `personal`, and keeps `qubes-gpg-client` signing and verification working from `work` (`tests/test.yml`, `yamllint`, and `ansible-lint` pass). Interactive GUI prompt clicking was not tested on the headless lab host; record: <PROOF_URL>.

R4.3 is affected; the commit cherry-picks cleanly. Related to QubesOS/qubes-issues#11398

<details>
<summary>Live bare-metal three-arm proof (Qubes OS 4.3.2, KSM=0, role-mapped qube names)</summary>

```text
=== GPG ARM 1 (stock allow): before -> silent import -> GOODSIG -> #11398 TRUST_ULTIMATE ===
[GNUPG:] NEWSIG
gpg: Signature made Mon Dec 14 14:35:59 2026 UTC
gpg:                using EDDSA key 2895912790866637C5C3F320D5CFFE6A6989CF45
[GNUPG:] ERRSIG D5CFFE6A6989CF45 22 10 01 1797258959 9 2895912790866637C5C3F320D5CFFE6A6989CF45
[GNUPG:] NO_PUBKEY D5CFFE6A6989CF45
gpg: Can't check signature: No public key
[GNUPG:] FAILURE gpg-exit 33554433
before_verify_rc=2
gpg: key D5CFFE6A6989CF45: public key "Alice Example <alice@example.org>" imported
gpg: Total number processed: 1
gpg:               imported: 1
arm1_import_rc=0
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
pub:-:255:22:D5CFFE6A6989CF45:1797258959:::-:::scSC:::::ed25519:::0:
fpr:::::::::2895912790866637C5C3F320D5CFFE6A6989CF45:
uid:-::::1797258959::4A80C31B2E76EE98556467C4F514786A02EBD79E::Alice Example <alice@example.org>::::::::::0:
Dec 14 14:36:00 dom0-host qrexec-policy-daemon[242834]: qrexec: qubes.GpgImportKey+: personal -> @default: allowed to vault-gpg
[GNUPG:] NEWSIG
gpg: Signature made Mon Dec 14 14:35:59 2026 UTC
gpg:                using EDDSA key 2895912790866637C5C3F320D5CFFE6A6989CF45
[GNUPG:] KEY_CONSIDERED 2895912790866637C5C3F320D5CFFE6A6989CF45 0
[GNUPG:] SIG_ID nW5BZ50JT7z+QoklN38U5xQGqPo 2026-12-14 1797258959
[GNUPG:] GOODSIG D5CFFE6A6989CF45 Alice Example <alice@example.org>
gpg: Good signature from "Alice Example <alice@example.org>" [unknown]
[GNUPG:] VALIDSIG 2895912790866637C5C3F320D5CFFE6A6989CF45 2026-12-14 1797258959 0 4 0 22 10 01 2895912790866637C5C3F320D5CFFE6A6989CF45
[GNUPG:] TRUST_UNDEFINED 0 pgp
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 2895 9127 9086 6637 C5C3  F320 D5CF FE6A 6989 CF45
after_import_verify_rc=0
trusted_key_rc=0
[GNUPG:] NEWSIG
gpg: Signature made Mon Dec 14 14:35:59 2026 UTC
gpg:                using EDDSA key 2895912790866637C5C3F320D5CFFE6A6989CF45
[GNUPG:] KEY_CONSIDERED 2895912790866637C5C3F320D5CFFE6A6989CF45 0
[GNUPG:] SIG_ID nW5BZ50JT7z+QoklN38U5xQGqPo 2026-12-14 1797258959
[GNUPG:] GOODSIG D5CFFE6A6989CF45 Alice Example <alice@example.org>
gpg: Good signature from "Alice Example <alice@example.org>" [ultimate]
[GNUPG:] VALIDSIG 2895912790866637C5C3F320D5CFFE6A6989CF45 2026-12-14 1797258959 0 4 0 22 10 01 2895912790866637C5C3F320D5CFFE6A6989CF45
[GNUPG:] TRUST_ULTIMATE 0 pgp
after_11398_verify_rc=0
=== GPG ARM 2 (patched split-gpg.policy.j2: ask target=<vault>) + normal qubes.Gpg regression ===
alice_present_rc=2
----- /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
qubes.Gpg * work @default allow target=vault-gpg
qubes.GpgImportKey * work @default ask target=vault-gpg
qubes.Gpg * personal @default allow target=vault-gpg
qubes.GpgImportKey * personal @default ask target=vault-gpg
lint rc=0
Traceback (most recent call last):
  File "<stdin>", line 2, in <module>
  File "/usr/lib64/python3.13/json/__init__.py", line 293, in load
    return loads(fp.read(),
        cls=cls, object_hook=object_hook,
        parse_float=parse_float, parse_int=parse_int,
        parse_constant=parse_constant, object_pairs_hook=object_pairs_hook, **kw)
  File "/usr/lib64/python3.13/json/__init__.py", line 346, in loads
    return _default_decoder.decode(s)
           ~~~~~~~~~~~~~~~~~~~~~~~^^^
  File "/usr/lib64/python3.13/json/decoder.py", line 345, in decode
    obj, end = self.raw_decode(s, idx=_w(s, 0).end())
               ~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/json/decoder.py", line 363, in raw_decode
    raise JSONDecodeError("Expecting value", s, err.value) from None
json.decoder.JSONDecodeError: Expecting value: line 1 column 1 (char 0)
arm2_import_rc=124
arm2_alice_present_rc=2
[GNUPG:] NEWSIG
gpg: Signature made Mon Dec 14 14:35:59 2026 UTC
gpg:                using EDDSA key 2895912790866637C5C3F320D5CFFE6A6989CF45
[GNUPG:] ERRSIG D5CFFE6A6989CF45 22 10 01 1797258959 9 2895912790866637C5C3F320D5CFFE6A6989CF45
[GNUPG:] NO_PUBKEY D5CFFE6A6989CF45
gpg: Can't check signature: No public key
[GNUPG:] FAILURE gpg-exit 33554433
arm2_verify_rc=2
[GNUPG:] NEWSIG
gpg: Signature made Mon Dec 14 14:36:18 2026 UTC
gpg:                using EDDSA key 7D5D2C056AB262E81EECC950DB81EF58BEB4ABBE
[GNUPG:] KEY_CONSIDERED 7D5D2C056AB262E81EECC950DB81EF58BEB4ABBE 0
[GNUPG:] SIG_ID AnFNsWlcwMcH2ka5JXY+1TWN1Ag 2026-12-14 1797258978
[GNUPG:] GOODSIG DB81EF58BEB4ABBE Vault A Key <vault-a@example.org>
gpg: Good signature from "Vault A Key <vault-a@example.org>" [unknown]
[GNUPG:] VALIDSIG 7D5D2C056AB262E81EECC950DB81EF58BEB4ABBE 2026-12-14 1797258978 0 4 0 22 10 01 7D5D2C056AB262E81EECC950DB81EF58BEB4ABBE
[GNUPG:] TRUST_UNDEFINED 0 pgp
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 7D5D 2C05 6AB2 62E8 1EEC  C950 DB81 EF58 BEB4 ABBE
arm2_regression_sign_verify_rc=0
=== GPG ARM 3 (reverted to stock allow) ===
gpg: key D5CFFE6A6989CF45: public key "Alice Example <alice@example.org>" imported
gpg: Total number processed: 1
gpg:               imported: 1
arm3_import_rc=0
arm3_alice_present_rc=0
### 2026-12-14T14:36:25Z host=dom0-host boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d KSM=0 PHASE_B3: split_gpg case2 (move work -> gpg-b, proving stale gpg-a shadows gpg-b)
gpg_case2_rc=0
----- /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
qubes.Gpg * work @default allow target=vault-gpg
qubes.GpgImportKey * work @default allow target=vault-gpg
qubes.Gpg * personal @default allow target=vault-gpg
qubes.GpgImportKey * personal @default allow target=vault-gpg
----- /etc/qubes/policy.d/30-split-gpg-vault-gpg-b.policy
qubes.Gpg * work @default allow target=vault-gpg-b
qubes.GpgImportKey * work @default allow target=vault-gpg-b
lint rc=0
Traceback (most recent call last):
  File "<stdin>", line 2, in <module>
  File "/usr/lib64/python3.13/json/__init__.py", line 293, in load
    return loads(fp.read(),
        cls=cls, object_hook=object_hook,
        parse_float=parse_float, parse_int=parse_int,
        parse_constant=parse_constant, object_pairs_hook=object_pairs_hook, **kw)
  File "/usr/lib64/python3.13/json/__init__.py", line 346, in loads
    return _default_decoder.decode(s)
           ~~~~~~~~~~~~~~~~~~~~~~~^^^
  File "/usr/lib64/python3.13/json/decoder.py", line 345, in decode
    obj, end = self.raw_decode(s, idx=_w(s, 0).end())
               ~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/json/decoder.py", line 363, in raw_decode
    raise JSONDecodeError("Expecting value", s, err.value) from None
json.decoder.JSONDecodeError: Expecting value: line 1 column 1 (char 0)
--- which vault answers work @default (expected gpg-b, actual shadowed gpg-a) ---
uid:-::::1797258958::1F1FA23D4033A94AA0A4C0975FB6E76FC29D88E8::Vault A Key <vault-a@example.org>::::::::::0:
uid:-::::1797258959::4A80C31B2E76EE98556467C4F514786A02EBD79E::Alice Example <alice@example.org>::::::::::0:
```

</details>

<details>
<summary>Upstream collection verification playbooks (verify-split-gpg.yml and verify-bind-dirs.yml)</summary>

```text
### 2026-12-14T14:41:03Z host=dom0-host boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d KSM=0 PHASE_D (H4 + #11268): broken GUI, mid-play shutdown, SIGKILL policy leak
GUI_STOPPED
issue_11268_rc=2

PLAY [Run against qube with broken GUI] ****************************************
[ERROR]: Attempting to decrypt but no vault secrets found
multiprocessing.pool.RemoteTraceback: 
"""
Traceback (most recent call last):
  File "/usr/lib/python3.13/site-packages/ansible/plugins/vars/host_group_vars.py", line 149, in get_vars
    data = self.load_found_files(loader, data, found_files)
  File "/usr/lib/python3.13/site-packages/ansible/plugins/vars/host_group_vars.py", line 77, in load_found_files
    new_data = loader.load_from_file(found, cache=True, unsafe=True)
  File "/usr/lib/python3.13/site-packages/ansible/parsing/dataloader.py", line 94, in load_from_file
    (b_file_data, show_content) = self._get_file_contents(file_name)
                                  ~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/ansible/parsing/dataloader.py", line 167, in _get_file_contents
    return self._decrypt_if_vault_data(data, b_file_name)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/ansible/parsing/dataloader.py", line 137, in _decrypt_if_vault_data
    b_data = self._vault.decrypt(b_vault_data, filename=b_file_name)
  File "/usr/lib/python3.13/site-packages/ansible/parsing/vault/__init__.py", line 644, in decrypt
    plaintext, vault_id, vault_secret = self.decrypt_and_get_vault_id(vaulttext, filename=filename, obj=obj)
                                        ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/ansible/parsing/vault/__init__.py", line 684, in decrypt_and_get_vault_id
    raise AnsibleVaultError('Attempting to decrypt but no vault secrets found')
ansible.parsing.vault.AnsibleVaultError: Attempting to decrypt but no vault secrets found

During handling of the above exception, another exception occurred:

Traceback (most recent call last):
  File "/usr/lib64/python3.13/multiprocessing/pool.py", line 125, in worker
    result = (True, func(*args, **kwds))
                    ~~~~^^^^^^^^^^^^^^^
  File "/usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py", line 92, in run_play_executor
    return QUBES_PLAY_EXECUTORS[host].run()
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~^^
  File "/usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py", line 477, in run
    self._add_host_vars()
    ~~~~~~~~~~~~~~~~~~~^^
  File "/usr/share/ansible/collections/ansible_collections/qubesos/security/plugins/strategy/qubes_proxy.py", line 195, in _add_host_vars
    all_vars = self.variable_manager.get_vars(
        play=self.play, host=self.host, include_hostvars=True
    )
  File "/usr/lib/python3.13/site-packages/ansible/vars/manager.py", line 296, in get_vars
    all_vars = _combine_and_track(all_vars, locals()[entry](), "group vars, precedence entry '%s'" % entry)
                                            ~~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/ansible/vars/manager.py", line 263, in all_plugins_inventory
    return _plugins_inventory([all_group])
  File "/usr/lib/python3.13/site-packages/ansible/vars/manager.py", line 249, in _plugins_inventory
    return get_vars_from_inventory_sources(self._loader, self._inventory._sources, entities, stage)
  File "/usr/lib/python3.13/site-packages/ansible/vars/plugins.py", line 121, in get_vars_from_inventory_sources
    if (new_vars := get_vars_from_path(loader, path, entities, stage)) != {}:
                    ~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/ansible/vars/plugins.py", line 102, in get_vars_from_path
    if (new_vars := get_plugin_vars(loader, plugin, path, entities)) != {}:
                    ~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/ansible/vars/plugins.py", line 33, in get_plugin_vars
    data = plugin.get_vars(loader, path, entities)
  File "/usr/lib/python3.13/site-packages/ansible/plugins/vars/host_group_vars.py", line 152, in get_vars
    raise AnsibleParserError(to_native(e))
ansible.errors.AnsibleParserError: Attempting to decrypt but no vault secrets found
"""

The above exception was the direct cause of the following exception:

ansible.errors.AnsibleParserError: Attempting to decrypt but no vault secrets found

PLAY RECAP *********************************************************************
work            : ok=0    changed=0    unreachable=0    failed=1    skipped=0    rescued=0    ignored=0   

h4_shutdown_rc=2
                    ~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/ansible/vars/plugins.py", line 33, in get_plugin_vars
    data = plugin.get_vars(loader, path, entities)
  File "/usr/lib/python3.13/site-packages/ansible/plugins/vars/host_group_vars.py", line 152, in get_vars
    raise AnsibleParserError(to_native(e))
ansible.errors.AnsibleParserError: Attempting to decrypt but no vault secrets found
"""

The above exception was the direct cause of the following exception:

ansible.errors.AnsibleParserError: Attempting to decrypt but no vault secrets found

PLAY RECAP *********************************************************************
work            : ok=0    changed=0    unreachable=0    failed=1    skipped=0    rescued=0    ignored=0   

--- 30-qubes-ansible.policy after mid-play shutdown ---
disp-mgmt-vault|Halted
--- policy active before SIGKILL ---
--- policy leaked after SIGKILL ---
--- disp-mgmt left running after SIGKILL ---
disp-mgmt-vault|Halted
### 2026-12-14T14:42:25Z host=dom0-host boot_id=3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d KSM=0 PHASE_E: Upstream collection verify-split-gpg.yml & verify-bind-dirs.yml on patched split_gpg + bind_dirs
coll_deploy_gpg_rc=0
coll_deploy_bd_rc=0
coll_verify_gpg_rc=0

TASK [Extract client fingerprint] **********************************************
ok: [ci-work]

TASK [Assert vault and client see the same GPG fingerprint] ********************
ok: [ci-work] => {
    "changed": false,
    "msg": "All assertions passed"
}

PLAY RECAP *********************************************************************
ci-vault-gpg   : ok=6    changed=1    unreachable=0    failed=0    skipped=4    rescued=0    ignored=0   
ci-work        : ok=7    changed=0    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   
localhost                  : ok=3    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

coll_verify_bd_rc=0
    "msg": "All assertions passed"
}

TASK [Check bind-dirs backing directory exists] ********************************
ok: [ci-work]

TASK [Assert bind-dirs backing directory exists] *******************************
ok: [ci-work] => {
    "changed": false,
    "msg": "All assertions passed"
}

PLAY RECAP *********************************************************************
ci-work        : ok=4    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0
```

</details>

Written with AI assistance.
