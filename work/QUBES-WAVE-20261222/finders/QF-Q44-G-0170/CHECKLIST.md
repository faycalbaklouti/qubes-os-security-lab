# Bug-Class Sweep Checklist — Chunk Q44-G-0170

Target: `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:890-1533` (`r44`, `v1.1.17`, 40 functions).

## a. C memory & integer safety
- Pure Python code; no C, `ctypes`, or native FFI calls in this chunk.
- Checked all numeric parsing and length checks:
  - `GpgServer.command_SETHASH` (`splitgpg2/__init__.py:965-975`): uses `sanitize_int(untrusted_alg, 2, 255)`, allowlists via `self.hash_algos` (`{2, 3, 8, 9, 10, 11}`), and checks exact uppercase hex digest length.
  - `GpgServer.inquire_command_D_KEYGEN.validate_bits_len` (`splitgpg2/__init__.py:1278-1280`): validates `nbits` via `sanitize_int(untrusted_bits, 1024, 4096)`.
  - `GpgServer._parse_sexpr` (`splitgpg2/__init__.py:1426-1427`): validates canonical byte-string length via `sanitize_int(length_s, 1, len(rest))`.
  - `GpgServer.agent_write` (`splitgpg2/__init__.py:1090-1093`): enforces `len(data) > MAX_LINE_LENGTH` (1000) and `data[-1] != 0x0a` via explicit `if ...: raise AssertionError(...)` (cannot be stripped by `python3 -O`).
- Checked stream read/write framing (`read_hello:1076`, `handle_agent_response:1111`, `open_stdinout_connection:1476-1485`): `StreamReader` enforces the 64 KiB readline limit; missing write backpressure is recorded under section (h).
- Finding: no memory-corruption or integer-overflow/truncation bugs in this chunk.

## b. Shared memory & double-fetch
- No Xen grant rings, X11 SHM segments, QubesDB keys, or XenStore nodes are accessed.
- Checked VaultVM state refreshes: `update_keygrip_map` (`splitgpg2/__init__.py:891-937`) reloads from local `gpg --list-secret-keys --with-colons` on cache miss in `setkeydesc:845`; `send_agent_command` (`splitgpg2/__init__.py:1052-1054`) opens a short-lived Unix socket to `agent_unrestricted_socket_path` only for `HAVEKEY`/`KEYINFO --list[=N]`.
- Finding: no shared-memory or TOCTOU double-fetch issues.

## c. Path, filename & filesystem safety
- `GpgServer.update_keygrip_map` (`splitgpg2/__init__.py:892-894`): passes `self.homedir_opts()` (`--homedir <gnupghome>`, validated absolute path from local config in `load_config:372`).
- `load_config_files` (`splitgpg2/__init__.py:1490-1511`): reads VaultVM-local `/etc/qubes-split-gpg2.conf`, `$XDG_CONFIG_HOME/qubes-split-gpg2/conf.d/*.conf`, and `$XDG_CONFIG_HOME/qubes-split-gpg2/qubes-split-gpg2.conf`. `client_domain` comes from dom0-provided `QREXEC_REMOTE_DOMAIN` and is used only as a `ConfigParser` section key (`'client:' + client_domain`), not as a filesystem path in this chunk.
- `main` (`splitgpg2/__init__.py:1515`): sets `os.umask(0o0077)` before loading config or opening any files (such as `debug_log` or timestamp files).
- Finding: no path traversal, symlink following, temp-file race, or permission mishandling controlled by a peer qube.

## d. Protocol framing & escaping
- `GpgServer.unescape_D` (`splitgpg2/__init__.py:1358-1370`): splits on `%` and requires at least 2 bytes matching strict uppercase `_hex_regex` (`\A[0-9A-F]+\Z`) after every `%`, closing the QSB-124 unescaped-`%` vector.
- `GpgServer.escape_D` (`splitgpg2/__init__.py:1372-1380`): escapes `%` -> `%25`, `\r` -> `%0d`, and `\n` -> `%0a` in non-double-escaping order.
- `GpgServer.agent_write` (`splitgpg2/__init__.py:1088-1095`): enforces `len(data) <= MAX_LINE_LENGTH` (1000) and trailing `\n` before writing to `gpg-agent`, blocking QSB-124 Assuan line-splitting even if raw `\r` bytes in `D` lines or literal S-expression atoms expand during canonical re-serialization/escaping.
- `GpgServer.send_agent_command` (`splitgpg2/__init__.py:1059-1060`): enforces `command_argument_regex` (`\A[0-9A-Za-z_=. -]*\Z`), preventing CR/LF/percent injection in forwarded commands.
- `GpgServer.parse_sexpr`, `_parse_sexpr`, `serialize_sexpr`, `serialize_item` (`splitgpg2/__init__.py:1387-1453`): parse, validate, and canonically re-serialize S-expressions. Noted three fail-closed non-security parser defects in `_parse_sexpr`:
  1. `if nesting > 20:` (`:1413`) is checked only on closing `)` rather than on opening `(` (`:1429`), and sibling elements recurse linearly (`:1437`), so ~980 `(` or sibling tokens within the 1000-byte Assuan line raise Python `RecursionError` (caught by `handle_inquire:540` `except BaseException:`, closing only the attacker's per-connection process without reaching `gpg-agent`).
  2. Line `:1425` checks `0x30 <= untrusted_arg[0] <= 0x40` instead of `0x39` (matching `:`..`@`), which fails closed in `split(b':', 1)` / `sanitize_int`.
  3. Line `:1432` uses `[0-9a-zA-Z-_]` (character range `Z-_` matching `[\]^_` rather than literal `-`), which fails closed because validators compare against exact allowlisted byte literals.
- Finding: no protocol-injection or Assuan line-splitting bypass found in this chunk.

## e. Command & option injection (Shell/C/Python)
- `GpgServer.update_keygrip_map` (`splitgpg2/__init__.py:892-894`): calls `subprocess.check_output` with an argv list (`shell=False`) and no client-controlled arguments.
- `GpgServer.command_READKEY` (`splitgpg2/__init__.py:1021-1025`): strips at most one `-- `, verifies a single 40-char uppercase hex keygrip, and prepends `-- `.
- `GpgServer.command_PKSIGN` (`splitgpg2/__init__.py:982-986`): allows only `None` or `-- ` followed by a 24-char uppercase hex cache nonce (`cache_nonce_regex`).
- `GpgServer.command_SETHASH` (`splitgpg2/__init__.py:956-979`): reconstructs `b'%d %s'` from validated integer algorithm and hex digest.
- `GpgServer.command_GETINFO` (`splitgpg2/__init__.py:996-997`) and `GpgServer.command_SCD` (`splitgpg2/__init__.py:1012-1013`): exact byte-string allowlists.
- `GpgServer.command_SETKEYDESC` (`:939-943`) and `GpgServer.command_NOP` (`:945-948`): discard client arguments.
- No `eval`, `exec`, `shell=True`, or untrusted environment variable smuggling (`QREXEC_REMOTE_DOMAIN` is set by dom0/qrexec-agent).
- Finding: clean.

## f. Policy, authorization & state machine
- **LEAD Q44-G-0170-01** (`command_PKDECRYPT` at `splitgpg2/__init__.py:950-954`, `command_PKSIGN` at `splitgpg2/__init__.py:981-992`): `update_keygrip_map` (`:909,912`) parses OpenPGP key capabilities (`fields[11]`) into `KeyInfo`/`SubKeyInfo.capabilities`, but neither `command_PKDECRYPT` nor `command_PKSIGN` (nor `command_SETKEY`/`command_SIGKEY` in Q44-G-0169) checks key usage flags before invoking `gpg-agent` on its single shared active key slot (`ctrl->keygrip`). An untrusted frontend qube can select an RSA signing subkey (`[S]`, or primary `[SC]` when `source_keyring_dir=no`) and invoke `PKDECRYPT` to forge valid OpenPGP RSA signatures under `pkdecrypt_autoaccept` or a misleading `PKDECRYPT` confirmation prompt, or invoke `PKSIGN` on an encryption-only (`[E]`) RSA subkey.
- **LEAD Q44-G-0170-02** (`inquire_command_D_KEYGEN.check_curve_flags` at `splitgpg2/__init__.py:1282-1300`): lines `:1283-1285` return early on `if untrusted_flags == [b'nocomp']: return` before validating `untrusted_curve` against `known_eddsa_curves`, `known_safeecdh_curves`, or `known_other_curves` (`:1286-1293`). Under opt-in `allow_keygen = yes`, any curve bytes paired with `(flags nocomp)` bypass both the elliptic-curve allowlist and the Edwards/Montgomery compressed-key requirement.
- Checked `inquire_NEWPASSWD` (`:1141-1152`, only `END` allowed), `inquire_PINENTRY_LAUNCHED` (`:1163-1172`, only `END` allowed), `inquire_KEYPARAM` (`:1154-1161`), `inquire_CIPHERTEXT` (`:1174-1190`), `inquire_command_D_CIPHERTEXT` (`:1240-1275`, exact MPI allowlists with no extra flags), `inquire_command_END` (`:1455-1460`, rejects arguments), `command_BYE` (`:1002-1006`, noted post-close pipelined execution originates in `run():436` in chunk Q44-G-0169).

## g. Network & firewall
- Not applicable: `splitgpg2` uses only qrexec stdin/stdout pipes and local Unix domain sockets (`S.gpg-agent` / `S.gpg-agent.extra`), with no network interfaces, sockets, nftables/iptables rules, or DNS handling.

## h. Error paths & resource exhaustion
- **LEAD Q44-G-0170-03** (`handle_agent_response` at `splitgpg2/__init__.py:1097-1136`, lines `:1117-1123`): writes `D`, `S`, `OK`, and `ERR` responses via `self.client_write(...)` without ever awaiting `self.client_writer.drain()`, even though `open_stdinout_connection` (`:1482-1484`) attaches `StdoutWriterProtocol` for `drain()` flow control. Under default `qubes.Gpg2` configuration (no user prompts needed), a compromised client qube that stops reading stdout and floods `KEYINFO --list` / `HAVEKEY --list` / `GETINFO version` (or `SCD SERIALNO` / `NOP`) grows the VaultVM `splitgpg2` write buffer in RAM without bound until the VaultVM OOMs.
- Checked `send_agent_command` (`:1052-1072`): if `read_hello(reader)` raises before `try:`, temporary unrestricted Unix socket writer relies on GC (local `gpg-agent` error only, not client-controlled).
- Checked `handle_agent_response` (`:1104-1109`): discards remaining agent output cleanly when `client_writer.is_closing()`.
- Checked `inquire_command_D` (`:1343-1344`): `self.seen_data` bounds each inquiry to one `D` line.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/qsb-124-2026.txt`, and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-124** (fixed in `v1.1.16`, audited tree is `v1.1.17`): verified `unescape_D` (`:1358-1370`) and `agent_write` (`:1088-1095`) fully close the unescaped-`%` and overlong-line Assuan command-injection bypass within this chunk.
  - **LEAD Q44-G-0170-01** (`command_PKDECRYPT` / `command_PKSIGN` key usage flags): already reported upstream as `QubesOS/qubes-issues#11366` and open PR `QubesOS/qubes-app-linux-split-gpg2#43`, and documented in tracker `advisories/02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md`; still unfixed in audited `r44` `v1.1.17`.
  - **LEAD Q44-G-0170-02** (`check_curve_flags` `nocomp` bypass): already recorded in tracker `advisories/02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md` and patched in tracker `patches/qubes-app-linux-split-gpg2.patch` (`d4a4e81`); not submitted upstream and still unfixed in audited `r44` `v1.1.17`.
  - **LEAD Q44-G-0170-03** (`handle_agent_response` missing `client_writer.drain()`): already recorded in tracker `advisories/02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md` and patched in tracker `patches/qubes-app-linux-split-gpg2.patch` (`d4a4e81`); not submitted upstream and still unfixed in audited `r44` `v1.1.17`.
