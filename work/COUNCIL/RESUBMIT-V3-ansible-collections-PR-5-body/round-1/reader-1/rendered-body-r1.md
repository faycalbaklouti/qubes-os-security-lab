Any client qube the split GPG playbook configures can add public keys to the vault's keyring without a dom0 prompt. The vault's other clients then accept signatures made with that key.

Security grounds: an attacker controlling one configured client qube can call `qubes.GpgImportKey` with any public key. The vault is a separate qube, and its other clients check signatures against its keyring. This requires the optional split GPG playbook. Affecting another client requires at least two clients sharing the vault. On Qubes OS 4.3.2 with the package from `main`, a client added its own key to the vault without a dom0 prompt. In another client, `git verify-commit` then accepted a commit signed with that key despite gpg's warning that no trusted signature certified it.

The playbook allows the call from each client, and the vault imports the key without asking. Since Qubes OS 4.2, Split GPG ships no rule for this call, so dom0 refuses it by default. With `ask`, dom0 prompts before each import, as [qubes-gpg-import-key(1)](https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/doc/qubes-gpg-import-key.rst) describes. `target=` limits the prompt to the vault. There is no `default_target=`, because the [Split GPG documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/split-gpg.html#advanced-configuration) warns that a preselected target makes these prompts easier to accept by mistake. `qubes.Gpg` keeps `allow`, because the vault asks before it serves a client. The playbook rewrites the policy on every run, so existing setups get the new rule on the next run. 

[collapsed: Testing and verification]

[collapsed: Before: package built from main]

[collapsed: After: package built from this branch (prompt canceled, then accepted)]

[collapsed: Normal use from work with this branch]

[collapsed: CI check: tests/verify-split-gpg.yml with the old rule and with this branch]

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
