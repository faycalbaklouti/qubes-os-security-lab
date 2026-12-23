# Bug-Class Security Sweep — Chunk Q44-S-0032

Scope: `r44` (`qubes-core-agent-linux`), 3 files, 125 lines, 6 functions:
- `qubes-core-agent-linux/qubes-rpc/caja/qvm_copy_caja.py:1-34`
- `qubes-core-agent-linux/qubes-rpc/caja/qvm_dvm_caja.py:1-57`
- `qubes-core-agent-linux/qubes-rpc/caja/qvm_move_caja.py:1-34`

Cross-tree delta (`r43` vs `r44`): all 3 files are byte-for-byte identical between `r43` and `r44` (verified via direct read and `/srv/lanes/qubeswave/r43-delta.tsv`).

Packaging & deployment context: installed in guest qubes (`qubes-core-agent-caja` / `qubes-vm-caja`) at `/usr/share/caja-python/extensions/qvm_{copy,dvm,move}_caja.py` with mode `0644` (`qubes-rpc/caja/Makefile:6-8`, `rpm_spec/core-agent.spec.in:1131-1134`, `debian/qubes-core-agent-caja.install:1`). Not installed or executed in dom0.

---

## a. C memory & integer safety
- **Status:** Clean (not applicable in chunk; verified downstream C callees).
- **Checked:** All three chunk files are pure Python 3 (`gi.repository.Caja`, `GObject`, `subprocess`, `os`) with no C code, `ctypes`, `cffi`, or manual memory/length arithmetic (`qvm_copy_caja.py:1-34`, `qvm_dvm_caja.py:1-57`, `qvm_move_caja.py:1-34`).
- **Downstream check:** Traced into C callees `qubes-rpc/qopen-in-vm.c`, `qubes-rpc/qfile-agent.c`, `qubes-rpc/qubes-fs-tree-check.c`, `qubes-rpc/gui-fatal.c`, and `qubes-rpc/vm-file-editor.c` to verify attacker-controlled paths passed from Caja cannot trigger C format-string or buffer bugs (see QSB-119 check in section i: `qopen-in-vm.c:66-70` now passes a literal format string to `gui_nonfatal`, and `qfile-agent.c` uses literal format strings in all `gui_fatal` calls).

## b. Shared memory & double-fetch
- **Status:** Clean.
- **Checked:** No Xen grant rings, vchan rings, X11 SHM, QubesDB, or XenStore reads exist anywhere in `qvm_copy_caja.py:1-34`, `qvm_dvm_caja.py:1-57`, or `qvm_move_caja.py:1-34`.
- **TOCTOU check:** `file_obj.is_gone()` is checked before reading `file_obj.get_location().get_path()` (`qvm_copy_caja.py:29-32`, `qvm_dvm_caja.py:43-53`, `qvm_move_caja.py:29-32`), and paths are then passed to `/usr/lib/qubes/qvm-{copy,move}-to-vm.gnome` or `/usr/bin/qvm-open-in-dvm`. All operations occur within the same guest VM UID; an untrusted peer qube cannot overwrite or atomically swap existing files in `~/QubesIncoming/<peer>/` (where `qfile-unpacker` uses `O_CREAT | O_EXCL` and validates symlinks).

## c. Path, filename & filesystem safety
- **Status:** Clean (no cross-boundary security defect; intra-VM functional bugs noted).
- **Checked:**
  - `qvm_copy_caja.py:29-32`, `qvm_move_caja.py:29-32`, `qvm_dvm_caja.py:46,53`: Paths come exclusively from `file_obj.get_location().get_path()` (`Gio.File.get_path()`). Verified empirically against GLib `Gio.File`: for `file://` URIs (including percent-encoded newlines `%0A` and non-UTF-8 bytes `%80%ff` decoded via `surrogateescape`), `get_path()` always returns an absolute canonical path starting with `/`; for non-local/virtual URIs (`trash:///`, `recent:///`, `smb://`, `sftp://`, `x-caja-desktop:///`, `file://-flag/tmp/test`), `get_path()` returns `None`.
  - `qvm_dvm_caja.py:49,56-57`: Opens `os.devnull` (`'wb'`) and passes `stdout=devnull, stderr=devnull` to `Popen(['nohup', ...])`. Verified empirically that GNU `nohup` sees non-TTY stdout and stderr and does **not** create `nohup.out` in the current working directory (even if CWD is an untrusted folder such as `~/QubesIncoming/<peer>/`).
  - Downstream path handling: `qvm-copy-to-vm.gnome:68-73` checks every path through `/usr/lib/qubes/qubes-fs-tree-check --allow-symlinks --allow-directories --machine -- "$@"` (which refuses empty/`.`, `..`, `/`, validates symlinks via `qubes_pure_validate_symbolic_link_v2`, and switches to `qubes.Filecopy+allow-all-names` if any name fails `qubes_pure_string_safe_for_display`). `qvm-open-in-vm:77-88` rejects directories before invoking `qopen-in-vm`.
  - **Non-security functional issues noted (no cross-boundary impact):**
    1. Unlike `qubes-rpc/nautilus/qvm_*_nautilus.py`, none of the Caja extensions check `file_obj.get_uri_scheme()` or guard `gio_file.get_path() is None` (`qvm_copy_caja.py:15-16,29`, `qvm_dvm_caja.py:17-18,46,53`, `qvm_move_caja.py:15-16,29`). Selecting virtual items (`trash:///`, `recent:///`, `smb://`, `x-caja-desktop:///`) yields `None` in `cmd`/`command`, raising `TypeError` in `subprocess.call` / `Popen` before any process is spawned (fails closed/safe, but in `qvm_dvm_caja.py:49-57` skips `devnull.close()` until GC).
    2. In `qvm_dvm_caja.py:43-44`, `if file_obj.is_gone(): return` aborts the whole `for file_obj in files:` loop instead of `continue`, skipping subsequent selected files.
    3. In `qvm_copy_caja.py:29-34` and `qvm_move_caja.py:29-34`, if every selected file is gone (`len(cmd) == 1`), `qvm-{copy,move}-to-vm.gnome` is invoked with zero path arguments and exits 1 in `qubes-fs-tree-check`.

## d. Protocol framing & escaping
- **Status:** Clean.
- **Checked:**
  - `qvm_copy_caja.py:18-21`, `qvm_dvm_caja.py:20-30`, `qvm_move_caja.py:18-21`: All `Caja.MenuItem` fields (`name`, `label`, `tip`, `icon`) are compile-time constant ASCII strings; no untrusted filenames or paths are interpolated into GTK/Pango markup, `.desktop` files, XML, or logs.
  - `qvm_dvm_caja.py:53` -> `qvm-open-in-vm:81,105`: Because `gio_file.get_path()` is always `None` or begins with `/`, the URL dispatch regex `expr "@$filename" : '@[A-Za-z][A-Za-z0-9+]*://'` can never match a local file path (even if the filename contains newlines or `http://`-like components), so an attacker-controlled filename cannot redirect `qubes.OpenInVM` to `qubes.OpenURL`.

## e. Command & option injection (Shell/C/Python)
- **Status:** Clean (no cross-boundary security defect; defense-in-depth notes recorded).
- **Checked:**
  - `qvm_copy_caja.py:33-34` and `qvm_move_caja.py:33-34`: Call `subprocess.call(cmd)` with default `shell=False` and fixed absolute executable paths (`/usr/lib/qubes/qvm-copy-to-vm.gnome`, `/usr/lib/qubes/qvm-move-to-vm.gnome`). No shell metacharacter expansion occurs at the Python boundary.
  - Downstream `qvm-copy-to-vm.gnome`: `qubes-fs-tree-check` receives `-- "$@"` (line 68); `qrexec-client-vm` receives `-- @default "$service" /usr/lib/qubes/qfile-agent "$@"` (lines 35-37); `qvm-move-to-vm.gnome` uses a single-quoted EXIT trap `trap '[[ $? == 0 ]] && rm -rf -- "$@"' EXIT` (line 77, verified empirically not to evaluate `$(...)` or backticks inside `$@`). Although `qvm-copy-to-vm.gnome:37` omits `--` before `"$@"` for `qfile-agent` (unlike `qvm-copy:109`), `qfile-agent.c:85-92` only matches exact strings `"--ignore-symlinks"` and `"--"`, neither of which can be produced by `Gio.File.get_path()` (always starts with `/` or is `None`).
  - `qvm_dvm_caja.py:50-56`: Calls `Popen(command, stdout=devnull, stderr=devnull)` with default `shell=False`.
    - `command[0]` is bare `'nohup'` (uses `PATH`), `command[1]` is `'/usr/bin/qvm-open-in-dvm'`. Verified in `qubes-core-agent-linux` that `.` is not placed on `PATH`, so browsing an untrusted directory containing an executable named `nohup` does not hijack execution; modifying `PATH` requires intra-VM execution already.
    - Verified empirically that GNU `nohup` stops option parsing at `/usr/bin/qvm-open-in-dvm` and forwards subsequent arguments untouched.
    - `qvm_dvm_caja.py:53` omits `'--'` before `gio_file.get_path()`. Even as a defense-in-depth gap, this is not exploitable: (1) `Gio.File.get_path()` guarantees leading `/` (or `None`, which raises `TypeError` before `exec`), so it never starts with `-`; (2) `qvm-open-in-dvm` (`qvm-open-in-vm:40-61`) pre-binds `target=@dispvm` before parsing args, accepts only `--`, `--help`, and `--view-only` (which can only restrict, never enable editing), and rejects any other `-*` with `usage()`.
  - Non-UTF-8 filename bytes: verified empirically that `Gio.File.get_path()` preserves arbitrary non-UTF-8 path bytes via Python `surrogateescape` and passes the exact raw bytes through `subprocess` `execve` without error or truncation.

## f. Policy, authorization & state machine
- **Status:** Clean.
- **Checked:**
  - `qvm_dvm_caja.py:20-35,51-52`: Verified `menu_item1` ("Edit in disposable qube", `OpenInDvm`) calls `on_menu_item_clicked(menu, files)` (`view_only=False`), while `menu_item2` ("View in disposable qube", `ViewInDvm`) calls `on_menu_item_clicked(menu, files, True)` (`view_only=True`), appending `'--view-only'` to `qvm-open-in-dvm`. Downstream `qopen-in-vm.c:127-134` discards all returned data from the DispVM when `--view-only` is set, and `vm-file-editor.c:155-159` marks the file mode `0400` in the DispVM.
  - All three extensions invoke standard VM-side qrexec client wrappers (`@default` for `qubes.Filecopy`, `@dispvm` for `qubes.OpenInVM`). Policy enforcement, target selection, and confirmation prompts occur in dom0 (`qrexec-policy-daemon` / `qrexec-policy-agent`).

## g. Network & firewall
- **Status:** Clean (not applicable).
- **Checked:** No network sockets, netfilter/nftables rules, DNS, proxy, or routing code in `qvm_copy_caja.py`, `qvm_dvm_caja.py`, or `qvm_move_caja.py`.

## h. Error paths & resource exhaustion
- **Status:** Clean (no cross-boundary persistent DoS; minor intra-VM reliability notes).
- **Checked:**
  - `qvm_copy_caja.py:34`, `qvm_move_caja.py:34`: Uses synchronous `subprocess.call(cmd)` on Caja's GTK main thread (unlike `qvm_*_nautilus.py`, which was migrated to `GLib.spawn_async`). While a transfer runs—or if a compromised recipient qube stalls a 0-byte `qubes.Filecopy` where `qvm-copy-to-vm.gnome` shows no zenity Cancel dialog—Caja's UI inside the source VM freezes until the user cancels/kills it. This is a purely local UI freeze in one user application within the source AppVM, not a cross-boundary persistent DoS of dom0/GuiVM/other qubes.
  - `qvm_dvm_caja.py:49,56-57`: `devnull = open(os.devnull, 'wb')` is closed only if `Popen` succeeds (FD left to Python GC on `TypeError` when `get_path()` is `None`), and the returned `Popen` object is not explicitly reaped (relying on `subprocess._active` cleanup on subsequent spawns or Caja exit). Both are minor intra-VM hygiene issues.
  - `qvm_dvm_caja.py:40-56`: Selecting `N` files spawns `N` `qvm-open-in-dvm` processes simultaneously, bounded by explicit user selection and dom0 DispVM/qrexec policy.

## i. Historical QSB & duplicate check
- **Status:** Clean; no unpatched regressions or sibling variants in chunk `Q44-S-0032`.
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/`:**
  - **QSB-009 (2014)** (`qubes.OpenInVM` information leak): unrelated to Caja menu launcher.
  - **QSB-014 (2015)** (`qubes.Filecopy` / `qfile-unpacker.c` race): receiver-side unpacker; unrelated to Caja launcher.
  - **QSB-118 (2026)** (dom0 `qvm-copy-to-vm` `display_error` `system()` command injection): specifically noted VM-side `gui-fatal.c` uses `execlp` without shell; Caja extensions run in-VM and pass through `qvm-copy-to-vm.gnome` -> `qfile-agent` -> VM `gui-fatal.c`.
  - **QSB-119 (2026)** (`qvm-open-in-vm` / `qopen-in-vm.c` attacker-controlled format string in `gui_nonfatal`, reachable via "Edit in disposable qube" GUI integration): fixed in `qubes-core-agent` 4.3.48; verified `r44` `qubes-rpc/qopen-in-vm.c:66-70` uses a static format string (`"... saved to %s", tempfile`). No format-string or shell-interpolation sibling exists in `qvm_dvm_caja.py`.
  - **QubesOS/qubes-core-agent-linux#716** (closed PR: `qvm-copy-to-vm.gnome: show qubes-fs-tree-check errors in a dialog`): unrelated UX bug.
  - **Sibling comparison via `qubesidx.py similar` and `qubesidx.py query`:** Highest-similarity functions across `r44` are the Nautilus counterparts (`qubes-rpc/nautilus/qvm_{copy,dvm,move}_nautilus.py`), plus `qubes-rpc/qvm-open-in-vm` and `qubes-rpc/qubes.SelectFile`. Nautilus has already added URI-scheme filtering (`file`/`recent`) and `GLib.spawn_async`, whereas Caja retains the older synchronous `subprocess.call` (copy/move) and `Popen(['nohup', ...])` (dvm) patterns; neither difference introduces a cross-boundary security vulnerability in `Q44-S-0032`.
