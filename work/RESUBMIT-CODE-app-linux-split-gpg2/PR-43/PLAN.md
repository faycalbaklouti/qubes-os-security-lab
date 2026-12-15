# PLAN: revision of QubesOS/qubes-app-linux-split-gpg2#43

Problem. split-gpg2 forwards PKDECRYPT and PKSIGN for any key the client selected, so a client qube can run PKDECRYPT, which `pkdecrypt_autoaccept` may allow without a prompt, on an RSA signing key and get a valid signature that the PKSIGN prompt would have asked about (QubesOS/qubes-issues#11366, shown on Qubes OS 4.3.2 on 12 Dec). PR #43 fixes it with 93 added code lines and a 310-line test module outside the existing fixtures; the revision should fix the same thing in the code that owns the state, with a test in `TC_Server`.

Facts the options rest on (sources in COUNCIL-CONTEXT.md):
- gpg-agent keeps one selected key per connection. SIGKEY and SETKEY both run `cmd_sigkey()`, RESET clears it, nothing else writes it, and PKSIGN and PKDECRYPT both use it (GnuPG 2.2 and 2.4 `agent/command.c`).
- `cmd_sigkey()` fails only for a malformed keygrip, which `verify_keygrip_arguments()` already rejects.
- GnuPG 2.4 tries every secret key with a matching algorithm for a hidden recipient, whatever its usage flags, and goes on after an error. Measured on `main` with gpg 2.4.4: `--throw-keyids` to an RSA key with a [SC] primary and an [E] subkey sends `SETKEY <primary>` and `PKDECRYPT` first, then the subkey.
- In split-gpg2, `setkeydesc()` is the one function that maps the selected keygrip to its `KeyInfo`/`SubKeyInfo`, for SIGKEY and SETKEY alike; `BaseKeyInfo.capabilities` already holds field 12 of `gpg --with-colons` (lowercase letters: the key's own usage).
- Letters measured with gpg 2.4.4 (`--quick-add-key` with each usage): `sign` gives `s`, `encr` `e`, `auth` `a`, `renc` `r`, a primary made with `cert` prints `c` plus uppercase letters for the whole key (`cESCA`); `time` and `group` print no letter. `r` is restricted encryption, the flag of an ADSK: gpg decrypts with it and logs "Note: ADSK key has been used for decryption" (`g10/pubkey-enc.c` 2.4).

## Options

A. Keep PR #43 as it is. It works (proven live on 12 Dec), but it adds a second copy of the keygrip lookup (`_lookup_key()` beside `setkeydesc()`), `is_stub` parsing, `last_command_ok` tracking in the agent I/O path, two flags reset in three places, three error codes, and a test module with its own stub writer, `TestCase`, event loop and socket server. Test ratio 3.3 over 120 lines: FAIL under C4.3.

B. Shrink the PR's design: refuse SIGKEY/SETKEY for a key without the needed flag (error reply), and keep per-command state so `SETKEY <E>; SIGKEY <S>; PKDECRYPT` (shared slot) is refused too. About 35 lines: a flag pair or a "selected by" value, cleared on RESET, set only after the agent's OK.

C. Remember the selected key's own capability letters in `setkeydesc()`, and check them in `command_PKDECRYPT()` (needs `e` or `r`) and `command_PKSIGN()` (needs `s`, `c` or `a`) before `request_timer()`. A refusal answers `ERR <GPG_ERR_WRONG_KEY_USAGE> Wrong key usage` with `fake_respond()` and keeps the connection. About 20 lines: one `GPGErrorCode` constant, one attribute, one assignment, one small helper, one call in each command.
   C'. As C, but refuse by raising `Filtered` (the module's usual answer, which closes the connection).

## Trade-offs

- B refuses earlier, so the agent never sees a PKDECRYPT for a wrong key; C lets the selection succeed and refuses the operation. Both stop the bug. C has a single piece of state; the shared slot needs no special case, because the last selection overwrites the remembered letters whichever command made it; RESET needs no code, since the agent then refuses both operations itself.
- C' would be the smallest change, but it breaks hidden-recipient decryption on GnuPG 2.4 for RSA keys (gpg tries the [SC] primary first). An error reply is needed, as `command_SCD()` already does "so that the search for a default key doesn't fail".
- Keys missing from the vault's keyring reach `setkeydesc()` only with `allow_keygen` (otherwise it raises `Filtered`). C keeps them unrestricted, as on `main`; the PR restricted them by the selecting command, which a client generating its own keys can choose anyway.
- PR #43 allows PKDECRYPT only for `e`, so a restricted-encryption (ADSK) key in the vault could no longer decrypt; C accepts `r` too.
- A key whose own flags allow both signing and encryption stays usable both ways in every option. GnuPG doesn't create such keys by default; the PR text states it as a limit.

## Maintainers' preference (evidence)

- Tests: a `TC_Server` unit test in `splitgpg2/test_server.py`, named `test_NNN_what`, that drives the real server against a temporary gpg home (repository guide, section 3); a test must exercise the change (marmarek on #13: "This test doesn't really cover changes in the load_config_files() function").
- Readability over cases that never happen (marmarek on #2: "at the cost of readability for all the 99.99999% other cases"): no stub, OK-tracking or RESET machinery for states the agent already refuses.
- Validation as strict as needed, not more (#2); reuse `fake_respond()` and `GPGErrorCode` as `command_SCD()` and `command_AGENT_ID()` do.
- Comments only for non-obvious protocol facts (ben-grande on #33): one comment on the shared key slot, one on lowercase letters, one on why the refusal doesn't close the connection.
- Style: no black, single quotes, 100 columns; one commit; subject capitalised without a prefix and at most 60 characters (guide: median 41, p90 58); body says why; last line `Fixes QubesOS/qubes-issues#11366`.

## Choice

C. It puts the decision where the key is used, reuses the existing lookup and reply helpers, and is the smallest change that keeps GnuPG 2.4 hidden-recipient decryption working.

## Tests and proof

- `TC_Server.test_015_key_usage`: RSA [SC] primary plus [E] subkey from `generate_key(..., client=False)`. Over raw Assuan: `SETKEY <primary>; PKDECRYPT`, then `SETKEY <E>; SIGKEY <primary>; PKDECRYPT`, then `SIGKEY <E>; SETHASH; PKSIGN` each get `Wrong key usage`, later commands still answer, and the prompt hook is never called. Then real gpg decrypts a `--throw-keyids` message and the prompt hook runs once. Three arms: fails on `main`, passes with the change, fails with the change reverted.
- CI as `.gitlab-ci.yml` runs it: `./run-tests.sh --coverage`, `pylint splitgpg2`, `mypy --strict splitgpg2`.
- End to end on Qubes OS 4.3.2, Fedora 44 qubes: RPMs of `main` and of the revision; the raw probe (the three sequences) and normal use (decrypt, `--throw-keyids` decrypt, signing denied and approved) over real qrexec; stock, revision, and stock again after reverting.
