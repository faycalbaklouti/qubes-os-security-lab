# qubes-app-linux-split-gpg2#43: with the PR, a decryption request no longer returns a signature

A client qube got a valid signature from the vault's RSA signing subkey by sending the request as a decryption. The vault showed no signing prompt and logged only `PKDECRYPT automatically allowed`. With the pull request, the vault refuses this request and two related ones, and decryption and signing with real `gpg` work as before. Both builds ran on Qubes OS 4.3.2 on physical hardware on 12 December 2026. The full console log is [`run.log`](run.log).

The attacker is a client qube that the qrexec policy lets call `qubes.Gpg2` on the vault, for example a compromised mail qube. It controls every request that the vault's split-gpg2 server receives. With an RSA key, a "decryption" of a PKCS#1 v1.5 encoded digest is a signature. The precondition is an RSA signing subkey in the vault and `pkdecrypt_autoaccept = yes`, as in this test. Without that setting the vault user sees a decryption prompt instead ([QubesOS/qubes-issues#11366](https://github.com/QubesOS/qubes-issues/issues/11366)).

Pull request: [QubesOS/qubes-app-linux-split-gpg2#43](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43). The tested head was `e1983c03` (12 December). The pull request was revised after this run, and its description now links the [record of the revised branch](../QubesOS__qubes-app-linux-split-gpg2__43-revision/README.md).

## Result

The client qube sent each request to both servers, `main` and the PR.

### A: `SETKEY <[S]>`, `PKDECRYPT`

| Build | What the vault did |
|---|---|
| Stock | Returned 257 bytes that are a valid RSA signature by the `[S]` subkey. The server logged only `PKDECRYPT automatically allowed`, and no PKSIGN prompt appeared. |
| PR | Refused at `SETKEY` with `ERR 67108989 Wrong key usage`. |

### B: `SETKEY <[E]>`, `SIGKEY <[S]>`, `PKDECRYPT`

| Build | What the vault did |
|---|---|
| Stock | Returned a valid `[S]` signature again, with no prompt. |
| PR | Refused at `PKDECRYPT` with `ERR 67108918 Unusable secret key`. |

### C: `SIGKEY <[E]>`, `SETHASH`, `PKSIGN` (prompt answered yes)

| Build | What the vault did |
|---|---|
| Stock | Signed with the `[E]` subkey. |
| PR | Refused at `SIGKEY` with `ERR 67108989 Wrong key usage`. No prompt was shown. |

### Normal use

Real `gpg` in the client qube, through `split-gpg2-client`, gave the same results with both servers:

| Check | Result with both builds |
|---|---|
| decrypt a message encrypted to the key | `hello-l3` |
| decrypt with `--throw-keyids` (`--try-all-secrets`) | `hello-l3` |
| `--detach-sign`, prompt denied | exit 2 |
| `--detach-sign`, prompt approved; `gpg --verify` | exit 0, Good signature |

## How it was run

The dom0 script [`t43.sh`](t43.sh) ran the test, and its output is [`run.log`](run.log).

- Two server qubes, one with each build. Each got a new RSA 2048 key with a `[C]` primary key and two subkeys. The `[S]` subkey signs, and the `[E]` subkey encrypts.
- Both servers have `pkdecrypt_autoaccept = yes` and `pksign_autoaccept = no` in their config.
- In the servers, small scripts stand in for `zenity` and `notify-send`. They sit in `/usr/local/bin`, log each prompt and take the answer from a file, so no dialog appeared on the shared screen. Nothing in the package was changed.
- One client qube with the `split-gpg2-client` service. The dom0 policy is `qubes.Gpg2 * @tag:e2e-l3 @tag:e2e-l3 allow`.
- The probe runs in the client and speaks Assuan to `qrexec-client-vm <server> qubes.Gpg2`. That is the path `gpg` uses through the client socket.
- The probe sends the PKCS#1 v1.5 SHA-256 encoding of a message that nobody approved, as `PKDECRYPT` ciphertext. Then it checks `pow(result, e, n)` with the public key of the `[S]` subkey. That key was exported with `gpg --export-ssh-key <fpr>!`.

## Environment

- Qubes OS 4.3.2 on physical hardware, Xen 4.19.6, Fedora 44 qubes, GnuPG 2.4.9 (`gnupg2-2.4.9-16.fc44`), on 2026-12-12.
- The PR build is head `e1983c03`, packaged as `split-gpg2-1.1.17-1.fc44.l3pr43`.
- The stock build is commit `c72f19ce` of main, packaged as `split-gpg2-1.1.17-1.fc44.l3base`.
- The log records the hash of the installed `splitgpg2/__init__.py` for each build. The hashes begin with `ea28a91d...` for stock and `c7696ab6...` for the PR.
- KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0 during the runs), and Xen does not merge guest pages. Nothing in this test depends on timing or memory accounting.

## Not covered

Ed25519 and ECDSA keys, `#` stub keys and expired `[E]` subkeys were not tested live. The PR's unit tests cover them.

## Files

[`run1-sethash-bug.log`](run1-sethash-bug.log) is an earlier run of the same script. There the probe sent a malformed `SETHASH`, a bug in the probe that the algorithm number `8` fixed. Its results for A and B are the same as above.

| File | What it holds |
|---|---|
| [`run.log`](run.log) | the runs on this page |
| [`run1-sethash-bug.log`](run1-sethash-bug.log) | the earlier run |
| [`t43.sh`](t43.sh) | the dom0 test script |
| [`sg2_vault_setup.sh`](sg2_vault_setup.sh) | the server setup |
| [`sg2_probe.py`](sg2_probe.py) | the Assuan probe in the client qube |
| [`BUILD.md`](BUILD.md), [`build-method/`](build-method/) | how the two packages were built |
| [`rpms.sha256`](rpms.sha256) | the package hashes |
| [`ci.txt`](ci.txt) | the CI results of the PR head `e1983c03` |
| [`traces.md`](traces.md), [`traces/`](traces/) | the traces written for the PR description |
| [`tested-paragraph.md`](tested-paragraph.md) | the test summary written for the PR description |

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

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
