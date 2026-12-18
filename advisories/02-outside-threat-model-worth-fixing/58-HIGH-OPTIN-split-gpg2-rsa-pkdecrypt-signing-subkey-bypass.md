# Opt-in split-gpg2: a client qube can get RSA signatures without the signing prompt, by asking the signing subkey to decrypt

A compromised client qube can get valid OpenPGP signatures from a split-gpg2 vault without the signing prompt, when the vault holds an RSA signing subkey. It asks the vault to decrypt with the signing subkey, which for RSA gives the same bytes as signing. Ed25519 signing keys, the GnuPG 2.4 default, are not affected. If you use split-gpg2 with RSA keys, set `pkdecrypt_autoaccept = no` until the fix is installed, and check which key a decryption prompt names before you approve it.

This is a security bug for users of split-gpg2 with RSA signing keys. The attacker is a compromised client qube that may talk to the vault over `qubes.Gpg2`, and it controls the Assuan commands it sends (`SETKEY` and `PKDECRYPT`). It gets past the signing confirmation of the vault qube, which the user keeps on with `pksign_autoaccept = no`. It needs the opt-in package, an RSA signing subkey, and either `pkdecrypt_autoaccept` enabled or a user who approves a decryption prompt. That prompt asks to decrypt, not to sign. It was shown live across two Qubes OS 4.3.2 qubes over real qrexec: the client got a signature that `gpg --verify` accepts, with no prompt. The same class of bug and the same trust boundary appear in [QSB-084](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-084-2022.txt) and [QSB-124](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-124-2026.txt). This report belongs here because split-gpg2 is opt-in and the tracker's bulletin folder covers only default or very common installations. The Qubes security team received the report on 10 December 2026.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale for users of the opt-in split-gpg2 with RSA keys. The file name keeps HIGH ([Corrections](#corrections)). |
| Affected | `qubes-app-linux-split-gpg2` up to `main` at `c72f19ce425e` (`v1.1.9`) |
| Shown by | Live across two Qubes OS 4.3.2 qubes over real qrexec, with GnuPG 2.4.9 ([Trace 56][t56]) |
| Fix | [`qubes-app-linux-split-gpg2#43`][pr43], also in this repository as [`01-...-key-usage-main.diff`][diff] |
| Upstream | Issue [#11366][i11366] (`P: default`) and pull request [`#43`][pr43], both open with no review. Report to `security@qubes-os.org` on 10 December 2026, no reply yet. |
| Workaround | `pkdecrypt_autoaccept = no` in the vault |

## Am I affected?

Run this inside your split-gpg2 vault qube. It only reads:

```sh
gpg --list-secret-keys --with-colons | awk -F: '($1=="sec"||$1=="ssb") && ($3==1||$4==1) && $12 ~ /s/ {print "RSA signing key present:", $5, "caps="$12}'
grep -rn "autoaccept" /etc/qubes-split-gpg2/ ~/.config/qubes-split-gpg2/ 2>/dev/null
```

You are affected if you use split-gpg2 with an RSA signing key (`algo 1`). The risk is highest if `pkdecrypt_autoaccept` is enabled while `pksign_autoaccept` is `no` or timed. Ed25519 signing keys aren't affected, because `libgcrypt` rejects `PKDECRYPT` on Ed25519 keys. P-256 ECDSA `[S]` keys return an ECDH point-multiplication value, not an ECDSA signature.

## Workaround

Until [`qubes-app-linux-split-gpg2#43`][pr43] is installed, set `pkdecrypt_autoaccept = no` in the `qubes-split-gpg2.conf` of your vault qube. Before you approve a decryption request, check the keygrip or subkey fingerprint that the split-gpg2 notification shows. Or apply [`01-qubes-app-linux-split-gpg2-11366-key-usage-main.diff`][diff].

## What goes wrong

`GpgServer.update_keygrip_map()` runs `gpg --list-secret-keys --with-colons --with-keygrip` and stores the capabilities field of each key (`s`, `c`, `a`, `e`) in `BaseKeyInfo.capabilities`. But none of the key-selection, signing or decryption commands (`command_SIGKEY`, `command_SETKEY`, `command_PKSIGN`, `command_PKDECRYPT`) checked those flags.

`gpg-agent` stores raw key files in `private-keys-v1.d` without OpenPGP usage metadata. So it runs `PKDECRYPT` on an RSA `[S]` subkey as raw RSA modular exponentiation (`c^d mod N`), which for an EMSA-PKCS1-v1_5 block is byte-identical to `PKSIGN`. Also, `gpg-agent` uses a single active key slot for both `SIGKEY` and `SETKEY`, so every key selection must reset both the signing and the decryption permission from the newly selected key.

## How it was shown

[Trace 56][t56] ran end to end across two Qubes OS 4.3.2 qubes over real `qrexec` (`qubes.Gpg2`, GnuPG 2.4.9), with `pksign_autoaccept = no` and `pkdecrypt_autoaccept = yes`. Unpatched split-gpg2 blocked `gpg --detach-sign` (`rc=2`), yet allowed `SETKEY <RSA-S-grip> -> PKDECRYPT` with no prompt. It returned raw RSA output that `gpg --verify` accepted as a valid OpenPGP signature (`Good signature`, `rc=0`).

The patched split-gpg2 (`58cda62`) rejected `SETKEY <S>`, `SIGKEY <E>`, `SETKEY <C_stub>`, and the single-slot sequence `SETKEY <E> -> SIGKEY <S> -> PKDECRYPT` with an Assuan `ERR` (`Wrong key usage` or `Unusable secret key`). It kept decryption with `--throw-keyids` on `[E]` keys and approved signing with `[S]` keys working. The patch passes its tests: `33` passed and `1` skipped, `mypy --strict` with `0` issues, and `pylint` at `10.00/10`.

## Fix and upstream

The fix is the PGP-signed pull request [`qubes-app-linux-split-gpg2#43`][pr43] for issue [#11366][i11366]. The Qubes maintainers labelled the issue `P: default`, and both the issue and the pull request carry this audit's title tag `[sec:mid]`. Neither had a review on 17 December 2026. The report went to `security@qubes-os.org` on 10 December 2026, and the team hadn't replied by then.

## Corrections

Until 12 December 2026 this page rated the bug HIGH. It is MEDIUM now, in line with the `P: default` label of the maintainers, the `[sec:mid]` tags, and the preconditions above: the opt-in package, an RSA signing subkey, and either `pkdecrypt_autoaccept` or a user who approves a decryption prompt. The file name keeps `HIGH` because upstream posts link to it.

<details>
<summary>Review records</summary>

The planned review by `claude-fable-5-2` hit an API refusal, so the two reviews ran on `gemini-4-carbon` and `claude-opus-5-5`.

</details>

[t56]: ../../traces/56-live-qrexec-11366-split-gpg2-rsa-signing-subkey-pkdecrypt.txt
[pr43]: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43
[i11366]: https://github.com/QubesOS/qubes-issues/issues/11366
[diff]: ../../patches/verified/full-tcb-20261210/01-qubes-app-linux-split-gpg2-11366-key-usage-main.diff

Models used: review by Gemini 4 Carbon and Claude Opus 5.5, a review by Claude Fable 5.2 refused, finding, patch and live test not recorded, text by Claude Opus 5.5.
