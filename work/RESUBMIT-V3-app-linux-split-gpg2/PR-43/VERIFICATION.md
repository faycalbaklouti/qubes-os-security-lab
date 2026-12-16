# Verification record: QubesOS/qubes-app-linux-split-gpg2#43, three-commit branch

Branch `fix/enforce-openpgp-key-usage` on `main` `c72f19ce425e16f5120322422c52ad1568ffcbb2`:

| Commit | Tree | Subject |
|---|---|---|
| `5baab99dada4069b2169040d44cbe4e1d533195a` | `3e6bc24dbb132a42408b6a72d9899a7de330c13b` | tests: decrypt with a restricted encryption subkey |
| `4175a0f95abbc508d650ce95e14332a77aadd2c6` | `349e0464b5ac3f453ca688b10255e6ea59ff16d2` | Enforce key usage flags for PKSIGN and PKDECRYPT |
| `54964ff9c1ef19a51445a454eedcc5c125d85820` | `cebb9a7ef9a86da0a785fa02c7d4e98b763c670d` | tests: check key usage for PKSIGN and PKDECRYPT |

The final tree is the tree of `13b6c3352b7ae74c2b174ea3395a046af9664c44`, the one-commit revision of 15 Dec from which the RPM `split-gpg2-1.1.17-1.fc44.rsg2pr43b` was built and tested end to end. `splitgpg2/__init__.py` is blob `b36cd4b497d6e51dd7ad6ca0a0df14feeea3973a`, sha256 `f7dd5dc5846d28a83d9618a6a4325955c50f7113810ea57a8c57fd21205a9e23`; the end-to-end revision arm printed the prefix `f7dd5dc5846d28a8` for the installed module. `git diff --shortstat origin/main...`: 3 files changed, 93 insertions(+), 1 deletion(-) (PR head `e1983c03`: 2 files changed, 403 insertions(+), 14 deletions(-)).

## CI commands on each commit

| Run | `main` | commit 1 | commit 2 | commit 3 |
|---|---|---|---|---|
| GnuPG 2.4.4, Python 3.12.3 (Ubuntu 24.04): `python3 setup.py build`, `ENABLE_SLOW_TESTS=1 ./run-tests.sh --coverage`, `pylint splitgpg2` (4.2.0), `mypy --strict splitgpg2` (2.4.1) | build OK, 27 OK (1 skipped), 10.00/10, no issues | build OK, 28 OK (1 skipped), 10.00/10, no issues | build OK, 28 OK (1 skipped), 10.00/10, no issues | build OK, 29 OK (1 skipped), 10.00/10, no issues |
| Debian 12 container, GnuPG 2.2.40, Python 3.11.2: `ENABLE_SLOW_TESTS=1 ./run-tests.sh` | 27 OK (1 skipped) | 28 OK (2 skipped) | 28 OK (2 skipped) | 29 OK (2 skipped) |
| Debian 13 container, GnuPG 2.4.7, Python 3.13.5: same | 27 OK (1 skipped) | 28 OK (1 skipped) | 28 OK (1 skipped) | 29 OK (1 skipped) |

The skip in every run is the existing `test_009_genkey_with_pinentry` ("pinentry setup is broken in CI"). On Debian 12 `test_016_key_usage_restricted_encryption` skips too: GnuPG 2.2 can't create restricted-encryption subkeys.

## Arms of the new tests (GnuPG 2.4.4; base arm also on Debian 12 and 13)

| Arm | Result |
|---|---|
| `test_015_key_usage` with `main`'s server module | `AssertionError: b'S INQUIRE_MAXLEN 4096\n' != b'ERR 67108989 Wrong key usage\n'` (same on Debian 12 and 13) |
| `test_015_key_usage` on commit 3 | OK |
| `test_015_key_usage` on commit 3 with `__init__.py` from `main` | the same failure as the base arm |
| `test_016_key_usage_restricted_encryption` on `main` (commit 1) and with `__init__.py` from `main` | OK: the behaviour exists before the fix and must stay |
| `test_016` with `b'e'` instead of `b'er'` in PKDECRYPT's check | `AssertionError: b'ERR 67108989 Wrong key usage\n' != b'INQUIRE CIPHERTEXT\n'` |
| `test_015` without the line that clears the remembered capabilities on RESET | `AssertionError: b'ERR 67108989 Wrong key usage\n' != b'ERR 67108881 No secret key <GPG Agent>\n'` |

## Scratch checks with the real server and gpg-agent (not part of the branch; `scratch_checks.py`)

Hidden recipient, GnuPG 2.4.4: `gpg --throw-keyids --encrypt` to an RSA key with a [SC] primary and an [E] subkey, then `gpg --decrypt` in the client through split-gpg2.

| Server | Assuan sequence seen by split-gpg2 | Result |
|---|---|---|
| `main` | `SETKEY <primary>`, `PKDECRYPT` (forwarded, prompt), `SETKEY <[E]>`, `PKDECRYPT` (prompt) | decrypted; two decryption prompts |
| commit 3 | `SETKEY <primary>`, `PKDECRYPT` -> `ERR 67108989 Wrong key usage`, `SETKEY <[E]>`, `PKDECRYPT` (prompt) | decrypted; one prompt |
| commit 3 changed to raise `Filtered` for a wrong usage | `SETKEY <primary>`, `PKDECRYPT` -> `ERR 67109888 Command filtered by split-gpg2.`, connection closed | `gpg: public key decryption failed: Connection reset by peer`, exit 2 |

ed25519 with a signing subkey (the layout the README asks for): an ed25519 primary key for certification, an ed25519 signing subkey and a cv25519 encryption subkey in the server; `gpg --detach-sign` in the client through split-gpg2, then `gpg --verify`: `Good signature` with `main` and with commit 3, one PKSIGN prompt each.

Batch key generation with `Subkey-Usage: renc`: GnuPG 2.2.40 exit 2, `gpg: -:6: invalid usage list`; GnuPG 2.4.7 exit 0.

## End to end (15 Dec, tree `cebb9a7e`, unchanged since)

Qubes OS 4.3.2 on bare metal (`xen-hypervisor-4.19.6-7.fc41`, dom0 6.18.66, `qubes-core-dom0-4.3.53`, KSM off), Fedora 44 qubes with GnuPG 2.4.9, real qrexec between a client qube and two vault qubes, `pkdecrypt_autoaccept = yes`, `pksign_autoaccept = no`. Arms: official signed `split-gpg2-1.1.16` from the r4.3 `current` repository (server module identical to `main`), the RPM built from `13b6c335`, then 1.1.16 reinstalled. Logs: `e2e/log/arm-stock.log`, `arm-fix.log`, `arm-reverted.log`.

| Probe from the client | 1.1.16 | this branch | 1.1.16 again |
|---|---|---|---|
| A: `SETKEY <[S] subkey>`, `PKDECRYPT` with an encoded digest | 256 bytes that verify as an RSA signature by the [S] subkey; only "command PKDECRYPT automatically allowed" | `ERR 67108989 Wrong key usage` | valid signature, no signing prompt |
| B: `SETKEY <[E]>`, `SIGKEY <[S]>`, `PKDECRYPT` | valid signature, no signing prompt | `ERR 67108989 Wrong key usage` | valid signature |
| C: `SIGKEY <[E]>`, `SETHASH`, `PKSIGN` (prompt answered yes) | signed with the [E] subkey | `ERR 67108989 Wrong key usage`, no prompt | signed with the [E] subkey |

Normal use in all three arms with real gpg in the client: decrypting a normal and a `--throw-keyids` message prints `hello` for the RSA key and for an ed25519/cv25519 key; RSA signing with the prompt denied exits 2, with the prompt approved `Good signature`. Signing as the ed25519 key fails with "No secret key" in all three arms: that key signs with its primary key, and by default the vault's keyring gets only secret subkeys (`source_keyring_dir`). The vault logged 6 automatically allowed decryptions for the four messages with 1.1.16 and 4 with this branch.

Not covered end to end: a Debian template; keys whose own flags allow both signing and encryption (they stay usable both ways, the check can't tell the two requests apart).
