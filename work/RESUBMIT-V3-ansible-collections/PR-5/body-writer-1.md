A client qube set up by the split GPG playbook can add any public key to the vault's keyring through `qubes.GpgImportKey`, and dom0 doesn't ask. If that client is compromised, another client of the same vault accepts data signed with the attacker's key. On Qubes OS 4.3.2, `git verify-commit` in that other client went from exit code 1 to 0 after the import. gpg only warned that no trusted signature certifies the key.

The playbook's policy allows the call from every client, and the vault imports the key without asking either. Since Qubes OS 4.2, split GPG ships no rule for this call, so dom0 refuses it unless a policy allows it.

This change makes dom0 ask instead, as [qubes-gpg-import-key(1)](https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/doc/qubes-gpg-import-key.rst) describes. Keeping `target=` means the prompt offers only the vault. `default_target=` stays unset, because the [Split GPG documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/split-gpg.html#advanced-configuration) warns that a preselected target makes these prompts easier to accept by mistake. `qubes.Gpg` keeps its allow rule, because the vault asks before it serves a client.

The playbook writes the policy file on every run, so existing setups get the new rule the next time it runs. The second commit adds a check to `tests/verify-split-gpg.yml` that the policy contains the `ask` rule.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Qubes OS 4.3.2 in a KVM virtual machine. I installed packages built from `main` and from this branch in dom0 and ran the playbook with a vault and two clients. With `main`, one client imported its key with no prompt, and `git verify-commit` in the other client then accepted a commit signed with that key. With this branch, dom0 asked before each import: canceling kept the key out, and selecting the vault and clicking OK imported it. Listing keys, signing and verifying from the other client still worked with no dom0 prompt, and the new check failed with the old rule and passed on this branch. I tested only Fedora 44 qubes. Full logs are on the proof page: PROOF_URL

Only `vault-gpg` is listed, and dom0 preselects no target.

![dom0 prompt with the Target list open](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/02-prompt-target-list.png)

</details>

<details><summary>Before: package built from main</summary>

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

<details><summary>CI check: tests/verify-split-gpg.yml with the old rule and with this branch</summary>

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
