# QubesOS/qubes-issues#11366

split-gpg2: missing OpenPGP key-usage check allows signing with RSA [S] subkey via PKDECRYPT [sec:mid]

Decision: left as is.

First sentence names the attacker (a client qube) and what it bypasses (the signing prompt, getting a valid signature from an [S] subkey through PKDECRYPT); the precondition (pkdecrypt_autoaccept = yes with pksign_autoaccept = no, or a decryption prompt shown instead) and gpg --verify passing are in the second paragraph; the live two-qube run is in Additional information.
