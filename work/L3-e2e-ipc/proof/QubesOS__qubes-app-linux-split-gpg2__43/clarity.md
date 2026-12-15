# QubesOS/qubes-app-linux-split-gpg2#43 (head e1983c03)

Verdict: needs changes

This is a security-relevant PR, and the live result is convincing. Problems:
1. The first line says what the PR enforces, but the reason only shows up halfway through a 90-word second paragraph. The reason is that a client qube can get a signature from the vault's signing subkey with no PKSIGN prompt, by sending the request as an auto-accepted PKDECRYPT. Lead with that, scoped as the evidence shows: RSA keys with `pkdecrypt_autoaccept` on and `pksign_autoaccept` off.
2. The old "Live Qubes OS 4.3.2 cross-VM qrexec" bullet under Verification repeats the new bare-metal Tested paragraph almost word for word. Remove it; nothing in it is lost.
3. The README's untested scope is missing from the body: Ed25519/ECDSA keys, `#` stub keys and expired `[E]` subkeys were not tested live (unit tests cover them).
4. The decisive lines (stock `RESULT A ... True -> valid RSA signature ... without a PKSIGN prompt`, PR `ERR 67108989 Wrong key usage`) are only in folds. Show them.
5. The test-scripts fold is about 200 lines (driver, vault setup, probe). Nobody will read it inline, and it's in the README. The CI fold repeats GitHub's checks box. The before fold also contains Python tracebacks from the denied-prompt path and binary bytes. It's verbatim, so leave it, but the visible lines above mean nobody has to open it to get the result.

## Edits

replace: `Enforce per-key OpenPGP usage flags (`e` for `SETKEY`/`PKDECRYPT`, `s`/`c`/`a` for `SIGKEY`/`PKSIGN`) before forwarding operations to `gpg-agent`.`
with: `With RSA keys, `pkdecrypt_autoaccept = yes` and `pksign_autoaccept = no`, a client qube can get a valid signature from the vault's signing subkey without any PKSIGN prompt, by sending the request as a PKDECRYPT. This PR makes split-gpg2 enforce per-key OpenPGP usage flags (`e` for `SETKEY`/`PKDECRYPT`, `s`/`c`/`a` for `SIGKEY`/`PKSIGN`) before forwarding operations to `gpg-agent`.`

replace: `- Live Qubes OS 4.3.2 cross-VM `qrexec` (`GnuPG` 2.4.9, `pkdecrypt_autoaccept = yes`, `pksign_autoaccept = no`): unpatched `c72f19ce` blocked `gpg --detach-sign` yet produced a `gpg --verify`-valid RSA signature via `SETKEY <S> -> PKDECRYPT` with no `PKSIGN` prompt; this branch rejected all mismatched combinations while preserving `--throw-keyids` decryption and approved signing.
`
with: (nothing; remove the line)

replace: `Normal decrypt (including `--throw-keyids`) and approved signing with real `gpg` work the same on both. Commands and raw log:`
with: `Normal decrypt (including `--throw-keyids`) and approved signing with real `gpg` work the same on both. Ed25519/ECDSA keys, `#` stub keys and expired `[E]` subkeys were not tested live; the unit tests cover them. Commands and raw log:`

add visible lines after `Commands and raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cc5270ef7a6f99666c54e84cf9bf13555341dbfc/proofs/QubesOS__qubes-app-linux-split-gpg2__43/README.md`:
````
```text
# main (c72f19ce), raw Assuan from the client qube
RESULT A: PKDECRYPT returned 257 bytes; pow(result, e, n) == PKCS#1 v1.5 SHA-256 encoding of an unapproved message: True -> valid RSA signature by the [S] subkey without a PKSIGN prompt
RESULT C: signed with the [E] subkey
server prompt log: [notify-send] split-gpg2: command PKDECRYPT automatically allowed
# this PR (e1983c03)
RESULT A: SETKEY on the [S] subkey refused: ERR 67108989 Wrong key usage <GPG Agent>
RESULT B: PKDECRYPT refused   (ERR 67108918 Unusable secret key)
RESULT C: SIGKEY on the [E] subkey refused: ERR 67108989 Wrong key usage <GPG Agent>
```
````

remove fold: `Test scripts (dom0 driver, server setup, client-side Assuan probe)`

remove fold: `Unit tests / CI on the PR head (GitHub checks)`

Kept unchanged: the paragraph on the shared key slot and expired `[E]` subkeys, the unit-test bullet, `Fixes QubesOS/qubes-issues#11366`, the before, after and regression folds, and `Written with AI assistance.` as the last line.
