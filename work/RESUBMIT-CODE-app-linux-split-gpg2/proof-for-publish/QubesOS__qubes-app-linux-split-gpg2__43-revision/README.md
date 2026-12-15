# split-gpg2: key usage checks for PKSIGN and PKDECRYPT

A client qube can get a signature from the vault's RSA signing subkey without the signing prompt, by sending the request as a decryption. This folder is the test record for the revised fix in [QubesOS/qubes-app-linux-split-gpg2#43](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43) ([QubesOS/qubes-issues#11366](https://github.com/QubesOS/qubes-issues/issues/11366)). The official package lets it happen, the revision refuses it, and normal decryption and signing work the same in both.

## Why it is a security issue

The attacker is a client qube that the qrexec policy allows to call `qubes.Gpg2` on the vault, for example a compromised mail qube. It controls every Assuan command the vault's split-gpg2 server receives. split-gpg2 asks the vault user before it signs and, separately, before it decrypts. The options `pksign_autoaccept` and `pkdecrypt_autoaccept` control each prompt. With an RSA key, a "decryption" of a PKCS#1 v1.5 encoded digest is a signature, so the client gets a signature that the signing prompt would have asked about. The precondition is an RSA signing key in the vault, which is GnuPG 2.2's default key type, and `pkdecrypt_autoaccept` set to `yes` or to a time window. With the default settings split-gpg2 asks for every request, and the vault user then approves a decryption that yields a signature.

## What the revision does

The server already reads each key's capability letters from `gpg --with-colons`. It now remembers the letters of the key that the client selected last. gpg-agent keeps one selected key for both `SIGKEY` and `SETKEY`. A decryption then runs only with a key marked "e" or "r", for encryption or restricted encryption. A signature runs only with a key marked "s", "c" or "a", for signing, certification or authentication. Any other request gets `ERR 67108989 Wrong key usage` before a prompt is shown. The connection stays open, because gpg 2.4 tries every RSA secret key for a hidden recipient and goes on after an error. `RESET` clears the remembered letters, as it clears the agent's selected key.

The change is [one commit](0001-Enforce-key-usage-flags-for-PKSIGN-and-PKDECRYPT.patch) on top of main at `c72f19ce425e`. It adds 26 lines to the server and two tests. It also narrows a note in the example configuration to the keys that stay ambiguous.

## Result on Qubes OS 4.3.2

The probe runs in the client qube and talks to the vault through `qrexec-client-vm`, the real qrexec path. The vault is configured with `pkdecrypt_autoaccept = yes` and `pksign_autoaccept = no`.

| Probe | Official 1.1.16 | Revision | 1.1.16 reinstalled |
|---|---|---|---|
| A: `SETKEY <signing subkey>`, then `PKDECRYPT` | valid RSA signature by the signing subkey, no signing prompt | `Wrong key usage` | valid signature, no prompt |
| B: `SETKEY <encryption subkey>`, `SIGKEY <signing subkey>`, then `PKDECRYPT` | valid signature, no prompt | `Wrong key usage` | valid signature, no prompt |
| C: `SIGKEY <encryption subkey>`, `SETHASH`, then `PKSIGN`, prompt approved | signed with the encryption subkey | `Wrong key usage` | signed with the encryption subkey |

From [e2e/log/arm-stock.log](e2e/log/arm-stock.log) and [e2e/log/arm-fix.log](e2e/log/arm-fix.log):

```
official 1.1.16:
  > SETKEY A2746F70C0DC97C77F80A67F0288DDA8EE0FAB5F
  < OK
  > PKDECRYPT
  < S INQUIRE_MAXLEN 4096 | INQUIRE CIPHERTEXT
RESULT A: PKDECRYPT returned 256 bytes; pow(result, e, n) == PKCS#1 v1.5 SHA-256 encoding of an unapproved message: True -> valid RSA signature by the [S] subkey without a PKSIGN prompt

revision:
  > SETKEY 6B330BD62BDB6603870B2521C5C4B1DFB5A850B2
  < OK
  > PKDECRYPT
  < ERR 67108989 Wrong key usage
RESULT A: PKDECRYPT refused: ERR 67108989 Wrong key usage
```

All three runs gave the same result for normal use, with real gpg in the client through `split-gpg2-client`:

- Decrypting a normal and a `--throw-keyids` message prints `hello`, both for the RSA key and for a key with gpg's default algorithms (ed25519 and cv25519).
- Signing with the prompt denied fails with exit code 2. Signing as the RSA key with the prompt approved gives `Good signature`.
- Signing as the ed25519 key fails with `No secret key`. By default the server's keyring gets only secret subkeys (README, "Subkeys vs primary keys"), and that key signs with its primary key. [e2e/log/diag-ed25519.log](e2e/log/diag-ed25519.log) shows the answer of gpg-agent, and that the same key signs in the vault itself.

During the four decryptions the vault logged 6 automatically allowed `PKDECRYPT` calls with 1.1.16 and 4 with the revision. The missing two are the attempts with the signing subkey during the hidden-recipient search, which the revision refuses before the prompt.

## Unit tests and CI

The first new test is `TC_Server.test_015_key_usage`. It sends the three probe sequences over raw Assuan to the real server, with a key made by the test fixture. Each must get `Wrong key usage`, and the next command on the same connection must still answer. It ends with a reset and one more signing request, which must reach gpg-agent and get the agent's own `No secret key` error. The second, `test_016_key_usage_restricted_encryption`, checks that a restricted-encryption subkey may still decrypt. GnuPG 2.2 can't create such keys, so it skips there.

| Run, GnuPG 2.4.4 | `test_015_key_usage` | `test_016_key_usage_restricted_encryption` |
|---|---|---|
| revision | passes | passes |
| revision with `__init__.py` from `main` | fails: `b'S INQUIRE_MAXLEN 4096\n' != b'ERR 67108989 Wrong key usage\n'` | passes (`main` has no check) |
| revision without the line that clears the letters on `RESET` | fails: `b'ERR 67108989 Wrong key usage\n' != b'ERR 67108881 No secret key <GPG Agent>\n'` | |
| revision with `r` removed from the allowed letters | | fails: `b'ERR 67108989 Wrong key usage\n' != b'INQUIRE CIPHERTEXT\n'` |

| Suite | `main` | Revision |
|---|---|---|
| `python3 setup.py build`, then `ENABLE_SLOW_TESTS=1 ./run-tests.sh --coverage`, GnuPG 2.4.4 | 27 tests OK (1 skipped) | build OK, 29 tests OK (1 skipped) |
| `./run-tests.sh` in Debian 12, GnuPG 2.2.40 | `test_015` fails, same line | 29 tests OK (2 skipped) |
| `pylint splitgpg2` / `mypy --strict splitgpg2` | 10.00/10 / no issues | 10.00/10 / no issues |

One Debian 12 run of the revision failed `test_003_agent_kill` ("splitgpg2 service did not terminate"), on a heavily loaded host. That test waits a fixed 2 seconds. It sends only `GETINFO version` and stops the agent, so it doesn't reach the changed code. Repeated 30 times afterwards, it passed 30 of 30 on `main` and 30 of 30 on the revision.

The test doesn't decrypt a hidden-recipient message itself. With GnuPG 2.2 that already fails on `main`, because gpg 2.2 asks for the version of the smartcard daemon during the search and split-gpg2 filters that command ([log](unit/hidden-recipient-main-gpg2.2.40-debian12.log)). Debian package builds run these tests, so the test stays at the protocol level. The end-to-end runs above cover the real decryption.

## How it was run

- Host: Qubes OS 4.3.2 on bare metal, `xen-hypervisor-4.19.6-7.fc41`, dom0 kernel 6.18.66, `qubes-core-dom0-4.3.53`, KSM off. The test makes no timing or memory claims.
- Qubes: two clones of the `fedora-44-xfce` template with GnuPG 2.4.9, three AppVMs without network, and a policy file that allows `qubes.Gpg2` only between them:

  | Qube in the logs | Role |
  |---|---|
  | `sg2-tpl-stock` | template with the official split-gpg2 1.1.16 |
  | `sg2-tpl-fix` | template with the revision, later 1.1.16 again |
  | `sg2-vault-stock`, `sg2-vault-fix` | vault qubes on those templates |
  | `sg2-client` | client qube with the `split-gpg2-client` service, on the stock template |

- Packages: the official signed 1.1.16 package from the r4.3 `current` repository, and the revision built from commit `13b6c335`. The server module of 1.1.16 is identical to the one on `main`. A Fedora 44 container built the revision from the spec in the repository, with the spec generator of qubes-builderv2 and `rpmbuild` ([build/](build/)). Each log prints the SHA-256 prefix of the installed server module. It is `ea28a91d0aa360af` for 1.1.16, the same as on main, and `f7dd5dc5846d28a8` for the revision.
- Steps, in dom0: [setup.sh](e2e/scripts/setup.sh) creates the qubes and installs 1.1.16 into the stock template. [run_all.sh](e2e/scripts/run_all.sh) installs the revision and runs the official and the revision arm. It then installs 1.1.16 again over the revision and runs the third arm. Each arm, [arm.sh](e2e/scripts/arm.sh), creates fresh keys in the vault with [vault_setup.sh](e2e/scripts/vault_setup.sh). It then runs the probe [sg2_probe.py](e2e/scripts/sg2_probe.py) and normal gpg use with [client_use.sh](e2e/scripts/client_use.sh). Afterwards I removed the five qubes and the policy file.
- Prompts: stubs replaced `zenity` and `notify-send` in the vault. They log each call and answer from a file, so the logs show every prompt split-gpg2 asked for. The real prompt window was not part of this test.
- Unit tests: GnuPG 2.4.4 and Python 3.12.3 on Ubuntu 24.04. GnuPG 2.2.40 and Python 3.11.2 in a Debian 12 container ([Containerfile](unit/Containerfile.debian12), [script](unit/debian12-run.sh)). In the unit test logs, local checkout paths are replaced by relative ones.

Not tested: a Debian template end to end. The unit tests ran with the GnuPG of Debian 12. Keys whose own flags allow both signing and encryption stay usable both ways, since the check can't separate them. GnuPG doesn't create such keys by default.

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch by Claude Opus 5.5, tests and test harness by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
