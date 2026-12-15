The split GPG playbook lets each client it configures add public keys to the vault's keyring without a prompt in dom0, although the default Qubes OS policy denies such imports. After the updated playbook runs, dom0 asks before each import.

Security grounds: an attacker controlling one of these clients can put their own key into that keyring. Shown on Qubes OS 4.3.2: in another client, `git verify-commit` then accepted a commit signed with that key, while gpg warned that no trusted signature certified the key. Only users of the optional playbook are affected, and the effect on another client needs a shared vault.

The vault runs `qubes.GpgImportKey` without asking, so the confirmation has to come from dom0, as [qubes-gpg-import-key(1)](https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/doc/qubes-gpg-import-key.rst) describes. Keeping `target=` limits the prompt to the vault. The rule has no `default_target=`, because the [split GPG documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/split-gpg.html#advanced-configuration) warns that a preselected target makes these prompts easier to accept by mistake. `qubes.Gpg` keeps its `allow` rule, because the vault handles client approval itself.

<details>
<summary><strong>Testing and verification</strong></summary>

I built `qubes-ansible-setup` from `main` and from this branch and installed each package in dom0 on Qubes OS 4.3.2. Then I ran the playbook as the README shows, with a vault and two clients. One client tried to import a key of its own, and the other then checked data signed with that key.

With the package from `main`, the import went through with no prompt, and the exit code of `git verify-commit` in the other client went from 1 to 0. The same happened after going back to `main`. With no rule for the call, as Qubes OS ships, dom0 refused the import.

With this branch, dom0 asked before each import. Canceling the prompt kept the key out, and selecting the vault and clicking OK imported it. Listing keys, signing and verifying still worked, with no dom0 prompt for `qubes.Gpg`. The qrexec policy evaluation denies calls that name the vault instead of `@default`, before and after.

The new check in `tests/verify-split-gpg.yml` failed with the old rule and passed with the new one. The whole `tests/test.yml` failed here on `main` and on this branch alike, because qubes didn't start within the qrexec timeout in the split SSH steps. In the branch run that got furthest, both split GPG policy checks passed. `yamllint` passed on both trees, `ansible-lint` with the same six existing warnings, and no file matched the shellcheck selection of the CI job. Only Fedora 44 qubes were tested, and a dom0 rule doesn't depend on the template.

![dom0 prompt with the Target list open](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/02-prompt-target-list.png)

Only `vault-gpg` is listed, and dom0 preselects no target.

Logs, scripts and screenshots: PROOF_URL

</details>
