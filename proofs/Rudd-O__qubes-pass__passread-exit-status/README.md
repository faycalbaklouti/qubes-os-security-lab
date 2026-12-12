# Rudd-O/qubes-pass: `ruddo.PassRead` exit status, end-to-end test

On `master`, `qvm-pass show ENTRY` exits 0 with empty stdout when the vault qube fails to decrypt an entry. With the 1-line patch, `ruddo.PassRead` exits with `pass`'s non-zero status (`exit=2`), while valid entries, missing entries (`exit=8`), listing, and inserting behave identically.

## Environment

| Component | Version / Details |
|---|---|
| Host | Bare-metal Qubes OS 4.3.2, Xen `4.19.6-7.fc41`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64` (KSM / Xen page sharing: off, `sharing_used_memory: 0`) |
| dom0 packages | `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-qrexec-4.3.15-1.fc41.x86_64` |
| Test qubes | Two throwaway AppVMs on `fedora-44-xfce` (`netvm=''`): `e2e-k1b-passv` (vault) and `e2e-k1b-passc` (client) |
| Vault packages | `pass-1.7.4-19.fc44.noarch`, `gnupg2-2.4.9-16.fc44.x86_64` |
| Upstream base | `https://github.com/Rudd-O/qubes-pass` `master` `528bff5e61d985011418955de5f68c18856a7e51` |
| Patch | `patch/0001-PassRead-return-the-exit-status-of-pass-not-of-cat.patch` (`exit $?` -> `exit $ret` in `etc/qubes-rpc/ruddo.PassRead`) |

## Built RPMs (`make rpm` in `fedora:44`) and SHA-256

From `logs/rpm-sha256.txt`:

- Stock (`528bff5`):
  - `qubes-pass-0.1.0-1.fc44.noarch.rpm`: `36b50fd9497aba441f190a28d098573555ab12b1b64950640fe8c66ad8553ade`
  - `qubes-pass-service-0.1.0-1.fc44.noarch.rpm`: `52694a4be9364526d76ebe64c67f3884c2ebdb4f2e5a8b557967676a2b87dac2`
  - `qubes-pass-dom0-0.1.0-1.fc44.noarch.rpm`: `31bd498afccfba42bf2c1425a33964ea135475f03ab36ff0b37687cbb8092230`
  - Installed `/etc/qubes-rpc/ruddo.PassRead`: `f96307dc4695590e241e9a3377c7211cb7ecfe64a7a0371673491cd8ae3d733e`
- Patched (`528bff5` + patch):
  - `qubes-pass-0.1.0-1.fc44.noarch.rpm`: `6d7a8f800786c7c6a2d8b2f9e22e22883c9a9885da6f539fe3b3a0d46f7188bb`
  - `qubes-pass-service-0.1.0-1.fc44.noarch.rpm`: `dbc5a48d9ec415e6426ed3367df3e6014f604bfc5a863a88747d6f007e11b944`
  - `qubes-pass-dom0-0.1.0-1.fc44.noarch.rpm`: `3de20b725edbfd7ca7e0597cd4dfe94ceb9a69ef717e1fc3eecf6295786c17a7`
  - Installed `/etc/qubes-rpc/ruddo.PassRead`: `d00939728f6bd0f6b91a310fc2e354c8a2f8df9a65425e8ecb0c54f83b8bbe3b`

## Commands run

Full harness: `logs/run.sh` (`setup`, `test stock`, `test patched`, `cleanup`), with temporary dom0 policy (`logs/policy-used.txt`) allowing `ruddo.PassRead` and `ruddo.PassManage` only from `e2e-k1b-passc` to `e2e-k1b-passv`.

Vault setup (`logs/setup.log`) generated two GPG keys (`vault@e2e` and `gone@e2e`), initialized `~/.password-store` with `vault@e2e` and subfolder `broken` with `gone@e2e`, inserted `good` and `broken/entry`, and deleted the secret key for `gone@e2e`.

Client commands run against stock and patched RPMs:

```sh
qvm-pass -d e2e-k1b-passv show broken/entry; echo "exit=$?"
qvm-pass -d e2e-k1b-passv show good; echo "exit=$?"
qvm-pass -d e2e-k1b-passv show nosuch; echo "exit=$?"
qvm-pass -d e2e-k1b-passv; echo "exit=$?"
printf 'new-patched\nnew-patched\n' | qvm-pass -d e2e-k1b-passv insert ins-patched; echo "insert exit=$?"; qvm-pass -d e2e-k1b-passv show ins-patched; echo "get exit=$?"
```

## Before / After and Regression Results

| Client command | Stock `528bff5` (`logs/test-stock.log`) | Patched (`logs/test-patched.log`) |
|---|---|---|
| `qvm-pass -d e2e-k1b-passv show broken/entry` | `gpg: decryption failed: No secret key`, empty stdout, `exit=0` | `gpg: decryption failed: No secret key`, empty stdout, `exit=2` |
| `qvm-pass -d e2e-k1b-passv show good` | `s3cret-good`, `exit=0` | `s3cret-good`, `exit=0` |
| `qvm-pass -d e2e-k1b-passv show nosuch` | `Error: nosuch is not in the password store.`, `exit=8` | `Error: nosuch is not in the password store.`, `exit=8` |
| `qvm-pass -d e2e-k1b-passv` (list) | prints store tree, `exit=0` | prints store tree, `exit=0` |
| `insert` new entry and `show` it back | `insert exit=0`, prints new password, `get exit=0` | `insert exit=0`, prints new password, `get exit=0` |

## What was not covered

- The interactive dom0 `ask` confirmation prompt (the package ships `ask` policy rules; a temporary `allow` rule scoped to the two throwaway qubes was used for non-interactive execution).
- Other GPG decryption failure triggers (smartcard removal or cancelled pinentry) beyond missing secret key; all return non-zero from `pass` onto the same `ret` code path.
- Both throwaway qubes and the temporary dom0 policy file were removed after the test.
