# PLAN: QubesOS/qubes-app-linux-split-gpg2#43 to the 15 Dec standards

Author: Claude Opus 5.5 (the writer gate's choice while Claude Fable 5.2 access is constrained).

Problem. A client qube can get a signature from the vault's RSA signing key without the signing prompt, by sending the request as PKDECRYPT; with `pkdecrypt_autoaccept` set nobody is asked (QubesOS/qubes-issues#11366, `sec:mid`). Open PR #43 (head `e1983c03`, no review, no comment by a person) fixes it with 93 added and 14 deleted server lines and a new 310-line test module, all in one commit; the 15 Dec rules want the smallest fix in the code that owns the state, tests in the existing `TC_Server` fixture, and tests in their own commits.

Facts the options rest on:
1. gpg-agent keeps one selected key per connection: SIGKEY and SETKEY both set it, RESET clears it. Shown on Qubes OS 4.3.2 with the official 1.1.16 on 15 Dec: `SETKEY <[E]>; SIGKEY <[S]>; PKDECRYPT` returns a valid signature by the [S] subkey (proof `e2e/log/arm-stock.log`, probe B).
2. `setkeydesc()` is the one function that resolves the selected keygrip to its `KeyInfo`/`SubKeyInfo`, for SIGKEY and SETKEY alike; `BaseKeyInfo.capabilities` already holds field 12 of `gpg --with-colons` (lowercase letters are the key's own usage).
3. For a hidden recipient, gpg 2.4 tries the RSA signing keys before the encryption subkey and goes on after an error: for four decryptions (two with `--throw-keyids`) the vault logged 6 automatically allowed PKDECRYPT calls on 1.1.16 and 4 with an error reply (`arm-stock.log`, `arm-fix.log`). A refusal that closes the connection (`Filtered`) would end that search; `command_SCD()` already answers an error instead of closing, for the same kind of search.
4. Our unpushed revision of 15 Dec, `13b6c335`, written new from `main`: 26 lines in `splitgpg2/__init__.py`, a 2-line note in `qubes-split-gpg2.conf.example`, two `TC_Server` tests (65 lines), one commit. Built as an RPM from that commit and tested end to end on Qubes OS 4.3.2 bare metal: official 1.1.16, the revision, 1.1.16 reinstalled, each with normal use (installed server module sha256 prefix `f7dd5dc5846d28a8`).

## Options

A. Keep `e1983c03` and only move its test module into a second commit. It keeps a second keygrip lookup beside `setkeydesc()`, stub parsing, OK tracking in the agent I/O path, two flags reset in three places, three error codes, and a test module with its own writer stub, `TestCase` and socket server (3.3 test lines per code line, over 120 lines: C4.3 FAIL).

B. Push `13b6c335` as it is: one commit with fix and tests, against the 15 Dec rule C4.7.

C. `13b6c335`'s server and config changes byte for byte as the fix commit, with its two tests split by what they need: the restricted-encryption test passes on `main`, so it goes first; the wrong-usage test fails on `main`, so it goes after the fix. Both tests drop their `try`/`finally` to match `test_013`/`test_014`, and are numbered in commit order (`test_015` restricted encryption, `test_016` wrong usage).

D. As C, without the `r` letter and its test: one letter and about 25 test lines less, but PKDECRYPT with a restricted-encryption (ADSK, `r`) key held in the vault would be refused, although gpg 2.4 decrypts with such keys.

## Trade-offs

- A carries code the bug doesn't need and fails the test budget. B breaks the commit rule. C and D change no shipped file against the tested revision, so the end-to-end proof of 15 Dec covers the module that ships (same file hash).
- C vs D: D is smaller; C is "as strict as needed, not more". marmarek's objection on #2 ("at the cost of readability for all the 99.99999% other cases") was about extra code for rare cases; here the rare case costs one letter, and refusing it would break a GnuPG feature.
- Test order: the restricted-encryption test documents behaviour `main` already has and the fix must keep; the wrong-usage test is the one that fails on `main` and passes with the fix. Each commit is run with the repository's CI commands.
- Error reply vs `Filtered`: needed by fact 3; one `fake_respond()` call, as in `command_SCD()`.
- Limits that stay, stated in the text, not coded: a key whose own flags allow both signing and encryption can still be used both ways; keys missing from the vault's keyring (reachable only with `allow_keygen`) stay unrestricted, as on `main`.

## Maintainers' preference (evidence)

- Tests: a `TC_Server` test in `splitgpg2/test_server.py` that drives the real server (repository guide, section 3); a test must exercise the change (marmarek on https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/13).
- Small separate commits: Simon Gaiser's QSB-124 fixes `099dd99`, `9f4fde4`, `a9acfa0`, `74e9edb`; test commits use the lowercase `tests:` prefix (guide, section 5).
- Reuse `fake_respond()` and `GPGErrorCode` as `command_SCD()` and `command_AGENT_ID()` do; `#:` attribute comments as in `GpgServer.__init__`.
- Comments only for non-obvious protocol facts (ben-grande on https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/33).

Choice before the critic: C.

## Decision after round 1 (critic: GPT 6.3 Astra, who also chose C; answers in round-1/RESPONSES.md)

C, with one change: the two tests keep the text of the tested revision word for word (`try`/`finally`, which the critic asked to keep, and the names `test_015_key_usage` and `test_016_key_usage_restricted_encryption`). Commit 1 adds `test_016`, which passes on `main`; commit 2 is the fix; commit 3 adds `test_015` above it. The final tree is then `cebb9a7e`, the tree the end-to-end RPM was built from. The trade-off line about D was wrong: only C keeps the tested server module, since D changes `__init__.py`.
