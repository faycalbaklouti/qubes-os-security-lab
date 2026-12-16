With the split GPG playbook, any client qube can add public keys to the vault's keyring, and dom0 doesn't ask. The vault's other clients then accept signatures made with that key.

Security grounds: an attacker who controls one client qube that the playbook configured can make it call `qubes.GpgImportKey` with any public key they choose. The vault is a separate qube, and its other clients check signatures against its keyring. This only affects users who ran the optional split GPG playbook. The attacker can reach another client only when two or more clients share the vault. I tested this on Qubes OS 4.3.2 with the package built from `main`. A client added its own key to the vault, and dom0 didn't prompt. In another client, `git verify-commit` then accepted a commit signed with that key. gpg only warned that no trusted signature certified the key.

The playbook's policy allows the call from each client, and the vault imports the key without asking either. Split GPG itself has shipped no rule for this call since Qubes OS 4.2, so without the playbook dom0 refuses it. The rule now says `ask`, so dom0 asks before each import, as [qubes-gpg-import-key(1)](https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/doc/qubes-gpg-import-key.rst) describes. `target=` stays, so the prompt offers only the vault. There is no `default_target=`, because the [Split GPG documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/split-gpg.html#advanced-configuration) warns that a preselected target makes these prompts easier to accept by mistake. `qubes.Gpg` keeps `allow`, because the vault asks before it serves a client. The playbook writes the policy file on every run, so existing setups get the new rule the next time the playbook runs. The second commit adds a check to `tests/verify-split-gpg.yml` that the policy contains the `ask` rule.

<details><summary><strong>Testing and verification</strong></summary>

I ran the playbook on Qubes OS 4.3.2 in a KVM virtual machine with a vault and two clients, using the package built from `main` and then from this branch. With `main`, one client imported its key with no prompt, and `git verify-commit` in the other client went from exit code 1 to 0. With this branch, dom0 asked before each import: canceling kept the key out, accepting imported it, and the other client still listed keys, signed and verified with no prompt. The new check failed with the old rule and passed on this branch, but the whole `tests/test.yml` didn't finish in that machine on `main` or on this branch, because qubes missed qrexec's start timeout in the split SSH steps. I tested only Fedora 44 qubes, and the full logs are on the [proof page](PROOF_URL).

![dom0 prompt with the Target list open](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/02-prompt-target-list.png)

Only `vault-gpg` is listed, and dom0 preselects no target.

</details>

<details><summary>Before: package built from <code>main</code></summary>

```
# work, the other client, before the import:
$ git -C demo verify-commit HEAD
verify-commit rc=1
# personal, the client playing the compromised one:
$ qubes-gpg-import-key ~/proof/signer.asc
gpg: key E9C51600C6E37EF1: public key "Release Signer <release@example.org>" imported
import rc=0
# dom0 log:
2026-12-15T12:05:53+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey+: personal -> @default: allowed to vault-gpg
# work, after the import:
$ git -C demo verify-commit HEAD
gpg: Good signature from "Release Signer <release@example.org>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
verify-commit rc=0
```

</details>

<details><summary>After: package built from this branch (prompt canceled, then accepted)</summary>

```
# canceled with Escape:
$ qubes-gpg-import-key ~/proof/signer.asc
Request refused
import rc=126
2026-12-15T13:28:15+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey: personal -> @default: denied: denied by the user /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:4
signer key in vault: rc=2 (0 = present, 2 = absent)
# vault selected, OK clicked:
$ qubes-gpg-client-wrapper --import ~/proof/signer.asc
wrapper import rc=0
2026-12-15T13:31:49+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey+: personal -> @default: allowed to vault-gpg
signer key in vault: rc=0 (0 = present, 2 = absent)
```

</details>

<details><summary>Normal use from work with this branch</summary>

```
$ qubes-gpg-client-wrapper --list-keys owner@example.org
list rc=0
$ qubes-gpg-client-wrapper --armor --detach-sign -u owner@example.org -o note.txt.asc note.txt
sign rc=0
$ qubes-gpg-client-wrapper --verify note.txt.asc note.txt
verify rc=0
2026-12-15T13:31:52+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.Gpg+: work -> @default: allowed to vault-gpg
```

</details>

<details><summary>CI check: <code>tests/verify-split-gpg.yml</code> with the old rule and with this branch</summary>

```
# main plus only the new check:
TASK [Assert GPG policy asks before key import] ********************************
fatal: [localhost]: FAILED! => {
    "assertion": "('qubes.GpgImportKey * ' + prefix + '-work @default ask target=' + prefix + '-vault-gpg') in (_gpg_policy.content | b64decode).splitlines()",
    "changed": false,
    "evaluated_to": false,
    "msg": "Assertion failed"
}
test rc=2
# this branch:
TASK [Assert GPG policy asks before key import] ********************************
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}
test rc=0
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
