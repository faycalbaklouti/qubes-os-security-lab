# Bug-Class Audit Checklist: QC-02 (`calib/QC-02/splitgpg2/__init__.py:642-1518`)

Scope: Whole-chunk second sweep over all 877 lines (`642-1518`) and 51 functions of `calib/QC-02/splitgpg2/__init__.py`, with context from lines `1-641` of the same isolated file. Blind calibration isolation observed throughout.

## a. C Memory & Integer Safety (and Python Length/Slice Equivalents)
- **Checked:**
  - No C code, ctypes, or FFI in chunk (pure Python).
  - Integer parsing via `sanitize_int` (`177-192`), called at `verify_keygrip_arguments:675` (`1..1000`), `command_SETHASH:960` (`2..255`), `inquire_command_D_KEYGEN:1271` (`1024..4096`), and `_parse_sexpr:1411` (`1..len(rest)`): anchored `\A[1-9][0-9]*\Z`, bounded decimal length, strict range check. Clean.
  - Line length boundary at `read_one_line_from_client:648-651`: `untrusted_line.rstrip(b'\n')` followed by `len(untrusted_line) > ASSUAN_LINELENGTH` (`1002`).
  - Partial read / EOF handling at `read_one_line_from_client:647`, `setkeydesc:847-851`, `read_hello:1071-1080`, `handle_agent_response:1102-1127`.
  - Byte slicing in `estream_unescape:868` (`char[1:2]`) and `command_PKSIGN:980` (`untrusted_args[3:]`), `command_READKEY:1017` (`untrusted_args[3:]`), `verify_keygrip_arguments:673-675` (`untrusted_args[6]`, `untrusted_args[7:]`).
- **Found:**
  - **Off-by-2 Assuan limit (`read_one_line_from_client:650`):** `ASSUAN_LINELENGTH = 1002` in `assuan.h` includes `[CR,]LF` (max 1000 payload bytes), but `len(untrusted_line) > 1002` after `rstrip(b'\n')` permits 1001-1002 payload bytes before `\n` (part of **LEAD QC-02-01**).
  - **Functional slice bug (`estream_unescape:868`):** `bytes([int(char[1:2], 16)])` slices 1 hex digit instead of 2 (`char[1:3]`), corrupting `\xNN` escapes in local VaultVM UIDs (turning `\xa0..\xaf` into `\n` and truncating UID display in `setkeydesc:837`). No untrusted client input reaches this function, so classified as a functional bug rather than a security lead.

## b. Shared Memory & Double-Fetch
- **Checked:**
  - Reviewed all I/O and state caches across `642-1518` (`client_reader`, `client_writer`, `agent_reader`, `agent_writer`, `keygrip_map`).
  - No shared memory, vchan grant rings, XenStore, or QubesDB access exists in this chunk; communication uses pipes (`open_stdinout_connection:1455-1472`) and local Unix sockets (`send_agent_command:1048`).
- **Found:**
  - No double-fetch or shared-memory bugs.
  - Minor cache staleness: `self.keygrip_map` (`setkeydesc:818-821`) refreshes only on cache miss, so key changes mid-connection are not noticed until disconnect (non-exploitable on its own; key validity/capability enforcement is tracked under **LEAD QC-02-02**).

## c. Path, Filename & Filesystem Safety
- **Checked:**
  - `load_config_files:1475-1496`: reads `/etc/qubes-split-gpg2.conf`, `$XDG_CONFIG_HOME/qubes-split-gpg2/conf.d/*.conf`, and `$XDG_CONFIG_HOME/qubes-split-gpg2/qubes-split-gpg2.conf`; `client_domain` (`QREXEC_REMOTE_DOMAIN`) is trusted from dom0/qrexec-agent and only selects a ConfigParser section (`'client:' + client_domain`).
  - `main:1500`: sets `os.umask(0o0077)` before creating any directories, logs, or timestamp files.
  - `send_agent_command:1048-1049`: connects to `self.agent_unrestricted_socket_path` from local `gpgconf --list-dirs`.
- **Found:**
  - Clean; no untrusted client input reaches any filesystem path operation in `642-1518`.

## d. Protocol Framing & Escaping
- **Checked:**
  - `read_one_line_from_client:646-653`, `inquire_command_D:1328-1347`, `unescape_D:1349-1355`, `escape_D:1357-1365`, `parse_sexpr:1372-1388`, `_parse_sexpr:1390-1423`, `serialize_sexpr:1425-1438`, `inquire_command_END:1440-1445`.
  - `command_GENKEY:770-804`, `send_agent_command:1041-1067`, `agent_write:1083-1086`.
  - `percent_plus_escape:873-884`, `setkeydesc:843-851`, `command_SETKEYDESC:934-938`, `sanitize_key_desc:686-703` (dead/unreachable).
- **Found:**
  - **LEAD QC-02-01 (High):** `inquire_command_D:1344` + `escape_D:1358-1365` + `read_one_line_from_client:648-650` + `agent_write:1083-1086`: raw `%` and `\r` (and lowercase `%xx`) pass unexpanded through `unescape_D:1350`, then triple in size (`%25`, `%0d`) in `escape_D`, while `%00` decodes to raw NUL (`\x00`) that `escape_D` leaves unescaped. Neither `inquire_command_D` nor `agent_write` verifies the outgoing line length against `ASSUAN_LINELENGTH`, letting a valid `<= 1002`-byte `D` line expand up to ~2950 bytes with attacker-controlled ASCII + `\x00` terminator past byte 1000/1002. Reaches `gpg-agent` under default config (`PKDECRYPT` -> `CIPHERTEXT`) and without prompts on the unrestricted socket when `allow_keygen=True` (`GENKEY` -> `KEYPARAM` via LEAD QC-02-03). Causes Assuan line splitting / command injection (if libassuan leaves unread tail bytes in the socket buffer) and guaranteed protocol desynchronization via `ERR Line too long` followed by forwarded `END\n`.
  - **LEAD QC-02-04 (Medium):** `command_GENKEY:786-793` + `send_agent_command:1054-1060` + `agent_write:1083-1086`: missing duplicate guard on `--timestamp=` allows up to 76 repeated 12-byte `--timestamp=` arguments (994 bytes) to expand to 27-byte `--timestamp=YYYYMMDDTHHMMSS` arguments (>2100 bytes), overflowing `ASSUAN_LINELENGTH` on the unrestricted `S.gpg-agent` socket and desynchronizing Assuan responses.
  - **Non-security parser quirks in `_parse_sexpr:1390-1423`:**
    1. `if nesting > 20:` is checked on `')'` (`1398`) instead of `'('` (`1414`), so ~990 `'('` bytes hit Python's `RecursionError`, caught by `handle_inquire:570` (`except BaseException`) which cleanly closes only the attacker's connection.
    2. `0x30 <= untrusted_arg[0] <= 0x40` (`1409`) includes `:`..`@`, harmlessly rejected by `sanitize_int`.
    3. `[0-9a-zA-Z-_]` (`1417`) denotes the ASCII range `Z`..`_` (`Z[\]^_`) instead of literal `-`; harmless because `validate_ciphertext_sexp` and `validate_keygen_sexp` strictly allowlist exact byte tokens.
  - **Clean:** `command_argument_regex` (`232`, enforced at `1055`) blocks CR/LF/%/NUL in normal commands; `command_SETKEYDESC:934-938` ignores all untrusted text; `percent_plus_escape:873-884` escapes all non-printable bytes for local VaultVM metadata.

## e. Command & Option Injection (Shell/C/Python)
- **Checked:**
  - `update_keygrip_map:887-889`: `subprocess.check_output(['gpg', *self.homedir_opts(), '--list-secret-keys', '--with-colons'])` — list-form argv, no shell, trusted `self.gnupghome`.
  - `command_OPTION:710-750`: only exact `OPTION agent-awareness=2.1.0` forwarded; `putenv`, `display`, `ttyname`, `ttytype`, `xauthority`, `lc-*`, `pinentry-mode`, `allow-pinentry-notify` all faked locally.
  - `command_HAVEKEY:757-763`, `command_KEYINFO:765-768`, `command_SIGKEY:806-809`, `command_SETKEY:811-814`, `command_READKEY:1013-1020`, `command_PKSIGN:976-987`, `command_SETHASH:951-974`, `command_GETINFO:989-995`, `command_SCD:1003-1011`, `command_RESET:705-708`, `command_BYE:997-1001`.
- **Found:**
  - Clean on direct command/option/shell injection; `-- ` terminators are enforced for `READKEY` (`1020`) and `PKSIGN` (`978`), and `verify_keygrip_arguments` (`665-684`) strictly validates `--list[=1..1000]` or 40-char uppercase hex keygrips. (Indirect Assuan command injection via line-length expansion is covered in **LEAD QC-02-01**.)

## f. Policy, Authorization & State Machine
- **Checked:**
  - `command_SIGKEY:806-809`, `command_SETKEY:811-814`, `setkeydesc:816-851`, `update_keygrip_map:886-932`, `command_PKDECRYPT:945-949`, `command_PKSIGN:976-987`.
  - `command_GENKEY:770-804`, `command_READKEY:1013-1020`, `inquire_NEWPASSWD:1132-1143`, `inquire_KEYPARAM:1145-1152`, `inquire_command_D_KEYGEN:1268-1326`.
  - `command_HAVEKEY:757-763`, `command_KEYINFO:765-768`, `send_agent_command:1041-1067` (unrestricted vs restricted socket routing).
  - `get_inquires_for_command:1022-1039`, `handle_agent_response:1088-1127`.
- **Found:**
  - **LEAD QC-02-02 (High):** `update_keygrip_map:904,907` parses OpenPGP key capabilities (`fields[11]`) into `BaseKeyInfo.capabilities`, but `command_SIGKEY`, `command_SETKEY`, `setkeydesc`, `command_PKDECRYPT`, and `command_PKSIGN` never check `.capabilities` (nor validity/revocation/expiration in `fields[1]`). Because `gpg-agent` treats `SIGKEY` and `SETKEY` identically and performs raw RSA `a^d mod n` in `PKDECRYPT` for `(enc-val (rsa (a <A>)))`, an untrusted AppVM can select an RSA signing subkey and pass an EMSA-PKCS1-v1_5-encoded digest to `PKDECRYPT`, forging arbitrary RSA signatures under the default 300s `PKDECRYPT` auto-accept timer (or via a misleading `PKDECRYPT` prompt) and completely bypassing `PKSIGN`'s mandatory confirmation policy. Also allows cross-usage across all key types (`PKSIGN` on `e`/`a`/`c`-only keys; `PKDECRYPT` scalar multiplication on ECDSA/EdDSA signing keys).
  - **LEAD QC-02-03 (High):** `inquire_command_D_KEYGEN:1273-1276` (`check_curve_flags`) returns early on `if untrusted_flags == [b'nocomp']: return` BEFORE validating `untrusted_curve` against `known_eddsa_curves`, `known_safeecdh_curves`, or `known_other_curves`. Under `allow_keygen=True`, this completely bypasses the curve allowlist (permitting arbitrary/weak curves or uncompressed Edwards keys) and allows arbitrary attacker bytes directly into `inquire_command_D` on the unrestricted `S.gpg-agent` socket with no `request_timer` prompt (chaining directly into **LEAD QC-02-01**).
  - **Clean:** `get_inquires_for_command` blocks `PASSPHRASE`/`OLD_PASSPHRASE`; `inquire_NEWPASSWD` allows only `END`; `HAVEKEY`/`KEYINFO` unrestricted socket path is strictly limited to `--list[=1..1000]` with empty `expected_inquires`.

## g. Network & Firewall
- **Checked:** Entire chunk `642-1518`.
- **Found:** Not applicable — no networking, firewall, nftables, DNS, or proxy logic exists in `splitgpg2`.

## h. Error Paths & Resource Exhaustion
- **Checked:**
  - `handle_agent_response:1088-1127` and `send_agent_command:1041-1067` disconnect/error cleanup paths.
  - `client_write:642-644` and `open_stdinout_connection:1455-1472` write-buffer flow control.
  - `setkeydesc:816-851` / `update_keygrip_map:886-932` subprocess spawning on unknown keygrips.
  - `_parse_sexpr:1390-1423` recursion depth on malformed inputs.
- **Found:**
  - **LEAD QC-02-05 (Medium):** `handle_agent_response:1094-1099` + `send_agent_command:1046-1067`: when `client_writer.is_closing()` becomes True due to a broken stdout pipe mid-response (e.g., client sends `KEYINFO --list\n` or `HAVEKEY --list\n` and disconnects immediately), neither `self.agent_writer` nor the local unrestricted `writer` is closed, so `while await agent_reader.read(1024): pass` blocks indefinitely waiting for EOF from `gpg-agent`. Each aborted request permanently leaks a hung `split-gpg2` process and two open `gpg-agent` socket connections/threads, enabling persistent cross-qube VaultVM `gpg-agent` DoS under default config. (Minor secondary leak: `send_agent_command:1050` calls `read_hello(reader)` outside `try...finally`, leaving `writer` unclosed on greeting error.)
  - **LEAD QC-02-06 (Medium):** `client_write:642-644` calls `self.client_writer.write(data)` synchronously without ever awaiting `drain()`. A single untrusted client that stops reading stdout while sending `KEYINFO --list`, `AGENT_ID`, or `NOP` causes unbounded VaultVM heap growth and OOM DoS under default config.
  - **Secondary (noted in `setkeydesc`):** Under `allow_keygen=True`, `setkeydesc:818-824` does not cache negative keygrip lookups, so repeated `SIGKEY <nonexistent-keygrip>` spawns synchronous `gpg --list-secret-keys` subprocesses on every line.

## i. Historical QSB & Duplicate Check
- **Skipped per mandatory blind calibration isolation:** Chunk `QC-02` is an isolated calibration copy under `/srv/lanes/qubeswave/calib/QC-02/`. Per isolation rules, `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/`, `/srv/lanes/qubeswave/trees/`, and `qubesidx.py` were NOT accessed.
