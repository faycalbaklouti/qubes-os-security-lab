> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [Split-GPG](../../advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md) and [Split-GPG2 and signing helper](../../advisories/02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md).

# Phase 2 review: split-gpg2, split-gpg, gpg-sign

Scope: read-only review of `qubes-app-linux-split-gpg2@506ed5d`, `qubes-app-linux-split-gpg@36bffc2`, `qubes-app-linux-gpg-sign@22cf787`. Paths are relative to `/srv/qubes-lab/repos/`. Every finding was reproduced off-host in a scratch copy (gcc 16.2.1, Python 3.14, GnuPG 2.4.9); no repository was modified.

Verdict: no CRITICAL or HIGH defect. 2 MEDIUM (both split-gpg), 6 LOW. split-gpg2's Assuan filter and gpg-sign's C boundary have no MEDIUM+ defect; the QSB-124 fixes (strict `unescape_D`, `agent_write` length guard) hold on every agent-bound line traced.

## F1. Frame-header read scales its offset by 8 - MEDIUM - out-of-bounds stack write, framing desync (CWE-468/787)
- Where: `qubes-app-linux-split-gpg/src/multiplex.c:91-92`
```c
            read_len = read(fd_input, (&untrusted_hdr)+total_read_len,
                    sizeof(struct header)-total_read_len);
```
- Root cause: `&untrusted_hdr` is a `struct header *`, so the addition advances 8 bytes per unit. When the 8-byte header arrives in two reads (k bytes, then 8-k), the second read stores at byte offset 8k (8..56) past an 8-byte object, and header bytes k..7 keep stale or uninitialised stack values that are then validated and used. The peer controls segmentation; qrexec can also split a header under backpressure. Measured: for k=3 the second read targets base+24. Published 2.0.84 packages: the Fedora 42 binary calls `__read_chk` with a dynamic bound, so the process aborts; the Debian 12/13 binaries call plain `read`, the stray bytes land in the adjacent `buf`, and the stale length desynchronises framing (len 5, then a split header with len 3, ends in "received incomplete block (expected 5, got 3)"). After a desync, payload bytes are parsed as frame headers. Only `buf` was adjacent in every layout measured; that is layout luck, hence MEDIUM, not HIGH.
- Tests: none. `tests/splitgpg/tests.py` is Qubes integration only; no C test builds `multiplex.c`.
- Patch: `(char *)&untrusted_hdr + total_read_len`. Better: one `read_exact()` helper (EINTR-safe) for header, data, and the single unlooped 1028-byte `read` at `src/gpg-server.c:38`.
- Test: C test linking `multiplex.c` under `-fsanitize=address,undefined`; drive `process_io` through a `SOCK_SEQPACKET` socketpair (one record per `read`, so no sleeps), split each header at k=1..7 with differing lengths between frames; assert payload bytes on the write fd and exit 0.

## F2. `--trusted-key` from a client persists in the backend trust database - MEDIUM - policy/filter logic
- Where: `qubes-app-linux-split-gpg/src/gpg-common.h:209` (inside `gpg_allowed_options[]`); also `:357` and `gpg-client-wrapper:275`
```c
    opt_trusted_key,
```
- Root cause: the allow-list treats the option as per-call, but GnuPG stores the resulting validity in `trustdb.gpg`. Reproduced through the repo's own gpg-client and gpg-server: a third-party signature verified as `TRUST_UNDEFINED`; after one client call `--trusted-key <keyid> -k`, a later `--verify` with no trust option returned `TRUST_ULTIMATE`, and still did after `gpg --check-trustdb` in the backend. One approved client can thus raise the validity of any public key in the backend keyring for every other client and the backend user. `--trust-model tofu` likewise creates `tofu.db` there.
- Tests: `test_080_option_parser` only compares argument arity with `gpg --dump-options`; nothing asserts backend state is unchanged after a call.
- Patch: drop `opt_trusted_key` from `gpg_allowed_options[]` and from the wrapper list; restrict `--trust-model` values to `always|pgp|classic|direct|auto`.
- Test: assert `--trusted-key X -k` exits non-zero with "Forbidden option", and that `--verify` status is `TRUST_UNDEFINED` before and after. Runs without Qubes via `QREXEC_CLIENT_PATH` (`src/gpg-client.c:97`) pointing at a script that execs `gpg-server`.

## F3. UID unescape drops a hex digit - LOW - logic error
- Where: `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:873`
```python
            return bytes([int(char[1:2], 16)])
```
- Root cause: `char` is e.g. `b'x3a'`; `[1:2]` keeps one digit. GnuPG colon output writes `:` as `\x3a` and `\` as `\x5c`, which become bytes 0x03 and 0x05 in `first_uid`, the text sent via `SETKEYDESC` to pinentry. Measured: `work\x3a ops` gives `work\x03 ops`.
- Tests: none call `estream_unescape`.
- Patch: `char[1:3]`.
- Test: table-driven unit test (`\x3a`, `\x5c`, `\n`, `\\`); needs no agent.

## F4. `nocomp` skips the curve allow-list - LOW - filter logic
- Where: `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:1283-1285`
```python
            if untrusted_flags == [b'nocomp']:
                # Always allowed
                return
```
- Root cause: the return precedes the `known_*_curves` checks, so with `allow_keygen = yes` any curve-name bytes are re-serialised to the agent. Measured: `(genkey(ecc(curve 9:notacurve)(flags nocomp)))` is forwarded; the same with `comp` is Filtered ("Unknown elliptic curve").
- Tests: `test_013_genkey_bad_algorithm` covers only `(genkey (bogus bogus))`.
- Patch: require the curve to be in one of the three known sets before the `nocomp` return.
- Test: call `inquire_command_D_KEYGEN` with a stub agent writer: unknown curve + `nocomp` raises `Filtered`; `NIST P-256` + `nocomp` is forwarded.

## F5. Client-facing writes are never drained - LOW - unbounded memory
- Where: `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:647-649`
```python
    def client_write(self, data: bytes) -> None:
        self.log_io('C <<<', data)
        self.client_writer.write(data)
```
- Root cause: the module never calls `drain()`, and `StdoutWriterProtocol.pause_writing` only sets a flag. A client that keeps sending unprompted commands (`NOP`, `KEYINFO --list`) but stops reading grows the transport buffer without limit. Measured on an unread pipe: 684,480 bytes buffered after 250,000 `NOP` lines, with `pause_writing` already signalled.
- Tests: none.
- Patch: `await self.client_writer.drain()` after each command in `handle_command` and in the response passthrough loop.
- Test: unread pipe as writer, push N `NOP` lines, assert `transport.get_write_buffer_size()` stays under the high-water mark.

## F6. Commands buffered behind a filtered command are still dispatched - LOW - state machine
- Where: `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:436-437`
```python
            while not self.client_reader.at_eof():
                await self.handle_command()
```
- Root cause: `close()` only closes transports, and `at_eof()` stays false while the reader holds buffered lines, so pipelined commands after a `Filtered` error still run. Agent writes are dropped by the closed transport, but local effects are not. Measured: `BOGUS\nPKSIGN\nPKDECRYPT\n` reaches `request_timer` (the approval dialog, then `timestamp_path.touch()`) twice with the client writer already closed.
- Tests: `test_termination.py::test_002_filterd` sends one bad command only.
- Patch: set a `closed` flag in `close()`; loop on `not self.closed and not at_eof()`.
- Test: feed the three lines in one chunk with `request_timer` patched to record; assert zero calls.

## F7. Long UID makes a key unusable - LOW - line-limit boundary
- Where: `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:849` (guard at `:1090-1091`)
```python
        self.agent_write(b'SETKEYDESC %s\n' % self.percent_plus_escape(desc), self.agent_writer)
```
- Root cause: the description embeds the whole first UID, percent-escaped (3 bytes per non-ASCII byte), with no truncation. Past `MAX_LINE_LENGTH` the guard raises `AssertionError`, so every `SETKEY`/`SIGKEY` for that key closes the connection. Measured: 300 non-ASCII UID bytes give a 973-byte line; 310 raise. Fail-closed; the data comes from the backend keyring.
- Tests: none use long or non-ASCII UIDs.
- Patch: truncate the UID on a UTF-8 boundary so the escaped line fits; keep the guard.
- Test: `setkeydesc` with stub agent streams and UIDs of 0/300/310/2048 bytes; assert one line of at most 1000 bytes with the fingerprint intact.

## F8. Fingerprint is case-folded after the policy decision - LOW - policy canonicalisation
- Where: `qubes-app-linux-gpg-sign/qubes-gpg-signer.c:98-100`
```c
        case 'a' ... 'f':
            untrusted_uid[i] -= 0x20;
            break;
```
- Root cause: qrexec policy matches the `+argument` string exactly, while the service maps every case variant to one key (measured: three spellings give the same `--local-user ...!`). Allow-list policies are unaffected; a `deny` rule written for one spelling does not cover the others.
- Tests: the repo has none.
- Patch: reject `a-f` (accept the canonical upper-case form only), or document that policies must be allow-lists.
- Test: run the binary as `qubes.GpgBinarySign` with a stub `gpg` first in `PATH`: upper case execs with `FPR!`; lower or mixed case exits 16.

## Static-analysis triage (`/srv/qubes-lab/reports/static/`)
split-gpg `cppcheck.txt`
- `multiplex.c:104` uninitvar `untrusted_hdr.len`: true positive, same root cause as F1.
- `multiplex.c:105` and `:136` (x2) `%d` with `unsigned`: true, cosmetic; use `%u`.

split-gpg `sinks.txt`
- `gpg-common.c:133` asprintf: client side, integer fd; safe.
- `gpg-client.c:67` memcpy: bounded by the check at `:63`; `:73` strcpy of `"-"`: bounded by `:72`; safe.
- `gpg-server.c:76` memcpy: `COMMAND_MAX_LEN` pointers into a `COMMAND_MAX_LEN+6` array at offset 6; exact fit, safe.
- `gpg-list-options.c:48`, `:51` memmove: guarded by `assert` at `:47`/`:50`; safe while asserts are compiled in (`src/Makefile` sets no `NDEBUG`).

split-gpg `bandit.*`: no results, but 0 lines were scanned, so it says nothing about `tests/*.py`.

split-gpg2 `bandit.*`: B103 at `test_server.py:92`, `test_termination.py:76` and `:89` are chmod 0755 on helper scripts in a test temp dir; false positives. The totals count 63 Low results that neither file itemises, so they cannot be triaged individually. `sinks.txt` is empty.

gpg-sign: `cppcheck.txt` is empty. `sinks.txt`: `qubes-gpg-signer.c:84` copies exactly 40 bytes (enforced at `:79-81`) into a 42-byte array; `:90` writes `"!\0"` at offset 40; both safe.

## Minor observations (below finding threshold)
- `qubes-app-linux-split-gpg/src/gpg-common.c:209-215`: the `0xF4` branch never sets `total_size`, so valid U+100000..U+10FFFF arguments are rejected (fail-closed; confirmed by running).
- `qubes-app-linux-split-gpg/src/multiplex.c:50`, `:64`: `wait()` result unchecked, `SA_NOCLDSTOP` unset; a stopped child blocks the handler.
- split-gpg2 `__init__.py`: `:1425` digit range ends at `0x40` instead of `0x39` (harmless, `sanitize_int` rejects); `:691` `sanitize_key_desc` is unused; `:353` logs the pipe object, not its content; `:633-635` prompt lacks a space ("thisfor").
- `qubes-app-linux-gpg-sign/qubes-gpg-sign-armor:13` calls `qubes.GpgSign`, which is no longer installed; the script is not packaged.

## Checked, no defect found
- split-gpg2: command table and argument regex, `OPTION` forwarding, `SETHASH`, `PKSIGN` nonce, keygrip lists, D-line escape and S-expression round trip, CR/LF and over-length lines, pinentry options, no FD-passing command reachable.
- split-gpg: `command_hdr` bounds and argv rebuild, abbreviation rejection, FD list validation, list-option rewriting.
- gpg-sign: argument length and charset, 42-byte buffer, fixed argv.
