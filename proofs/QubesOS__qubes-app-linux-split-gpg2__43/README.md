# QubesOS/qubes-app-linux-split-gpg2#43: enforce OpenPGP key usage on SIGKEY/SETKEY

PR head tested: `e1983c03`, built as `split-gpg2-1.1.17-1.fc44.l3pr43`. Stock: a build of `main` `c72f19ce` (`split-gpg2-1.1.17-1.fc44.l3base`). See `BUILD.md`. The installed `splitgpg2/__init__.py` hashes are in the log (`ea28a91d...` stock, `c7696ab6...` PR).

Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, Fedora 44 qubes, GnuPG 2.4.9 (`gnupg2-2.4.9-16.fc44`). Date: 2026-12-12.

KSM: off (dom0 `/sys/kernel/mm/ksm/run` = 0 during the runs; Xen does not merge guest pages).

## Setup

Script `t43.sh` (with `sg2_vault_setup.sh` and `sg2_probe.py`), raw output `run.log`.

- Two server qubes, `e2e-l3-gvs` (stock) and `e2e-l3-gvp` (PR), each with a new key: RSA 2048 `[C]` primary, `[S]` subkey, `[E]` subkey. Config: `pkdecrypt_autoaccept = yes`, `pksign_autoaccept = no`.
- `zenity` and `notify-send` in the servers are small scripts in `/usr/local/bin` that log each prompt and answer from a file, so no dialog appears on the shared screen. Nothing in the package was changed.
- One client qube `e2e-l3-gc` with the `split-gpg2-client` service. dom0 policy: `qubes.Gpg2 * @tag:e2e-l3 @tag:e2e-l3 allow`.
- `sg2_probe.py` runs in the client and speaks Assuan to `qrexec-client-vm <server> qubes.Gpg2`, the same path `gpg` uses through the client socket. It sends a PKCS#1 v1.5 SHA-256 encoding of a message nobody approved as PKDECRYPT ciphertext and checks `pow(result, e, n)` with the `[S]` subkey's public key (exported with `gpg --export-ssh-key <fpr>!`).

## Result

| Request from the client qube | Stock | PR |
|---|---|---|
| A: `SETKEY <[S]>`, `PKDECRYPT` | returns 257 bytes that are a valid RSA signature by the `[S]` subkey; the server logged only `PKDECRYPT automatically allowed`, no PKSIGN prompt | `ERR 67108989 Wrong key usage` at SETKEY |
| B: `SETKEY <[E]>`, `SIGKEY <[S]>`, `PKDECRYPT` | valid `[S]` signature again, no prompt | `ERR 67108918 Unusable secret key` at PKDECRYPT |
| C: `SIGKEY <[E]>`, `SETHASH`, `PKSIGN` (prompt answered yes) | signed with the `[E]` subkey | `ERR 67108989 Wrong key usage` at SIGKEY, no prompt shown |

Normal use with real `gpg` in the client through `split-gpg2-client`, same on both servers:

| Check | Stock | PR |
|---|---|---|
| decrypt a message encrypted to the key | `hello-l3` | `hello-l3` |
| decrypt with `--throw-keyids` (`--try-all-secrets`) | `hello-l3` | `hello-l3` |
| `--detach-sign`, prompt denied | exit 2 | exit 2 |
| `--detach-sign`, prompt approved; `gpg --verify` | exit 0, Good signature | exit 0, Good signature |

`run1-sethash-bug.log` is an earlier run of the same script where the probe sent a malformed `SETHASH` (a probe bug, fixed by using the algorithm number `8`); its results for A and B are the same as above.

Not covered: Ed25519/ECDSA keys, `#` stub keys, and expired `[E]` subkeys were not tested live (the PR's unit tests cover them).

<!-- models: QubesOS/qubes-issues#11366 -->
## Models used for each step of QubesOS/qubes-issues#11366

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | Claude Opus 5.5 |
| text | Claude Opus 5.5 (body written by prose_writer.py, which reported model=claude-opus-5-5; facts list and restorations by this lane on Claude Opus 5.5); cut-only council rounds and reader test by GPT 6.3 Astra; earlier body text, replaced by this one: see RESUBMIT-ATTRIB/attribution.json |
| title round | GPT 6.3 Astra (cut-only round 2 on title and body, reader test) |
| holdfix plan and restorations | Claude Opus 5.5 (this lane); plan critique by GPT 6.3 Astra |
<!-- /models: QubesOS/qubes-issues#11366 -->
