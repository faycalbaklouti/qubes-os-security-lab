# split-gpg2: key usage checks for PKSIGN and PKDECRYPT

A client qube can get a signature from the vault's RSA signing key without the signing prompt, by sending the request as a decryption. This folder is the test record for [QubesOS/qubes-app-linux-split-gpg2#43](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43), which fixes [QubesOS/qubes-issues#11366](https://github.com/QubesOS/qubes-issues/issues/11366). The official package lets it happen, the branch refuses it, and normal decryption and signing work the same with both.

## Why it is a security issue

The attacker is a client qube that the qrexec policy allows to call `qubes.Gpg2` on the vault, for example a compromised mail qube. It controls every Assuan command the vault's split-gpg2 server receives. split-gpg2 asks the vault user before it signs and, separately, before it decrypts. The options `pksign_autoaccept` and `pkdecrypt_autoaccept` control each prompt.

With an RSA key, a "decryption" of a PKCS#1 v1.5 encoded digest is a signature. So the client gets a signature that the signing prompt would have asked about. The precondition is an RSA signing key in the vault and `pkdecrypt_autoaccept` set to `yes` or to a time window. With the default setting the vault user sees a decryption prompt, and approving it gives the client a signature.

## What the branch does

split-gpg2 already reads each key's usage letters from `gpg --with-colons`. It now remembers the letters of the key that the client selected last. gpg-agent keeps one selected key for both selection commands, and a reset clears it, so the remembered letters follow the same rules.

A decryption then runs only with a key marked "e" or "r", for encryption or restricted encryption (the flag of an ADSK, an additional decryption subkey, which gpg 2.4 decrypts with). A signature runs only with a key marked "s", "c" or "a", for signing, certification or authentication. Any other request gets `ERR 67108989 Wrong key usage` before a prompt is shown. The connection stays open, because gpg 2.4 tries the RSA signing key before the encryption subkey when it decrypts a message to a hidden recipient.

The branch has three commits on `main` `c72f19ce425e`:

| Commit | What it does |
|---|---|
| [0001](patches/0001-tests-check-PKDECRYPT-with-a-restricted-encryption-s.patch) | adds a test that PKDECRYPT with a restricted-encryption subkey reaches gpg-agent; it passes on `main` |
| [0002](patches/0002-Enforce-key-usage-flags-for-PKSIGN-and-PKDECRYPT.patch) | the fix: 26 lines in the server, and a narrower note in the example configuration |
| [0003](patches/0003-tests-check-key-usage-for-PKSIGN-and-PKDECRYPT.patch) | adds a test that the wrong-usage requests are refused; it fails on `main` and passes with the fix |

## Result on Qubes OS 4.3.2

The probe runs in the client qube and talks to the vault through `qrexec-client-vm`, the real qrexec path. The vault has `pkdecrypt_autoaccept = yes` and `pksign_autoaccept = no`.

| Probe | Official 1.1.16 | This branch | 1.1.16 reinstalled |
|---|---|---|---|
| A: `SETKEY <signing subkey>`, then `PKDECRYPT` | valid RSA signature by the signing subkey, no signing prompt | `Wrong key usage` | valid signature, no signing prompt |
| B: `SETKEY <encryption subkey>`, `SIGKEY <signing subkey>`, then `PKDECRYPT` | valid signature, no signing prompt | `Wrong key usage` | valid signature, no signing prompt |
| C: `SIGKEY <encryption subkey>`, `SETHASH`, then `PKSIGN`, prompt approved | signed with the encryption subkey | `Wrong key usage`, no prompt | signed with the encryption subkey |

From [e2e/log/arm-stock.log](e2e/log/arm-stock.log) and [e2e/log/arm-fix.log](e2e/log/arm-fix.log):

```
official 1.1.16:
  > SETKEY A2746F70C0DC97C77F80A67F0288DDA8EE0FAB5F
  < OK
  > PKDECRYPT
  < S INQUIRE_MAXLEN 4096 | INQUIRE CIPHERTEXT
RESULT A: PKDECRYPT returned 256 bytes; pow(result, e, n) == PKCS#1 v1.5 SHA-256 encoding of an unapproved message: True -> valid RSA signature by the [S] subkey without a PKSIGN prompt

this branch:
  > SETKEY 6B330BD62BDB6603870B2521C5C4B1DFB5A850B2
  < OK
  > PKDECRYPT
  < ERR 67108989 Wrong key usage
RESULT A: PKDECRYPT refused: ERR 67108989 Wrong key usage
```

All three runs gave the same result for normal use, with real gpg in the client through `split-gpg2-client`:

- Decrypting a normal and a `--throw-keyids` message prints `hello`, both for the RSA key and for a key with gpg's default algorithms (ed25519 and cv25519).
- Signing as the RSA key fails with exit code 2 when the prompt is denied, and gives `Good signature` when it is approved.
- Signing as the ed25519 key fails with "No secret key". That key signs with its primary key, and by default the vault's keyring gets only secret subkeys (`source_keyring_dir` in `qubes-split-gpg2.conf.example`). [e2e/log/diag-ed25519.log](e2e/log/diag-ed25519.log) shows gpg-agent's answer, and that the same key signs in the vault itself. A key with an ed25519 signing subkey signs through the fixed server in the unit-test fixture (below).

During the four decryptions the vault logged 6 automatically allowed `PKDECRYPT` calls with 1.1.16 and 4 with the branch. The missing two are the attempts with the signing keys during the hidden-recipient search, which the branch refuses before the prompt.

## Unit tests and CI

The new tests are in the existing `TC_Server` class. They talk raw Assuan to the real server and gpg-agent, with a key made by the test fixture.

| Run | `main` | 0001 | 0002 | 0003 |
|---|---|---|---|---|
| GnuPG 2.4.4, Python 3.12.3: `python3 setup.py build`, `ENABLE_SLOW_TESTS=1 ./run-tests.sh --coverage`, `pylint splitgpg2`, `mypy --strict splitgpg2` | 27 tests OK (1 skipped), 10.00/10, no issues | 28 OK (1 skipped), 10.00/10, no issues | 28 OK (1 skipped), 10.00/10, no issues | 29 OK (1 skipped), 10.00/10, no issues |
| Debian 12, GnuPG 2.2.40, Python 3.11.2: `ENABLE_SLOW_TESTS=1 ./run-tests.sh` | 27 OK (1 skipped) | 28 OK (2 skipped) | 28 OK (2 skipped) | 29 OK (2 skipped) |
| Debian 13, GnuPG 2.4.7, Python 3.13.5: the same | 27 OK (1 skipped) | 28 OK (1 skipped) | 28 OK (1 skipped) | 29 OK (1 skipped) |

The skip in every run is the existing `test_009_genkey_with_pinentry`. In Debian 12 the restricted-encryption test skips too, because GnuPG 2.2 can't create such subkeys. `setup.py build` succeeded on all four trees.

Each new test fails when the code it covers is missing:

| Run, GnuPG 2.4.4 | Result |
|---|---|
| `test_015_key_usage` with the server module of `main` | fails: `b'S INQUIRE_MAXLEN 4096\n' != b'ERR 67108989 Wrong key usage\n'` (also in Debian 12 and 13) |
| `test_015_key_usage` on 0003 | passes |
| `test_015_key_usage` on 0003 with the server module reverted to `main` | fails, the same line |
| `test_015_key_usage` without the line that clears the letters on `RESET` | fails: `b'ERR 67108989 Wrong key usage\n' != b'ERR 67108881 No secret key <GPG Agent>\n'` |
| `test_016_key_usage_restricted_encryption` with "r" removed from the allowed letters | fails: `b'ERR 67108989 Wrong key usage\n' != b'INQUIRE CIPHERTEXT\n'` |

Two more checks used the same fixture with real gpg in the client ([scratch_checks.py](unit/scratch_checks.py), not part of the branch):

| Check, GnuPG 2.4.4 | `main` | 0003 | 0003 changed to close the connection |
|---|---|---|---|
| decrypt a `--throw-keyids` message to an RSA key with a primary key for signing and an encryption subkey | works, two decryption prompts | works, one prompt: the attempt with the primary key gets `Wrong key usage` | fails: `gpg: public key decryption failed: Connection reset by peer` |
| sign with an ed25519 signing subkey, then `gpg --verify` | `Good signature` | `Good signature` | |

Logs: [unit/logs/](unit/logs/), [unit/debian12/](unit/debian12/), [unit/debian13/](unit/debian13/); the runner is [unit/verify.sh](unit/verify.sh) with [unit/in-container.sh](unit/in-container.sh).

## How it was run

- End-to-end host: Qubes OS 4.3.2 on bare metal, `xen-hypervisor-4.19.6-7.fc41`, dom0 kernel 6.18.66, `qubes-core-dom0-4.3.53`, KSM off. The test makes no timing or memory claims. Date: 15 Dec 2026.
- Qubes: two clones of the `fedora-44-xfce` template with GnuPG 2.4.9, three qubes without network, and a policy file that allows `qubes.Gpg2` only between them:

  | Qube in the logs | Role |
  |---|---|
  | `sg2-tpl-stock` | template with the official split-gpg2 1.1.16 |
  | `sg2-tpl-fix` | template with the branch, later 1.1.16 again |
  | `sg2-vault-stock`, `sg2-vault-fix` | vault qubes on those templates |
  | `sg2-client` | client qube with the `split-gpg2-client` service, on the stock template |

- Packages: the official signed 1.1.16 from the r4.3 `current` repository, whose server module is the same as on `main`. The branch's package is `split-gpg2-1.1.17-1.fc44.rsg2pr43b`. A Fedora 44 container built it from the spec in the repository, with the spec generator of qubes-builderv2 ([build/](build/)). It was built from commit `13b6c3352b7a`, whose tree `cebb9a7ef9a8` is this branch's final tree ([build/branch-identity.txt](build/branch-identity.txt)): the branch has the same files in three commits. Each log prints the SHA-256 prefix of the installed server module, `ea28a91d0aa360af` for 1.1.16 and `f7dd5dc5846d28a8` for the branch.
- Steps, in dom0: [setup.sh](e2e/scripts/setup.sh) creates the qubes and installs 1.1.16 into the stock template. [run_all.sh](e2e/scripts/run_all.sh) installs the branch's package and runs the official and the branch arm. It then installs 1.1.16 again over the branch and runs the third arm. Each arm, [arm.sh](e2e/scripts/arm.sh), creates fresh keys in the vault with [vault_setup.sh](e2e/scripts/vault_setup.sh), runs the probe [sg2_probe.py](e2e/scripts/sg2_probe.py) and normal gpg use with [client_use.sh](e2e/scripts/client_use.sh). [cleanup.sh](e2e/scripts/cleanup.sh) removed the five qubes and the policy file afterwards.
- Prompts: stubs replaced `zenity` and `notify-send` in the vault. They log each call and answer from a file, so the logs show every prompt split-gpg2 asked for. The real prompt window was not part of this test.
- Unit tests: GnuPG 2.4.4 and Python 3.12.3 on Ubuntu 24.04, and Debian 12 and Debian 13 containers ([Containerfile.debian12](unit/Containerfile.debian12), [Containerfile.debian13](unit/Containerfile.debian13)). Local working paths in the logs are shortened to `/work`, and the label of one host-log line in two scripts was replaced.

Not tested: a Debian template end to end. The unit tests ran with the GnuPG of Debian 12 and 13. A key whose own flags allow both signing and encryption stays usable both ways, since the check can't tell the two requests apart. GnuPG doesn't create such keys by default.

## Models used

Models used: finding by Gemini 4 Carbon (1 Dec), first PR text by Gemini 4 Carbon (10 Dec), first patch and its live verification by Claude Opus 5.5 (10 and 12 Dec), this fix's code and tests by Claude Opus 5.5 (15 Dec, and written again with the same files on 16 Dec), end-to-end runs on Qubes OS 4.3.2 by Claude Opus 5.5 (15 Dec), review of the fix by GPT 6.3 Astra and Gemini 4 Neon (15 Dec), commit split, commit messages, unit and CI runs on each commit and this page by Claude Opus 5.5 (16 Dec), review of the plan, the patch and the final tree by GPT 6.3 Astra (16 Dec), review of the tree as written again by Gemini 4 Neon (16 Dec), PR description by Claude Opus 5.5, with cuts and a reader check by GPT 6.3 Astra (16 Dec).

Written with AI assistance: AI models found the bug, wrote the fix, its tests and this page, and ran the tests on Qubes OS 4.3.2 and in containers, with nothing checked by hand.
