A client qube allowed by qrexec policy to call `qubes.Gpg2`, for example a compromised mail qube, controls every Assuan command the vault's split-gpg2 server receives. It can get signatures from the vault's RSA signing key without the signing prompt. On Qubes OS 4.3.2 with split-gpg2 1.1.16, the vault's signing subkey produced a valid signature over a message nobody approved for signing.

The client selects the signing key and sends the PKCS#1 v1.5 encoding of a digest to PKDECRYPT as the ciphertext. The raw RSA result is the signature. With `pkdecrypt_autoaccept` set to `yes` or a time window, no prompt is shown. By default, approving the vault's decryption prompt gives the client a signature.

SIGKEY and SETKEY select the same key slot in gpg-agent. split-gpg2 now tracks the selected key's usage flags until RESET. PKDECRYPT requires `e` or `r` (restricted encryption, used by ADSKs). PKSIGN requires `s`, `c` or `a`. Refusals precede any prompt and keep the connection open. For hidden recipients, gpg 2.4 tries the RSA signing key first and needs the connection to try the next key after an error.

The example configuration now notes that keys flagged for both signing and encryption still allow both operations.

<details><summary><strong>Testing and verification</strong></summary>

I tested end to end on Qubes OS 4.3.2 on bare metal, with Fedora 44 qubes and GnuPG 2.4.9 over real qrexec, with `pkdecrypt_autoaccept = yes` and `pksign_autoaccept = no`. With the official 1.1.16 package, PKDECRYPT returned a valid signature by the signing subkey, and PKSIGN signed with the encryption subkey. The package built from this branch returned `ERR 67108989 Wrong key usage` without a prompt for both requests. Both packages decrypted normal and `--throw-keyids` messages for RSA and ed25519/cv25519 keys and honored both denial and approval at the RSA signing prompt. The new unit test fails on `main` and passes with the fix, but I didn't test a Debian template end to end; all logs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/92943ad75c003518a35a496ffb53ff4a47a30490/proofs/QubesOS__qubes-app-linux-split-gpg2__43-revision/README.md.

</details>

<details><summary>Log excerpt</summary>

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

</details>

Fixes QubesOS/qubes-issues#11366

Written with AI assistance: AI models found the bug, wrote the fix, the tests and this text, and ran the tests on Qubes OS 4.3.2 and in containers, with nothing checked by hand.
