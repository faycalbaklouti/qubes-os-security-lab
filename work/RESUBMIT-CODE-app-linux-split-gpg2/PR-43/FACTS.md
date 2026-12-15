# FACTS: QubesOS/qubes-app-linux-split-gpg2#43, revision

D1 fact list for the prose step (the Opus writer of the PR body). Placement after each line: V visible, F fold, P proof folder, X drop. Every fact below is backed by a file in the proof folder or the council record; don't add facts that aren't here.

Title (one-commit PR: commit subject plus the tag; the tag is unchanged from the issue and the current PR, `sec:mid`): `Enforce key usage flags for PKSIGN and PKDECRYPT [sec:mid]`

Branch `fix/enforce-openpgp-key-usage`, one commit `866c92cdc26574f14da8031939ba6b2561279905` on `main` `c72f19ce`, tree `e525fda9fa412d9e054802fbef78ab8e45fd8440` (until the shape round says otherwise).

## Symptom
- A client qube can get a valid signature from the vault's RSA signing subkey without the signing prompt, by sending the request as a decryption: `SETKEY <signing subkey>` then `PKDECRYPT` with a PKCS#1 v1.5 encoded digest as the "ciphertext". The raw RSA result is a signature. (V)
- The same works when the client selects the encryption subkey with SETKEY and then the signing subkey with SIGKEY, because gpg-agent keeps one selected key for both. (F)
- In the other direction, an encryption-only subkey signs through PKSIGN (after the signing prompt). (V, one clause)

## Security grounds (D4.1; first lines of the body)
- Attacker: a client qube that the qrexec policy allows to call `qubes.Gpg2` on the vault qube, for example a compromised mail qube. It controls every Assuan command split-gpg2 receives. (V)
- Boundary: the vault user's decision per operation type. split-gpg2's prompts (`pksign_autoaccept`, `pkdecrypt_autoaccept`) are what keeps the client from using the vault's keys without approval; the client gets a signature that the PKSIGN prompt would have asked about. (V)
- Precondition: an RSA signing key or subkey in the vault (GnuPG 2.2's default key type; GnuPG 2.4 defaults to ed25519/cv25519; the current PR body, from the 12 Dec run, says "Ed25519 is rejected by libgcrypt on `PKDECRYPT`, and P-256 ECDSA returns only an ECDH point", which this lane did not re-run) and `pkdecrypt_autoaccept` set to `yes` or to a time window, with an approved decryption inside it. With the defaults (`autoaccept = no`, a prompt for every request) the vault user sees a decryption prompt and approving it produces a signature. (V, short)
- Shown: on Qubes OS 4.3.2 with the official `split-gpg2-1.1.16` (server code identical to `main`), over real qrexec between two Fedora 44 qubes: the returned 256 bytes verify as a signature by the [S] subkey of a message that was never approved for signing; the vault's log shows only "command PKDECRYPT automatically allowed". (V, one sentence; trace in F)

## Cause
- split-gpg2 already parses each key's capability letters from `gpg --with-colons` (field 12, `BaseKeyInfo.capabilities`) but never checks them; gpg-agent's key files carry no OpenPGP usage flags, so the agent runs PKDECRYPT and PKSIGN with any key. (V, one sentence)

## The change
- `setkeydesc()`, which already looks up the key selected by SIGKEY or SETKEY, remembers that key's own capability letters. PKDECRYPT then runs only for a key with `e` or `r` (restricted encryption, the ADSK flag), PKSIGN only for a key with `s`, `c` or `a`; otherwise the server answers `ERR 67108989 Wrong key usage` before any prompt. (V)
- Keys missing from the server's keyring (only reachable with `allow_keygen`) stay unrestricted, as before. (F or X; V only if a reviewer would ask)
- The example configuration's note under `pkdecrypt_autoaccept` ("signing and decrypt requests may be indistinguishable for some key types") now names the one case that is left: an RSA key that may both sign and encrypt. (V, one clause, or X: the diff shows it)

## Why this design (only what a maintainer would ask)
- The refusal is an error reply that keeps the connection open, not `Filtered`: for a hidden recipient (`--throw-keyids`), gpg 2.4 tries every RSA secret key, the signing subkey included, and goes on after an error. Closing the connection would break that decryption. `command_SCD()` answers an error for the same reason. (V, one sentence)
- The check sits where the key is used, so the shared key slot (SIGKEY and SETKEY select the same key) needs no special case and RESET needs none either (the agent then has no key). (F)

## Verification
- Unit test `TC_Server.test_015_key_usage` in the existing fixture: over raw Assuan, `SETKEY <[SC] primary>; PKDECRYPT`, `SETKEY <[E]>; SIGKEY <[SC]>; PKDECRYPT` and `SIGKEY <[E]>; SETHASH; PKSIGN` each get `Wrong key usage`, the next command on the same connection still answers, and the prompt hook is never called. It fails on `main` (`b'S INQUIRE_MAXLEN 4096\n' != b'ERR 67108989 Wrong key usage\n'`), passes with the change and fails again with `__init__.py` reverted. (V: one clause; F: the three runs)
- `TC_Server.test_016_key_usage_restricted_encryption`: a restricted-encryption subkey (`renc`) is still allowed to decrypt (SETKEY and PKDECRYPT are forwarded, one prompt). It fails when `r` is removed from the allowed letters and skips with GnuPG 2.2, which can't create such keys. (F)
- CI commands: `python3 setup.py build`, then `ENABLE_SLOW_TESTS=1 ./run-tests.sh --coverage`: 29 tests OK (1 skipped) with GnuPG 2.4.4; 29 tests OK (2 skipped) with GnuPG 2.2.40 in Debian 12; `pylint splitgpg2` 10.00/10; `mypy --strict splitgpg2` clean. `main`: 27 tests OK (1 skipped). (F)
- End to end on Qubes OS 4.3.2 (Fedora 44 qubes, gnupg2 2.4.9, real qrexec), official 1.1.16 against the revision built as an RPM from this commit, then 1.1.16 reinstalled: the three probes give a valid signature / signed with [E] on stock and reverted, and `Wrong key usage` with the revision. (V: one sentence with the proof link; F: the three traces)
- Normal use is unchanged in all three arms: decrypting normal and `--throw-keyids` messages for an RSA key and for gpg's default ed25519/cv25519 key, signing denied at the prompt (exit 2) and signing approved (`Good signature`). With the revision the vault logged 4 automatically allowed decryptions for the four messages instead of 6: the attempts with the signing subkey during the hidden-recipient search are refused before the prompt. (V: "normal decryption and signing still work"; F: the rest)

## Limits
- A key whose own flags allow both signing and encryption (possible with "set your own capabilities") can still be used both ways. GnuPG doesn't create such keys by default. (V, one sentence)
- With GnuPG 2.2 clients, hidden-recipient decryption through split-gpg2 already fails on `main` (gpg 2.2 sends `SCD GETINFO version`, which split-gpg2 filters); unrelated to this change, tracked separately. (X in the PR; tracker note)
- Signing as an ed25519 key whose only signing key is the primary fails with "No secret key" in every arm: the server's keyring gets only secret subkeys by default (README, "Subkeys vs primary keys"). (X, or F as part of the normal-use trace)

## What changed against the PR head (for the reply-free revision; not a changelog in the body)
- 25 non-test code lines instead of 93 added and 14 deleted; two `TC_Server` tests of 55 lines instead of a 310-line new test module; one note in the example config; `git diff --shortstat main...`: 3 files changed, 82 insertions, 1 deletion, instead of 403 insertions and 14 deletions. Gone: the second keygrip lookup, stub tracking, OK tracking of agent replies, RESET handling, two flags, three error codes and the move of `ERR_USER_1`. (X in the body per D2.9: describe the branch as it is now; P and lane record)
- New against the PR head: `r` (restricted encryption) is accepted for PKDECRYPT; the PR head refused it. (X; covered by "The change")

## References
- `Fixes QubesOS/qubes-issues#11366` (V, trailer)
- Proof: PROOF_URL, the folder `proof-for-publish/QubesOS__qubes-app-linux-split-gpg2__43-revision/` (V link; the publisher replaces it)
- The 12 Dec proof of the PR head: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/cc5270ef7a6f99666c54e84cf9bf13555341dbfc/proofs/QubesOS__qubes-app-linux-split-gpg2__43 (X; superseded)
- `qubes-split-gpg2.conf.example` already warns: "Note that signing and decrypt requests may be indistinguishable for some key types." (F or X; useful if a maintainer asks why this is a bug)

## Follow-ups outside this PR
- qubes-issues#11366, Additional information, describes the old head ("With the PR (58cda62), `SETKEY` on the `[S]` subkey returns `ERR 67108989 Wrong key usage <GPG Agent>`"). With the revision SETKEY answers OK and the PKDECRYPT that follows is refused. That issue text needs its own issue-edit item, written by the prose lane.

## Models
- From the attribution record (lab host `RESUBMIT-ATTRIB/attribution.json`, entry for this PR): finding by Gemini 4 Carbon; the first patch, the 12 Dec verification and the first body by Claude Opus 5.5, the body's first revision by Gemini 4 Carbon. No pre-posting review of the first version is on record.
- This revision: patch, tests and commit message by Claude Opus 5.5 (the writer gate's choice while Claude Fable 5.2 access is constrained), written new from `main`, not edited from the first patch; the end-to-end and unit verification of 15 Dec by Claude Opus 5.5. One status turn in this lane ran on GPT 6.3 Astra (refusal fallback) and wrote nothing that ships. Reviews: the council rounds listed in SUMMARY.md, with the models from their SUMMARY.md files.
- Suggested line: `Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by <council models>, text by <prose model>.`
