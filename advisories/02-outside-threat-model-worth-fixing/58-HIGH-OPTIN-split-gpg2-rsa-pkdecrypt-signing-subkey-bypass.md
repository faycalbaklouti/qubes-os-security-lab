# Opt-in `qubes-app-linux-split-gpg2`: missing OpenPGP key-usage check lets a client qube obtain valid RSA signatures from a signing-only `[S]` subkey via `PKDECRYPT` without a `PKSIGN` prompt

> **Upstream (checked 12 December 2026):** `security@qubes-os.org` (10 Dec 2026).

If you use `qubes-app-linux-split-gpg2` with an RSA signing subkey (`[S]`) and enabled `pkdecrypt_autoaccept` while keeping `pksign_autoaccept = no`, a compromised client qube can obtain valid OpenPGP RSA signatures (`gpg --verify` passes) silently without any signing confirmation prompt by sending `SETKEY` + `PKDECRYPT` on the signing subkey (and even when `pkdecrypt_autoaccept` is disabled, the confirmation prompt asks to decrypt rather than sign).

| | |
|---|---|
| **Classification** | Outside this repository's default-install folder-`01` bar (`02-outside-threat-model-worth-fixing`; opt-in `split-gpg2` package with RSA `[S]` subkey, and `claude-fable-5-2` hit an API refusal so dual review ran on `gemini-4-carbon` + `claude-opus-5-5`), **MEDIUM for opt-in `split-gpg2` users with RSA keys** (Corrected 12 Dec: this file said HIGH. The Qubes maintainers labelled [#11366](https://github.com/QubesOS/qubes-issues/issues/11366) `P: default`, the issue and PR titles end in `[sec:mid]`, and the attack needs the opt-in package, an RSA signing subkey, and either `pkdecrypt_autoaccept` or a user who approves a decryption prompt. The file name keeps `HIGH` because upstream posts link it. same bug class and trust boundary as official **[QSB-084](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-084-2022.txt)** and **[QSB-124](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-124-2026.txt)**; transparently reported to `security@qubes-os.org` on 10 December 2026). |
| **Affected versions** | `qubes-app-linux-split-gpg2` up to current `main` (`c72f19ce425e`, `v1.1.9`). Ed25519 signing keys (the GnuPG 2.4 default) are **not** affected because `libgcrypt` rejects `PKDECRYPT` on Ed25519 keys; P-256 ECDSA `[S]` keys return an ECDH point-multiplication value rather than an ECDSA signature. |
| **How it was proven** | **End-to-end live across two Qubes OS 4.3.2 VMs over real `qrexec` (`qubes.Gpg2`, GnuPG 2.4.9) in [Trace 56](../../traces/56-live-qrexec-11366-split-gpg2-rsa-signing-subkey-pkdecrypt.txt):** with `pksign_autoaccept = no` and `pkdecrypt_autoaccept = yes`, unpatched `split-gpg2` blocked `gpg --detach-sign` (`rc=2`) yet allowed `SETKEY <RSA-S-grip> -> PKDECRYPT` with zero prompt, returning raw RSA output that `gpg --verify` verified as a valid OpenPGP signature (`Good signature`, `rc=0`). Patched `split-gpg2` (`58cda62`) rejected `SETKEY <S>`, `SIGKEY <E>`, `SETKEY <C_stub>`, and single-slot `SETKEY <E> -> SIGKEY <S> -> PKDECRYPT` with Assuan `ERR` (`Wrong key usage` / `Unusable secret key`) while preserving `--throw-keyids` `[E]` decryption and approved `[S]` signing. |
| **Verified fix & upstream PR** | [#11366](https://github.com/QubesOS/qubes-issues/issues/11366), PGP-signed PR [`qubes-app-linux-split-gpg2#43`](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43), [`01-qubes-app-linux-split-gpg2-11366-key-usage-main.diff`](../../patches/verified/full-tcb-20261210/01-qubes-app-linux-split-gpg2-11366-key-usage-main.diff) (`33` passed, `1` skipped, `mypy --strict` `0` issues, `pylint` `10.00/10`). |

## What goes wrong

`GpgServer.update_keygrip_map()` runs `gpg --list-secret-keys --with-colons --with-keygrip` and stores each key's capabilities field (`s`, `c`, `a`, `e`) in `BaseKeyInfo.capabilities`, yet `command_SIGKEY`, `command_SETKEY`, `command_PKSIGN`, and `command_PKDECRYPT` never checked those flags. Because `gpg-agent` stores raw key files in `private-keys-v1.d` without OpenPGP usage metadata, `gpg-agent` executes `PKDECRYPT` on an RSA `[S]` subkey as raw RSA modular exponentiation (`c^d mod N`), which for an EMSA-PKCS1-v1_5 block is byte-identical to `PKSIGN`. In addition, `gpg-agent` uses a single active key slot for both `SIGKEY` and `SETKEY`, so every key selection must reset both signing and decryption permission state from the newly selected key.

## Am I affected?

Run inside your `split-gpg2` vault qube (read-only):

```sh
gpg --list-secret-keys --with-colons | awk -F: '($1=="sec"||$1=="ssb") && ($3==1||$4==1) && $12 ~ /s/ {print "RSA signing key present:", $5, "caps="$12}'
grep -rn "autoaccept" /etc/qubes-split-gpg2/ ~/.config/qubes-split-gpg2/ 2>/dev/null
```

You are affected if you use `split-gpg2` with an RSA signing key (`algo 1`). Impact is highest if `pkdecrypt_autoaccept` is enabled while `pksign_autoaccept` is `no` or timed.

## Immediate workaround (until [`qubes-app-linux-split-gpg2#43`](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43) is installed)

Set `pkdecrypt_autoaccept = no` in your vault qube's `qubes-split-gpg2.conf` and verify the keygrip/subkey fingerprint shown in `split-gpg2` notifications before approving decryption requests, or apply [`01-qubes-app-linux-split-gpg2-11366-key-usage-main.diff`](../../patches/verified/full-tcb-20261210/01-qubes-app-linux-split-gpg2-11366-key-usage-main.diff).
