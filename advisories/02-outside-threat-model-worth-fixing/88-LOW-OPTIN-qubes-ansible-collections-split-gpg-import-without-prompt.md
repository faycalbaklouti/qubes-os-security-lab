# qubesos.setup: the split GPG playbook lets any client add keys to the vault without a prompt

Security grounds: the attacker controls one split GPG client qube that the `split_gpg` playbook of the `qubesos.setup` Ansible collection configured. Split GPG exists to protect the vault from such a client. The playbook writes a qrexec rule that lets every client import public keys into the vault with no prompt in dom0, and the vault-side service imports without asking either. Qubes OS 4.3 itself ships no rule for that service, so without the playbook the import is denied. The other clients of the vault then verify signatures against the attacker's key: a check that said `NO_PUBKEY` before says `GOODSIG` after, and `git verify-commit` exits 0, as the [proof][proof] shows. Precondition: the optional collection, which isn't in the Qubes OS 4.3 repositories, used with two or more clients on one vault. Shown on two Qubes OS 4.3.2 systems, on bare metal and in a virtual machine, with the shipped split GPG 2.0.87.

gpg still prints its warning that the key isn't certified, and `--status-fd` reports `TRUST_UNDEFINED`. A client that passes the ID of the key to the vault with `--trusted-key`, the separate [qubes-issues#11398][i11398], turns the same signature into `TRUST_ULTIMATE`, as the bare-metal run showed.

| | |
|---|---|
| **Classification** | Folder `02`, LOW (`sec:low`): the collection is opt-in and not packaged for Qubes OS 4.3, the effect needs a shared vault, and gpg's own warning stays. |
| **Affected version** | qubes-ansible-collections `main` at `71aa2456`, built as `qubes-ansible-setup` 0.2.0-1, with qubes-gpg-split 2.0.87 on Qubes OS 4.3.2. |
| **How it was proven** | Live on a bare-metal Qubes OS 4.3.2 system, before, with the fix and after, then again on a Qubes OS 4.3.2 system in a virtual machine with the package built as it ships, the prompt cancelled and accepted by hand, screenshots and the collection's CI test. |
| **Verified fix** | One line in the policy template: `ask target=<vault>` instead of `allow target=<vault>`, plus a test. |
| **Upstream** | Pull request [qubes-ansible-collections#5][pr5], open, no review yet on 16 December 2026. |

See the [proof][proof] for the runs with the shipped package, its [bare-metal run][bm] for the first observation, and the [audit notes][notes] for the rest of this audit.

## Impact

The template `playbooks/templates/split-gpg.policy.j2` writes, for each client:

```text
qubes.Gpg * <client> @default allow target=<vault>
qubes.GpgImportKey * <client> @default allow target=<vault>
```

The split GPG documentation recommends the first rule because the vault asks before signing or decrypting. `qubes.GpgImportKey` in the vault runs `gpg2 --no-tty --import` on whatever the client sends, so with this rule a client adds keys to the shared keyring silently. The documentation identifies key import as an attack path and describes a policy that prompts.

| Policy in dom0 | Import from `personal` | dom0 log | `work` verifies the signed data |
|---|---|---|---|
| no rule, the Qubes OS default | refused | `denied: no matching rule found` | not run |
| the collection as published | imported, no prompt | `allowed to vault-gpg` | `NO_PUBKEY` before, `GOODSIG` after |
| the collection with the fix, prompt cancelled | refused at the prompt | `denied: denied by the user` | `NO_PUBKEY` before and after |
| the collection with the fix, vault picked and OK clicked | imported | `allowed to vault-gpg` | `GOODSIG` after |

With the fix, `work` lists keys, signs and verifies through the vault without a dom0 prompt for `qubes.Gpg`.

## Am I affected?

Only if you installed the `qubesos.setup` collection and ran its split GPG playbook. The silent import happens with any number of clients. The effect shown here, another client accepting the key, needs two or more clients on one vault. With one client the import changes a keyring that only the compromised client itself uses. In dom0:

```sh
grep -r GpgImportKey /etc/qubes/policy.d/30-split-gpg-*.policy
```

The published rule ends in `allow target=<vault>`, the fixed one in `ask target=<vault>`. No such file means the playbook hasn't written one, or someone removed it since.

## Workaround

Edit each `/etc/qubes/policy.d/30-split-gpg-<vault>.policy` and change `allow` to `ask` on the `qubes.GpgImportKey` lines, or delete those lines to get the Qubes OS default, which denies the import. Then check the file:

```sh
sudo qubes-policy-lint /etc/qubes/policy.d/30-split-gpg-*.policy
```

Until you install the fix, reapply the edit after each run because the playbook rewrites the file. `ask default_target=<vault>` doesn't work here: with `@default` as the target the policy has no list to offer, and qrexec denies the call with `no target is available to choose from` (shown in the [bare-metal run][bm]).

## Verify

Import a public key from a client:

```sh
qubes-gpg-import-key some-key.asc
```

With `ask`, a dom0 prompt opens for the operation `qubes.GpgImportKey`, with the vault as the only target. Cancel it and the key stays out. With `allow`, the command returns without any window, and `qubes-gpg-client-wrapper --list-keys` in the client shows the key. Three proof screenshots show the source qube, operation and sole target.

## Fix state

[qubes-ansible-collections#5][pr5] changes the one line and adds a check to the collection's `tests/verify-split-gpg.yml` that fails on `allow` and passes on `ask`. The first playbook run after installation applies the fix.

## Technical details

| What happens | Code |
|---|---|
| Every client gets `allow` for the import service | `playbooks/templates/split-gpg.policy.j2`, line 3, at `71aa2456` |
| The vault imports without asking | `qubes.GpgImportKey.service` of qubes-gpg-split 2.0.87 runs `gpg2 --no-tty --import` |
| The vault asks before signing or decrypting, which is why `allow` is fine for `qubes.Gpg` | `qubes.Gpg.service` of the same package shows a dialog in the vault |
| Qubes OS 4.3 ships no rule for the import service | `qubes-gpg-split-dom0` 2.0.87 installs no policy file; `/etc/qubes-rpc/policy/` holds only `include/` |

## What was not tested

- Templates other than Fedora 44.
- A client that calls the vault by name instead of `@default`. The collection writes no rule for that form, and the policy evaluation denies it before and after the fix.
- The full `tests/test.yml` failed on both trees on the test machine because qubes hit the qrexec startup timeout during split SSH. The split GPG steps, with the new check, passed on their own (details in the [proof][proof]).

[proof]: ../../proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/README.md
[bm]: ../../proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/bare-metal-run/README.md
[notes]: ../../docs/audits/exp-u45-2026-12-14.md
[i11398]: https://github.com/QubesOS/qubes-issues/issues/11398
[pr5]: https://github.com/QubesOS/qubes-ansible-collections/pull/5

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, patch and tests by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, the pull request text by Claude Opus 5.5, this page by Claude Fable 5.2.

Written with AI assistance.
