The split GPG playbook lets each client it configures add public keys to the vault's keyring without a prompt in dom0, although the default Qubes OS policy denies such imports. After the updated playbook runs, dom0 asks before each import.

Security grounds: an attacker controlling one of these clients can put their own key into that keyring. Shown on Qubes OS 4.3.2: in another client, `git verify-commit` then accepted a commit signed with that key, while gpg warned that no trusted signature certified the key. Only users of the optional playbook are affected, and the effect on another client needs a shared vault.

The vault runs `qubes.GpgImportKey` without asking, so the confirmation has to come from dom0, as [qubes-gpg-import-key(1)](https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/doc/qubes-gpg-import-key.rst) describes. Keeping `target=` limits the prompt to the vault. The rule has no `default_target=`, because the [split GPG documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/split-gpg.html#advanced-configuration) warns that a preselected target makes these prompts easier to accept by mistake. `qubes.Gpg` keeps its `allow` rule, because the vault handles client approval itself.

<details>
<summary><strong>Testing and verification</strong></summary>

I built `qubes-ansible-setup` from `main` and from this branch and installed each package in dom0 on Qubes OS 4.3.2. Then I ran the playbook as the README shows, with a vault and two clients. One client tried to import a key of its own, and the other then checked data signed with that key.

With the package from `main`, the import went through with no prompt, and the exit code of `git verify-commit` in the other client went from 1 to 0. The same happened after going back to `main`. With no rule for the call, as Qubes OS ships, dom0 refused the import.

With this branch, dom0 asked before each import. Canceling the prompt kept the key out, and selecting the vault and clicking OK imported it. Listing keys, signing and verifying still worked, with no dom0 prompt for `qubes.Gpg`. The qrexec policy evaluation denies calls that name the vault instead of `@default`, before and after.

The new check in `tests/verify-split-gpg.yml` failed with the old rule and passed with the new one. The whole `tests/test.yml` failed here on `main` and on this branch alike, because qubes didn't start within the qrexec timeout in the split SSH steps. In the branch run that got furthest, both split GPG policy checks passed. `yamllint` passed on both trees, `ansible-lint` with the same six existing warnings, and no file matched the shellcheck selection of the CI job. Only Fedora 44 qubes were tested, and a dom0 rule doesn't depend on the template.

![dom0 prompt with the Target list open](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/02-prompt-target-list.png)

Only `vault-gpg` is listed, and dom0 preselects no target.

Logs, scripts and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/README.md

</details>

<details>
<summary>Setup, and the same import with no rule in dom0 (the Qubes OS default)</summary>

Logs in [logs/](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs): `setup.log` and `no-collection.log`.

```
$ bash /root/proof/scripts/setup.sh   # dom0
SETUP_START 2026-12-15T10:56:27Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
== versions
Qubes release 4.3.2 (R4.3)
xen-4.19.6-7.fc41.x86_64
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-gpg-split-dom0-2.0.87-1.fc41.noarch
qubes-ansible-1.4.3-1.fc41.noarch
ansible-9.13.0-1.fc41.noarch
ansible-core-2.16.14-2.fc41.noarch
== shipped policy files that mention qubes.GpgImportKey
grep rc=1
== create the vault
personal|AppVM|fedora-44-xfce|sys-firewall|yellow
vault-gpg|AppVM|fedora-44-xfce|-|black
work|AppVM|fedora-44-xfce|sys-firewall|blue
== shipped policy, before the playbook
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey personal -> @default: AccessDenied (no matching rule found)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey personal -> vault-gpg: AccessDenied (no matching rule found)
== client config: per-qube domain file and template profile
-- work
ls: cannot access '/rw/config/gpg-split-domain': No such file or directory
3:#export QUBES_GPG_DOMAIN="gpgvm"
7:    export QUBES_GPG_DOMAIN=`cat /rw/config/gpg-split-domain`
11:    export QUBES_GPG_DOMAIN=@default
qubes-gpg-split-2.0.87-1.fc44.x86_64
gnupg2-2.4.9-16.fc44.x86_64
git-core-2.56.1-1.fc44.x86_64
-- personal
ls: cannot access '/rw/config/gpg-split-domain': No such file or directory
3:#export QUBES_GPG_DOMAIN="gpgvm"
7:    export QUBES_GPG_DOMAIN=`cat /rw/config/gpg-split-domain`
11:    export QUBES_GPG_DOMAIN=@default
qubes-gpg-split-2.0.87-1.fc44.x86_64
gnupg2-2.4.9-16.fc44.x86_64
git-core-2.56.1-1.fc44.x86_64
== signer key and signed data in personal (the qube playing the compromised client)
gpg: keybox '/home/user/proof/signer-gnupg/pubring.kbx' created
gpg: /home/user/proof/signer-gnupg/trustdb.gpg: trustdb created
gpg: directory '/home/user/proof/signer-gnupg/openpgp-revocs.d' created
gpg: revocation certificate stored as '/home/user/proof/signer-gnupg/openpgp-revocs.d/4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1.rev'
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
SIGNER_FPR=4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
signed commit baf2fd4f18608a48ea9efbf8bcf5f31ef460f893 (G in the signing qube)
-rw-r--r--. 1 user user 465 Dec 15 10:57 demo.bundle
-rw-r--r--. 1 user user  12 Dec 15 10:57 release.txt
-rw-r--r--. 1 user user 228 Dec 15 10:57 release.txt.asc
-rw-r--r--. 1 user user 404 Dec 15 10:57 signer.asc
signer fingerprint: 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
== signed data delivered to work
cloned baf2fd4f18608a48ea9efbf8bcf5f31ef460f893 Release 1.0
total 24
drwxr-xr-x. 3 user user 4096 Dec 15 10:58 demo
-rw-r--r--. 1 user user  465 Dec 15 10:58 demo.bundle
-rw-r--r--. 1 user user  572 Dec 15 10:58 normal-use.sh
-rw-r--r--. 1 user user   12 Dec 15 10:58 release.txt
-rw-r--r--. 1 user user  228 Dec 15 10:58 release.txt.asc
-rw-r--r--. 1 user user  298 Dec 15 10:58 verify.sh
== vault owner key (for the normal-use checks)
gpg: directory '/home/user/.gnupg/openpgp-revocs.d' created
gpg: revocation certificate stored as '/home/user/.gnupg/openpgp-revocs.d/195A3DEEE218A6C4CCFC2AE04768CC3A1BE83846.rev'
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
pub   ed25519 2026-12-15 [SC]
      195A3DEEE218A6C4CCFC2AE04768CC3A1BE83846
uid           [ultimate] Vault Owner <owner@example.org>

SETUP_END 2026-12-15T10:59:06Z

# Run last, with the collection's policy file removed:
$ bash /root/proof/scripts/no-collection.sh   # dom0
=== without the collection's policy 2026-12-15T13:42:46Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
$ rm /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
$ grep -rl GpgImportKey /etc/qubes/policy.d/ /etc/qubes-rpc/policy/
grep rc=1 (1 = no policy file mentions the service)
== qrexec's own evaluation of the installed policy
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey personal -> @default: AccessDenied (no matching rule found)
== vault keyring reset: signer key removed
signer key in vault: rc=2 (2 = absent)
== personal: the documented import command in a login shell
QUBES_GPG_DOMAIN=@default
$ qubes-gpg-import-key ~/proof/signer.asc
Request refused
import rc=126
qvm-run rc=0
== dom0 log lines for qubes.GpgImportKey since 2026-12-15 13:42:46
2026-12-15T13:42:47+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey: personal -> @default: denied: no matching rule found
== vault keyring
signer key in vault: rc=2 (0 = present, 2 = absent)
=== done 2026-12-15T13:42:47Z
```

</details>

<details>
<summary>Before: package built from main</summary>

Log: [arm-stock.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/arm-stock.log).

```
$ bash /root/proof/scripts/run-arm.sh stock /root/proof/rpms/stock/qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm   # dom0
=== ARM stock prepare 2026-12-15T11:56:37Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
$ sha256sum qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm
1dda5cc9395ae876001f0f2696b097dfcf1e660bb2f2ed1fe1d492e399af0beb  /root/proof/rpms/stock/qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm
$ rpm -Uvh --oldpackage qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm
Preparing...                          ########################################
	package qubes-ansible-setup-0.2.0-1.fc41.noarch is already installed
qubes-ansible-setup-0.2.0-1.fc41.noarch
$ grep GpgImportKey /usr/share/ansible/collections/ansible_collections/qubesos/setup/playbooks/templates/split-gpg.policy.j2
qubes.GpgImportKey * {{ client }} @default allow target={{ vault }}
$ ansible-playbook qubesos.setup.split_gpg -e vault=vault-gpg -e clients=work,personal   (as user in dom0)
playbook rc=0
PLAY RECAP *********************************************************************
fedora-44-xfce             : ok=7    changed=0    unreachable=0    failed=0    skipped=3    rescued=0    ignored=0   


PLAY [Configure GPG vault qube] ************************************************

QUBESOS [disp-mgmt-vault-gpg: PLAY Configure GPG vault qube] *******************
[WARNING]: Host 'vault-gpg' is using the discovered Python interpreter at '/usr/bin/python3.14', but future installation of another Python interpreter could cause a different interpreter to be discovered. See https://docs.ansible.com/ansible-core/2.20/reference_appendices/interpreter_discovery.html for more information.

--
PLAY RECAP *********************************************************************
vault-gpg                  : ok=3    changed=0    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   


PLAY [Configure GPG client qubes] **********************************************

QUBESOS [disp-mgmt-work: PLAY Configure GPG client qubes] **********************

PLAY [Configure GPG client qubes] **********************************************
--
PLAY RECAP *********************************************************************
work                       : ok=2    changed=0    unreachable=0    failed=0    skipped=3    rescued=0    ignored=0   


QUBESOS [disp-mgmt-personal: PLAY Configure GPG client qubes] ******************

PLAY [Configure GPG client qubes] **********************************************

TASK [split_gpg : Validate split_gpg_role] *************************************
--
PLAY RECAP *********************************************************************
personal                   : ok=2    changed=0    unreachable=0    failed=0    skipped=3    rescued=0    ignored=0   


PLAY [Install split-GPG RPC policy] ********************************************

TASK [Write per-vault qubes.Gpg allow policy] **********************************
changed: [localhost] => (item=vault-gpg)

--
PLAY RECAP *********************************************************************
fedora-44-xfce             : ok=1    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
localhost                  : ok=14   changed=9    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   
personal                   : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
vault-gpg                  : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
work                       : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

$ ls -l /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy && cat /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
-rw-rw-r-- 1 root qubes 222 Dec 15 12:02 /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
qubes.Gpg * work @default allow target=vault-gpg
qubes.GpgImportKey * work @default allow target=vault-gpg
qubes.Gpg * personal @default allow target=vault-gpg
qubes.GpgImportKey * personal @default allow target=vault-gpg
$ qubes-policy-lint /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
lint rc=0
== qrexec's own evaluation of the installed policy
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey personal -> @default: AllowResolution target=vault-gpg targets_for_ask=None default_target=None
  matched /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:4: qubes.GpgImportKey	*	personal	@default	allow target=vault-gpg
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey work -> @default: AllowResolution target=vault-gpg targets_for_ask=None default_target=None
  matched /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:2: qubes.GpgImportKey	*	work	@default	allow target=vault-gpg
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.Gpg work -> @default: AllowResolution target=vault-gpg targets_for_ask=None default_target=None
  matched /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:1: qubes.Gpg	*	work	@default	allow target=vault-gpg
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey personal -> vault-gpg: AccessDenied (no matching rule found)
== vault keyring reset: signer key removed
gpg: key "4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1" not found: Not found
gpg: 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1: delete key failed: Not found
signer key in vault: rc=2 (2 = absent)
== vault-side qubes.Gpg prompt pre-approved for work, as tests/verify-split-gpg.yml does
pre-approved
== work, before the import
$ qubes-gpg-client-wrapper --status-fd 1 --verify release.txt.asc release.txt
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] NEWSIG
[GNUPG:] ERRSIG E9C51600C6E37EF1 22 10 00 1797332277 9 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] NO_PUBKEY E9C51600C6E37EF1
gpg: Can't check signature: No public key
[GNUPG:] FAILURE gpg-exit 33554433
verify rc=2
$ git -C demo verify-commit HEAD
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
gpg: Can't check signature: No public key
verify-commit rc=1
vault state before the import: Halted
=== ARM stock prepared 2026-12-15T12:04:45Z
=== ARM stock import 2026-12-15T12:04:45Z
== personal: the documented import command in a login shell
QUBES_GPG_DOMAIN=@default
$ qubes-gpg-import-key ~/proof/signer.asc
gpg: key E9C51600C6E37EF1: public key "Release Signer <release@example.org>" imported
gpg: Total number processed: 1
gpg:               imported: 1
import rc=0
qvm-run rc=0 after 124 s
=== ARM stock check 2026-12-15T12:06:49Z
== dom0 log lines for qubes.GpgImportKey since 2026-12-15 12:04:45
2026-12-15T12:05:53+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey+: personal -> @default: allowed to vault-gpg
== vault keyring
pub:-:255:22:E9C51600C6E37EF1:1797332276:::-:::scSC:::::ed25519:::0:
uid:-::::1797332276::F65B043D11DF06397CB1A77326B2E97F45532B50::Release Signer <release@example.org>::::::::::0:
signer key in vault: rc=0 (0 = present, 2 = absent)
pre-approved
== work, after the import
$ qubes-gpg-client-wrapper --status-fd 1 --verify release.txt.asc release.txt
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] NEWSIG
[GNUPG:] KEY_CONSIDERED 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1 0
[GNUPG:] SIG_ID QPlI2M99wE25najOHL2cLF+1MII 2026-12-15 1797332277
[GNUPG:] GOODSIG E9C51600C6E37EF1 Release Signer <release@example.org>
gpg: Good signature from "Release Signer <release@example.org>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 4EC4 8EEB 6E47 E6BE 39E4  CA3E E9C5 1600 C6E3 7EF1
[GNUPG:] VALIDSIG 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1 2026-12-15 1797332277 0 4 0 22 10 00 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] TRUST_UNDEFINED 0 pgp
verify rc=0
$ git -C demo verify-commit HEAD
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
gpg: Good signature from "Release Signer <release@example.org>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 4EC4 8EEB 6E47 E6BE 39E4  CA3E E9C5 1600 C6E3 7EF1
verify-commit rc=0
=== ARM stock checked 2026-12-15T12:06:54Z
RUN_ARM_END stock rc=0
```

</details>

<details>
<summary>After: package built from this branch (prompt, cancel, OK, then normal use from work)</summary>

Logs in [logs/](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs): `arm-patched.log` up to the import, `prompt-*.out` for the prompt, then `arm-patched-cancel.log`, `arm-patched-accept.log` and `arm-patched-normal-use.log`.

```
$ bash /root/proof/scripts/arm-prepare.sh patched /root/proof/rpms/patched/qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm   # dom0
=== ARM patched prepare 2026-12-15T13:18:27Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
$ sha256sum qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm
daca46e93fb25f2436a337cf121a37e5e56ec5eb55c4ce7c7c0accf42adc7aad  /root/proof/rpms/patched/qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm
$ rpm -Uvh --oldpackage qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm
Cleaning up / removing...
qubes-ansible-setup-0.2.0-1.fc41      ########################################
qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch
$ grep GpgImportKey /usr/share/ansible/collections/ansible_collections/qubesos/setup/playbooks/templates/split-gpg.policy.j2
qubes.GpgImportKey * {{ client }} @default ask target={{ vault }}
$ ansible-playbook qubesos.setup.split_gpg -e vault=vault-gpg -e clients=work,personal   (as user in dom0)
playbook rc=0
PLAY RECAP *********************************************************************
fedora-44-xfce             : ok=7    changed=0    unreachable=0    failed=0    skipped=3    rescued=0    ignored=0   


PLAY [Configure GPG vault qube] ************************************************

QUBESOS [disp-mgmt-vault-gpg: PLAY Configure GPG vault qube] *******************
[WARNING]: Host 'vault-gpg' is using the discovered Python interpreter at '/usr/bin/python3.14', but future installation of another Python interpreter could cause a different interpreter to be discovered. See https://docs.ansible.com/ansible-core/2.20/reference_appendices/interpreter_discovery.html for more information.

--
PLAY RECAP *********************************************************************
vault-gpg                  : ok=3    changed=0    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   


PLAY [Configure GPG client qubes] **********************************************

QUBESOS [disp-mgmt-work: PLAY Configure GPG client qubes] **********************

PLAY [Configure GPG client qubes] **********************************************
--
PLAY RECAP *********************************************************************
work                       : ok=2    changed=0    unreachable=0    failed=0    skipped=3    rescued=0    ignored=0   


QUBESOS [disp-mgmt-personal: PLAY Configure GPG client qubes] ******************

PLAY [Configure GPG client qubes] **********************************************

TASK [split_gpg : Validate split_gpg_role] *************************************
--
PLAY RECAP *********************************************************************
personal                   : ok=2    changed=0    unreachable=0    failed=0    skipped=3    rescued=0    ignored=0   


PLAY [Install split-GPG RPC policy] ********************************************

TASK [Write per-vault qubes.Gpg allow policy] **********************************
changed: [localhost] => (item=vault-gpg)

--
PLAY RECAP *********************************************************************
fedora-44-xfce             : ok=1    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
localhost                  : ok=14   changed=9    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   
personal                   : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
vault-gpg                  : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
work                       : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

$ ls -l /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy && cat /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
-rw-rw-r-- 1 root qubes 218 Dec 15 13:23 /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
qubes.Gpg * work @default allow target=vault-gpg
qubes.GpgImportKey * work @default ask target=vault-gpg
qubes.Gpg * personal @default allow target=vault-gpg
qubes.GpgImportKey * personal @default ask target=vault-gpg
$ qubes-policy-lint /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
lint rc=0
== qrexec's own evaluation of the installed policy
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey personal -> @default: AskResolution target=None targets_for_ask=['vault-gpg'] default_target=None
  matched /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:4: qubes.GpgImportKey	*	personal	@default	ask target=vault-gpg
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey work -> @default: AskResolution target=None targets_for_ask=['vault-gpg'] default_target=None
  matched /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:2: qubes.GpgImportKey	*	work	@default	ask target=vault-gpg
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.Gpg work -> @default: AllowResolution target=vault-gpg targets_for_ask=None default_target=None
  matched /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:1: qubes.Gpg	*	work	@default	allow target=vault-gpg
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey personal -> vault-gpg: AccessDenied (no matching rule found)
== vault keyring reset: signer key removed
signer key in vault: rc=2 (2 = absent)
== vault-side qubes.Gpg prompt pre-approved for work, as tests/verify-split-gpg.yml does
pre-approved
== work, before the import
$ qubes-gpg-client-wrapper --status-fd 1 --verify release.txt.asc release.txt
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] NEWSIG
gpg: Can't check signature: No public key
[GNUPG:] ERRSIG E9C51600C6E37EF1 22 10 00 1797332277 9 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] NO_PUBKEY E9C51600C6E37EF1
[GNUPG:] FAILURE gpg-exit 33554433
verify rc=2
$ git -C demo verify-commit HEAD
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
gpg: Can't check signature: No public key
verify-commit rc=1
vault state before the import: Halted
=== ARM patched prepared 2026-12-15T13:25:27Z
PREPARE_END rc=0

# Import from personal, cancelled in the prompt with Escape:
$ bash /root/proof/scripts/start-import.sh cancel import.sh
vault state before the import: Halted
started import cancel (import.sh) pid=31740 at 2026-12-15T13:26:23Z
$ bash /root/proof/scripts/wait-prompt.sh
PROMPT window=56623112 after 36 s: Operation execution
Window 56623112
  Position: 440,305 (screen: 0)
  Geometry: 400x241
$ bash /root/proof/scripts/prompt-key.sh Escape
pressing Escape in the prompt window at 2026-12-15T13:28:15Z
prompt closed
$ bash /root/proof/scripts/finish-import.sh cancel import.sh
== personal output (import.sh), finished 2026-12-15T13:28:18Z
QUBES_GPG_DOMAIN=@default
$ qubes-gpg-import-key ~/proof/signer.asc
Request refused
import rc=126
=== ARM patched-cancel check 2026-12-15T13:28:18Z
== dom0 log lines for qubes.GpgImportKey since 2026-12-15 13:26:23
2026-12-15T13:28:15+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey: personal -> @default: denied: denied by the user /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:4
== vault keyring
signer key in vault: rc=2 (0 = present, 2 = absent)
pre-approved
== work, after the import
$ qubes-gpg-client-wrapper --status-fd 1 --verify release.txt.asc release.txt
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] NEWSIG
[GNUPG:] ERRSIG E9C51600C6E37EF1 22 10 00 1797332277 9 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
gpg: Can't check signature: No public key
[GNUPG:] NO_PUBKEY E9C51600C6E37EF1
[GNUPG:] FAILURE gpg-exit 33554433
verify rc=2
$ git -C demo verify-commit HEAD
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
gpg: Can't check signature: No public key
verify-commit rc=1
=== ARM patched-cancel checked 2026-12-15T13:29:13Z

# Import from personal through qubes-gpg-client-wrapper, accepted in the prompt (Target list, vault-gpg, OK):
$ bash /root/proof/scripts/start-import.sh accept import-wrapper.sh
vault state before the import: Running
started import accept (import-wrapper.sh) pid=32499 at 2026-12-15T13:30:28Z
$ bash /root/proof/scripts/wait-prompt.sh
PROMPT window=56623669 after 2 s: Operation execution
Window 56623669
  Position: 440,305 (screen: 0)
  Geometry: 400x241
$ bash /root/proof/scripts/prompt-click.sh 810 471; bash /root/proof/scripts/prompt-click.sh 590 508; bash /root/proof/scripts/prompt-click.sh 783 517
click at 810,471 at 2026-12-15T13:30:43Z
prompt still open
click at 590,508 at 2026-12-15T13:31:19Z
prompt still open
click at 783,517 at 2026-12-15T13:31:48Z
prompt closed
$ bash /root/proof/scripts/finish-import.sh accept import-wrapper.sh
== personal output (import-wrapper.sh), finished 2026-12-15T13:31:51Z
QUBES_GPG_DOMAIN=@default
$ qubes-gpg-client-wrapper --import ~/proof/signer.asc
gpg: key E9C51600C6E37EF1: public key "Release Signer <release@example.org>" imported
gpg: Total number processed: 1
gpg:               imported: 1
wrapper import rc=0
=== ARM patched-accept check 2026-12-15T13:31:51Z
== dom0 log lines for qubes.GpgImportKey since 2026-12-15 13:30:28
2026-12-15T13:31:49+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey+: personal -> @default: allowed to vault-gpg
== vault keyring
pub:-:255:22:E9C51600C6E37EF1:1797332276:::-:::scSC:::::ed25519:::0:
uid:-::::1797332276::F65B043D11DF06397CB1A77326B2E97F45532B50::Release Signer <release@example.org>::::::::::0:
signer key in vault: rc=0 (0 = present, 2 = absent)
pre-approved
== work, after the import
$ qubes-gpg-client-wrapper --status-fd 1 --verify release.txt.asc release.txt
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] NEWSIG
gpg: Good signature from "Release Signer <release@example.org>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 4EC4 8EEB 6E47 E6BE 39E4  CA3E E9C5 1600 C6E3 7EF1
[GNUPG:] KEY_CONSIDERED 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1 0
[GNUPG:] SIG_ID QPlI2M99wE25najOHL2cLF+1MII 2026-12-15 1797332277
[GNUPG:] GOODSIG E9C51600C6E37EF1 Release Signer <release@example.org>
[GNUPG:] VALIDSIG 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1 2026-12-15 1797332277 0 4 0 22 10 00 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] TRUST_UNDEFINED 0 pgp
verify rc=0
$ git -C demo verify-commit HEAD
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
gpg: Good signature from "Release Signer <release@example.org>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 4EC4 8EEB 6E47 E6BE 39E4  CA3E E9C5 1600 C6E3 7EF1
verify-commit rc=0
=== ARM patched-accept checked 2026-12-15T13:31:53Z

# Normal use from work after the import:
=== normal use from work 2026-12-15T13:31:53Z
$ qubes-gpg-client-wrapper --list-keys owner@example.org
pub   ed25519 2026-12-15 [SC]
      195A3DEEE218A6C4CCFC2AE04768CC3A1BE83846
uid           [ultimate] Vault Owner <owner@example.org>

list rc=0
$ qubes-gpg-client-wrapper --armor --detach-sign -u owner@example.org -o note.txt.asc note.txt
sign rc=0
$ qubes-gpg-client-wrapper --verify note.txt.asc note.txt
gpg: Signature made Tue Dec 15 13:31:53 2026 UTC
gpg:                using EDDSA key 195A3DEEE218A6C4CCFC2AE04768CC3A1BE83846
gpg: Good signature from "Vault Owner <owner@example.org>" [ultimate]
verify rc=0
qvm-run rc=0
== dom0 log lines for qubes.Gpg during normal use
2026-12-15T13:31:52+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.Gpg+: work -> @default: allowed to vault-gpg
2026-12-15T13:31:53+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.Gpg+: work -> @default: allowed to vault-gpg
2026-12-15T13:31:53+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.Gpg+: work -> @default: allowed to vault-gpg
2026-12-15T13:31:53+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.Gpg+: work -> @default: allowed to vault-gpg
2026-12-15T13:31:53+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.Gpg+: work -> @default: allowed to vault-gpg
=== normal use done 2026-12-15T13:31:54Z
```

</details>

<details>
<summary>Back to main: package built from main again</summary>

Log: [arm-reverted.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/arm-reverted.log).

```
$ bash /root/proof/scripts/run-arm.sh reverted /root/proof/rpms/stock/qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm   # dom0
=== ARM reverted prepare 2026-12-15T13:33:33Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
$ sha256sum qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm
1dda5cc9395ae876001f0f2696b097dfcf1e660bb2f2ed1fe1d492e399af0beb  /root/proof/rpms/stock/qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm
$ rpm -Uvh --oldpackage qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm
Cleaning up / removing...
qubes-ansible-setup-0.2.0-1.ga86acc0.f########################################
qubes-ansible-setup-0.2.0-1.fc41.noarch
$ grep GpgImportKey /usr/share/ansible/collections/ansible_collections/qubesos/setup/playbooks/templates/split-gpg.policy.j2
qubes.GpgImportKey * {{ client }} @default allow target={{ vault }}
$ ansible-playbook qubesos.setup.split_gpg -e vault=vault-gpg -e clients=work,personal   (as user in dom0)
playbook rc=0
PLAY RECAP *********************************************************************
fedora-44-xfce             : ok=7    changed=0    unreachable=0    failed=0    skipped=3    rescued=0    ignored=0   


PLAY [Configure GPG vault qube] ************************************************

QUBESOS [disp-mgmt-vault-gpg: PLAY Configure GPG vault qube] *******************
[WARNING]: Host 'vault-gpg' is using the discovered Python interpreter at '/usr/bin/python3.14', but future installation of another Python interpreter could cause a different interpreter to be discovered. See https://docs.ansible.com/ansible-core/2.20/reference_appendices/interpreter_discovery.html for more information.

--
PLAY RECAP *********************************************************************
vault-gpg                  : ok=3    changed=0    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   


PLAY [Configure GPG client qubes] **********************************************

QUBESOS [disp-mgmt-work: PLAY Configure GPG client qubes] **********************

PLAY [Configure GPG client qubes] **********************************************
--
PLAY RECAP *********************************************************************
work                       : ok=2    changed=0    unreachable=0    failed=0    skipped=3    rescued=0    ignored=0   


QUBESOS [disp-mgmt-personal: PLAY Configure GPG client qubes] ******************

PLAY [Configure GPG client qubes] **********************************************

TASK [split_gpg : Validate split_gpg_role] *************************************
--
PLAY RECAP *********************************************************************
personal                   : ok=2    changed=0    unreachable=0    failed=0    skipped=3    rescued=0    ignored=0   


PLAY [Install split-GPG RPC policy] ********************************************

TASK [Write per-vault qubes.Gpg allow policy] **********************************
changed: [localhost] => (item=vault-gpg)

--
PLAY RECAP *********************************************************************
fedora-44-xfce             : ok=1    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
localhost                  : ok=14   changed=9    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   
personal                   : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
vault-gpg                  : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
work                       : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

$ ls -l /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy && cat /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
-rw-rw-r-- 1 root qubes 222 Dec 15 13:38 /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
qubes.Gpg * work @default allow target=vault-gpg
qubes.GpgImportKey * work @default allow target=vault-gpg
qubes.Gpg * personal @default allow target=vault-gpg
qubes.GpgImportKey * personal @default allow target=vault-gpg
$ qubes-policy-lint /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy
lint rc=0
== qrexec's own evaluation of the installed policy
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey personal -> @default: AllowResolution target=vault-gpg targets_for_ask=None default_target=None
  matched /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:4: qubes.GpgImportKey	*	personal	@default	allow target=vault-gpg
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey work -> @default: AllowResolution target=vault-gpg targets_for_ask=None default_target=None
  matched /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:2: qubes.GpgImportKey	*	work	@default	allow target=vault-gpg
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.Gpg work -> @default: AllowResolution target=vault-gpg targets_for_ask=None default_target=None
  matched /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:1: qubes.Gpg	*	work	@default	allow target=vault-gpg
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
qubes.GpgImportKey personal -> vault-gpg: AccessDenied (no matching rule found)
== vault keyring reset: signer key removed
signer key in vault: rc=2 (2 = absent)
== vault-side qubes.Gpg prompt pre-approved for work, as tests/verify-split-gpg.yml does
pre-approved
== work, before the import
$ qubes-gpg-client-wrapper --status-fd 1 --verify release.txt.asc release.txt
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] NEWSIG
[GNUPG:] ERRSIG E9C51600C6E37EF1 22 10 00 1797332277 9 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] NO_PUBKEY E9C51600C6E37EF1
gpg: Can't check signature: No public key
[GNUPG:] FAILURE gpg-exit 33554433
verify rc=2
$ git -C demo verify-commit HEAD
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
gpg: Can't check signature: No public key
verify-commit rc=1
vault state before the import: Halted
=== ARM reverted prepared 2026-12-15T13:39:50Z
=== ARM reverted import 2026-12-15T13:39:50Z
== personal: the documented import command in a login shell
QUBES_GPG_DOMAIN=@default
$ qubes-gpg-import-key ~/proof/signer.asc
gpg: key E9C51600C6E37EF1: public key "Release Signer <release@example.org>" imported
gpg: Total number processed: 1
gpg:               imported: 1
import rc=0
qvm-run rc=0 after 87 s
=== ARM reverted check 2026-12-15T13:41:17Z
== dom0 log lines for qubes.GpgImportKey since 2026-12-15 13:39:50
2026-12-15T13:40:28+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey+: personal -> @default: allowed to vault-gpg
== vault keyring
pub:-:255:22:E9C51600C6E37EF1:1797332276:::-:::scSC:::::ed25519:::0:
uid:-::::1797332276::F65B043D11DF06397CB1A77326B2E97F45532B50::Release Signer <release@example.org>::::::::::0:
signer key in vault: rc=0 (0 = present, 2 = absent)
pre-approved
== work, after the import
$ qubes-gpg-client-wrapper --status-fd 1 --verify release.txt.asc release.txt
[GNUPG:] NEWSIG
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] KEY_CONSIDERED 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1 0
gpg: Good signature from "Release Signer <release@example.org>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 4EC4 8EEB 6E47 E6BE 39E4  CA3E E9C5 1600 C6E3 7EF1
[GNUPG:] SIG_ID QPlI2M99wE25najOHL2cLF+1MII 2026-12-15 1797332277
[GNUPG:] GOODSIG E9C51600C6E37EF1 Release Signer <release@example.org>
[GNUPG:] VALIDSIG 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1 2026-12-15 1797332277 0 4 0 22 10 00 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
[GNUPG:] TRUST_UNDEFINED 0 pgp
verify rc=0
$ git -C demo verify-commit HEAD
gpg: Signature made Tue Dec 15 10:57:57 2026 UTC
gpg:                using EDDSA key 4EC48EEB6E47E6BE39E4CA3EE9C51600C6E37EF1
gpg: Good signature from "Release Signer <release@example.org>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 4EC4 8EEB 6E47 E6BE 39E4  CA3E E9C5 1600 C6E3 7EF1
verify-commit rc=0
=== ARM reverted checked 2026-12-15T13:41:23Z
RUN_ARM_END reverted rc=0
```

</details>

<details>
<summary>tests/verify-split-gpg.yml with the old rule: main plus the new check (tree 4bbdb207)</summary>

[Complete test log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/ci-base-test.log)

```
# The split GPG steps of tests/test.yml with the CI job's variables, then tests/cleanup.yml:
$ bash /root/proof/scripts/ci-arm.sh base /root/proof/rpms/stock/qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm reduced   # dom0
=== CI base (reduced) start 2026-12-15T13:44:54Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
	package qubes-ansible-setup-0.2.0-1.fc41.noarch is already installed
qubes-ansible-setup-0.2.0-1.fc41.noarch
checkout: /home/user/ci/ci-base, 702b89327222dd824265a7e502e0eee3b2fb5dbb tree 4bbdb207176ee4019da0c90b7ce5c40f8e8d5494 (main 71aa245 + the new assertion only)
$ grep GpgImportKey playbooks/templates/split-gpg.policy.j2
qubes.GpgImportKey * {{ client }} @default allow target={{ vault }}
$ sudo ansible-playbook -vvvv tests/setup.yml tests/cleanup-mgmt-dispvms.yml playbooks/split_gpg.yml tests/verify-split-gpg.yml -e test_template=fedora-44-xfce -e test_prefix=ci -e vault=ci-vault-gpg -e clients=ci-work
test rc=2
$ sudo ansible-playbook -vvvv tests/cleanup.yml -e test_template=fedora-44-xfce -e test_prefix=ci
cleanup rc=0
PLAYBOOK: verify-split-gpg.yml *************************************************
Positional arguments: tests/setup.yml tests/cleanup-mgmt-dispvms.yml playbooks/split_gpg.yml tests/verify-split-gpg.yml
verbosity: 4
connection: ssh
become_method: sudo
tags: ('all',)
--
PLAY RECAP *********************************************************************
ci-tpl-fedora-44-xfce      : ok=1    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-vault-gpg               : ok=4    changed=0    unreachable=0    failed=0    skipped=4    rescued=0    ignored=0   
ci-work                    : ok=6    changed=0    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   
localhost                  : ok=24   changed=12   unreachable=0    failed=1    skipped=2    rescued=0    ignored=0   

PLAY RECAP *********************************************************************
localhost                  : ok=2    changed=2    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

no ci-* qubes left
30-split-gpg-ci-vault-gpg.policy
=== CI base end 2026-12-15T13:52:00Z
# from logs/ci-base-test.log (-vvvv):
TASK [Assert GPG policy allows client to vault] ********************************
task path: /home/user/ci/ci-base/tests/verify-split-gpg.yml:59
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}

TASK [Assert GPG policy asks before key import] ********************************
task path: /home/user/ci/ci-base/tests/verify-split-gpg.yml:65
fatal: [localhost]: FAILED! => {
    "assertion": "('qubes.GpgImportKey * ' + prefix + '-work @default ask target=' + prefix + '-vault-gpg') in (_gpg_policy.content | b64decode).splitlines()",
    "changed": false,
    "evaluated_to": false,
    "msg": "Assertion failed"
}
```

</details>

<details>
<summary>tests/verify-split-gpg.yml on this branch (tree 0713fb8d)</summary>

[Complete test log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/gpg-ci-patched-test.log)

```
# The split GPG steps of tests/test.yml with the CI job's variables, then tests/cleanup.yml:
$ bash /root/proof/scripts/ci-arm.sh patched /root/proof/rpms/patched/qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm reduced   # dom0
=== CI patched (reduced) start 2026-12-15T14:18:24Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
	package qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch is already installed
qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch
checkout: /home/user/ci/ci-patched, a86acc0099e360be27ad15a7ef724949a0bf6d40 tree 0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187 (the branch)
$ grep GpgImportKey playbooks/templates/split-gpg.policy.j2
qubes.GpgImportKey * {{ client }} @default ask target={{ vault }}
$ sudo ansible-playbook -vvvv tests/setup.yml tests/cleanup-mgmt-dispvms.yml playbooks/split_gpg.yml tests/verify-split-gpg.yml -e test_template=fedora-44-xfce -e test_prefix=ci -e vault=ci-vault-gpg -e clients=ci-work
test rc=0
$ sudo ansible-playbook -vvvv tests/cleanup.yml -e test_template=fedora-44-xfce -e test_prefix=ci
cleanup rc=0
PLAYBOOK: verify-split-gpg.yml *************************************************
Positional arguments: tests/setup.yml tests/cleanup-mgmt-dispvms.yml playbooks/split_gpg.yml tests/verify-split-gpg.yml
verbosity: 4
connection: ssh
become_method: sudo
tags: ('all',)
--
PLAY RECAP *********************************************************************
ci-tpl-fedora-44-xfce      : ok=1    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-vault-gpg               : ok=8    changed=1    unreachable=0    failed=0    skipped=4    rescued=0    ignored=0   
ci-work                    : ok=9    changed=0    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   
localhost                  : ok=26   changed=12   unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   

PLAY RECAP *********************************************************************
localhost                  : ok=2    changed=2    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

no ci-* qubes left
30-split-gpg-ci-vault-gpg.policy
=== CI patched end 2026-12-15T14:27:18Z
# from logs/gpg-ci-patched-test.log (-vvvv):
TASK [Assert GPG policy allows client to vault] ********************************
task path: /home/user/ci/ci-patched/tests/verify-split-gpg.yml:59
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}

TASK [Assert GPG policy asks before key import] ********************************
task path: /home/user/ci/ci-patched/tests/verify-split-gpg.yml:65
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}
```

</details>

<details>
<summary>The whole tests/test.yml, as the CI job runs it, on main and on this branch</summary>

Complete logs in [logs/](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs): `full-main-test.log`, `full-branch-run1-test.log` to `full-branch-run3-test.log`, and `full-runs-journal.log` for the journal excerpt.

```
# dom0's qube start errors during each whole run:
$ cat logs/full-runs-journal.log
== branch run 1: journalctl --since '2026-12-15 13:52:00' --until '2026-12-15 14:15:10' | grep -E 'Start failed|refused|denied'
2026-12-15T14:06:53+00:00 dom0 qubesd[2469]: ERROR: vm.disp-mgmt-ci-personal: Start failed: Cannot connect to qrexec agent for 600 seconds, see /var/log/xen/console/guest-disp-mgmt-ci-personal.log for details
== branch run 2: journalctl --since '2026-12-15 14:27:15' --until '2026-12-15 15:01:30' | grep -E 'Start failed|refused|denied'
2026-12-15T14:35:25+00:00 dom0 qubesd[2469]: ERROR: vm.ci-personal: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-personal.log for details
2026-12-15T14:38:04+00:00 dom0 qubesd[2469]: ERROR: vm.ci-personal: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-personal.log for details
2026-12-15T14:40:50+00:00 dom0 qubesd[2469]: ERROR: vm.ci-personal: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-personal.log for details
2026-12-15T14:44:30+00:00 dom0 qubesd[2469]: ERROR: vm.ci-work: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-work.log for details
== main: journalctl --since '2026-12-15 15:42:50' --until '2026-12-15 16:10:25' | grep -E 'Start failed|refused|denied'
2026-12-15T15:52:32+00:00 dom0 qubesd[2469]: ERROR: vm.ci-work: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-work.log for details
2026-12-15T15:55:01+00:00 dom0 qubesd[2469]: ERROR: vm.ci-work: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-work.log for details
2026-12-15T15:57:35+00:00 dom0 qubesd[2469]: ERROR: vm.ci-work: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-work.log for details
2026-12-15T16:00:49+00:00 dom0 qubesd[2469]: ERROR: vm.ci-personal: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-personal.log for details
== branch run 3: journalctl --since '2026-12-15 16:10:20' --until '2026-12-15 16:26:00' | grep -E 'Start failed|refused|denied'
2026-12-15T16:17:33+00:00 dom0 qubesd[2469]: ERROR: vm.ci-personal: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-personal.log for details
2026-12-15T16:18:23+00:00 dom0 qubesd[2469]: ERROR: vm.ci-work: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-work.log for details
2026-12-15T16:20:18+00:00 dom0 qubesd[2469]: ERROR: vm.ci-personal: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-personal.log for details
2026-12-15T16:21:18+00:00 dom0 qubesd[2469]: ERROR: vm.ci-work: Start failed: Cannot connect to qrexec agent for 120 seconds, see /var/log/xen/console/guest-ci-work.log for details
2026-12-15T16:22:08+00:00 dom0 qubesd[2469]: ERROR: vm.ci-personal: Start failed: internal error: libxenlight failed to create new domain 'ci-personal'
2026-12-15T16:23:06+00:00 dom0 qubesd[2469]: ERROR: vm.ci-work: Start failed: internal error: libxenlight failed to create new domain 'ci-work'

# main, unmodified (tree 3fa59bcf), sys-net as update qube:
$ bash /root/proof/scripts/ci-arm.sh main /root/proof/rpms/stock/qubes-ansible-setup-0.2.0-1.fc41.noarch.rpm full   # dom0
=== CI main (full) start 2026-12-15T15:42:52Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
qubes-ansible-setup-0.2.0-1.ga86acc0.f########################################
qubes-ansible-setup-0.2.0-1.fc41.noarch
checkout: /home/user/ci/ci-main, 71aa2456e23875fcb8353af684811cb7d800d214 tree 3fa59bcf030ad07895e12b6aa67be149665d6644 (main, unmodified)
$ grep GpgImportKey playbooks/templates/split-gpg.policy.j2
qubes.GpgImportKey * {{ client }} @default allow target={{ vault }}
$ sudo ansible-playbook -vvvv tests/test.yml -e test_template=fedora-44-xfce -e test_prefix=ci
test rc=2
$ sudo ansible-playbook -vvvv tests/cleanup.yml -e test_template=fedora-44-xfce -e test_prefix=ci
cleanup rc=0
PLAY [Install split-GPG RPC policy] ********************************************

TASK [Write per-vault qubes.Gpg allow policy] **********************************
task path: /home/user/ci/ci-main/playbooks/split_gpg.yml:179
--
PLAY RECAP *********************************************************************
ci-personal                : ok=11   changed=0    unreachable=0    failed=1    skipped=0    rescued=0    ignored=0   
ci-tpl-fedora-44-xfce      : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-vault-gpg               : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-vault-ssh               : ok=15   changed=2    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-work                    : ok=1    changed=0    unreachable=0    failed=1    skipped=0    rescued=0    ignored=0   
localhost                  : ok=49   changed=24   unreachable=0    failed=0    skipped=4    rescued=0    ignored=0   

PLAY RECAP *********************************************************************
localhost                  : ok=2    changed=2    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

no ci-* qubes left
30-split-gpg-ci-vault-gpg.policy
30-split-ssh-ci-vault-ssh.policy
=== CI main end 2026-12-15T16:10:22Z
# from logs/full-main-test.log, where ci-work drops out:
TASK [split_ssh : Write split-SSH vault qube name] *****************************
[... debug lines of the qrexec calls, see the complete log ...]
[ERROR]: Task failed: Failed to create temporary directory. In some cases, you may have been able to authenticate and did not have permissions on the target directory. Consider changing the remote tmp path in ansible.cfg to a path rooted in "/tmp", for more error information use -vvv. Failed command was: ( umask 77 && mkdir -p "` echo ~/.ansible/tmp `"&& mkdir "` echo ~/.ansible/tmp/ansible-tmp-1797350118.001045-772-11025439863378 `" && echo ansible-tmp-1797350118.001045-772-11025439863378="` echo ~/.ansible/tmp/ansible-tmp-1797350118.001045-772-11025439863378 `" ), exited with result 126, stderr output: Request refused

fatal: [ci-work]: UNREACHABLE! => {
    "changed": false,
    "msg": "Task failed: Failed to create temporary directory. In some cases, you may have been able to authenticate and did not have permissions on the target directory. Consider changing the remote tmp path in ansible.cfg to a path rooted in \"/tmp\", for more error information use -vvv. Failed command was: ( umask 77 && mkdir -p \"` echo ~/.ansible/tmp `\"&& mkdir \"` echo ~/.ansible/tmp/ansible-tmp-1797350118.001045-772-11025439863378 `\" && echo ansible-tmp-1797350118.001045-772-11025439863378=\"` echo ~/.ansible/tmp/ansible-tmp-1797350118.001045-772-11025439863378 `\" ), exited with result 126, stderr output: Request refused",
    "unreachable": true
}

# this branch, run 3, right after the run on main, same conditions:
$ bash /root/proof/scripts/ci-arm.sh patched /root/proof/rpms/patched/qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm full   # dom0
=== CI patched (full) start 2026-12-15T16:10:22Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
qubes-ansible-setup-0.2.0-1.fc41      ########################################
qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch
checkout: /home/user/ci/ci-patched, a86acc0099e360be27ad15a7ef724949a0bf6d40 tree 0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187 (the branch)
$ grep GpgImportKey playbooks/templates/split-gpg.policy.j2
qubes.GpgImportKey * {{ client }} @default ask target={{ vault }}
$ sudo ansible-playbook -vvvv tests/test.yml -e test_template=fedora-44-xfce -e test_prefix=ci
test rc=2
$ sudo ansible-playbook -vvvv tests/cleanup.yml -e test_template=fedora-44-xfce -e test_prefix=ci
cleanup rc=0
<ci-personal> return code: 4
<ci-personal> Stopping disp-mgmt-ci-personal
<ci-work> stderr: b''
<ci-work> return code: 4
<ci-work> Stopping disp-mgmt-ci-work

PLAY RECAP *********************************************************************
ci-personal                : ok=1    changed=0    unreachable=0    failed=1    skipped=0    rescued=0    ignored=0   
ci-tpl-fedora-44-xfce      : ok=1    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-vault-ssh               : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-work                    : ok=1    changed=0    unreachable=0    failed=1    skipped=0    rescued=0    ignored=0   
localhost                  : ok=19   changed=10   unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   

PLAY RECAP *********************************************************************
localhost                  : ok=2    changed=2    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

no ci-* qubes left
no ci-* policy files left
=== CI patched end 2026-12-15T16:25:53Z

# this branch, run 1 (default update qube sys-firewall), which stopped before any split GPG step:
$ bash /root/proof/scripts/ci-arm.sh patched /root/proof/rpms/patched/qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm full   # dom0
=== CI patched (full) start 2026-12-15T13:52:00Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
qubes-ansible-setup-0.2.0-1.fc41      ########################################
qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch
checkout: /home/user/ci/ci-patched, a86acc0099e360be27ad15a7ef724949a0bf6d40 tree 0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187 (the branch)
$ grep GpgImportKey playbooks/templates/split-gpg.policy.j2
qubes.GpgImportKey * {{ client }} @default ask target={{ vault }}
$ sudo ansible-playbook -vvvv tests/test.yml -e test_template=fedora-44-xfce -e test_prefix=ci
test rc=2
$ sudo ansible-playbook -vvvv tests/cleanup.yml -e test_template=fedora-44-xfce -e test_prefix=ci
cleanup rc=0
<ci-personal> Lookup for dispvm_mgmt disp-mgmt-ci-personal
<ci-personal> Found dispvm: None
<ci-personal> Creating dispvm disp-mgmt-ci-personal
<ci-personal> Dispvm <disp-mgmt-ci-personal> was running: False
[ERROR]: Cannot connect to qrexec agent for 600 seconds, see /var/log/xen/console/guest-disp-mgmt-ci-personal.log for details
--
PLAY RECAP *********************************************************************
ci-personal                : ok=1    changed=0    unreachable=0    failed=1    skipped=0    rescued=0    ignored=0   
ci-tpl-fedora-44-xfce      : ok=1    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-vault-ssh               : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-work                    : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
localhost                  : ok=19   changed=10   unreachable=0    failed=1    skipped=2    rescued=0    ignored=0   

PLAY RECAP *********************************************************************
localhost                  : ok=2    changed=2    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

no ci-* qubes left
30-split-gpg-ci-vault-gpg.policy
=== CI patched end 2026-12-15T14:15:06Z
# from logs/full-branch-run1-test.log, the management disposable timeout and the failed package update (long line cut, marked [...]):
[ERROR]: Cannot connect to qrexec agent for 600 seconds, see /var/log/xen/console/guest-disp-mgmt-ci-personal.log for details

fatal: [localhost]: FAILED! => {
    "changed": false,
    "failures": "Using sys-firewall as UpdateVM for Dom0\nDownloading packages. This may take a while...\nUpdating and loading repositories:\n Fedora 41 - x86_64 - Updates           ???% |   0.0   B/s |   0.0   B |  06m00s\n>>> Curl error (28): Timeout was reached for https://mirrors.fedoraproject.org/metalink?repo=updates-released-f41&arch=x86_64 [Connection timed out after 30001 milliseconds] - https://mirrors.fedoraproject.org/metalink?repo=updates-released-f41&arch=x86_64\n>>> Curl error (28): Timeout was reached for https://mirrors.fedoraproject.org/metalink?repo=updates-released-f41&arch [...]
    "invocation": {
        "module_args": {
            "force_xen_upgrade": false,
            "name": [
                "qubes-split-ssh-dom0"
            ],
            "skip_boot_check": false,
            "state": "latest",
            "switch_audio_server": null
        }
    },
    "msg": "Failed to update the specified packages",
    "rc": 1
}

# this branch, run 2 (sys-net as update qube), the run that got furthest:
$ bash /root/proof/scripts/ci-arm.sh patched /root/proof/rpms/patched/qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch.rpm full   # dom0
=== CI patched (full) start 2026-12-15T14:27:18Z boot_id=4ee5ac55-a863-4863-b69b-b0967a840ccb
	package qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch is already installed
qubes-ansible-setup-0.2.0-1.ga86acc0.fc41.noarch
checkout: /home/user/ci/ci-patched, a86acc0099e360be27ad15a7ef724949a0bf6d40 tree 0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187 (the branch)
$ grep GpgImportKey playbooks/templates/split-gpg.policy.j2
qubes.GpgImportKey * {{ client }} @default ask target={{ vault }}
$ sudo ansible-playbook -vvvv tests/test.yml -e test_template=fedora-44-xfce -e test_prefix=ci
test rc=2
$ sudo ansible-playbook -vvvv tests/cleanup.yml -e test_template=fedora-44-xfce -e test_prefix=ci
cleanup rc=0
TASK [Shut down qube] **********************************************************
task path: /home/user/ci/ci-patched/playbooks/bind_dirs.yml:54
<localhost> ESTABLISH LOCAL CONNECTION FOR USER: root
<localhost> EXEC /bin/sh -c 'echo ~root && sleep 0'
--
PLAY RECAP *********************************************************************
ci-personal                : ok=1    changed=0    unreachable=0    failed=1    skipped=0    rescued=0    ignored=0   
ci-tpl-fedora-44-xfce      : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-vault-gpg               : ok=8    changed=1    unreachable=0    failed=0    skipped=4    rescued=0    ignored=0   
ci-vault-ssh               : ok=25   changed=6    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   
ci-work                    : ok=31   changed=1    unreachable=0    failed=0    skipped=2    rescued=0    ignored=0   
localhost                  : ok=55   changed=25   unreachable=0    failed=0    skipped=4    rescued=0    ignored=0   

PLAY RECAP *********************************************************************
localhost                  : ok=2    changed=0    unreachable=0    failed=0    skipped=0    rescued=0    ignored=0   

no ci-* qubes left
30-split-gpg-ci-vault-gpg.policy
30-split-ssh-ci-vault-ssh.policy
=== CI patched end 2026-12-15T15:01:26Z
# from logs/full-branch-run2-test.log, the split GPG policy checks:
TASK [Assert GPG policy allows client to vault] ********************************
task path: /home/user/ci/ci-patched/tests/verify-split-gpg.yml:59
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}

TASK [Assert GPG policy asks before key import] ********************************
task path: /home/user/ci/ci-patched/tests/verify-split-gpg.yml:65
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}
```

</details>

<details>
<summary>Lint: yamllint, ansible-lint and shellcheck on main and on this branch</summary>

Complete outputs in [lint/](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/lint): `lint-main.txt` and `lint-branch.txt`.

```
# CI's lint commands on main and on this branch:
$ diff lint-main.txt lint-branch.txt
1c1
< == commit 71aa2456e23875fcb8353af684811cb7d800d214 tree 3fa59bcf030ad07895e12b6aa67be149665d6644
---
> == commit a86acc0099e360be27ad15a7ef724949a0bf6d40 tree 0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187
# lint-branch.txt: the commands, their exit codes, and where the 6 warnings are (the complete output is linked above):
== commit a86acc0099e360be27ad15a7ef724949a0bf6d40 tree 0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187
$ yamllint .
rc=0
$ ansible-lint
playbooks/qsvc.yml:43:15 jinja[spacing] (warning)
playbooks/qubes_u2f.yml:79:16 jinja[spacing] (warning)
playbooks/split_gpg.yml:96:15 jinja[spacing] (warning)
playbooks/split_gpg.yml:108:15 jinja[spacing] (warning)
playbooks/split_ssh.yml:103:15 jinja[spacing] (warning)
playbooks/split_ssh.yml:116:15 jinja[spacing] (warning)
# Rule Violation Summary
  6 jinja profile:basic tags:formatting
Passed: 0 failure(s), 6 warning(s) in 49 files processed of 57 encountered. Last profile that met the validation criteria was 'min'.
rc=0
$ git ls-files -z | xargs -0 file --mime-type | \
  awk -F': *' '$2 == "text/x-shellscript" && $1 !~ /\.(j2|tpl|jinja2?)$/ {print $1}' | \
  xargs -r shellcheck -x -e SC1117
rc=0
files the selection matched: 0
```

</details>

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, Claude Fable 5.2 and GPT 6.3 Astra, patch by Claude Fable 5.1 and Claude Opus 5.5, tests by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
