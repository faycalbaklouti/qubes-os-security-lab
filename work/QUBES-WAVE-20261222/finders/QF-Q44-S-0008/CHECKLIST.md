# Bug-Class Audit Checklist - Chunk Q44-S-0008

Chunk: `Q44-S-0008` | Tree: `r44` (`r43` identical: `diff -u` returned 0 bytes on both files)
Files:
- `qubes-core-qubesdb/client/qubesdb-cmd.c:1-430` (10 functions)
- `qubes-core-qubesdb/client/qubesdb-read-bool:1-26` (1 script block)

## a. C memory & integer safety
- Checked `encode_and_print_value` (`qubesdb-cmd.c:30-65`):
  - `len = strlen(val)` (`:32`) and `i = len + 1` (`:35`): `val` comes either from `qdb_read`/`qdb_multiread` (`qdb-client.c:409,593`, which allocate `malloc(hdr.data_len + 1)` with `hdr.data_len < QDB_MAX_DATA` = 3072 enforced by `daemon/db-cmds.c:114` and NUL-terminate at `value[got_data]`) or from `argv` via `--default` (`qubesdb-cmd.c:358`). Cannot overflow `size_t`.
  - Raw-mode mutation `val[len] = '\n'` (`:36`): always writes within the allocated NUL-terminator slot of `val` (no out-of-bounds write). For `-r -e`, it overwrites the NUL terminator of `argv`'s `--default` string in place (non-security local CLI defect; already recorded in `ref/tracker/reproducers/trace44/t44_dom0_qdb_tests.py`).
  - Format strings (`:46,49,52,60`, `:73,111,115`, `:145,151`, `:167,174`, `:188`, `:201,211,216`, `:233,242,245`, `:274-296`, `:329,333,360,367,391,419`): all constant format strings.
  - Windows-only sign extension (`:52`): `printf("\\x%02x", (unsigned int)val[i])` sign-extends negative signed `char` bytes (`0x80..0xff`) to `0xffffffNN` on Windows guests (display corruption inside Windows VM reading dom0 keys; no higher-trust victim). Linux (`:49`) uses `%02hhx` which narrows to `unsigned char`.
- Checked `cmd_multiread` (`qubesdb-cmd.c:131-160`) and `cmd_list` (`qubesdb-cmd.c:195-221`):
  - Pointer arithmetic `path_value[j] + basepath_len` (`:151`) and `paths[i] + basepath_len` (`:216`): `qdb_multiread`/`qdb_list` verify `args[i][0] == '/'` and `strlen(args[i]) < QDB_MAX_PATH` (`qdb-client.c:363-372,450,553`), and `daemon/db-cmds.c:580,640` only returns entries matching `strncmp(db_entry->path, search_path, search_path_len) == 0`, guaranteeing `strlen(path) >= basepath_len`. No OOB read.
- Checked `cmd_write` (`qubesdb-cmd.c:162-179`):
  - `(unsigned int)strlen(args[i+1])` (`:172`): bounded by OS per-argument limit (`MAX_ARG_STRLEN` = 128 KiB on Linux, 32 KiB on Windows), cannot truncate `size_t` across `2^32`.
- Checked `cmd_watch` (`qubesdb-cmd.c:223-254`):
  - `while (opt_watch_count--)` (`:238`): signed `int` decrement on negative `-n` causes signed integer overflow UB after `2^31` events (non-security: zero callers in `r44`, interactive CLI only).
- Checked `main` (`qubesdb-cmd.c:299-430`):
  - `strrchr(argv[0], '-')` (`:309`) assumes `argc >= 1` (local execve edge case only; not SUID).
  - `opt_watch_count = atoi(optarg)` (`:365`): unchecked local CLI integer parsing.
- Checked memory management (`:79-124`, `:142-157`, `:208-220`, `:239-250`):
  - Non-security leaks before process exit: `cmd_read` never frees owned `value`; `cmd_multiread` frees element strings (`:153-154`) but not `path_value`; `cmd_list` frees element strings (`:217`) but not `paths`. Already noted in `ref/tracker/audit/phase1/qubesdb.md`. On Windows, `free()` is called instead of `qdb_free()`.
- Result: clean for cross-boundary security.

## b. Shared memory & double-fetch
- Checked all functions in `qubesdb-cmd.c` and `qubesdb-read-bool`:
  - Neither file maps Xen grant pages, vchan rings, or X11 SHM directly; all IPC goes through `libqubesdb` over local Unix domain sockets (`/var/run/qubes/qubesdb[.<vm>][.ro].sock`).
  - Checked `cmd_read` `-w` (`qubesdb-cmd.c:88-107`): registers `qdb_watch` (`:89`) before re-reading (`:92`), avoiding lost-wakeup races.
  - Checked `cmd_read` `-x` (`qubesdb-cmd.c:120-123`): non-atomic read-then-rm (`qdb_read` then `qdb_rm`) is a local TOCTOU if two writers race, unused in `r44`.
- Result: clean.

## c. Path, filename & filesystem safety
- Checked `qubesdb-cmd.c:30-430` and `qubesdb-read-bool:1-26`:
  - Neither file performs filesystem operations directly; QubesDB keys are in-memory strings validated by `daemon/db-cmds.c:36-70` (`verify_path`: `[a-zA-Z0-9_/:.@-]`, max 63 chars).
  - `-d <domain>` (`qubesdb-cmd.c:339-341,388`) passes `dest_domain` to `qdb_open()`, which constructs `/var/run/qubes/qubesdb.%s.sock` (`qdb-client.c:115`). Audited all callers across `r44`: the only caller passing `-d` is `qubes-gui-daemon/gui-daemon/xside.c:5399` using dom0-validated `ghandles.vmname` (never untrusted guest input).
- Result: clean.

## d. Protocol framing & escaping
- Checked `encode_and_print_value` (`qubesdb-cmd.c:30-65`):
  - Default mode (`!opt_raw`) escapes `0x00..0x1f` (including `\n`, `\r`, `\x1b` ESC, `\x07` BEL) and `0x80..0xff` (C1 controls like `0x9b` CSI and UTF-8 bidi overrides) as `\xNN`, preventing line-splitting and terminal escape injection when dom0 runs `qubesdb-read -d <vm>` or `qubesdb-multiread -d <vm>`.
  - Minor edge cases: `0x7f` (DEL) passes raw (`val[i] >= 0x20 && (unsigned char)val[i] < 0x80`, `:45`), which VT/xterm terminals ignore without initiating control sequences; literal `\` (`0x5c`) is not escaped, making decoding ambiguous, but no Qubes cross-boundary caller decodes `\xNN` escapes from `qubesdb-read`/`qubesdb-multiread`.
- Checked key printing in `cmd_multiread` (`:151`), `cmd_list` (`:216`), and `cmd_watch` (`:245`):
  - Daemon `verify_path` (`daemon/db-cmds.c:36-70`) restricts keys to `[a-zA-Z0-9_/:.@-]` (no spaces, `=`, newlines, or control bytes), preventing `key = value` line spoofing or terminal escapes.
- Checked `qubesdb-read-bool` (`qubesdb-read-bool:19-25`):
  - Because `qubesdb-read` escapes `\n` as `\x0a`, a value containing only newlines prints `\x0a` and is not stripped to empty by `$(...)`.
- Result: clean.

## e. Command & option injection (Shell/C/Python)
- Checked `qubesdb-cmd.c:319-381` (`getopt_long`):
  - Optstring `"hxc:d:n:e:frqw"` lacks a leading `+`, so GNU `getopt_long` permutes option-like arguments appearing after positional arguments unless callers pass `--`.
  - Audited all 111 `qubesdb-*` references across all 14 repositories in `r44`:
    - `qubes-gui-daemon/gui-daemon/xside.c:5399`: passes dom0/GuiVM-trusted `vmname` and `setxkbmap -print` output.
    - `qubes-core-agent-linux` (`init/functions`, `setup-ip`, `vif-route-qubes`, `qubes-iptables`, `30-qubes-external-ip`, `vm-systemd/*`, `qubes-rpc/*`): all paths start with `/`, and `30-qubes-external-ip` value starts with whitespace (`    inet ...`).
    - `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession`: hardcoded `/` paths.
    - `qubes-app-linux-usb-proxy/src/usb-export:158`: paths start with `/`, values are `QREXEC_REMOTE_DOMAIN` (alphanumeric start) and `$$`.
    - `qubes-linux-utils/udev/udev-usb-add-change:32`: `DESC` starts with hex `VID:PID`.
    - `qubes-linux-utils/udev/udev-block-add-change:190`: `DESC` is `"${ID_MODEL} (${ID_FS_LABEL})"` (or loop backing file starting with `/`, or local `DM_NAME`). A malicious USB disk in `sys-usb` (or attached to an AppVM via `qvm-usb`) with `ID_MODEL` starting with `-` triggers option parsing in `qubesdb-write`, causing `qubesdb-write` to fail or exit on `-h` without exporting that disk to `/qubes-block-devices/<dev>`. It cannot target another VM via `-d` (because `DESC` appends `" (${ID_FS_LABEL})"` containing spaces/parens and `sys-usb`/AppVM has no other VMs' sockets) and cannot write arbitrary keys. Self-DoS of a malicious USB device's own block export only; not a cross-boundary security vulnerability.
- Checked `qubesdb-read-bool:1-26`:
  - All variable expansions are properly double-quoted (`"$KEY"`, `"$DEFAULT"`, `"$result"`, `:16-24`). No `eval`, word splitting, or glob expansion; `test -n "$result"` is POSIX-safe even for values like `-n` or `-z`.
  - Missing `--` in `qubesdb-read "$KEY"` (`:19`): passing `-h` or `-q` as `KEY` causes `qubesdb-read` to exit `0` with empty stdout, so `qubesdb-read-bool` returns `1` (false) instead of `3` (error). Non-security because `qubesdb-read-bool` has zero callers in `r44`, cannot accept `-d <vm>`, and only reads local keys.
  - `exit "$DEFAULT"` (`:24`) does not validate that `$DEFAULT` is numeric (local caller argument only).
- Result: clean.

## f. Policy, authorization & state machine
- Checked `qubesdb-cmd.c` and `qubesdb-read-bool`:
  - No privilege escalation or setuid bit (`rpm_spec/qubes-db.spec.in:88-95`). Access control between read-only (`qubesdb.ro.sock`, 0666) and read-write (`qubesdb.sock`, restricted mode) clients is enforced by `qubesdb-daemon` (`daemon/db-daemon.c:661-695`, `daemon/db-cmds.c:411,469`).
  - Minor CLI state quirks: `main` (`qubesdb-cmd.c:383-386`) exits `0` on `argc <= 1 || do_cmd == 0`; `cmd_read` (`:81-88`) ignores `--default` when `-w` is set; `cmd_read` (`:70,86,117-118`) does not reset `is_enoent` per loop iteration and `qdb_read` (`qdb-client.c:385-386`) leaves `errno` unchanged when `verify_path` fails, potentially returning exit code `2` instead of `1` on multi-path invocations. None affect cross-boundary callers (all callers in `r44` pass one valid `/...` path).
- Result: clean.

## g. Network & firewall
- Checked `qubesdb-cmd.c` and `qubesdb-read-bool`:
  - Neither file manipulates network interfaces, nftables/iptables rules, routing, DNS, or conntrack directly.
  - Verified NetVM/ProxyVM callers (`qubes-core-agent-linux/network/vif-route-qubes`, `setup-ip`, `qubes-iptables`, `30-qubes-external-ip`): all read/write the NetVM's own dom0-managed QubesDB (`vif-route-qubes:174` uses its own `qubesdb_read_bool` with `qubesdb-read -- "$1"`), with no downstream-guest-controlled QubesDB inputs reaching `qubesdb-cmd`.
- Result: clean.

## h. Error paths & resource exhaustion
- Checked `qubesdb-cmd.c:30-430`:
  - Output write errors are checked in `encode_and_print_value` (`:37,55,60`), `cmd_watch` (`:245`), and globally at `finish:` via `fflush` + `ferror(stdout) || ferror(stderr)` (`:425-428`).
  - `qdb_close(h)` closes socket on normal exit, and `qubesdb-daemon` cleans up client watches on disconnect (`daemon/db-cmds.c:867-870`).
  - Unbounded dom0 memory exhaustion via QubesDB entry flooding is a daemon-side issue (`daemon/db-core.c`, `daemon/db-cmds.c`), outside this chunk and already tracked (`QubesOS/qubes-core-qubesdb#88`).
  - `cmd_read -w` blocks until key creation (documented behavior; unused across trust boundaries).
- Result: clean.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QubesOS/qubes-core-qubesdb#86` / `QubesOS/qubes-issues#11322` / `ADV:18-MEDIUM-qubesdb-dom0-stack-aslr-leak`: `struct qdb_hdr` padding leak (in `qdb-client.c`/`db-cmds.c`, already fixed in r44 `qubes-db` 4.3.4).
  - `QubesOS/qubes-core-qubesdb#88` / `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`: dom0 daemon entry-count cap (in `daemon/db-core.c`/`db-cmds.c`, outside this chunk).
  - `QubesOS/qubes-core-qubesdb#89`: daemon `malloc` NULL check in `daemon/db-core.c` (outside this chunk).
  - `ref/tracker/audit/phase1/qubesdb.md` & `ref/tracker/reproducers/trace44/`: already catalogued the minor non-security CLI defects in this chunk (`cmd_read`/`cmd_multiread`/`cmd_list` leaks before exit, `-r -e` `argv` NUL overwrite, missing `--` in `qubesdb-read-bool`, Windows `%02x` format note).
- Verified `r43` vs `r44`: both `qubesdb-cmd.c` and `qubesdb-read-bool` are byte-for-byte identical between `r43` and `r44`.
- Cross-repo index checks (`qubesidx.py callers`, `callees`, `query`, `similar`) confirmed all call sites and sibling helpers (`vif-route-qubes:qubesdb_read_bool`, `qubes-fs-tree-check.c:simple_strvis`, `gpg-common.c:sanitize_string_from_vm`).
- Result: no new cross-boundary security leads found.
