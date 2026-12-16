A client qube allowed by qrexec policy to call `qubes.Gpg2` controls every Assuan command the vault's split-gpg2 server receives. It can get signatures from the vault's RSA signing key without the signing prompt. The vault's signing subkey produced a valid signature over a message nobody approved for signing. The vault logged only "command PKDECRYPT automatically allowed".

The client selects the signing key and sends the PKCS#1 v1.5 encoding of a digest to PKDECRYPT as the ciphertext. The raw RSA result is the signature. With `pkdecrypt_autoaccept` set to `yes` or a time window, no prompt is shown. By default, approving the vault's decryption prompt gives the client a signature.

SIGKEY and SETKEY select the same key slot in gpg-agent. split-gpg2 now tracks the selected key's usage flags until RESET. PKDECRYPT requires `e` or `r` (restricted encryption, used by ADSKs). PKSIGN requires `s`, `c` or `a`. Refusals precede any prompt and keep the connection open. For hidden recipients, gpg 2.4 tries the RSA signing key first and needs the connection to try the next key after an error.

The example configuration now notes that keys flagged for both signing and encryption still allow both operations. GnuPG doesn't create such keys by default.

[collapsed: Testing and verification]

[collapsed: Log excerpt]

Fixes QubesOS/qubes-issues#11366

Written with AI assistance: AI models found the bug, wrote the fix, the tests and this text, and ran the tests on Qubes OS 4.3.2 and in containers, with nothing checked by hand.
