# Facts for the description of QubesOS/qubes-app-linux-split-gpg2#43

How to use this sheet: write the PR description from these facts only. Describe the branch as it is now; say nothing about earlier versions of this PR or how the bug was found. Don't write an AI disclosure line; one is added after your text. End your text with the line `Fixes QubesOS/qubes-issues#11366`. Where the proof link goes, write PROOF_URL exactly.

Title (the judge sets it; not part of the body): `Enforce key usage flags for PKSIGN and PKDECRYPT [sec:mid]`

The branch has three commits on `main`:
1. `tests: check PKDECRYPT with a restricted encryption subkey`: a test that already passes on `main`.
2. `Enforce key usage flags for PKSIGN and PKDECRYPT`: the fix and a note in the example configuration.
3. `tests: check key usage for PKSIGN and PKDECRYPT`: a test that fails on `main` and passes with the fix.

## Security grounds (first lines of the body)

- Attacker: a client qube that the qrexec policy allows to call `qubes.Gpg2` on the vault qube, for example a compromised mail qube. It controls every Assuan command the vault's split-gpg2 server receives.
- Boundary: the vault user's approval of each operation. split-gpg2 asks before it signs and, separately, before it decrypts (options `pksign_autoaccept` and `pkdecrypt_autoaccept`).
- What the attacker gets: a valid signature by the vault's RSA signing key without the signing prompt. It selects the signing key and sends the PKCS#1 v1.5 encoding of a message digest to PKDECRYPT as the "ciphertext"; the raw RSA result is the signature.
- Precondition: an RSA signing key or subkey in the vault, and `pkdecrypt_autoaccept` set to `yes` or to a time window, in which case no prompt is shown. With the default setting the vault user sees a prompt to approve a decryption, and approving it gives the client a signature.
- Shown: on Qubes OS 4.3.2 with the official split-gpg2 1.1.16 package, over real qrexec between Fedora 44 qubes, the returned 256 bytes verify as an RSA signature by the vault's signing subkey over a message nobody approved for signing. The vault logged only "command PKDECRYPT automatically allowed".

## Cause

- gpg-agent's key files carry no OpenPGP usage flags, so the agent runs PKDECRYPT and PKSIGN with whatever key is selected. split-gpg2 already reads each key's usage letters from `gpg --with-colons` but never checks them.
- gpg-agent keeps one selected key per connection: SIGKEY and SETKEY both set it, RESET clears it. So selecting the encryption subkey with SETKEY and then the signing subkey with SIGKEY makes PKDECRYPT use the signing subkey too (also shown on Qubes OS 4.3.2).

## The change (commit 2)

- split-gpg2 remembers the usage letters of the key that SIGKEY or SETKEY selected, and forgets them on RESET.
- PKDECRYPT is refused for a key without `e` or `r` (encryption, or restricted encryption as used by ADSKs, which gpg 2.4 decrypts with). PKSIGN is refused for a key without `s`, `c` or `a` (signing, certification, authentication).
- A refused request gets `ERR 67108989 Wrong key usage` before any prompt, and the connection stays open. This matters for messages to a hidden recipient (`gpg --throw-keyids`): gpg 2.4 tries the RSA signing key before the encryption subkey and goes on to the next key after an error. A refusal that closed the connection, as split-gpg2's other refusals do, makes that decryption fail with "Connection reset by peer".
- The note in `qubes-split-gpg2.conf.example` that signing and decrypt requests "may be indistinguishable for some key types" now names the one case left: an RSA key that is allowed to both sign and encrypt.

## Limits (one sentence in the body at most)

- A key whose own flags allow both signing and encryption can still be used both ways. GnuPG doesn't create such keys by default.
- With `allow_keygen` enabled, keys missing from the vault's keyring stay unchecked, as before.

## Verification (for the Testing and verification fold, three to five sentences)

- End to end on Qubes OS 4.3.2 on bare metal, with Fedora 44 qubes and GnuPG 2.4.9, over real qrexec, with `pkdecrypt_autoaccept = yes` and `pksign_autoaccept = no`: the official 1.1.16 package (its server module is the same as on `main`), a package built from this branch's final tree, then 1.1.16 reinstalled.
- With 1.1.16, before and after: `SETKEY <signing subkey>` then PKDECRYPT returned a valid signature by the signing subkey without a signing prompt; `SETKEY <encryption subkey>`, `SIGKEY <signing subkey>`, PKDECRYPT did the same; `SIGKEY <encryption subkey>` then PKSIGN signed with the encryption subkey.
- With this branch: all three got `ERR 67108989 Wrong key usage`, and no prompt was shown.
- Normal use was the same in all three runs: decrypting a normal and a `--throw-keyids` message, for an RSA key and for an ed25519/cv25519 key; RSA signing denied at the prompt (exit 2) and approved (`Good signature`). Signing as the ed25519 test key failed with "No secret key" in all three runs, because that key signs with its primary key and the vault's keyring gets only secret subkeys by default; a key with an ed25519 signing subkey signs through the patched server in the unit-test fixture.
- Unit tests: the new wrong-usage test fails on `main`, passes with the fix, and fails again with the server module reverted. The repository's CI commands pass on each of the three commits with GnuPG 2.4.4, and the test suite passes on each commit in Debian 12 (GnuPG 2.2.40, where the restricted-encryption test skips) and Debian 13 (GnuPG 2.4.7).
- Not tested end to end: a Debian template.
- The proof page has every log, the scripts and the package build: PROOF_URL

## Decisive lines (one plain fold below the testing fold may quote these)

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

## References

- `Fixes QubesOS/qubes-issues#11366` (the last line of your text)
