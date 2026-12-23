# Bug-Class Sweep Checklist: Chunk Q44-G-0151

Chunk: `Q44-G-0151` (`r44`, class `G`, 687 lines, 17 functions across 9 files in `qubes-core-agent-linux/qubes-rpc/`).

## a. C memory & integer safety
- `qopen-in-vm.c:16-47` (`send_file`): `sendbuf[DVM_FILENAME_SIZE]` (256 bytes) is zero-initialized (`= {0}`), `_Static_assert` ensures `DVM_FILENAME_SIZE > sizeof(DVM_VIEW_ONLY_PREFIX)`, `base` is truncated when `strlen(base) >= sendbuf_size`, `strncat` is bounded by `sendbuf_size - 1`, and `sendbuf[DVM_FILENAME_SIZE - 1]` is explicitly NUL-terminated. No buffer overflow, off-by-one, or uninitialized stack leak (QSB-009 verified fixed).
- `qopen-in-vm.c:49-59` (`copy_and_return_nonemptiness`): Checks `copy_fd_all(tmpfd, 0)` (implemented in `qubes-linux-utils/qrexec-lib/ioall.c:97`) and `fstat(tmpfd, &st)`; returns `st.st_size > 0`. Clean.
- `qopen-in-vm.c:61-101` (`recv_file_nowrite`, `actually_recv_file`, `recv_file`): Checks `asprintf` against `-1` and `mkstemp` against `< 0`; uses fixed format strings (`"/tmp/file_edited_in_dvm.XXXXXX"`, `"%.248s.XXXXXX"`), no format-string issue. `tempfile` is not freed before process exit (benign in one-shot CLI). Note functional bug on `qopen-in-vm.c:94`: `%.248s` truncates the whole path rather than the basename (already recorded in `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__qopen-in-vm-long-path/`).
- `qopen-in-vm.c:103-134` (`main`): Safe `getopt_long` loop, `SIGPIPE` ignored, `optind >= argc` checked; `--view-only` discards stdin to `/dev/null`. Clean.
- `qubes-fs-tree-check.c:25-74` (`simple_strvis`): Rejects `len > PTRDIFF_MAX / 4 - 3` before `out_len = len * 4 + 3` allocation; checks `malloc` NULL; asserts remaining capacity before every write; casts `(uint8_t)c` before bit shifts (avoiding signed-char UB). Clean.
- `qubes-fs-tree-check.c:78-154` (`process_dirent`): Rejects `statbuf.st_size < 0`; uses `__builtin_add_overflow(*size, statbuf.st_size, size)` to prevent 64-bit size wrap; checks `statbuf.st_size > SSIZE_MAX - 1` before `malloc((size_t)(statbuf.st_size + 1))`; verifies `readlinkat` return equals `statbuf.st_size` before writing `buf[link_res] = '\0'`. All `err`/`errx`/`warnx` calls pass literal format strings with `escaped` as `%s`. Note non-security functional bug at `qubes-fs-tree-check.c:144`: `bad = !qubes_pure_string_safe_for_display(buf, 0)` overwrites `bad` from line 114 instead of OR-ing (`bad |= ...`), which clears an unsafe symlink name flag when the symlink target is safe (fail-closed: `qvm-copy` selects `qubes.Filecopy` instead of `qubes.Filecopy+allow-all-names`, and `qfile-unpacker` rejects the file on the receiver).
- `qubes-fs-tree-check.c:156-187` (`simple_fs_walk`): Checks `fdopendir`, `readdir` `errno`, and `asprintf`; frees `full_name` and `escaped`; calls `closedir`. Clean.
- `qubes-fs-tree-check.c:203-309` (`main`): Checks `argc`, `optind`, `malloc(len)` for `dup1`/`dup2`, and `open` errors. Note local FD leak: `dir_fd` opened at line 288 is never closed in the `argv` loop (functional issue only on >1024 CLI arguments in the source VM).

## b. Shared memory & double-fetch
- No file in chunk `Q44-G-0151` maps Xen grant rings, vchan shared memory, or X11 SHM segments directly.
- Filesystem TOCTOU checks:
  - `qubes-fs-tree-check.c:83,117,137`: Uses `fstatat(AT_SYMLINK_NOFOLLOW)`, `openat(O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)`, and verifies `readlinkat` length matches `statbuf.st_size`. Runs in source VM; destination `qfile-unpacker` independently re-validates the stream.
  - `qopen-in-vm.c:67,86,95`: Uses `mkstemp` (`O_CREAT | O_EXCL`, `0600`) and atomic `rename(tempfile, fname)`.
  - `qubes.GetAppmenus:18,29`: Reads `/default-user` and `/qubes-vm-persistence` from QubesDB (written by dom0, trusted).

## c. Path, filename & filesystem safety
- `qopen-in-vm.c:31-35,66-96`: Extracts basename via `rindex(fname, '/')`; receives edits into `0600` `mkstemp` files and atomically replaces `fname` via `rename` without following symlinks at `fname`.
- `qubes-fs-tree-check.c:270-292`: Rejects empty strings, `.`, `..`, and `/` both as full arguments and as POSIX `basename()` results; opens parent with `O_DIRECTORY | O_CLOEXEC | O_NOCTTY`; traverses subdirectories with `O_NOFOLLOW`; validates symlink targets with `qubes_pure_validate_symbolic_link_v2`.
- `qubes-open:23`: **LEAD (`Q44-G-0151-01`, already reported as `QubesOS/qubes-core-agent-linux#715`)** — opens attacker-supplied `/tmp/<remote>-XXXXXX/<name>.desktop` files received over `qubes.OpenInVM` through `xdg-open` -> `exo-open` on Xfce templates, executing `Exec=` regardless of non-executable file mode (`0400`/`0600`).
- `qubes.Backup:6-11`: Directory branch quotes `"$args"` and `"$TARGET"`, uses `sync --file-system -- "$args"` and `dd of="$TARGET"`; caller is dom0-only under default policy.
- `qubes.DetachPciDevice:2-4`: Unvalidated `$dev` in `"/sys/bus/pci/devices/$BDF/driver/unbind"` would allow `../` traversal if exposed to untrusted peers, but default qrexec policy denies all non-dom0 callers (only `qubes-core-admin/qubes/ext/pci.py:517` calls it from dom0 with `^(\d+.\d+)` parsed from `xl pci-list`).
- `qubes.GetAppmenus:48-53`: Requires leading `/` on `apps_dirs` entries; `cd "$i"` + `find . -name '*.desktop'` guarantees `./` prefix on every filename passed to `awk`.

## d. Protocol framing & escaping
- `qopen-in-vm.c:18-45`: Sends fixed 256-byte NUL-padded filename buffer matching `dvm2.h` and `vm-file-editor.c:83-90`, followed by raw file stream until stdout EOF; reads raw edited file bytes from stdin until EOF.
- `qrun-in-vm:20-23`: Joins `sys.argv[1:]`, single-quote escapes `'` as `'\''` inside `exec bash -c '%s' || exit 127\n`, and flushes before spawning `cat` bridges on `SAVED_FD_0`/`SAVED_FD_1`. Multi-line commands stay inside single quotes until closing `'` and `\n`.
- `qubes-fs-tree-check.c:25-74`: `simple_strvis` octal-escapes all control and non-ASCII bytes plus `"`, `\`, `\n`, `\t` before printing to stderr.
- `qubes-open:25`: **LEAD (`Q44-G-0151-02`, NEW)** — passes untrusted `$1` (URL from `qubes.OpenURL`, which allows all characters except NUL/newline after `http://`|`https://`|`ftp://`) unescaped as a POSIX Extended Regular Expression to `pidwait -A -f "$1"`. Enables cross-qube process/cmdline regex oracle via ERE alternation (`|`), indefinite hang / DispVM lifecycle leak, ReDoS in glibc `regcomp()`, and breaks `qubes.OpenInVM` waiting on filenames containing `+`.
- `qubes-sync-clock:28-53`: Reads at most 36 bytes, checks strict ASCII, enforces exact length 26 or 36, requires `+00:00\n` suffix, matches anchored `\A...\Z` ASCII digit regex, and rejects timestamps `<= 2022-07-10T17:08:31`.

## e. Command & option injection (Shell/C/Python)
- `qopen-in-vm.c:112-116`: `getopt_long` parses only `--view-only`; caller `qvm-open-in-vm:113` passes `--`.
- `qrun-in-vm:21`: Client-side wrapper for `qubes.VMShell` (policy denies `@anyvm -> @anyvm`, allows `@anyvm -> @dispvm`); remote output on fd 0 is piped verbatim to `cat` without parsing or execution.
- `qubes-fs-tree-check.c:211-265`: Uses `+` POSIX ordering in `getopt_long` and explicitly rejects any `-`-prefixed path argument unless `--` preceded it.
- `qubes-open:22-25`:
  - Line 22-23 (**LEAD `Q44-G-0151-01`**): `export DE=generic` is overridden by `XDG_CURRENT_DESKTOP=XFCE` (sourced via `/etc/profile.d/qubes-session.sh`) inside `xdg-open`'s `detectDE()`, causing `exo-open` to execute `.desktop` `Exec=` commands on `qubes.OpenInVM`.
  - Line 25 (**LEAD `Q44-G-0151-02`**): `pidwait -A -f "$1"` lacks `--` (blocked for `qubes.OpenURL` and `vm-file-editor` by URL scheme / `/tmp/` prefix, though fragile for direct callers) and passes untrusted `$1` directly as a POSIX ERE pattern.
- `qubes-sync-clock:56-58`: Invokes `subprocess.check_call([b'date', b'-u', b'-I' + precision, b'-s', date_out[:-1]], ...)` with argv list (no shell) and digit-prefixed `date_out` (no option injection).
- `qubes.Backup:14-21`: Uses `eval "set -- $args"` and `"$@"` in the documented command-mode branch, safe under Qubes defaults because only dom0 (`qubes-core-admin/qubes/backup.py:877`) can invoke `qubes.Backup`.
- `qubes.Filecopy:6-11`: Strict `case $1` allowlist (`''` or `allow-all-names`) before `exec /usr/lib/qubes/qfile-unpacker $arg`.
- `qubes.GetAppmenus:20,35,52`: `eval echo "~$user"` uses dom0-trusted `/default-user` QubesDB key (noted in `ref/tracker/audit/phase1/core-agent.md` as minor hardening); `find . -name '*.desktop' -exec awk -b ... '{}' +` ensures `./` prefix so filenames cannot inject `awk` options or `var=val` assignments.

## f. Policy, authorization & state machine
- Checked all `.policy` files across `r44` (`qubes-core-admin/qubes-rpc-policy/90-default.policy`):
  - `qubes.OpenInVM`: `@anyvm -> @dispvm allow`, `@anyvm -> @anyvm ask` (prompt does not show filename). Reaches `qubes-open`.
  - `qubes.OpenURL`: `@anyvm -> @dispvm allow`, `@anyvm -> @anyvm ask` (prompt does not show URL). Reaches `qubes-open`.
  - `qubes.Filecopy`: `@anyvm -> @anyvm ask`. Reaches `qubes.Filecopy` -> `qfile-unpacker`.
  - `qubes.GetDate`: `@tag:anon-vm -> @anyvm deny`, `@anyvm -> @anyvm allow target=dom0` -> `dom0/qubes.GetDate:49` passes through to `clockvm` -> `qubes-sync-clock`.
  - `qubes.VMShell`: `@anyvm -> @dispvm allow`, `@anyvm -> @anyvm deny`. Client `qrun-in-vm`.
  - `qubes.Backup`, `qubes.DetachPciDevice`, `qubes.GetAppmenus`: no allow/ask rules for peer VMs -> default-deny for all non-dom0 callers (dom0-only).
- `qopen-in-vm.c:124-131`: Enforces `--view-only` locally in the source VM by discarding returned bytes to `/dev/null` rather than trusting the remote VM.

## g. Network & firewall
- Not applicable to chunk `Q44-G-0151`: none of the 9 files configure interfaces, routing, nftables/iptables, DNS, or network proxies.

## h. Error paths & resource exhaustion
- `qubes-open:25`: **LEAD (`Q44-G-0151-02`)** — matching a persistent non-ancestor daemon via ERE alternation (`|qubes-gui`, `|dbus-daemon`, `|xfwm4`) wedges `pidwait` and `qubes.OpenURL` indefinitely (preventing automatic DispVM shutdown after the user closes the browser); repeated bounded quantifiers (`{1,255}{1,255}`) cause `regcomp()` CPU/memory exhaustion in the target qube.
- `qopen-in-vm.c:52`: On `copy_fd_all` error (e.g., `ENOSPC`), `gui_fatal` exits without unlinking `tempfile` (minor cleanup quirk; read-write `OpenInVM` already allows arbitrary returned file size).
- `qubes-fs-tree-check.c:288`: `dir_fd` is not closed per `argv` path (local FD exhaustion only if >1024 path arguments are passed in the source VM).
- `qubes-sync-clock:28`: `sys.stdin.buffer.read(36)` has no timeout, so a compromised ClockVM can stall `qubes-sync-time.service` (`Type=oneshot`, preventing overlapping runs in the guest); the dom0 passthrough grant-page stall in `qubes-core-admin/qubes-rpc/qubes.GetDate` is outside this chunk and tracked in `ADV:61`.
- `qrun-in-vm:42-45`: Cleanly waits for `stdout_receiver` EOF, then terminates and reaps `stdin_sender`.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-009` (`qopen-in-vm.c:send_file` uninitialized buffer leak): verified fixed in `r44` (`char sendbuf[DVM_FILENAME_SIZE] = {0}`).
  - `QSB-014` (`qubes.Filecopy` / `qfile-unpacker`): `qubes.Filecopy` strictly validates `$1` and invokes SUID `qfile-unpacker`.
  - `QubesOS/qubes-core-agent-linux#715` (open PR, unmerged in `r44`/`r43`; proof `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/`): matches **LEAD `Q44-G-0151-01`** (`qubes-open:23` `.desktop` execution via `exo-open`).
  - `QubesOS/qubes-core-agent-linux#716` (closed PR): `qvm-copy-to-vm.gnome` dialog handling of `qubes-fs-tree-check` errors (no security bug in `qubes-fs-tree-check.c`).
  - `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__qopen-in-vm-long-path/`: matches `qopen-in-vm.c:94` `%.248s` full-path truncation (low-impact functional bug).
  - `ADV:61`: covers dom0 `qubes-core-admin/qubes-rpc/qubes.GetDate` ClockVM stall.
  - `ref/tracker/proofs/QubesOS__qubes-core-admin__backup-target-vm-hang` (`#1024`) and `QubesOS__qubes-core-admin__pci-live-detach`: dom0-side functional bugs in `backup.py` and `ext/pci.py`.
  - **LEAD `Q44-G-0151-02`** (`qubes-open:25` `pidwait -A -f "$1"` unescaped ERE injection): **NEW** — zero mentions of `pidwait` in `history.tsv` or `ref/tracker/`.
