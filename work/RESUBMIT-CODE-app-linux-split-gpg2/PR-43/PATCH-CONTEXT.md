# Context for the patch round on QubesOS/qubes-app-linux-split-gpg2#43 (revision)

The artifact is the revision's single commit `13b6c3352b7a` (`git format-patch`), tree `cebb9a7ef9a8`, based on `main` `c72f19ce`. It implements option C of PLAN.md; COUNCIL-CONTEXT.md has the base code excerpts and the GnuPG sources. The earlier rounds' critiques and the answers are in `/srv/lanes/council/RESUBMIT-CODE-app-linux-split-gpg2-43/round-1/` and `round-2/` (RESPONSES.md is written when each round ends).

## Size

| | `git diff --shortstat main...` | non-test code lines | test lines |
|---|---|---|---|
| PR #43 head `e1983c03` | 2 files changed, 403 insertions(+), 14 deletions(-) | 93 added, 14 deleted | 310 (new module `test_key_usage.py`) |
| revision `13b6c335` | 3 files changed, 93 insertions(+), 1 deletion(-) | 26 added in `splitgpg2/__init__.py`; 2 added and 1 deleted in `qubes-split-gpg2.conf.example` | 65 (two `TC_Server` tests) |

## What changed after the plan, with the reason

1. PKDECRYPT accepts `e` or `r`. Measured with gpg 2.4.4 (`--quick-add-key <fpr> rsa2048 <usage>`): `sign` prints `s`, `encr` `e`, `auth` `a`, `renc` `r`; `time` and `group` print no letter; a `cert` primary prints `cESCA`. `r` is restricted encryption, the flag of an ADSK, and gpg decrypts with it (`g10/pubkey-enc.c` 2.4: "Note: ADSK key has been used for decryption"). PR #43 accepts only `e`.
2. `command_RESET()` sets the remembered capabilities back to `None` after forwarding RESET (round 1 GPT 6.3 Astra and round 2 Gemini 4 Neon, both blocking). The value now mirrors gpg-agent's selected key exactly: RESET clears it in the agent (`reset_notify()`), so a PKDECRYPT or PKSIGN after RESET goes to the prompt and then gets the agent's own error, as on `main` and on a fresh connection.
3. The first test no longer runs a real `gpg --throw-keyids` decryption. Debian package builds run the unit tests unless `nocheck` is set (`debian/rules` uses pybuild; `gnupg` is in Build-Depends), and with GnuPG 2.2.40 that decryption already fails on unmodified `main`: gpg 2.2 sends `SCD GETINFO version` during the search, and `command_SCD()` filters it (`deb12-main-hidden.log`). That is a separate existing problem (tracker note). The raw Assuan sequence still checks that a refusal keeps the connection open: after each `Wrong key usage` the next command on the same connection must answer.
4. `test_015_key_usage` ends with `RESET` and one more `PKSIGN`, which must get gpg-agent's own `ERR 67108881 No secret key <GPG Agent>` (measured with GnuPG 2.4.4 and 2.2.40) and exactly one prompt request. This checks the RESET change and that the connection stays open after a PKSIGN refusal (round 2 Neon).
5. `test_016_key_usage_restricted_encryption` (round 1 Astra: test the `r` exception) adds a `renc` subkey with `gpg --quick-add-key` and checks that SETKEY and PKDECRYPT are forwarded: status lines are skipped as in `test_013_genkey_bad_algorithm`, `INQUIRE CIPHERTEXT` is asserted, the inquiry is ended with `END`, and the agent's error for the empty ciphertext is read before the connection closes (round 2 Neon: don't pin `INQUIRE_MAXLEN 4096`, don't hang up mid-inquiry). GnuPG 2.2.40 cannot create such keys (`gpg: Key generation failed: Invalid value`), so the test skips there, as `genkey()` already skips when key generation fails; the probe's output is captured.
6. The note under `pkdecrypt_autoaccept` in `qubes-split-gpg2.conf.example` said "signing and decrypt requests may be indistinguishable for some key types"; with the check that holds only for an RSA key that is allowed to both sign and encrypt, and the note now says so (round 1 Astra: document the changed behaviour).

## Tests (commands as `.gitlab-ci.yml` runs them)

| Run (aws2: Ubuntu 24.04, Python 3.12.3, GnuPG 2.4.4) | Result |
|---|---|
| `test_015_key_usage`, `test_016_key_usage_restricted_encryption` on the revision | both OK |
| the same with `splitgpg2/__init__.py` from `main` | `test_015` FAIL: `b'S INQUIRE_MAXLEN 4096\n' != b'ERR 67108989 Wrong key usage\n'`; `test_016` OK (no check on `main`) |
| the same without the RESET line | `test_015` FAIL: `b'ERR 67108989 Wrong key usage\n' != b'ERR 67108881 No secret key <GPG Agent>\n'` |
| the same with `b'er'` changed to `b'e'` | `test_016` FAIL: `b'ERR 67108989 Wrong key usage\n' != b'INQUIRE CIPHERTEXT\n'` |
| `python3 setup.py build`, then `ENABLE_SLOW_TESTS=1 ./run-tests.sh --coverage` | build OK; 29 tests OK (1 skipped); `main`: 27 tests OK (1 skipped) |
| `pylint splitgpg2` / `mypy --strict splitgpg2` | 10.00/10 / no issues, as on `main` |
| Debian 12 container (Python 3.11.2, GnuPG 2.2.40): `ENABLE_SLOW_TESTS=1 ./run-tests.sh` | 29 tests OK (2 skipped: the pinentry test and `test_016`, "gpg cannot create restricted encryption (ADSK) keys"); `main` with the new tests: `test_015` FAIL, same line |

One earlier Debian run failed `test_termination.TC_Termination.test_003_agent_kill` (its fixed 2-second wait) on a host with load average 33 on 32 cores. That test only sends `GETINFO version` and stops the agent; repeated 30 times each it passed 30/30 on `main` and 30/30 on the revision (tracker note, not this PR).

## End to end (Qubes OS 4.3.2 bare metal, Xen 4.19.6, dom0 kernel 6.18.66, KSM off; Fedora 44 qubes with gnupg2 2.4.9; real qrexec)

Run with an RPM built from an earlier commit of this branch, `c385da23`, whose PKDECRYPT and PKSIGN checks are the same as now; it predates the RESET line, the second test and the config note. It will be run again with the final tree before the item is queued. Vault config `pkdecrypt_autoaccept = yes`, `pksign_autoaccept = no`; the prompt is a logging stub. Stock is the official signed `split-gpg2-1.1.16-1.fc44` from r4.3 `current` (server code identical to `main`).

| Probe over `qrexec-client-vm` | stock | revision | 1.1.16 reinstalled |
|---|---|---|---|
| A: `SETKEY <[S]>`, `PKDECRYPT` | 256 bytes, a valid PKCS#1 v1.5 SHA-256 signature by [S] of an unapproved message, no PKSIGN prompt | `ERR 67108989 Wrong key usage` | valid signature, no prompt |
| B: `SETKEY <[E]>`, `SIGKEY <[S]>`, `PKDECRYPT` | valid signature, no prompt | `ERR 67108989 Wrong key usage` | valid signature, no prompt |
| C: `SIGKEY <[E]>`, `SETHASH`, `PKSIGN` (prompt approved) | signed with [E] | `ERR 67108989 Wrong key usage` | signed with [E] |

Normal use from the client with real gpg, identical in all three arms: decryption of a normal and a `--throw-keyids` message for an RSA key and for gpg's default ed25519/cv25519 key prints `hello`; signing denied at the prompt exits 2; signing approved as the RSA key gives `Good signature`. Signing as the ed25519 key fails with `No secret key` in all arms because the server's default keyring gets only secret subkeys (README, "Subkeys vs primary keys"). The vault logged 6 automatically allowed PKDECRYPT calls for the four decryptions on stock and 4 with the revision: the attempts with the signing subkey during the hidden-recipient search are refused before the prompt.
