# QubesOS/qubes-app-linux-split-gpg2#43

Enforce OpenPGP key usage flags on SIGKEY/PKSIGN and SETKEY/PKDECRYPT [sec:mid]

Decision: left as is.

First sentence gives the precondition (RSA keys, pkdecrypt_autoaccept = yes, pksign_autoaccept = no), the attacker (a client qube) and what it gets (a valid signature from the signing subkey without any PKSIGN prompt).
