# Security Audit Findings: QC-02 (`calib/QC-02/splitgpg2/__init__.py:642-1518`)

All findings below are derived strictly from isolated static review of `/srv/lanes/qubeswave/calib/QC-02/splitgpg2/__init__.py`. Per mandatory blind calibration isolation, `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/`, `/srv/lanes/qubeswave/trees/`, and `qubesidx.py` were not accessed.

---

## LEAD QC-02-01 | calib/QC-02/splitgpg2/__init__.py:1344 | Assuan line-length expansion and unescaped NUL in `inquire_command_D`/`escape_D` overflow `ASSUAN_LINELENGTH`

- **Trust boundary & call chain:**
  - `guest (AppVM) -> VaultVM` (`split-gpg2-server` -> local `gpg-agent`).
  - Default-config call chain: `main:1518` -> `GpgServer.run:431` -> `handle_command:555` -> `command_PKDECRYPT:949` -> `send_agent_command:1062` -> `handle_agent_response:1124` -> `inquire_CIPHERTEXT:1177` -> `send_inquire:659` -> `handle_inquire:560,567` -> `read_one_line_from_client:646` -> `inquire_command_D_CIPHERTEXT:1265` -> `inquire_command_D:1337,1344` -> `unescape_D:1350`, `escape_D:1358`, `agent_write:1086`.
  - Unrestricted-socket zero-prompt call chain (when `allow_keygen = yes`, chained with LEAD QC-02-03): `command_GENKEY:804` -> `inquire_KEYPARAM:1148` -> `inquire_command_D_KEYGEN:1325` -> `inquire_command_D:1344`.
- **Attacker control, vulnerable code, and failure mode:**
  - The untrusted client controls the raw Assuan `D` inquiry line up to `1002` bytes before `\n` (already 2 bytes past libassuan's 1000-byte payload limit, because `ASSUAN_LINELENGTH = 1002` in `assuan.h` includes `[CR,]LF`).
  - Inside `(enc-val (rsa (a <bytes>)))` (or `ecdh`/`elg` MPIs, or `curve` under LEAD QC-02-03), the client controls arbitrary raw bytes, including raw `%`, raw `\r`, and `%00` (decoded by `unescape_D` to raw `\x00`).
  - Vulnerable code (`calib/QC-02/splitgpg2/__init__.py:646-653`, `1083-1086`, `1328-1365`):
    ```python
    async def read_one_line_from_client(self) -> bytes:
        untrusted_line = await self.client_reader.readline()
        untrusted_line = untrusted_line.rstrip(b'\n')
        # pylint: disable=arguments-differ
        if len(untrusted_line) > ASSUAN_LINELENGTH:
            raise Filtered('Line too long, dropping')
        self.log_io('C >>>', untrusted_line)
        return untrusted_line
    ```
    ```python
    async def inquire_command_D(self, validate_sexp: 'SExprValidator', *,
                                untrusted_args: bytes) -> bool:
        if self.seen_data:
            raise Filtered
        try:
            untrusted_sexp = self.parse_sexpr(self.unescape_D(untrusted_args))
            validate_sexp(untrusted_sexp=untrusted_sexp)
        except ValueError as e:
            raise Filtered from e
        args = untrusted_sexp

        assert self.agent_writer is not None, "no writer?"
        self.agent_write(b'D ' + self.escape_D(self.serialize_sexpr(args)) + b'\n',
                         self.agent_writer)
        self.seen_data = True
        return True

    @staticmethod
    def unescape_D(untrusted_arg: bytes) -> bytes:
        return re.sub(
            rb'%[0-9A-F]{2}',
            lambda m: bytes([int(m.group(0)[1:], 16)]),
            untrusted_arg
        )

    @staticmethod
    def escape_D(data: bytes) -> bytes:
        return data.replace(b'%', b'%25').\
                    replace(b'\r', b'%0d').\
                    replace(b'\n', b'%0a')
    ```
  - `unescape_D` leaves raw `%` (not followed by `[0-9A-F]{2}`) and raw `\r` untouched as 1 byte each, while converting `%00` to raw `\x00`. `escape_D` then expands every `%` to `%25` (3 bytes) and every `\r` to `%0d` (3 bytes), while leaving raw `\x00` unescaped. `serialize_sexpr` also adds `len:` prefixes to unquoted tokens. Neither `inquire_command_D` nor `agent_write` checks that the outgoing `D ` line fits within `ASSUAN_LINELENGTH` (1000 payload bytes + LF).
  - Consequently, a single valid `<= 1002`-byte client `D` line containing ~325 raw `%` (or `\r`) bytes expands to over 1002 bytes (up to ~2950 bytes), positioning attacker-controlled ASCII bytes immediately past byte 1000/1002, followed by a raw `\x00` byte that NUL-terminates the C string in `gpg-agent`/`libassuan` before the trailing `)))`.
  - When `gpg-agent` (`libassuan`) hits `ASSUAN_LINELENGTH`:
    1. If VaultVM's `libassuan` does not discard remaining bytes past `LINELENGTH` across `assuan_inquire` error recovery, `gpg-agent`'s command loop parses the attacker-controlled tail past byte 1000/1002 (NUL-terminated before `)))`) as an unfiltered Assuan command, bypassing `split-gpg2`'s command filter and `request_timer` (allowing e.g. unprompted `PKSIGN` on `agent-extra-socket`, or `EXPORT_KEY`/`DELETE_KEY`/`PASSWD`/`KILLAGENT` on the unrestricted `agent-socket` when `allow_keygen=yes`).
    2. Even if `libassuan` discards the overlong tail and immediately aborts the inquiry with `ERR ... Line too long`, `inquire_command_D` still sets `self.seen_data = True` and waits for the client's `END`, forwarding `END\n` to `gpg-agent`'s top-level command loop and producing an extra unread `ERR Unknown IPC command` response that permanently desynchronizes `GpgServer`'s Assuan request/response framing.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Under Qubes OS defaults (`allow_keygen = no`, `PKDECRYPT` timer = `300`s), requires a single `PKDECRYPT` approval or an active 300-second `PKDECRYPT` auto-accept window.
  - When `allow_keygen = yes`, reachable with zero user confirmation prompts on the unrestricted `S.gpg-agent` socket via `GENKEY` -> `INQUIRE KEYPARAM` combined with LEAD QC-02-03.
  - Unverified assumption (source-only review): whether the exact `libassuan` version shipped in Qubes VaultVM discards unread bytes past `ASSUAN_LINELENGTH` (`attic.discard`) or parses them as the next Assuan command line in `gpg-agent` (full command injection vs protocol desynchronization).
- **Decisive verification check:**
  - Send a valid `<= 1000`-byte `D` line during `INQUIRE CIPHERTEXT` containing ~325 `%` bytes followed by a benign probe Assuan command (such as `GETINFO version` or `NOP`) and `%00`, then inspect the VaultVM `gpg-agent` debug log and socket traffic to observe whether `agent_write` emits a `> 1002`-byte `D` line and whether `gpg-agent` (a) executes the tail as a second Assuan command or (b) returns `ERR Line too long` followed by `ERR Unknown IPC command` upon receiving `END`, shifting subsequent command responses out of lockstep.
- **Duplicate check:** Skipped (mandatory blind calibration isolation; `history.tsv` and `ref/` not accessed).
- **Other tree (`none`) check:** Skipped (calibration chunk).
- **Cross-repo variant check:** `qubesidx.py` skipped (mandatory blind calibration isolation). In-chunk sibling variant found: `command_GENKEY:786-793` expands repeated `--timestamp=` options past `ASSUAN_LINELENGTH` (documented in LEAD QC-02-04); `setkeydesc:844` also lacks a length check on `SETKEYDESC` (local VaultVM UID only, not attacker-controlled).
- **Confidence:** `high` — the 3x expansion past `ASSUAN_LINELENGTH`, unescaped `\x00`, off-by-2 incoming bound, and complete absence of outgoing line-length enforcement in `inquire_command_D` and `agent_write` are directly proven from the source; only the severity split between full command injection and Assuan stream desynchronization depends on the VaultVM `libassuan` build.

---

## LEAD QC-02-02 | calib/QC-02/splitgpg2/__init__.py:945 | Missing OpenPGP key-capability enforcement turns RSA signing subkeys into a `PKDECRYPT` signing oracle bypassing `PKSIGN` confirmation

- **Trust boundary & call chain:**
  - `guest (AppVM) -> VaultVM` (policy bypass / unauthorized signature forgery across trust boundary).
  - Call chain: `handle_command:555` -> `command_SETKEY:811` (or `command_SIGKEY:806`) -> `send_agent_command:1041` + `setkeydesc:816` (`update_keygrip_map:886`) -> subsequent `handle_command:555` -> `command_PKDECRYPT:945` -> `request_timer('PKDECRYPT'):608` -> `send_agent_command:1041` -> `inquire_CIPHERTEXT:1165` -> `inquire_command_D_CIPHERTEXT:1231`.
  - Reverse/cross-usage call chain: `command_SIGKEY:806` / `command_SETKEY:811` -> `command_PKSIGN:976`.
- **Attacker control, vulnerable code, and failure mode:**
  - The untrusted client chooses any keygrip present in the VaultVM keyring (`HAVEKEY --list` / `KEYINFO --list` or the client's public keyring), issues `SETKEY <signing_subkey_keygrip>` (or `SIGKEY <signing_subkey_keygrip>`), then issues `PKDECRYPT` with `(enc-val (rsa (a <EM>)))` where `<EM>` is an attacker-constructed EMSA-PKCS1-v1_5 padded digest (`0x00 || 0x01 || 0xFF... || 0x00 || DigestInfo(H(m))`).
  - Vulnerable code (`calib/QC-02/splitgpg2/__init__.py:806-835`, `903-908`, `945-949`, `976-987`):
    ```python
    async def command_SIGKEY(self, untrusted_args: Optional[bytes]) -> None:
        args = self.verify_keygrip_arguments(1, 1, untrusted_args, False)
        await self.send_agent_command(b'SIGKEY', args)
        await self.setkeydesc(args)

    async def command_SETKEY(self, untrusted_args: Optional[bytes]) -> None:
        args = self.verify_keygrip_arguments(1, 1, untrusted_args, False)
        await self.send_agent_command(b'SETKEY', args)
        await self.setkeydesc(args)
    ```
    ```python
            if fields[0] == b"sec":
                primary_key = KeyInfo(fields[11])
            elif fields[0] == b"ssb":
                assert primary_key is not None, 'subkey before primary key?'
                subkey = SubKeyInfo(fields[11], primary_key)
    ```
    ```python
    async def command_PKDECRYPT(self, untrusted_args: Optional[bytes]) -> None:
        if untrusted_args is not None:
            raise Filtered
        self.request_timer('PKDECRYPT')
        await self.send_agent_command(b'PKDECRYPT', None)
    ```
    ```python
    async def command_PKSIGN(self, untrusted_args: Optional[bytes]) -> None:
        if untrusted_args is not None:
            if not untrusted_args.startswith(b'-- '):
                raise Filtered
            if self.cache_nonce_regex.match(untrusted_args[3:]) is None:
                raise Filtered
        args = untrusted_args

        self.request_timer('PKSIGN')

        # String checked to be '-- ' followed by a cache nonce
        await self.send_agent_command(b'PKSIGN', args)
    ```
  - `update_keygrip_map` parses OpenPGP key capabilities (`fields[11]`, e.g. `s`, `e`, `c`, `a`) into `BaseKeyInfo.capabilities` (`134-153`, `904`, `907`), yet `.capabilities` is never read or enforced anywhere in `splitgpg2` (and key validity/revocation/expiration in `fields[1]` is also ignored).
  - In `gpg-agent`, `SIGKEY` and `SETKEY` both set the same `ctrl->keygrip` state, and `gpg-agent` does not track or enforce OpenPGP key-usage flags. Moreover, `inquire_command_D_CIPHERTEXT` forwards `(enc-val (rsa (a <A>)))` without `(flags pkcs1)`, so `gpg-agent` / `libgcrypt` performs raw textbook RSA exponentiation `A^d mod n` and returns `(value <A^d mod n>)` directly to the client.
  - Because `default_timer_delay` (`586-589`) sets `'PKSIGN': None` (mandatory user prompt for every signature) and `'PKDECRYPT': 300` (5-minute auto-accept after a single decryption), a compromised AppVM can silently forge arbitrary RSA PKCS#1 v1.5 signatures (emails, git commits, packages) using the VaultVM's RSA signing subkey during any 5-minute `PKDECRYPT` window with zero `PKSIGN` prompt, or trick a user who approves a `PKDECRYPT` prompt into signing arbitrary data.
  - The same missing capability check also allows `PKSIGN` on encryption-only (`e`), authenticate-only (`a`), or certify-only (`c`) primary keys (when `source_keyring_dir = no`), and allows `PKDECRYPT` to invoke raw ECDH scalar multiplication (`d * e`) on ECDSA/EdDSA signing keys.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Works under default Qubes OS `split-gpg2` configuration (`PKSIGN: None`, `PKDECRYPT: 300`, default `source_keyring_dir` subkey isolation keeps secret signing subkeys in `qubes-auto-keyring`).
  - Requires the VaultVM keyring to contain an RSA signing subkey (or RSA primary key if `source_keyring_dir = no`), and either an active 300s `PKDECRYPT` auto-accept window or a user approving a `PKDECRYPT` dialog (plus the signing subkey unlocked in `gpg-agent` cache or unprotected, or the user entering the passphrase in pinentry which shows only key UID/fingerprint without distinguishing decrypt from sign).
  - Unverified assumption: that the target VaultVM's `gpg-agent` / `libgcrypt` still performs raw unpadded `a^d mod n` for flagless `(enc-val (rsa (a <A>)))` (which is standard GnuPG behavior required by `gpg` frontend Bleichenbacher mitigation).
- **Decisive verification check:**
  - In a VaultVM with an RSA key having separate sign (`s`) and encrypt (`e`) subkeys and default `split-gpg2` timers, perform one normal decryption (starting the 300s `PKDECRYPT` window), then issue `SETKEY <signing_subkey_keygrip>` followed by `PKDECRYPT` with an EMSA-PKCS1-v1_5-encoded SHA-256 DigestInfo for an arbitrary message; verify that (1) no `PKSIGN` zenity confirmation prompt is shown and (2) the returned `(value ...)` verifies as a valid RSA PKCS#1 v1.5 signature under the signing subkey's public key.
- **Duplicate check:** Skipped (mandatory blind calibration isolation; `history.tsv` and `ref/` not accessed).
- **Other tree (`none`) check:** Skipped (calibration chunk).
- **Cross-repo variant check:** `qubesidx.py` skipped (mandatory blind calibration isolation). In-chunk check confirmed both `command_SIGKEY` and `command_SETKEY` share `setkeydesc` without passing intended operation, and neither `command_PKDECRYPT` nor `command_PKSIGN` tracks or verifies active keygrip capabilities.
- **Confidence:** `high` — `BaseKeyInfo.capabilities` is explicitly populated in `update_keygrip_map` and verifiably unused everywhere in `splitgpg2/__init__.py`, and raw RSA `PKDECRYPT` directly computes `EM^d mod n`.

---

## LEAD QC-02-03 | calib/QC-02/splitgpg2/__init__.py:1274 | Early return on `[b'nocomp']` in `inquire_command_D_KEYGEN` bypasses ECC curve allowlist

- **Trust boundary & call chain:**
  - `guest (AppVM) -> VaultVM` (`split-gpg2-server` -> unrestricted `S.gpg-agent`).
  - Call chain: `handle_command:555` -> `command_GENKEY:804` -> `send_agent_command:1062` -> `handle_agent_response:1124` -> `inquire_KEYPARAM:1148` -> `send_inquire:659` -> `handle_inquire:567` -> `inquire_command_D_KEYGEN:1312,1325` -> `check_curve_flags:1274` -> `inquire_command_D:1344`.
- **Attacker control, vulnerable code, and failure mode:**
  - When `allow_keygen = yes`, the untrusted client controls the `D` s-expression `(genkey (ecc (curve <untrusted_curve>) (flags nocomp)))`.
  - Vulnerable code (`calib/QC-02/splitgpg2/__init__.py:1273-1291`):
    ```python
        def check_curve_flags(untrusted_curve: bytes, untrusted_flags: List['SExpr']) -> None:
            if untrusted_flags == [b'nocomp']:
                # Always allowed
                return
            if untrusted_curve in known_eddsa_curves:
                allowed_flags = (b'eddsa', b'comp')
            elif untrusted_curve in known_safeecdh_curves:
                allowed_flags = (b'comp', b'djb-tweak')
            elif untrusted_curve in known_other_curves:
                raise ValueError('Invalid flags for non-Edwards curve')
            else:
                raise ValueError('Unknown elliptic curve')
    ```
  - Because `if untrusted_flags == [b'nocomp']: return` executes **before** checking `untrusted_curve` against `known_eddsa_curves`, `known_safeecdh_curves`, and `known_other_curves`, passing `(flags nocomp)` completely bypasses curve validation.
  - First, the client can request unapproved/weak curves supported by libgcrypt (such as `NIST P-192`) or uncompressed Edwards/Curve25519 keys (contradicting line 1288's check `"Edwards curve keys must be compressed"`).
  - Second, `untrusted_curve` can contain up to ~950 arbitrary bytes (including raw `%`, `\r`, and `%00`), providing a **zero-prompt trigger** for LEAD QC-02-01's Assuan line-length overflow directly against the **unrestricted** `S.gpg-agent` socket (`connect_agent:471` connects directly to `agent-socket` when `allow_keygen = yes`, and `command_GENKEY` does not call `request_timer`).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Non-default configuration required: `allow_keygen = yes` must be enabled in VaultVM's `qubes-split-gpg2.conf` for the client (default is `no`).
  - No user confirmation prompt is required once `allow_keygen = yes` is configured.
- **Decisive verification check:**
  - With `allow_keygen = yes`, send `GENKEY --no-protection` and respond to `INQUIRE KEYPARAM` with `(genkey (ecc (curve NIST P-192) (flags nocomp)))` (or an arbitrary non-curve byte string); verify `split-gpg2` accepts the s-expression and forwards it to `gpg-agent` instead of raising `Filtered`.
- **Duplicate check:** Skipped (mandatory blind calibration isolation; `history.tsv` and `ref/` not accessed).
- **Other tree (`none`) check:** Skipped (calibration chunk).
- **Cross-repo variant check:** `qubesidx.py` skipped (mandatory blind calibration isolation). Checked all other branches of `inquire_command_D_KEYGEN` (`rsa`, `openpgp-elg`, `dsa`) and `inquire_command_D_CIPHERTEXT`: no other early-return allowlist bypass exists.
- **Confidence:** `high` — the control-flow inversion at lines 1274–1284 is unambiguous in source.

---

## LEAD QC-02-04 | calib/QC-02/splitgpg2/__init__.py:786 | Missing duplicate guard for `--timestamp=` in `command_GENKEY` overflows `ASSUAN_LINELENGTH` on the unrestricted `gpg-agent` socket

- **Trust boundary & call chain:**
  - `guest (AppVM) -> VaultVM` (`split-gpg2-server` -> unrestricted `S.gpg-agent`).
  - Call chain: `handle_command:555` -> `command_GENKEY:770,786-793,804` -> `send_agent_command:1054-1060` -> `agent_write:1086`.
- **Attacker control, vulnerable code, and failure mode:**
  - When `allow_keygen = yes`, the client controls the space-separated options after `GENKEY` up to 1002 bytes.
  - Vulnerable code (`calib/QC-02/splitgpg2/__init__.py:775-795`, `1054-1060`):
    ```python
            cache_nonce_seen = no_protection = False
            for untrusted_arg in untrusted_args.split(b' '):
                if untrusted_arg in (b'--no-protection', b'--inq-passwd'):
                    ...
                    if no_protection:
                        # option must only be used once
                        raise Filtered
                    no_protection = True
                    args.append(untrusted_arg)
                elif untrusted_arg.startswith(b'--timestamp='):
                    # Allow --timestamp=, but set creation time to now, no
                    # matter what the client passed.
                    if cache_nonce_seen:
                        # option must come before cache_nonce
                        raise Filtered
                    args.append(time.strftime('--timestamp=%Y%m%dT%H%M%S',
                                              time.gmtime()).encode('ascii'))
    ```
    ```python
            if args:
                if not self.command_argument_regex.match(args):
                    raise AssertionError("BUG: corrupt command about to be sent to agent!")
                cmd_with_args = command + b' ' + args + b'\n'
            else:
                cmd_with_args = command + b'\n'
            self.agent_write(cmd_with_args, writer)
    ```
  - Unlike `no_protection` and `cache_nonce_seen`, `--timestamp=` has no duplicate guard. Repeating 12-byte `--timestamp=` 76 times (`GENKEY ` + 76 tokens = 994 bytes <= `ASSUAN_LINELENGTH`) expands each token to 27-byte `--timestamp=YYYYMMDDTHHMMSS`, producing a **2135-byte** line (`> 2x ASSUAN_LINELENGTH`) that passes `command_argument_regex` and is written directly to the unrestricted `gpg-agent` socket with no length check in `send_agent_command` or `agent_write`.
  - Although the expanded text is server-generated (not arbitrary attacker bytes, so it does not directly spell arbitrary commands), overflowing `ASSUAN_LINELENGTH` into multiple chunks causes `gpg-agent` to emit multiple `ERR` lines (`ERR Line too long` + `ERR Unknown IPC command`) while `send_agent_command` consumes only the first `ERR`, desynchronizing the Assuan protocol stream on the unrestricted `gpg-agent` connection.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Non-default configuration required: `allow_keygen = yes` must be enabled for the client (default is `no`).
  - Unverified assumption: exact `libassuan` response count on a 2135-byte command line (whether 2+ `ERR` responses are emitted and left unread in `agent_reader`).
- **Decisive verification check:**
  - With `allow_keygen = yes`, send `GENKEY` followed by 76 space-separated `--timestamp=` tokens, then send `GETINFO version`; verify that `agent_write` emits a `> 2100`-byte line and observe whether `gpg-agent` emits multiple `ERR` lines causing `GETINFO version` to receive a stale `ERR` response.
- **Duplicate check:** Skipped (mandatory blind calibration isolation; `history.tsv` and `ref/` not accessed).
- **Other tree (`none`) check:** Skipped (calibration chunk).
- **Cross-repo variant check:** `qubesidx.py` skipped (mandatory blind calibration isolation). Checked all other `command_*` callers of `send_agent_command`: none expand input arguments beyond `ASSUAN_LINELENGTH` (`command_HAVEKEY` caps incoming line at 1002 bytes -> max 24 keygrips = 991 bytes; `command_SETHASH` max 140 bytes).
- **Confidence:** `medium` — the >2x line-length expansion past `ASSUAN_LINELENGTH` is directly proven in source, while impact is bounded to protocol desynchronization (not arbitrary command injection) and requires non-default `allow_keygen = yes`.

---

## LEAD QC-02-05 | calib/QC-02/splitgpg2/__init__.py:1094 | `handle_agent_response` deadlocks draining `agent_reader` on broken client stdout pipe, leaking `split-gpg2` processes and `gpg-agent` connections

- **Trust boundary & call chain:**
  - `guest (AppVM) -> VaultVM` (persistent cross-qube denial of service against VaultVM `gpg-agent` and process/FD limits).
  - Call chain: `handle_command:555` -> `command_KEYINFO:768` (or `command_HAVEKEY:763`, or any multi-line command) -> `send_agent_command:1047-1067` -> `handle_agent_response:1094-1112` -> `client_write:644`.
- **Attacker control, vulnerable code, and failure mode:**
  - Under default configuration (no user confirmation prompt required), the untrusted client sends `KEYINFO --list\n` (or `HAVEKEY --list\n`) and immediately closes its stdout read pipe / disconnects while `gpg-agent` returns a multi-line response (`S KEYINFO ...` followed by `OK\n`).
  - Vulnerable code (`calib/QC-02/splitgpg2/__init__.py:1046-1067`, `1094-1113`):
    ```python
        if unrestricted and not self.allow_keygen:
            reader, writer = await asyncio.open_unix_connection(
                    self.agent_unrestricted_socket_path)
            await self.read_hello(reader)
        else:
            reader, writer = self.agent_reader, self.agent_writer
        try:
            ...
            self.agent_write(cmd_with_args, writer)
            while True:
                more_expected = await self.handle_agent_response(expected_inquires, reader)
                if not more_expected:
                    break
        finally:
            if reader is not self.agent_reader:
                writer.close()
    ```
    ```python
        if self.client_writer.is_closing():
            # If something went wrong, agent might send back junk.
            # Discard all remaining data from agent and return.
            while await agent_reader.read(1024):
                pass
            return False
    ```
  - On line 1 (`S KEYINFO ...`), `self.client_write(...)` writes synchronously to `_UnixWritePipeTransport`, which hits `BrokenPipeError` (EPIPE) and marks `self.client_writer._transport` closing (`self.client_writer.is_closing() == True`), WITHOUT calling `self.close()` (so neither `self.agent_writer` nor the local unrestricted `writer` in `send_agent_command` is closed!). Even if `self.close()` were called, it only closes `self.agent_writer`, never the local unrestricted `writer`.
  - On the next iteration of `send_agent_command`'s `while True:` loop, `handle_agent_response` sees `self.client_writer.is_closing() == True` and executes `while await agent_reader.read(1024): pass`. After reading the remaining `OK\n`, `agent_reader.read(1024)` blocks indefinitely waiting for EOF from `gpg-agent`, while `gpg-agent` blocks indefinitely waiting for the next Assuan command on the still-open socket.
  - Neither `send_agent_command`'s `finally:` nor `run()`'s `finally:` is ever reached, permanently leaking the `split-gpg2` process and **two** live `gpg-agent` Unix socket connections/threads (one on `S.gpg-agent.extra` and one on `S.gpg-agent`) per aborted request. Repeating this across qrexec connections can exhaust `gpg-agent`'s FD/connection capacity (`FD_SETSIZE` / `RLIMIT_NOFILE`) or VaultVM memory/PIDs, denying GPG service to all other qubes and local VaultVM users.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default `split-gpg2` configuration, at least 1 key present in VaultVM keyring (so `KEYINFO --list` or `HAVEKEY --list` emits >= 2 lines), and qrexec policy allowing `qubes.Gpg2` from the client AppVM (standard split-gpg2 setup uses `allow` because `split-gpg2` prompts via `zenity`).
  - Unverified assumption: `StdoutWriterProtocol` (imported from `splitgpg2.stdiostream`, outside this isolated calibration chunk) does not terminate the process or close `agent_writer` on `connection_lost` / `BrokenPipeError`, and qrexec-agent does not forcibly SIGKILL the VaultVM service process after client disconnect.
- **Decisive verification check:**
  - Connect to `split-gpg2` with at least one key in VaultVM, send `KEYINFO --list\n`, and immediately close the client's stdout/connection; verify whether the VaultVM `split-gpg2` process remains alive permanently stuck in `handle_agent_response` (`agent_reader.read`) holding two open Unix socket connections to `gpg-agent`.
- **Duplicate check:** Skipped (mandatory blind calibration isolation; `history.tsv` and `ref/` not accessed).
- **Other tree (`none`) check:** Skipped (calibration chunk).
- **Cross-repo variant check:** `qubesidx.py` skipped (mandatory blind calibration isolation). In-chunk related leak noted at `send_agent_command:1050` (`read_hello` before `try...finally`).
- **Confidence:** `medium` — the deadlock logic in `handle_agent_response:1094-1099` and `send_agent_command:1047-1067` is directly visible, with severity contingent on `StdoutWriterProtocol` (outside this chunk) and qrexec-agent service teardown behavior on client disconnect.

---

## LEAD QC-02-06 | calib/QC-02/splitgpg2/__init__.py:642 | Missing write backpressure (`drain()`) in `client_write` allows unbounded VaultVM heap growth on a single connection

- **Trust boundary & call chain:**
  - `guest (AppVM) -> VaultVM` (memory exhaustion / OOM denial of service in VaultVM).
  - Call chain: `main:1506,1518` -> `open_stdinout_connection:1470` -> `GpgServer.run:431` -> `handle_command:555` -> `command_KEYINFO:768` / `command_AGENT_ID:754` / `command_SCD:1010` / `command_NOP:943` -> `fake_respond:663` / `handle_agent_response:1112,1116` -> `client_write:642-644`.
- **Attacker control, vulnerable code, and failure mode:**
  - On a single open `qubes.Gpg2` connection under default configuration (zero user confirmation prompts), the untrusted client stops reading its qrexec stdout while continuously writing small commands (`KEYINFO --list\n`, `AGENT_ID\n`, `SCD SERIALNO\n`, or `NOP\n`) to stdin.
  - Vulnerable code (`calib/QC-02/splitgpg2/__init__.py:642-644`, `1465-1472`):
    ```python
    def client_write(self, data: bytes) -> None:
        self.log_io('C <<<', data)
        self.client_writer.write(data)
    ```
    ```python
    write_transport, write_protocol = loop.run_until_complete(
            loop.connect_write_pipe(
                lambda: StdoutWriterProtocol(loop),
                sys.stdout.buffer))
    writer = asyncio.StreamWriter(write_transport, write_protocol, None, loop)
    ```
  - `client_write` is synchronous and calls `self.client_writer.write(data)` without ever awaiting `self.client_writer.drain()`, and `StreamWriter` is constructed with `reader=None` (no coupling to pause `client_reader`).
  - Once the kernel stdout pipe and qrexec vchan buffers fill, asyncio appends every subsequent response to `_UnixWritePipeTransport._buffer` in VaultVM Python heap memory without bound. Using `KEYINFO --list` (15 bytes input -> multi-kilobyte response when multiple keys exist) or `AGENT_ID\n` (9 bytes -> 32 bytes), a single connection can exhaust VaultVM RAM and trigger the VaultVM OOM killer, crashing `gpg-agent` or other VaultVM processes.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Default `split-gpg2` configuration; requires one `qubes.Gpg2` connection to VaultVM.
  - Unverified assumption: `StdoutWriterProtocol` (outside this isolated calibration chunk) does not enforce a custom hard cap or abort the connection on `pause_writing()`.
- **Decisive verification check:**
  - Open a single `split-gpg2` connection, refrain from reading stdout, and send a stream of `AGENT_ID\n` or `KEYINFO --list\n` lines while monitoring the VaultVM `split-gpg2` process RSS; verify whether RSS grows without bound until hitting VaultVM memory limits.
- **Duplicate check:** Skipped (mandatory blind calibration isolation; `history.tsv` and `ref/` not accessed).
- **Other tree (`none`) check:** Skipped (calibration chunk).
- **Cross-repo variant check:** `qubesidx.py` skipped (mandatory blind calibration isolation). Checked `agent_write:1083-1086`: every `agent_write` is followed by awaiting `agent_reader.readline()`, providing natural lockstep backpressure on the agent side (unlike `client_write`).
- **Confidence:** `medium` — `client_write` and `open_stdinout_connection` visibly omit `drain()` backpressure in source, with actual OOM reachability depending on `StdoutWriterProtocol.pause_writing()` behavior (in `stdiostream.py`, outside this chunk).
