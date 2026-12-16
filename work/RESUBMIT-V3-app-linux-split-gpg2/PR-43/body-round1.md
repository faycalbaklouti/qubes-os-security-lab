A client qube that the qrexec policy allows to call `qubes.Gpg2`, for example a compromised mail qube, controls every Assuan command the vault's split-gpg2 server receives. With that, it can get signatures from the vault's RSA signing key without the signing prompt. On Qubes OS 4.3.2 with split-gpg2 1.1.16, I got a valid signature by the vault's signing subkey over a message nobody approved for signing. The vault logged only "command PKDECRYPT automatically allowed".

The client selects the signing key and sends the PKCS#1 v1.5 encoding of a digest to PKDECRYPT as the ciphertext. The raw RSA result is the signature. With `pkdecrypt_autoaccept` set to `yes` or a time window, no prompt is shown. With the default setting, the vault user sees a decryption prompt, and approving it gives the client a signature.

split-gpg2 now remembers the usage flags of the key that SIGKEY or SETKEY selected, and forgets them on RESET. Both commands have to be tracked because gpg-agent keeps one selected key for both. PKDECRYPT is refused for a key without `e` or `r`. The `r` flag is restricted encryption, which ADSKs use. PKSIGN is refused for a key without `s`, `c` or `a`. The refusal comes before any prompt and keeps the connection open. That matters for messages to a hidden recipient, because gpg 2.4 tries the RSA signing key first and goes on to the next key after an error.

A key whose own flags allow both signing and encryption can still be used both ways, but GnuPG doesn't create such keys by default. The note in the example configuration now names this case.

<details><summary><strong>Testing and verification</strong></summary>

I tested end to end on Qubes OS 4.3.2 on bare metal, with Fedora 44 qubes and GnuPG 2.4.9 over real qrexec, with `pkdecrypt_autoaccept = yes` and `pksign_autoaccept = no`. With the official 1.1.16 package, PKDECRYPT with the signing subkey selected returned a valid signature by that subkey, and PKSIGN signed with the encryption subkey. With a package built from this branch, these requests got `ERR 67108989 Wrong key usage` and no prompt was shown. Normal use worked the same with both packages: normal and `--throw-keyids` messages decrypted for RSA and ed25519/cv25519 keys, and RSA signing was denied and approved at the prompt. The new unit test fails on `main` and passes with the fix, but I didn't test a Debian template end to end; all logs are at PROOF_URL.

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
