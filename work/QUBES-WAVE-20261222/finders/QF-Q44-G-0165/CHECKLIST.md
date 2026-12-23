# Bug-Class Sweep Checklist: Q44-G-0165

Chunk: `qubes-app-linux-split-gpg/src/gpg-client.c:1-123` and `qubes-app-linux-split-gpg/src/gpg-common.c:1-567` (tree `r44`, version `2.0.89`).

## a. C Memory & Integer Safety
- Checked `gpg-client.c:58-79`: `hdr.command` (`COMMAND_MAX_LEN = 1024`) serialization checks `(size_t)COMMAND_MAX_LEN - (size_t)len < the_len` before `memcpy` and `len + 2 < COMMAND_MAX_LEN` before `strcpy("-")`; `hdr.len` stays `< COMMAND_MAX_LEN`, `hdr.command` is zero-initialized (no uninitialized struct padding in `struct command_hdr`). Clean.
- Checked `gpg-common.c:39-67` (`validate_fd_argument`): digit-only check, rejects leading zeros, length `<= 4`, `strtol` range `0..9999`, final bound `< MAX_FD_VALUE` (`1024`). Clean.
- Checked `gpg-common.c:69-107` (`add_fd_to_list`): enforces `*list_count < MAX_FDS - 1` (`15 < 16`) before writing `list[(*list_count)++]`. Clean.
- Checked `gpg-common.c:145-226` (`validate_utf8_char`): pointer increments occur only after confirming prior bytes are non-NUL via range checks; no OOB read past NUL terminator. Minor fail-closed functional defect: `case 0xF4` (`gpg-common.c:209-214`) omits `total_size = 4`, returning `0` and rejecting valid U+100000..U+10FFFF strings.
- Checked `gpg-common.c:320-326, 345-365` (`parse_options`): verifies non-NULL `argv[0..argc-1]`, NULL `argv[argc]`, and `delta <= len` before `memcmp`. Clean.
- Checked `gpg-common.c:470-567` (`move_fds`, `dup_over_fd`, `prepare_pipes_and_run`): asserts `0 <= count <= MAX_FDS`, guards negative FDs and `input_fds_count`/`output_fds_count <= MAX_FDS`. Clean.

## b. Shared Memory & Double-Fetch
- No vchan grant rings, X11 SHM, or shared memory mappings are touched in `gpg-client.c` or `gpg-common.c`. `gpg-server.c` reads `command_hdr` into a local struct before passing pointers into `parse_options`, so no cross-domain TOCTOU/double-fetch applies. Clean.

## c. Path, Filename & Filesystem Safety
- Checked `gpg-client.c:41-56`: opens at most one local filename in the untrusted client AppVM (minor intra-VM quirk: if fd `0` is closed before launch, `input_file == 0` causes `dup2(0, 0)` + `close(0)` to close stdin; no cross-boundary impact).
- Checked `gpg-common.c:119-142` (`handle_opt_verify`): server branch (`!is_client`) requires exact `/dev/fd/` prefix (`135`) plus canonical decimal FD `>= 3` and `< 1024` (`137`), blocking path traversal or arbitrary VaultVM file reads.
- Checked `gpg-common.c:423-427`: `--output`/`-o` is strictly restricted to `"-"` on server and client, preventing VaultVM file writes via `-o`.
- Checked `gpg-common.c:514`: opens `/dev/null` with `O_RDONLY | O_NOCTTY | O_CLOEXEC | O_NOFOLLOW`. Clean.
- Checked `gpg-common.c:366-433`: allowing `--trusted-key` and unfiltered `--trust-model` causes VaultVM `gpg2` to persistently modify `~/.gnupg/trustdb.gpg` and create/write `~/.gnupg/tofu.db` (see Leads `Q44-G-0165-01` and `Q44-G-0165-02`).

## d. Protocol Framing & Escaping
- Checked `gpg-client.c:58-79, 108-112`: NUL-delimited `command_hdr` serialization matches `gpg-server.c:44-57` parsing (`hdr.command[0] == '\0'`, `hdr.command[hdr.len] == '\0'`).
- Checked `gpg-common.c:230-248` (`sanitize_string_from_vm`): rejects ASCII control chars `< 0x20`, `0x7F`, and invalid UTF-8. Unicode C1 controls (`U+0080..U+009F`) pass `validate_utf8_char`, but `untrusted_argv` is never rendered in a VaultVM terminal or GUI prompt (`gpg2` runs with `--no-tty --batch` and stdout/stderr are piped back to the client). Clean.
- Checked `gpg-common.c:428-433`: `--list-options`, `--verify-options`, and `--export-options` delegate to `sanitize_option_list` (`gpg-list-options.c`) with explicit allow-lists (`gpg-common.c:260-307`), blocking `show-keyring` and `export-dane`. Clean.

## e. Command & Option Injection (Shell/C/Python)
- Checked `gpg-client.c:94-100`: `QREXEC_CLIENT_PATH` env override runs only inside the untrusted client AppVM (non-setuid). `gpg-server` calls `execv(run_file, run_argv)` (`gpg-common.c:552`) with trusted `argv[1]` (`/usr/bin/gpg2`) and no shell.
- Checked `gpg-common.c:328-365` (`parse_options`): uses leading `'+'` in `gpg_short_options` (no argument permutation), validates `lastarg` against `gpg_long_options[longindex].name` to reject abbreviated long options (`357-361`), and verifies all 95 allowed options and all short options match GnuPG 2.4.4 argument arity (`has_arg`) and short-option bundling semantics (`-o-`, `-ao-`, `-r...`).
- Checked `gpg-common.c:434-446`: rejects `-`-prefixed non-option arguments (other than `"-"`) unless options were explicitly terminated by `"--"`.
- Checked `gpg-common.c:375-385`: rejects mixing `userid_args == true` and `userid_args == false` commands (`gpg_commands[]`), and restricts `--ignore-time-conflict` to `--verify` without other commands (`451-452`). Clean.

## f. Policy, Authorization & State Machine
- **LEAD Q44-G-0165-01 (`gpg-common.c:366-374`, `gpg-common.h:209`)**: `parse_options` permits `--trusted-key` (`opt_trusted_key`) from an untrusted client AppVM, letting it permanently mark any public key in the VaultVM keyring as ultimately trusted in `trustdb.gpg` for all clients.
- **LEAD Q44-G-0165-02 (`gpg-common.c:366-433`, `gpg-common.h:208`)**: `parse_options` permits `--trust-model` (`opt_trust_model`) with no value filter, letting an untrusted client AppVM permanently rewrite the trust model stored in VaultVM's `trustdb.gpg` (`classic`/`pgp`) or create and populate `~/.gnupg/tofu.db` (`tofu`/`tofu+pgp`).
- Checked FD option state (`gpg-common.c:404-419, 69-107`): `seen_status_fd`, `seen_logger_fd`, and `seen_attribute_fd` prevent duplicate `--*-fd` options (QSB-084); `add_fd_to_list` prevents bidirectional FD reuse (input vs output). Sharing one output FD across `--status-fd`/`--logger-fd`/`--attribute-fd` was checked against `gpg2` 2.4.4 (`dup()` preserves the original FD without closing it mid-run, and output only returns to the client). Clean.

## g. Network & Firewall
- Not applicable to this chunk (`gpg-client.c` and `gpg-common.c` perform local pipe/FD management and option filtering over qrexec; `gpg-server.c:82` also forces `--disable-dirmngr`). Clean.

## h. Error Paths & Resource Exhaustion
- Checked `gpg-common.c:470-567` (`move_fds`, `dup_over_fd`, `prepare_pipes_and_run`): `dup_over_fd` reserves all target FDs with `F_DUPFD_CLOEXEC` before `pipe2(O_CLOEXEC)` so pipe FDs never collide with `dest_fds`; failures exit immediately (`exit(1)` / `_exit(1)`). Minor non-security note: parent in `prepare_pipes_and_run` does not close up to 4 `/dev/null` placeholder FDs created by `dup_over_fd` before entering `process_io`, bounded by `<= 4` FDs per short-lived request process.
- Checked `gpg-common.c:314-317`: sets `FIOCLEX` on FDs `0, 1, 2` on server so `gpg2` cannot inherit raw qrexec FDs. Clean.

## i. Historical QSB & Duplicate Check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-071 (2021)**: option-arity mismatches (`--s2k-*`, `--export-ssh-key`, `--with-colons`, `--default-recipient`, `--display`). Verified fixed in `r44` (all 95 allowed options and short options match GnuPG 2.4.4 arity; abbreviations blocked at `gpg-common.c:357`).
  - **QSB-084 (2022)**: `--command-fd` and repeated `--*-fd` confusion. Verified `--command-fd` is absent from `gpg_allowed_options`, duplicate `--status-fd`/`--logger-fd`/`--attribute-fd` are blocked (`gpg-common.c:404-419`), bidirectional FD reuse is blocked (`gpg-common.c:79-94`), and `dup_over_fd` prevents pipe/FD collisions (`gpg-common.c:517-520`).
  - **ADV:07 / `qubes-issues#11398` / open PR `QubesOS/qubes-app-linux-split-gpg#125`**: `--trusted-key` (`Q44-G-0165-01`) is already reported with an open PR (not yet merged in `r44`); `--trust-model` (`Q44-G-0165-02`) is noted in tracker `ADV:07` and local tracker patch `patches/qubes-app-linux-split-gpg.patch`, but is **not** addressed in open PR `#125` and remains unfixed in `r44`.
