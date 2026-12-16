### Qubes OS release

R4.3 (split-gpg2 `main` at `c72f19ce`)

### Brief summary

A compromised client qube allowed by policy to use split-gpg2 can get signatures from the RSA signing subkey in another qube, the vault, without signing confirmation. With `pkdecrypt_autoaccept = yes` no prompt appears. Otherwise a decryption prompt appears. Reproduced on bare-metal Qubes OS 4.3.2: a decryption request with the signing subkey returned a valid signature over a message nobody approved. The vault only logged "command PKDECRYPT automatically allowed".

### Steps to reproduce

1. In the vault, create an RSA key with signing (`[S]`) and encryption (`[E]`) subkeys. Set `pkdecrypt_autoaccept = yes` and `pksign_autoaccept = no` in the split-gpg2 config.
2. In a client qube with the `split-gpg2-client` service, run [`sg2_probe.py`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-app-linux-split-gpg2__43/sg2_probe.py). It sends `SETKEY <keygrip of the [S] subkey>`, then `PKDECRYPT` with a PKCS#1 v1.5 SHA-256 encoding of a message as the ciphertext.
3. The probe verifies the signature with `pow(result, e, n)` using the `[S]` public key.

### Expected behavior

split-gpg2 refuses `SETKEY`/`PKDECRYPT` for a key that can't encrypt and `SIGKEY`/`PKSIGN` for a key that can't sign, before it asks the user or calls `gpg-agent`.

### Actual behavior

`PKDECRYPT` returns a valid RSA signature by the `[S]` subkey without a signing prompt.

### Additional information

In the same run, `SIGKEY` followed by `PKSIGN` signed with the encryption subkey after prompt approval.

split-gpg2 reads usage flags from `gpg --with-colons` but never checks them at key selection. `gpg-agent` doesn't know the OpenPGP usage flags, so it can't refuse either: https://github.com/QubesOS/qubes-app-linux-split-gpg2/blob/c72f19ce425e16f5120322422c52ad1568ffcbb2/splitgpg2/__init__.py#L811-L819

Until fixed, keep `pkdecrypt_autoaccept` off and deny unexpected decryption requests.

The fix is in QubesOS/qubes-app-linux-split-gpg2#43.

<details><summary>Stock split-gpg2 vault, raw Assuan probe from the client qube</summary>

```
== A: SETKEY <[S] signing subkey> then PKDECRYPT (signing via the decrypt path)
  > SETKEY 91149B6F522B0013F1057ADC237786DD228E2B5B
  < OK
  > PKDECRYPT
  < S INQUIRE_MAXLEN 4096 | INQUIRE CIPHERTEXT
  > D <ciphertext> END
RESULT A: PKDECRYPT returned 257 bytes; pow(result, e, n) == PKCS#1 v1.5 SHA-256 encoding of an unapproved message: True -> valid RSA signature by the [S] subkey without a PKSIGN prompt
server prompt log:
  [notify-send] split-gpg2: command PKDECRYPT automatically allowed
```

</details>

The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-app-linux-split-gpg2__43/README.md) has the full log, the other two cases and the run with the fix.

Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
