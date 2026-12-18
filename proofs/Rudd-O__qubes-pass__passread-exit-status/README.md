# qubes-pass: `qvm-pass show` exits 0 when the vault can't decrypt an entry (fixed upstream)

When the vault qube couldn't decrypt a password entry, the client command that read it still reported success, with empty output. Before the fix, on `master` at `528bff5`, `qvm-pass show ENTRY` exited 0. With the one-line patch, `ruddo.PassRead` returns the exit status of `pass` (`exit=2`). Valid entries, missing entries (`exit=8`), listing and inserting behave as before. This ran on bare-metal Qubes OS 4.3.2 on 12 December 2026, and the logs are [logs/test-stock.log](logs/test-stock.log) and [logs/test-patched.log](logs/test-patched.log).

The fix went upstream as [Rudd-O/qubes-pass#16](https://github.com/Rudd-O/qubes-pass/pull/16), with the commit `40b5dc38` "PassRead: return the exit status of pass, not of cat". It changes `exit $?` to `exit $ret` in `etc/qubes-rpc/ruddo.PassRead`, as the tested patch does. Rudd-O merged it on 12 December 2026 at 18:45 UTC and tagged 0.1.1 within a minute. This folder lacks `patch/0001-PassRead-return-the-exit-status-of-pass-not-of-cat.patch`, so the tested change can't be compared byte for byte.

## Result

| Client command | stock `528bff5` | patched |
|---|---|---|
| show the entry it can't decrypt | `gpg: decryption failed: No secret key`, empty output, `exit=0` | the same message, empty output, `exit=2` |
| show a good entry | `s3cret-good`, `exit=0` | the same |
| show a missing entry | `Error: nosuch is not in the password store.`, `exit=8` | the same |
| list the store | prints the store tree, `exit=0` | the same |
| insert a new entry and show it back | `insert exit=0`, prints the new password, `get exit=0` | the same |

Each command ran in the client qube as `qvm-pass -d <vault qube> ...`, with `show broken/entry`, `show good`, `show nosuch`, no arguments, and `insert` followed by `show`. The commands, as run against the patched RPMs:

```sh
qvm-pass -d e2e-k1b-passv show broken/entry; echo "exit=$?"
qvm-pass -d e2e-k1b-passv show good; echo "exit=$?"
qvm-pass -d e2e-k1b-passv show nosuch; echo "exit=$?"
qvm-pass -d e2e-k1b-passv; echo "exit=$?"
printf 'new-patched\nnew-patched\n' | qvm-pass -d e2e-k1b-passv insert ins-patched; echo "insert exit=$?"; qvm-pass -d e2e-k1b-passv show ins-patched; echo "get exit=$?"
```

In the commands and the logs, the vault and client qubes have lab names that end in `passv` and `passc`.

## How it was run

The full harness is [logs/run.sh](logs/run.sh), with the steps `setup`, `test stock`, `test patched` and `cleanup`. A temporary dom0 policy ([logs/policy-used.txt](logs/policy-used.txt)) allowed `ruddo.PassRead` and `ruddo.PassManage` only from the client qube to the vault qube.

The vault setup ([logs/setup.log](logs/setup.log)) generated two GPG keys, `vault@e2e` and `gone@e2e`. It initialized `~/.password-store` with `vault@e2e` and the subfolder `broken` with `gone@e2e`, inserted `good` and `broken/entry`, and deleted the secret key of `gone@e2e`.

## Environment

- Host: bare-metal Qubes OS 4.3.2, Xen `4.19.6-7.fc41`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`. KSM and Xen page sharing were off (`sharing_used_memory: 0`), and nothing here depends on timing or memory.
- dom0 packages: `qubes-core-dom0-4.3.53-1.fc41.noarch` and `qubes-core-qrexec-4.3.15-1.fc41.x86_64`.
- Test qubes: two throwaway AppVMs on `fedora-44-xfce` without a net qube, the vault and the client.
- Vault packages: `pass-1.7.4-19.fc44.noarch` and `gnupg2-2.4.9-16.fc44.x86_64`.
- Upstream base: `https://github.com/Rudd-O/qubes-pass`, `master` at `528bff5e61d985011418955de5f68c18856a7e51`.

## Built RPMs

The RPMs were built with `make rpm` in `fedora:44`. Their sha256, from [logs/rpm-sha256.txt](logs/rpm-sha256.txt):

Stock (`528bff5`):

- `qubes-pass-0.1.0-1.fc44.noarch.rpm`: `36b50fd9497aba441f190a28d098573555ab12b1b64950640fe8c66ad8553ade`
- `qubes-pass-service-0.1.0-1.fc44.noarch.rpm`: `52694a4be9364526d76ebe64c67f3884c2ebdb4f2e5a8b557967676a2b87dac2`
- `qubes-pass-dom0-0.1.0-1.fc44.noarch.rpm`: `31bd498afccfba42bf2c1425a33964ea135475f03ab36ff0b37687cbb8092230`
- installed `/etc/qubes-rpc/ruddo.PassRead`: `f96307dc4695590e241e9a3377c7211cb7ecfe64a7a0371673491cd8ae3d733e`

Patched (`528bff5` and the patch):

- `qubes-pass-0.1.0-1.fc44.noarch.rpm`: `6d7a8f800786c7c6a2d8b2f9e22e22883c9a9885da6f539fe3b3a0d46f7188bb`
- `qubes-pass-service-0.1.0-1.fc44.noarch.rpm`: `dbc5a48d9ec415e6426ed3367df3e6014f604bfc5a863a88747d6f007e11b944`
- `qubes-pass-dom0-0.1.0-1.fc44.noarch.rpm`: `3de20b725edbfd7ca7e0597cd4dfe94ceb9a69ef717e1fc3eecf6295786c17a7`
- installed `/etc/qubes-rpc/ruddo.PassRead`: `d00939728f6bd0f6b91a310fc2e354c8a2f8df9a65425e8ecb0c54f83b8bbe3b`

## Not covered

- The interactive `ask` prompt in dom0. The package ships `ask` policy rules, and the test used a temporary `allow` rule scoped to the two throwaway qubes, so that it ran without a prompt.
- Decryption failures other than a missing secret key, such as a removed smartcard or a cancelled pinentry. They all return non-zero from `pass` into the same `ret` code path.

Both throwaway qubes and the temporary dom0 policy file were removed after the test.

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
