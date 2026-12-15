# PR 43: rewrite

PR: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43, head `e1983c03`, base `main` `c72f19ce` (unchanged on 15 Dec, `git ls-remote`). It has no review and no maintainer comment, only the codecov bot. Nobody asked for a change, so this is a revision under the 14 Dec rules and no reply is owed (no `reply.txt`).

Decided by: Claude Opus 5.5 (`anthropic/claude-opus-5-5`), the writer the gate chose while Fable 5.2 access is constrained (family.note, /srv/lanes/.fable.state).

## What stays from the PR

The finding and the behaviour the fix needs:

- PKDECRYPT runs only with a key whose own capability letters (lowercase, `gpg --with-colons` field 12) include `e`, or `r` (restricted encryption, the flag of an ADSK; gpg 2.4 decrypts with it). The PR head accepts only `e`, which would stop a vault's ADSK key from decrypting; measured with gpg 2.4.4, `--quick-add-key ... renc` prints `r`.
- PKSIGN runs only with a key whose own letters include `s`, `c` or `a`.
- A refused attempt gets an error reply, and the connection stays open. GnuPG 2.4 tries every RSA secret key for a hidden recipient and moves on after an error (`g10/pubkey-enc.c`, `get_session_key()`, STABLE-BRANCH-2-4). Measured on `main` with gpg 2.4.4: a `--throw-keyids` message to an RSA key with a [SC] primary and an [E] subkey makes gpg send `SETKEY <primary>` then `PKDECRYPT` first, and split-gpg2 forwards it (`work/probe-base.log`: `RESET SETKEY SETKEYDESC PKDECRYPT D END RESET SETKEY SETKEYDESC PKDECRYPT D END`, prompt hook called twice). Closing the connection with `Filtered` there would break that decryption.

## Why the code is rewritten

The PR fixes the bug but carries machinery the bug does not need, and its tests ignore the module's fixtures.

| | PR head | rewrite |
|---|---|---|
| non-test lines (`--numstat`) | 93 added, 14 deleted | 26 added in `splitgpg2/__init__.py`, plus 2 added and 1 deleted in `qubes-split-gpg2.conf.example` |
| tests | new `test_key_usage.py`, 310 lines: own writer stub, new `TestCase` with its own `setUp` and event loop, a 120-line real-agent test that rebuilds the temporary gpg homes and the socket server `TC_Server` already has | two `TC_Server` tests (`test_015_key_usage`, `test_016_key_usage_restricted_encryption`), 65 lines, the existing `generate_key()` and raw-Assuan pattern of `test_013`/`test_014` |
| test ratio (C4.3) | 3.3 test lines per added code line, over 120 lines: FAIL | 52 test code lines, under the 60-line threshold (`style-check --kind shape`: 0 warnings) |

Parts of the PR head that go, each with the reason:

1. `_lookup_key()` repeats the lookup `setkeydesc()` already does ("get, refresh `keygrip_map`, get again"): 1 place on base, 2 on the PR head, both run on every SIGKEY/SETKEY (C3.7).
2. `is_stub` (field 15 parsed twice in `update_keygrip_map()`, a new `__init__` argument on three classes, a separate "No secret key" reply): gpg-agent has no secret for a stub key and refuses by itself.
3. `last_command_ok`, set in `send_agent_command()` and `handle_agent_response()`: gpg-agent's `cmd_sigkey()` fails only for a malformed keygrip, which `verify_keygrip_arguments()` already rejects (40 uppercase hex digits always parse; `agent/command.c` 2.2 and 2.4).
4. Two flags (`sign_key_ok`, `decrypt_key_ok`) reset in three places, checks at selection and at use: the agent has one key slot (SIGKEY and SETKEY both run `cmd_sigkey()`, RESET clears it, nothing else writes it), so one remembered capability string, checked where the key is used, is the whole state.
5. RESET handling with two flags: the revision keeps one line instead. `command_RESET()` sets the remembered capabilities to `None`, so the value mirrors the agent's selected key exactly (added after the council's rounds 1 and 2; see round-2/RESPONSES.md).
6. Three new error codes and the unrelated move of `ERR_USER_1`: one code (`Wrong key usage`, 125) is used.

## Owner note (C1.2)

1. Owner: gpg-agent's one selected key per connection. In split-gpg2, `setkeydesc()` is the single function that resolves the selected keygrip to its `KeyInfo`/`SubKeyInfo`, for SIGKEY and SETKEY alike; `command_PKSIGN()` and `command_PKDECRYPT()` are the two operations that use that key.
2. Existing helpers: `keygrip_map` and `update_keygrip_map()` (field 12 is already parsed into `BaseKeyInfo.capabilities`), `fake_respond()`, `GPGErrorCode`; tests: `TC_Server`, `generate_key(..., client=False)`, the raw-Assuan pattern of `test_013`/`test_014`.
3. Siblings: `command_SCD()` answers an error without closing "so that the search for a default key doesn't fail"; every other refusal raises `Filtered`, which closes the connection.
4. Places this patch changes: `GPGErrorCode` (one constant), `GpgServer` (one attribute: declaration, `__slots__`, `__init__`), `setkeydesc()` (remember the capabilities), `command_RESET()` (forget them), one helper that answers the error, `command_PKDECRYPT()` and `command_PKSIGN()` (one call each), `TC_Server` (two tests), and the note under `pkdecrypt_autoaccept` in `qubes-split-gpg2.conf.example`.

## Not in this PR

- Keys whose own flags allow both signing and encryption (an RSA key made with "set your own capabilities") can still be used both ways; GnuPG doesn't create such keys by default. That is a limit to state, not code to add.
- Keys missing from the vault's keyring are only reachable with `allow_keygen` (otherwise `setkeydesc()` raises `Filtered`); their usage is unknown, so they stay unrestricted as on `main`.
