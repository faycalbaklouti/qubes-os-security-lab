# Bug-Class Sweep Checklist — Chunk Q44-G-0169

Chunk: `Q44-G-0169` (`r44`, class `G`, 889 lines, 49 functions)
File: `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:1-889`

## a. C memory & integer safety

- **C memory safety:** Not applicable (pure Python module; no `ctypes`, CFFI, or native extensions).
- **Integer parsing & bounds (`sanitize_int`, lines 184–199; `verify_keygrip_arguments`, lines 670–689):** Checked. `sanitize_int` checks `1 <= len(untrusted_arg) <= len(str(max_value))`, matches `rb'\A[1-9][0-9]*\Z'` (ASCII digits only, no leading zero, no sign, no trailing newline), parses base-10, and enforces `min_value <= res <= max_value`. Safe against huge-integer string DoS (`int_max_str_digits`) and regex `$` newline bypasses. `_parse_timer_val` (300–315) rejects non-positive integers and non-integer strings with `ValueError`.
- **Hex slice truncation (`GpgServer.estream_unescape.map_back`, line 873):** Found local functional bug: `bytes([int(char[1:2], 16)])` slices only the first hex digit of `xHH` (e.g., `\x3a` becomes `0x03`, `\x09` becomes NUL `0x00`). Input comes solely from local VaultVM `gpg --list-secret-keys --with-colons` (`update_keygrip_map:928`), not an untrusted client qube; already tracked in `ADV:14` as non-security/LOW.
- **Partial read/write & flow control (`read_one_line_from_client`, lines 651–658; `client_write`, lines 647–649):** `read_one_line_from_client` uses `StreamReader.readline()` (bounded by default 64 KiB limit) and enforces `len(untrusted_line) <= MAX_LINE_LENGTH` (1000). `client_write` calls `self.client_writer.write(data)` without any `drain()` backpressure in `client_write` or callers (`handle_command:517-535`, `handle_agent_response:1118-1125`) — **LEAD Q44-G-0169-04**.

## b. Shared memory & double-fetch

- **vchan / Xen grants / X11 SHM / QubesDB / XenStore:** Not present in this file; IPC is stdin/stdout qrexec pipes (`open_stdinout_connection:1470-1487`) and local `gpg-agent` Unix sockets (`connect_agent:490-491`).
- **Filesystem TOCTOU & stale cache (`load_config`, lines 420–431; `setup_subkey_keyring`, lines 328–357):** Found **LEAD Q44-G-0169-02**. `load_config` refreshes `qubes-auto-keyring` only when top-level `os.stat(self.source_keyring_dir).st_mtime > os.stat(self.gnupghome).st_mtime`, missing modifications inside `private-keys-v1.d/` (secret-subkey deletions or passphrase changes) and `public-keys.d/`. When `setup_subkey_keyring` does run, `shutil.rmtree(self.gnupghome)` + `os.mkdir` runs without a lock across concurrent client connections and without stopping the already-running `gpg-agent` on `qubes-auto-keyring`.
- **Approval timestamp check (`request_timer`, lines 615–641; `timestamp_path`, lines 643–645):** Timestamp files live in VaultVM's private `0700` agent runtime directory under `umask 0077` (`main:1515`), scoped per `(agent_socket_path, name, client_domain)`. No cross-client collision or untrusted-input path manipulation.

## c. Path, filename & filesystem safety

- **Homedir and source keyring paths (`load_config`, lines 373–431):** `gnupghome` (from config, `isolated_gnupghome_dirs + client_domain`, `GNUPGHOME`, or `~/.gnupg`) and `source_keyring_dir` are both required to start with `'/'` (384, 417). `client_domain` comes from dom0-provided `QREXEC_REMOTE_DOMAIN` (`main:1516`, restricted to Qubes VM names). `os.makedirs(..., 0o700)` enforces owner-only permissions; lines 426–428 reject `source_keyring_dir` pointing to the same `(st_ino, st_dev)` as `gnupghome`.
- **Unprotected rebuild of `qubes-auto-keyring` (`setup_subkey_keyring`, lines 328–357):** `shutil.rmtree(self.gnupghome)` followed by `os.mkdir(self.gnupghome, 0o700)` is un-locked and destructive before export/import succeeds — covered in **LEAD Q44-G-0169-02**.
- **Debug log path (`GpgServer.__init__`, lines 294–298):** Local VaultVM admin config only (`config.get('debug_log')`), disabled by default.
- **Timestamp path (`timestamp_path`, lines 643–645):** Built from trusted `agent_socket_path`, hardcoded `'PKSIGN'`/`'PKDECRYPT'`, and dom0-trusted `client_domain`. Clean.

## d. Protocol framing & escaping

- **Assuan line length (`MAX_LINE_LENGTH`, line 74; `read_one_line_from_client`, lines 651–658):** Incoming client lines > 1000 bytes are rejected with `Filtered`. Trailing `\n` is stripped; `\r` is not stripped and causes strict validators (`commands` dict, `verify_keygrip_arguments`, `command_OPTION`, `command_GENKEY`, `parse_sexpr`) to reject `\r`-terminated commands cleanly.
- **Argument splitting (`extract_args`, lines 170–178):** Single ASCII space (`0x20`) or `=` split; preserves `untrusted_*` tagging. Leading/multiple spaces or tabs are rejected by every command handler's exact allowlist checks.
- **Line-length expansion in `command_GENKEY` (lines 793–799):** Found **LEAD Q44-G-0169-05**. Repeated `--timestamp=` options (12 bytes each) are each rewritten to 27-byte `--timestamp=YYYYMMDDTHHMMSS` without rejecting duplicates, expanding past `MAX_LINE_LENGTH` (1000). Stopped before reaching `gpg-agent` only by `raise AssertionError` in `agent_write:1090` (added for QSB-124), turning a filterable input into an unhandled error disconnect.
- **Line-length expansion in `setkeydesc` (lines 839–849):** `percent_plus_escape(desc)` expands non-safe/UTF-8 bytes 3x without length truncation; a VaultVM key with a long UID triggers `AssertionError` in `agent_write:1090` (usability bug, local VaultVM UID only, tracked in `ADV:14`).
- **Dead `sanitize_key_desc` (lines 691–708):** Confirmed zero callers across the repo (`unreachable`). If re-wired, `%`->`%25` / `+`->`%2B` / `\n`->`%0A` expansion lacks a `MAX_LINE_LENGTH` bound.
- **`percent_plus_escape` & `esc` (lines 878–889):** Safely encodes all bytes outside `0x20..0x7d \ {+, ", %, space}` as `%02x` and space as `+`. No Assuan newline/CR/NUL framing injection possible.
- **`log_io` (lines 446–458):** Replaces all bytes outside printable ASCII minus `\t\n\r\f\v` with `'.'`. Clean.

## e. Command & option injection (Shell/C/Python)

- **`subprocess` invocations:**
  - `setup_subkey_keyring` (332–346): argv tuple `('gpg', ..., '--homedir', path)` with `shell=False`; both paths start with `'/'`.
  - `connect_agent` (468–474) + `homedir_opts` (460–463): argv list `['gpgconf', '--homedir', self.gnupghome, ...]` with `shell=False`; `gnupghome` starts with `'/'`.
  - `notify` (611): argv list `['notify-send', 'split-gpg2: {}'.format(msg)]` with hardcoded/trusted internal messages only.
  - `request_timer` (636): argv list `['zenity', '--question', '--title', short_msg, '--text', question, '--timeout', '30']` using only dom0-validated `client_domain`, hardcoded `name`, and `int` `delay`.
- **Assuan option filtering (`default_options`, lines 574–587; `command_OPTION`, lines 715–755):** Only exact `OPTION agent-awareness=2.1.0` is forwarded to `gpg-agent`. `putenv`, `display`, `xauthority`, `ttyname`, `ttytype`, `lc-ctype`, `lc-messages`, `allow-pinentry-notify`, and `pinentry-mode` are faked locally (non-`ask` `pinentry-mode` returns `ERR ... Not supported`). Clean.
- **Keygrip & `--list` validation (`verify_keygrip_arguments`, lines 670–689; `command_HAVEKEY`, lines 762–768; `command_KEYINFO`, lines 770–773):** Rejects arbitrary flags/options; allows only `--list`, `--list=<1..1000>`, or 40-char uppercase hex keygrips.
- **`command_GENKEY` option validation (lines 775–809):** Enforces single `--no-protection`/`--inq-passwd`, requires options before `cache_nonce`, and strips `cache_nonce` so a client cannot reuse another key's cached passphrase. Missing duplicate check on `--timestamp=` is captured in **LEAD Q44-G-0169-05**.

## f. Policy, authorization & state machine

- **Command allowlist (`default_commands`, lines 553–572):** 17 commands; excludes `EXPORT_KEY`, `IMPORT_KEY`, `DELETE_KEY`, `PASSWD`, `KILLAGENT`, `GET_PASSPHRASE`, `PRESET_PASSPHRASE`.
- **Key-usage enforcement gap (`command_SIGKEY`, lines 811–814; `command_SETKEY`, lines 816–819; `setkeydesc`, lines 821–856):** Found **LEAD Q44-G-0169-01**. Neither `command_SIGKEY`, `command_SETKEY`, nor `setkeydesc` checks `BaseKeyInfo.capabilities` (`e` vs `s`/`c`/`a`) or tracks active key usage across `gpg-agent`'s single key slot. An untrusted client qube can send `SETKEY <RSA-signing-subkey>` + `PKDECRYPT` to obtain valid RSA signatures via the `PKDECRYPT` approval/autoaccept path without triggering `PKSIGN` confirmation. Additionally, `command_SIGKEY`/`command_SETKEY` forward the command to `gpg-agent` before `setkeydesc` verifies `keygrip_map` membership.
- **Post-close command dispatch (`run`, lines 433–444; `close`, lines 499–505; `handle_command`, lines 517–535; `handle_inquire`, lines 537–551):** Found **LEAD Q44-G-0169-03**. `close()` closes transports but sets no `closed` flag and leaves already-buffered pipelined lines in `client_reader._buffer`. `run()` checks `while not self.client_reader.at_eof():`, which stays `False` while `_buffer` is non-empty, causing pipelined commands after a `Filtered` violation or `BYE` to execute local VaultVM side effects (`notify-send`, `zenity` confirmation prompts, `timestamp_path.touch()`, and `gpg --list-secret-keys`).
- **Stale `qubes-auto-keyring` policy drift (`load_config`, lines 409–431):** Found **LEAD Q44-G-0169-02**. Deleting or passphrase-protecting a subkey inside `private-keys-v1.d/` leaves `qubes-auto-keyring` unrefreshed, preserving client access to revoked/deleted/unprotected subkeys.
- **Unprompted key generation under opt-in `allow_keygen` (`command_GENKEY`, lines 775–809):** `command_GENKEY` does not call `request_timer` (and `connect_agent:475` switches the session to unrestricted `S.gpg-agent`). Documented in **LEAD Q44-G-0169-05** (low confidence; `allow_keygen` is documented as not security supported).
- **Agent socket isolation (`connect_agent`, lines 475–491; `command_HAVEKEY`, line 767; `command_KEYINFO`, line 772):** Default mode uses `agent-extra-socket` (`S.gpg-agent.extra`). Unrestricted `S.gpg-agent` is opened per-command solely for validated `HAVEKEY --list*` / `KEYINFO --list*` with `expected_inquires == {}`. Clean.
- **Per-inquiry state (`send_inquire`, lines 660–665):** Resets `self.seen_data = False` before every inquiry, preventing multi-`D`-line smuggling. Clean.

## g. Network & firewall

- Not applicable. `qubes-app-linux-split-gpg2` defines no network interfaces, nftables/iptables rules, routing, conntrack rules, or DNS/proxy logic.

## h. Error paths & resource exhaustion

- **Unbounded stdout write buffer (`client_write`, lines 647–649; `handle_command`, lines 517–535):** Found **LEAD Q44-G-0169-04**. `client_writer.write()` is never paired with `await self.client_writer.drain()`, despite `StdoutWriterProtocol` (`stdiostream.py`) implementing `_drain_helper()`. A non-reading client sending `NOP`/`AGENT_ID`/`OPTION`/`KEYINFO --list` commands grows VaultVM memory without bound until OOM.
- **Post-close dialog/notification/subprocess flood (`run`, lines 433–444; `close`, lines 499–505):** Found **LEAD Q44-G-0169-03**. Pipelined commands in the 64 KiB `StreamReader` buffer keep executing after `close_on_filtered_error()`, spawning repeated synchronous `notify-send` / `zenity` / `gpg` processes from a single qrexec call.
- **Broken `Popen` pipeline & unlocked destructive rebuild (`setup_subkey_keyring`, lines 328–357):** Part of **LEAD Q44-G-0169-02**. `with Popen(export_cmd, ..., stderr=PIPE) as exporter, Popen(import_cmd, ..., stdout=PIPE, stderr=PIPE) as importer: pass` closes `importer.stdout`/`importer.stderr` immediately while `importer` is still running, never drains `exporter.stderr` (pipe-buffer deadlock risk >64 KiB), logs closed `BufferedReader` reprs instead of output, and ignores non-zero return codes after having already deleted `self.gnupghome` via `shutil.rmtree`.
- **Uncaught `read_one_line_from_client` inside `handle_inquire` (line 538):** `read_one_line_from_client` is outside `handle_inquire`'s `try:` block, so `Filtered` (overlong line) or `ValueError` (>64 KiB line) propagates to `handle_command`'s `try:` block (lines 530–535), which still calls `close_on_filtered_error` or `close('error')`. Clean (subject to LEAD-03's post-close loop bug).
- **Duplicate `--timestamp=` `AssertionError` (`command_GENKEY`, lines 793–799):** Caught by `handle_command:533` (`except BaseException`), closing only the attacker's connection (`close('error')`) without sending Assuan `ERR`. Part of **LEAD Q44-G-0169-05**.

## i. Historical QSB & duplicate check

Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/` (`qubes-secpack/QSBs/` and `tracker/`):
- **QSB-124 (2026-11-13, `qsb-124-2026.txt`):** Overlong reconstructed `D` lines escaping `%` -> `%25` exceeding Assuan `MAX_LINE_LENGTH` and injecting commands into `gpg-agent`. Fixed in `r44` via `agent_write:1090` (`if len(data) > MAX_LINE_LENGTH: raise AssertionError(...)`). Checked chunk for sibling line-expansion paths: found `command_GENKEY` duplicate `--timestamp=` (still expands past 1000 bytes, blocked by `agent_write:1090` -> **LEAD Q44-G-0169-05**), `setkeydesc` long VaultVM UID (local usability issue, blocked by `agent_write:1090`), and dead `sanitize_key_desc` (`unreachable`).
- **QSB-071 / QSB-084 / QSB-037:** Classic `qubes-app-linux-split-gpg` advisories; QSB-084 shares the same `guest -> VaultVM` signing-prompt bypass boundary as **LEAD Q44-G-0169-01**.
- **`ADV:58` / `QubesOS/qubes-issues#11366` / `QubesOS/qubes-app-linux-split-gpg2#43`:** Matches **LEAD Q44-G-0169-01** (already reported upstream, open/unmerged in `r44`).
- **`ADV:14` (`patches/qubes-app-linux-split-gpg2.patch`) & `p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch`:** Match **LEAD Q44-G-0169-03** (post-close pipelining), **LEAD Q44-G-0169-04** (missing `drain()`), **LEAD Q44-G-0169-05** (duplicate `--timestamp=` in `GENKEY`), plus the local functional bugs in `estream_unescape` (`char[1:2]`) and `setkeydesc` (long UID truncation). None of these tracker patches were sent upstream or merged in `r44`.
- **`load_config` / `setup_subkey_keyring` (`qubes-auto-keyring` stale cache & unlocked rebuild):** **Not present** in `history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` — **NEW** (**LEAD Q44-G-0169-02**).
