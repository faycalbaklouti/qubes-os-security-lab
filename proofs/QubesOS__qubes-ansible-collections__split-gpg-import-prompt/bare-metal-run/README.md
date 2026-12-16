# The first run of the split GPG import finding, on bare metal

On a bare-metal Qubes OS 4.3.2 system, a client qube imported a key into the vault without any prompt, and a second client then verified a signature made with that key. The [later runs](../README.md) used the package built as shipped and tested both prompt choices by hand. The folder also includes an independent policy evaluation and the collection's tests on the patched template.

## Result

| Arm | Rule the playbook wrote for `qubes.GpgImportKey` | Import from `personal` | Key in the vault afterwards | `work` verifies the signed file |
|---|---|---|---|---|
| 1, before | `allow target=vault-gpg-a` | rc 0, no prompt | present | `NO_PUBKEY`, rc 2, then `GOODSIG`, rc 0 |
| 2, after | `ask target=vault-gpg-a` | rc 124, waited at the prompt until the timeout | absent, rc 2 | `NO_PUBKEY`, rc 2 |
| 3, reverted | `allow target=vault-gpg-a` | rc 0, no prompt | present | not run |

In arm 1, after the import, `work` also passed the key's ID to the vault with `--trusted-key`, the trust path of [qubes-issues#11398](https://github.com/QubesOS/qubes-issues/issues/11398). The same signature then verified as `TRUST_ULTIMATE`. In arm 2, `work` signed and verified a file with the vault's own key through `qubes.Gpg`, with rc 0, as the normal-use check.

From the [session log](../../QubesOS__qubes-ansible__unique-mgmt-dispvm/logs/baremetal-session.log) in the qubes-ansible proof folder:

```text
=== GPG ARM 1 (stock allow): before -> silent import -> GOODSIG -> #11398 TRUST_ULTIMATE ===
[GNUPG:] NO_PUBKEY D5CFFE6A6989CF45
before_verify_rc=2
gpg: key D5CFFE6A6989CF45: public key "Alice Example <alice@example.org>" imported
arm1_import_rc=0
Dec 14 14:36:00 dom0 qrexec-policy-daemon[242834]: qrexec: qubes.GpgImportKey+: personal -> @default: allowed to vault-gpg-a
[GNUPG:] GOODSIG D5CFFE6A6989CF45 Alice Example <alice@example.org>
[GNUPG:] TRUST_UNDEFINED 0 pgp
after_import_verify_rc=0
[GNUPG:] TRUST_ULTIMATE 0 pgp
after_11398_verify_rc=0
=== GPG ARM 2 (patched split-gpg.policy.j2: ask target=<vault>) + normal qubes.Gpg regression ===
qubes.GpgImportKey * personal @default ask target=vault-gpg-a
lint rc=0
arm2_import_rc=124
arm2_alice_present_rc=2
arm2_verify_rc=2
arm2_regression_sign_verify_rc=0
=== GPG ARM 3 (reverted to stock allow) ===
arm3_import_rc=0
arm3_alice_present_rc=0
```

In arm 1, gpg warned that the key lacked a trust path: `WARNING: This key is not certified with a trusted signature!`. The `TRUST_ULTIMATE` line came only with `--trusted-key`.

## The policy decision, in a second run

A second run, on another Qubes OS 4.3.2 system (KVM, qrexec 4.3.15, split GPG 2.0.87), evaluated three import policies for `personal` (`logs/policy-evaluation-second-run.log`):

| Policy in dom0 | `qubes.GpgImportKey personal -> @default` |
|---|---|
| the installed defaults, no file from the playbook | `AccessDenied: no matching rule found` |
| the playbook's template rendered for clients `work` and `personal` and vault `vault` | `AllowResolution target=vault`, no prompt |
| the same file with `ask default_target=vault` | `AccessDenied: policy define 'ask' action ... but no target is available to choose from` |

With `@default`, `default_target` gives the parser no qubes to offer. The fix therefore uses `ask target=<vault>`. The same run found no policy file for `qubes.GpgImportKey` under `/etc/qubes-rpc/policy/` on Qubes OS 4.3 (`qubes-gpg-split-dom0` 2.0.87 installs none), so without the playbook the import is denied, not asked about.

## Setup of the bare-metal run

- Qubes OS 4.3.2 on bare metal, Xen 4.19.6. KSM, which can change timing and memory measurements, was off, and this run makes none. The log header records the boot ID of dom0, `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`.
- dom0: qubes-core-dom0 4.3.53, qubes-core-qrexec 4.3.15, qubes-gpg-split-dom0 2.0.87, qubes-ansible 1.4.3-1.fc41, ansible-core 2.16.14, and qubes-ansible-setup 0.2.0-1 built from the collection's `main` at `71aa2456`.
- A throwaway template with qubes-gpg-split 2.0.87 and qubes-ansible-vm 1.4.3-1.fc44, the vault `vault-gpg-a`, and the clients `work` and `personal`. `personal` plays the compromised client, with the key "Alice Example" and a file signed with it. `work` holds a copy of the signed file and verifies it through the vault.
- The playbook ran as `ansible-playbook qubesos.setup.split_gpg -e vault=vault-gpg-a -e clients=work,personal` (`logs/playbook-case1.log`). The file it wrote is `logs/30-split-gpg-vault-gpg-a.policy.generated`. In arm 2 the template file of the installed collection carried the one-line patch in `patch/`, and the playbook ran again (`logs/patched-render.log`).
- The test qubes carried unique names on the shared host. In every published log they are replaced by role names: `vault-gpg-a`, `vault-gpg-b`, `work`, `personal`, `test-template`, `ci-work`, `ci-vault-gpg`. The host name is `baremetal-dom0`, and nothing else in the logs was changed.
- In arm 2, the prompt had no display, so the import timed out unanswered (rc 124).

## Collection tests on the patched template

On the same host, with the patched template installed, the collection's own `tests/verify-split-gpg.yml` and `tests/verify-bind-dirs.yml` passed after their deploy playbooks (`logs/collection-tests-*.log`, every assertion "All assertions passed", rc 0 for all four). The lint runs are [one level up](../README.md#ci-test-and-lint).

Models used: finding and this run by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, the second run and its policy evaluation by Claude Opus 5.5, this page by Claude Fable 5.2.

Written with AI assistance.
