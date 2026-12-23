# Findings — Chunk Q44-G-0170

## LEAD Q44-G-0170-01 | qubes-app-linux-split-gpg2/splitgpg2/__init__.py:950 | Missing key usage flag enforcement in command_PKDECRYPT and command_PKSIGN allows RSA signing via PKDECRYPT

- **Trust boundary & call chain:** `guest -> VaultVM` (compromised frontend AppVM with `qubes.Gpg2` RPC access attacking the offline GPG VaultVM).
  Call chain:
  1. `qubes.Gpg2.service:21` -> `splitgpg2/__main__.py:3` -> `main()` (`splitgpg2/__init__.py:1514-1533`) -> `GpgServer.run()` (`:433-444`) -> `GpgServer.handle_command()` (`:515-529`).
  2. Client selects a signing keygrip via `command_SETKEY()` (`:835-838`) or `command_SIGKEY()` (`:830-833`) -> `setkeydesc()` (`:840-873`) -> `update_keygrip_map()` (`:891-937`, which parses OpenPGP capability letters from `fields[11]` into `KeyInfo`/`SubKeyInfo.capabilities` at `:909,912` but never uses them).
  3. Client invokes `command_PKDECRYPT()` (`:950-954`) -> `request_timer('PKDECRYPT')` (`:953`) -> `send_agent_command(b'PKDECRYPT', None)` (`:954`) -> `inquire_CIPHERTEXT()` (`:1174-1190`) -> `inquire_command_D_CIPHERTEXT()` (`:1240-1275`), OR symmetrically invokes `command_PKSIGN()` (`:981-992`) after selecting an encryption-only subkey.
- **Attacker control, vulnerable code, and defect:**
  The client qube controls the keygrip sent to `SETKEY`/`SIGKEY`, the choice of `PKDECRYPT` vs `PKSIGN`, and the RSA MPI bytes `a` supplied in `INQUIRE CIPHERTEXT`. Because `gpg-agent` stores raw keys in `private-keys-v1.d` without OpenPGP usage metadata and uses a single active key slot (`ctrl->keygrip`) for both `SETKEY` and `SIGKEY`, neither `command_PKDECRYPT` nor `command_PKSIGN` verifies `BaseKeyInfo.capabilities`:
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
  When an RSA signing subkey (`[S]`, or primary `[SC]` key if `source_keyring_dir = no`) is selected and `PKDECRYPT` is given an EMSA-PKCS1-v1_5 padded digest as the RSA ciphertext `a`, `gpg-agent` computes raw `a^d mod N`, which is byte-identical to an OpenPGP RSA signature (`PKSIGN`). This bypasses `pksign_autoaccept = no` completely whenever `pkdecrypt_autoaccept` is configured (or causes the VaultVM prompt to ask the user to approve `PKDECRYPT` instead of `PKSIGN` even under default `pkdecrypt_autoaccept = no`). For non-Edwards ECDSA `[S]` subkeys (e.g., NIST P-256), `PKDECRYPT` also exposes an ECDH point-multiplication oracle on the signing private key. Symmetrically, `command_PKSIGN` allows signing with an encryption-only (`[E]`) RSA subkey.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires the opt-in `split-gpg2` package configured with a `qubes.Gpg2` policy allowing the compromised frontend AppVM to reach the VaultVM, and an RSA signing subkey (GnuPG 2.4's default Ed25519 signing keys are rejected by `libgcrypt` on `PKDECRYPT`). Silent forgery with zero prompt additionally requires `pkdecrypt_autoaccept` enabled (note that `load_config()` at `:353-358` overrides `default_timer_delay()`'s `300` with `'no'` unless configured); under default `pkdecrypt_autoaccept = no`, the user still sees a confirmation prompt, but one misrepresenting the operation as `PKDECRYPT` rather than `PKSIGN`.
- **Decisive verification observation:**
  With a vault holding an RSA `[S]` signing subkey and an RSA `[E]` encryption subkey, sending `SETKEY <rsa_sign_keygrip>` followed by `PKDECRYPT` (and the single-slot sequence `SETKEY <rsa_enc_keygrip>`, `SIGKEY <rsa_sign_keygrip>`, `PKDECRYPT`) should fail with an Assuan `ERR` (`Wrong key usage`) before `request_timer('PKDECRYPT')` or `gpg-agent` decryption runs; symmetrically `SIGKEY <rsa_enc_keygrip>` followed by `PKSIGN` should fail with `Wrong key usage` before `request_timer('PKSIGN')`. On unpatched code, `SETKEY <rsa_sign_keygrip>` + `PKDECRYPT` enters `INQUIRE CIPHERTEXT` and returns raw RSA output accepted by `gpg --verify`, and `SIGKEY <rsa_enc_keygrip>` + `PKSIGN` succeeds.
- **Duplicate check:**
  **Already reported (unfixed upstream).** Present in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - Upstream issue: `QubesOS/qubes-issues#11366` (open, `P: default`).
  - Upstream PR: `QubesOS/qubes-app-linux-split-gpg2#43` (open, `[sec:mid] Enforce key usage flags for PKSIGN and PKDECRYPT`).
  - Tracker advisory: `ref/tracker/advisories/02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md`.
- **Other tree (`r43`) check:**
  `qubes-app-linux-split-gpg2` is not present as a separate directory under `/srv/lanes/qubeswave/trees/r43/` because the same `main` branch (`v1.1.17`) ships for both Qubes R4.3 and R4.4; both releases share this vulnerable code.
- **Cross-repo variant check:**
  Ran `qubesidx.py similar r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.command_PKDECRYPT`, `similar ...:GpgServer.command_PKSIGN`, and `query --tree r44 "check key usage capability flags before signing or decrypting gpg-agent"`. Checked top hits:
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:command_SIGKEY` (`:830-833`), `command_SETKEY` (`:835-838`), `setkeydesc` (`:840-873`): part of the same bug (`SIGKEY`/`SETKEY` never record or enforce `capabilities` on the active slot).
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:command_READKEY` (`:1018-1025`), `command_HAVEKEY` (`:762-768`), `command_KEYINFO` (`:770-773`): read public/metadata only, no private-key operation.
  - `qubes-app-linux-split-gpg/qubes.Gpg.service` (`:1-40`): classic split-gpg invokes full `gpg2` (not raw `gpg-agent` Assuan commands), so GnuPG itself enforces OpenPGP key-usage flags.
- **Confidence:** `high` — directly visible in source (`capabilities` stored at `:909,912` and never read anywhere in the repository) and corroborated by upstream issue `#11366` / PR `#43`.

---

## LEAD Q44-G-0170-02 | qubes-app-linux-split-gpg2/splitgpg2/__init__.py:1283 | Early return on flags==[b'nocomp'] in check_curve_flags bypasses elliptic-curve allowlist during opt-in GENKEY

- **Trust boundary & call chain:** `guest -> VaultVM` (compromised frontend AppVM with `qubes.Gpg2` RPC access attacking VaultVM `gpg-agent` when `allow_keygen = yes` is configured).
  Call chain:
  1. `main()` (`:1514-1533`) -> `GpgServer.run()` (`:433-444`) -> `handle_command()` (`:515-529`) -> `command_GENKEY()` (`:772-826`, gated on `self.allow_keygen`) -> `send_agent_command(b'GENKEY', ...)` (`:1046-1072`).
  2. `handle_agent_response()` (`:1125-1135`) -> `inquire_KEYPARAM()` (`:1154-1161`) -> `send_inquire()` (`:654-658`) -> `handle_inquire()` (`:531-543`).
  3. Client sends `D (genkey (ecc (curve <arbitrary>) (flags nocomp)))` -> `inquire_command_D_KEYGEN()` (`:1277-1335`) -> `inquire_command_D()` (`:1337-1356`) -> `validate_keygen_sexp()` (`:1302-1332`) -> `check_curve_flags()` (`:1282-1300`).
- **Attacker control, vulnerable code, and defect:**
  The client qube controls the S-expression bytes in `INQUIRE KEYPARAM`, specifically the `curve` atom (arbitrary bytes up to Assuan line length) and the `flags` list:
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
            if len(untrusted_flags) > 2:
                raise ValueError('Too many flags for Edwards curve')
            if b'comp' not in untrusted_flags:
                raise ValueError('Edwards curve keys must be compressed')
            for untrusted_flag in untrusted_flags:
                if untrusted_flag not in allowed_flags:
                    raise ValueError('Forbidden flag sent')
  ```
  Because lines `:1283-1285` return immediately whenever `untrusted_flags == [b'nocomp']`, the function skips all curve membership checks (`known_eddsa_curves`, `known_safeecdh_curves`, `known_other_curves` at `:1286-1293`) and the compressed-key check (`:1296-1297`). As a result, any arbitrary curve name (including weak/non-standard libgcrypt curves such as `NIST P-192`, `brainpoolP160r1`, `GOST`, or arbitrary raw binary bytes up to ~950 bytes) passes the filter and is forwarded verbatim inside the canonical S-expression to VaultVM's `gpg-agent`/`libgcrypt`, and Edwards/Montgomery curves (`Ed25519`, `Ed448`, `Curve25519`, `X448`) bypass the `comp` requirement.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires opt-in `split-gpg2` AND non-default `allow_keygen = yes` in the VaultVM's `qubes-split-gpg2.conf` (`README.md:145-146` explicitly warns that `allow_keygen` is not security-supported). Under default `allow_keygen = no`, `command_GENKEY` rejects `GENKEY` at `:774`.
- **Decisive verification observation:**
  Calling `inquire_command_D_KEYGEN` (with `allow_keygen = True`) on an S-expression containing an unlisted curve paired with `(flags nocomp)` should raise `Filtered` and write nothing to `agent_writer`. On unpatched code, it passes validation and writes the canonical S-expression containing the unlisted curve bytes to `agent_writer`.
- **Duplicate check:**
  **Already recorded in tracker (not submitted upstream, unfixed in `r44`).** Documented in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md` ("Split-GPG2 skipped the curve list for one curve flag", pointing to `splitgpg2/__init__.py:1283`) and fixed in tracker patch `patches/qubes-app-linux-split-gpg2.patch` (`d4a4e81`), which was not sent upstream.
- **Other tree (`r43`) check:**
  `qubes-app-linux-split-gpg2` is not present separately under `/srv/lanes/qubeswave/trees/r43/`; the same `main` branch (`v1.1.17`) ships for both R4.3 and R4.4.
- **Cross-repo variant check:**
  Ran `qubesidx.py similar r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.inquire_command_D_KEYGEN.check_curve_flags` and `query --tree r44 "allowlist curve check skipped by early return flag validation"`. Checked top hits:
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:validate_ciphertext_sexp` (`:1256-1272`): checks algorithm allowlist strictly before `check_mpi_list` with no early-return flag bypass.
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:verify_keygrip_arguments` (`:670-689`): checks `allow_list` before accepting `--list`, no bypass.
  - `qubes-app-linux-split-gpg/src/gpg-list-options.c:sanitize_option_list` (`:237-256`): unrelated C option filter (no early-return allowlist skip).
- **Confidence:** `high` — unconditional control-flow bug directly visible at lines `:1283-1293`.

---

## LEAD Q44-G-0170-03 | qubes-app-linux-split-gpg2/splitgpg2/__init__.py:1117 | Missing client_writer.drain() in handle_agent_response permits unbounded VaultVM memory growth by a non-reading client

- **Trust boundary & call chain:** `guest -> VaultVM` (compromised frontend AppVM with `qubes.Gpg2` RPC access attacking VaultVM memory availability under default `split-gpg2` configuration).
  Call chain:
  1. `qubes.Gpg2.service:21` -> `main()` (`:1514-1533`) -> `open_stdinout_connection()` (`:1470-1487`, attaches `StdoutWriterProtocol` which implements `_drain_helper()` for `StreamWriter.drain()`).
  2. `GpgServer.run()` (`:433-444`) -> `handle_command()` (`:515-529`) -> e.g. `command_KEYINFO` (`:769-770`) / `command_HAVEKEY` (`:761-766`) / `command_GETINFO` (`:994-1000`) -> `send_agent_command()` (`:1046-1072`) -> `handle_agent_response()` (`:1097-1136`) -> `client_write()` (`:647-649`) -> `self.client_writer.write(data)` (also reachable via `fake_respond()` in `command_SCD:1015`, `command_NOP:948`, `command_SETKEYDESC:943`).
- **Attacker control, vulnerable code, and defect:**
  The client qube controls both its request rate on qrexec stdin and whether it reads responses from qrexec stdout. In `handle_agent_response` (and across the entire `GpgServer` class), `self.client_writer.drain()` is never awaited:
  ```python
        untrusted_res, untrusted_args = extract_args(untrusted_line)
        if untrusted_res in (b'D', b'S'):
            # passthrough to the client
            self.client_write(untrusted_line + b'\n')
            return True
        if untrusted_res in (b'OK', b'ERR'):
            # passthrough to the client and signal command complete
            self.client_write(untrusted_line + b'\n')
            return False
  ```
  When the client stops draining its stdout pipe, the VaultVM pipe buffer fills (~64 KiB) and asyncio triggers `StdoutWriterProtocol.pause_writing()` (`stdiostream.py:32-34`), which merely sets `self._paused = True`. Because neither `handle_agent_response` (for multi-line `D`/`S` bursts like `KEYINFO --list` or `HAVEKEY --list`) nor `handle_command` ever awaits `self.client_writer.drain()`, the event loop continues reading commands from stdin and appending every reply to `client_writer`'s in-memory transport buffer without bound. A single compromised frontend qube (requiring zero user prompts) can grow the VaultVM `splitgpg2` process RSS without limit until the VaultVM OOMs, disrupting the vault and all other qubes using it.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires only the opt-in `split-gpg2` package and a `qubes.Gpg2` policy allowing the compromised client qube to connect to the VaultVM; works under default VaultVM configuration (`allow_keygen = no`, `autoaccept = no`) with zero user interaction (none of `KEYINFO --list`, `HAVEKEY --list`, `GETINFO version`, `SCD SERIALNO`, or `NOP` triggers `request_timer`).
- **Decisive verification observation:**
  With a connected client that stops reading from `stdout` while continuously sending `KEYINFO --list` / `GETINFO version` / `SCD SERIALNO` lines on `stdin`, the server's `client_writer.transport.get_write_buffer_size()` should stay bounded near the asyncio high-water mark once `drain()` backpressure is applied. On unpatched code, `get_write_buffer_size()` and process RSS grow linearly and without bound with the number of client requests.
- **Duplicate check:**
  **Already recorded in tracker (not submitted upstream, unfixed in `r44`).** Documented in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md` ("Split-GPG2 did not wait for a client to read its replies") and fixed in tracker patch `patches/qubes-app-linux-split-gpg2.patch` (`d4a4e81`, adding `await self.client_writer.drain()` in both `handle_command` and `handle_agent_response`), which was not sent upstream.
- **Other tree (`r43`) check:**
  `qubes-app-linux-split-gpg2` is not present separately under `/srv/lanes/qubeswave/trees/r43/`; the same `main` branch (`v1.1.17`) ships for both R4.3 and R4.4.
- **Cross-repo variant check:**
  Ran `qubesidx.py similar r44:qubes-app-linux-split-gpg2/splitgpg2/__init__.py:GpgServer.handle_agent_response` and `query --tree r44 "asyncio StreamWriter write without drain unbounded memory buffer backpressure"`. Checked top hits:
  - `qubes-app-linux-split-gpg2/splitgpg2/stdiostream.py:StdoutWriterProtocol` (`:14-76`): implements `_drain_helper()` specifically for `StreamWriter.drain()`, confirming backpressure was intended but never awaited in `splitgpg2/__init__.py`.
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:handle_command` (`:515-529`) and `client_write` (`:647-649`, in chunk Q44-G-0169): same missing `drain()` root cause across `fake_respond()` and `handle_agent_response()`.
  - `qubes-core-admin/qubes/backup.py:handle_streams` (`:995-1028`): writes chunks in a loop (`stream_out.write(buf)` at `:1026`) without awaiting `stream_out.drain()`, though that helper runs dom0 backup I/O rather than a peer-qube request-amplification loop.
  - `qubes-core-admin/qubes/api/__init__.py:QubesDaemonProtocol.write` (`:543-544`): single-response write with `watch_hangup()` peer-disconnect abort, not an unbounded client-driven reply queue.
- **Confidence:** `high` — grep confirms zero calls to `drain(` anywhere in `qubes-app-linux-split-gpg2/splitgpg2/__init__.py` despite `StdoutWriterProtocol._drain_helper()` existing in `stdiostream.py:62`.
