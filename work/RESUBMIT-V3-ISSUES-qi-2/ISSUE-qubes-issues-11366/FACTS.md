# FACTS: QubesOS/qubes-issues#11366 (issue body rewrite, kind sec:mid, template Bug report)

- Title (set separately, for context only): split-gpg2 lets a client qube sign with the signing subkey without the signing prompt [sec:mid]
- What the user sees: a client qube gets a valid signature from the vault's signing subkey while the user is never asked to approve a signature; the vault only logs, or asks about, a decryption.
- Security grounds, attacker: a compromised client qube that the policy lets use split-gpg2 (`qubes.Gpg2`) on the vault qube; it controls the Assuan commands it sends.
- Security grounds, boundary: it gets signatures made with the private key held in the vault qube without the signing confirmation that split-gpg2 enforces in the vault.
- Security grounds, precondition: an RSA signing subkey in the vault; with `pkdecrypt_autoaccept = yes` and `pksign_autoaccept = no` no prompt appears at all, otherwise the user sees a decryption prompt instead of a signing prompt.
- Security grounds, shown: on bare-metal Qubes OS 4.3.2 with GnuPG 2.4.9, `SETKEY` with the signing subkey's keygrip followed by `PKDECRYPT` returned 257 bytes that are a valid RSA signature by that subkey over a message nobody approved; the vault logged only "command PKDECRYPT automatically allowed".
- Also shown, same run: `SIGKEY` with the encryption subkey followed by `PKSIGN` (prompt approved) signed with the encryption subkey.
- Who hits it and when: users of split-gpg2 with an RSA key whose vault auto-accepts decryption, or who approve a decryption prompt they expect.
- Steps (1): In a vault qube, create an RSA key with a signing (`[S]`) subkey and an encryption (`[E]`) subkey, and set `pkdecrypt_autoaccept = yes` and `pksign_autoaccept = no` in the split-gpg2 config.
- Steps (2): In a client qube with the `split-gpg2-client` service, run the probe from the proof page; it sends `SETKEY <keygrip of the [S] subkey>` and `PKDECRYPT` with a PKCS#1 v1.5 SHA-256 encoding of a message as the ciphertext: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cc5270ef7a6f99666c54e84cf9bf13555341dbfc/proofs/QubesOS__qubes-app-linux-split-gpg2__43/sg2_probe.py
- Steps (3): Check the returned value with the `[S]` subkey's public key (the probe does it with `pow(result, e, n)`).
- Expected (observation to state): split-gpg2 refuses `SETKEY` and `PKDECRYPT` for a key that can't encrypt, and `SIGKEY` and `PKSIGN` for a key that can't sign, before it asks the user or calls `gpg-agent`.
- Actual (observation): `PKDECRYPT` returns a valid RSA signature by the `[S]` subkey, with no signing prompt.
- Cause pointer (one permalink): split-gpg2 reads each key's usage flags from `gpg --with-colons` but never checks them when a client selects a key; `gpg-agent` itself doesn't know the OpenPGP usage flags: https://github.com/QubesOS/qubes-app-linux-split-gpg2/blob/c72f19ce425e16f5120322422c52ad1568ffcbb2/splitgpg2/__init__.py#L811-L819
- Workaround: keep `pkdecrypt_autoaccept` off, so the request at least shows a decryption prompt, and deny decryption requests you didn't expect.
- Affected releases: Qubes OS 4.3, split-gpg2 `main` at `c72f19ce`.
- Our open PR with the fix: QubesOS/qubes-app-linux-split-gpg2#43 (it carries the explanation and the before and after runs).
- Proof page (published): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cc5270ef7a6f99666c54e84cf9bf13555341dbfc/proofs/QubesOS__qubes-app-linux-split-gpg2__43/README.md
- Fold (one, the observed stock run; decisive lines, copy exactly; summary line "Stock split-gpg2 vault, raw Assuan probe from the client qube"):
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
- Below the fold, one line: the full log, the other two cases and the run with the PR are on the proof page.
- Last line of the body, exactly: Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
