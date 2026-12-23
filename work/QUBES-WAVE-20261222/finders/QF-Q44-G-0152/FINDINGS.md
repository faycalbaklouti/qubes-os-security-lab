# Security Findings — Chunk Q44-G-0152

## LEAD Q44-G-0152-01 | qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA:12 | Unvalidated GraphicsMagick coder prefix, missing option guards, arbitrary readable path access, and unbounded temp files in `qubes.GetImageRGBA`

### Trust boundary & call chain
- **Trust boundary:** `cross-qube RPC` (`compromised peer qube -> target AppVM/VaultVM`).
- **Call chain:**
  1. Default qrexec policy `qubes-core-admin/qubes-rpc-policy/90-default.policy:41-42` sets `qubes.GetImageRGBA * @anyvm @dispvm allow` and `qubes.GetImageRGBA * @anyvm @anyvm ask`.
  2. When a user approves a `qubes.GetImageRGBA` prompt from a peer VM (or an admin policy grants `qubes.GetImageRGBA` between two VMs), `qrexec-agent` executes `/etc/qubes-rpc/qubes.GetImageRGBA` (`qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA:1-59`) as the target VM's default user.
  3. `qubes-core-agent` declares hard package dependencies on `GraphicsMagick` and `rsvg-convert` (`qubes-core-agent-linux/rpm_spec/core-agent.spec.in:151-155`, `qubes-core-agent-linux/debian/control:38-41`).

### Attacker-controlled input, vulnerable code, and impact
The calling VM controls the entire `stdin` stream: line 1 (`filename`, read at line 3) and all subsequent bytes (copied verbatim to `${tmpfile}` at line 14).

```sh
# qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA:2-37, 49-57
  2: set -e
  3: read -r filename
 ...
 12: elif [ "${filename}" = "-" ] || [ "${filename##*:}" = "-" ]; then
 13:     tmpfile="$(mktemp /tmp/qimg-XXXXXXXX)"
 14:     cat > "${tmpfile}"
 15:     if [ "${filename%:*}" != "-" ]; then
 16:         filename="${filename%:*}:${tmpfile}"
 17:     else
 18:         filename="${tmpfile}"
 19:     fi
 20: elif ! [ -r "${filename}" ]; then
 21:     exit 1
 22: fi
 23:
 24: read -r w h m << EOF
 25: $(gm identify -format '%w %h %m' "$filename")
 26: EOF
 27: if [ "$m" = SVG ]; then
 28:     tmpfile2="$(mktemp /tmp/qimg-XXXXXXXX.png)"
 29:     if [ -n "$w" ] && [ "$w" -gt 0 ] && [ -n "$h" ] && [ "$h" -gt 0 ]; then
 30:         rsvg-convert -w "$w" -h "$h" -o "$tmpfile2" "$filename"
 31:     else
 32:         rsvg-convert -o "$tmpfile2" "$filename"
 ...
 49: echo "$w $h"
 50: gm convert -depth 8 -size "${w}x${h}" "$filename" rgba:-
 51:
 52: if [ -n "${tmpfile}" ]; then
 53:     rm -f "${tmpfile}"
 54: fi
 55: if [ -n "${tmpfile2}" ]; then
 56:     rm -f "${tmpfile2}"
 57: fi
```

Four defects compound here:
1. **Arbitrary GraphicsMagick coder/script prefix injection (lines 12-19, 25, 50):** Whenever line 1 ends in `:-`, `${filename%:*}` is prepended verbatim to `:${tmpfile}` with zero format allowlist and passed to `gm identify` and `gm convert`. Standard GraphicsMagick builds enable `MSL` (`rw+`, Magick Scripting Language; `RegisterMSLImage`/`ReadMSLImage` compiled into `libGraphicsMagick`), `MVG` (`rw-`), `TEXT` (`rw+`), `X` (`rw-`, X11 window/root capture), `VID` (`rw+`), and external delegates in `delegates.mgk` (`InvokeDelegate` -> `system()`). Selecting `msl:-` causes GraphicsMagick to execute an attacker-supplied MSL XML script from `${tmpfile}`, whose documented elements include `<read filename="..."/>` (arbitrary local file read via `text:`, X11 screen capture via `x:root`, or file deletion via `ephemeral:`) and `<write filename="..."/>` (arbitrary file write as the target VM user, e.g., shell/autostart files leading to arbitrary code execution). Even plain `-` allows GraphicsMagick magic-byte auto-detection of MVG, PostScript, EPS, or PDF inputs without restricting formats to safe raster/SVG types.
2. **Unrestricted readable local path exposure to non-dom0 callers (lines 20-21):** Line 20 accepts any readable path (`[ -r "${filename}" ]`) without checking whether `QREXEC_REMOTE_DOMAIN` is `dom0`. While dom0 `qubesappmenus` needs path/`xdgicon:` access, an approved peer VM calling `qubes.GetImageRGBA` can supply arbitrary readable paths in the target VM (including `.png`, `.pdf`, `.ps`, and `.txt` files rasterized via GM's `TEXT` coder) and exfiltrate their contents as RGBA pixels.
3. **Missing `--` option terminators (lines 25, 30, 32, 41, 50):** None of `gm identify`, `rsvg-convert`, or `gm convert` separate options from `"$filename"` with `--`, allowing a prefix beginning with `-` (e.g., `-<flag>:-` -> `-<flag>:/tmp/qimg-XXXXXXXX`) or a readable filename starting with `-` to be parsed as a CLI option.
4. **Unbounded `/tmp` write and leaked temp files on error (lines 2, 13-14, 28, 52-57):** `cat > "${tmpfile}"` copies unbounded attacker stdin into `/tmp` (tmpfs) with no size limit, and `set -e` has no `trap` cleanup, so any failing `gm` or `rsvg-convert` invocation leaves `tmpfile` and `tmpfile2` behind permanently. (Note also a functional bug on `svg:-`: line 16 sets `filename="svg:${tmpfile}"`, which causes `rsvg-convert` at line 30/32 to fail and leak both temp files.)

### Preconditions & unverified assumptions
- **Preconditions under Qubes OS defaults:** Requires a user to approve the default `qubes.GetImageRGBA * @anyvm @anyvm ask` prompt (`90-default.policy:42`), or a custom policy allowing `qubes.GetImageRGBA` from an untrusted VM to a higher-trust VM. (For `@anyvm -> @dispvm allow`, the caller already has `qubes.VMShell` and `qubes.VMExec` `allow` to its own fresh DispVM, so the security boundary break is specifically peer-to-AppVM/VaultVM.)
- **Unverified assumptions (source review only):** Exact GraphicsMagick build flags and coder/delegate policies in stock Qubes OS Fedora/Debian templates were not tested live (verified on host GraphicsMagick 1.3.42 that `MSL`, `MVG`, `TEXT`, `X`, `VID`, and `delegates.mgk` are enabled by default). Specifically, whether `<write>` inside `msl:-` executes during `gm identify` (line 25) or requires returning valid dimensions so execution proceeds to `gm convert` (line 50) should be confirmed in a template environment.

### Decisive verification observation
In an isolated test VM running stock Qubes template GraphicsMagick, invoke `qubes.GetImageRGBA` with an `msl:-` header and a minimal MSL document that reads a benign canary file and writes a benign marker file in `/tmp` (and separately test a readable `.txt` path on line 1 without `dom0` caller identity); verify whether the marker file is created on disk and whether the `.txt` file renders to RGBA on stdout. After applying a fix (allowlisting safe raster/SVG formats only, restricting local path/`xdgicon:` access to `dom0`, disabling dangerous coders/delegates, adding `--`, capping stdin size, and adding an `EXIT` trap), verify all four vectors are rejected cleanly with zero leftover `/tmp/qimg-*` files while normal PNG/SVG/xdgicon conversions continue to pass `qubesagent/test_getimgrgba.py`.

### Duplicate & cross-tree check
- **Duplicate check (`/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`):** **New.** Not reported in any QSB, advisory, or submission. (`ADV:12` references `qubes.GetImageRGBA` only for unrelated error handling; `EXP-U43`/`EXP-U54` mention it only as an installed service.)
- **`r43` tree status:** **Identical** (`diff -u trees/r43/qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA trees/r44/qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA` returned exit 0 with 0 diff lines).

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA:<script-main>` top hits: `qubes-gui-daemon/gui-daemon/png.c:main`, `qubes-core-agent-linux/qubes-rpc/xdg-icon`, `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:Image.get_xdg_icon_from_vm`, `Image.__init__`.
- `qubesidx.py query --tree r44 'GraphicsMagick gm convert identify rsvg-convert image format prefix tmpfile'` top hits: `qubesimgconverter/__init__.py` (`Image.save`, `Image.load_from_file`, `Image.get_through_dvm`), plus grep across `r44` for `gm convert|gm identify|rsvg-convert` confirmed `qubes.GetImageRGBA` is the sole runtime RPC handler invoking GraphicsMagick or `rsvg-convert` (the only other occurrence is build-time icon resizing in `qubes-desktop-linux-common/Makefile:14`).
- Sibling note: `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:304-306` (`Image.get_through_dvm`) splits caller `filename` on `:` and forwards `{filetype}:-\n` to `qubes.GetImageRGBA` without allowlisting `filetype`.

### Confidence
- **High.** The unvalidated `${filename%:*}:${tmpfile}` interpolation, unrestricted `[ -r "${filename}" ]` branch, missing `--` option guards, and missing `trap`/size limit are directly visible in source; `GraphicsMagick` is a mandatory dependency with `MSL`/`MVG`/`TEXT`/`X` coders enabled; and `90-default.policy:42` exposes the service to peer VMs via `ask`.

---

## LEAD Q44-G-0152-02 | qubes-core-agent-linux/qubes-rpc/qubes.RestoreById:40 | `qubes.RestoreById` leaks registered `$backup_location` over stderr to untrusted paranoid-restore DispVM and leaks `/tmp` FIFOs and background processes under `set -e`

### Trust boundary & call chain
- **Trust boundary:** `cross-qube RPC` (`@tag:backup-restore-mgmt` untrusted paranoid backup restore DispVM -> `@tag:backup-restore-storage` storage VM, which may be a higher-trust qube such as `vault` or `personal`).
- **Call chain:**
  1. During `qvm-backup-restore --paranoid-mode`, dom0 calls `qubes.RegisterBackupLocation` on `@tag:backup-restore-storage`, registers `$backup_location` (a local file path or backup retrieval command), receives an opaque 8-character ID, and passes that ID to the untrusted `@tag:backup-restore-mgmt` DispVM.
  2. `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:29` grants `qubes.RestoreById * @tag:backup-restore-mgmt @tag:backup-restore-storage allow`.
  3. A compromised `@tag:backup-restore-mgmt` DispVM can invoke `qubes.RestoreById+<id>` repeatedly while the restore session remains open and receives its `stderr` stream over qrexec.

### Attacker-controlled input, vulnerable code, and impact
The untrusted `@tag:backup-restore-mgmt` DispVM controls `$1` (`backup_location_id`), stdin line 1 (`untrusted_paths`), EOF/disconnect timing, and call count.

```bash
# qubes-core-agent-linux/qubes-rpc/qubes.RestoreById:3, 38-41, 51-75
  3: set -e
 ...
 38: echo Starting Restorecopy >&2
 39: IFS=' ' read -r -a untrusted_paths
 40: echo "Backup location: $backup_location" >&2
 41: echo "Paths: $(printf '%s' "${untrusted_paths[*]}" | LC_ALL=C tr -c '[:print:]' '_')" >&2
 ...
 51:   echo "Checking if arguments is matching a command" >&2
 52:   COMMAND=$(echo "$backup_location" | cut -d ' ' -f 1)
 53:   if command -v "$COMMAND" >/dev/null; then
 54:     tmpdir=$(mktemp -d)
 55:     mkfifo "$tmpdir/backup-data"
 56:     echo "Redirecting $backup_location to STDOUT" >&2
 57:     # Parsing args to handle quotes correctly
 58:     # Dangerous method if args are uncontrolled
 59:     eval "set -- $backup_location"
 60:     # Use named pipe to pass original stdin to tar2file
 61:     "$@" > "$tmpdir/backup-data" < /dev/null &
 62:     # tar2qfile always use argv[1] for input path and the rest for selecting
 63:     # paths to extract - no other options are supported, so passing
 64:     # untrusted_paths directly is fine
 65:     /usr/lib/qubes/tar2qfile "$tmpdir/backup-data" "${untrusted_paths[@]}"
 66:     # Restoration may be terminated earlier because of selected files. This
 67:     # will be seen as EPIPE to the retrieving process, which may cause retcode
 68:     # other than 0 in some cases - which would be incorrectly treated as backup
 69:     # restore error. So instead of that, use tar2qfile exit code (and have dom0
 70:     # detect if anything wrong with actual data)
 71:     retcode=$?
 72:     wait $!
 73:     rm "$tmpdir/backup-data"
 74:     rmdir "$tmpdir"
 75:     exit "$retcode"
```

Two defects affect the `@tag:backup-restore-mgmt -> @tag:backup-restore-storage` boundary:
1. **Disclosure of registered `$backup_location` to the untrusted DispVM (lines 40, 56):** `qubes.RegisterBackupLocation` exists specifically to hide the storage VM's backup path or retrieval command behind an opaque ID. Yet lines 40 and 56 echo raw `$backup_location` directly to `stderr`, which qrexec returns to the calling `@tag:backup-restore-mgmt` DispVM. When the backup resides at a private path or is fetched via a command (e.g., `ssh`, `curl`, or a custom command carrying hostnames, paths, or inline tokens/credentials), that sensitive string is disclosed to the untrusted DispVM.
2. **Leaked `/tmp` FIFO directories and hung background processes under `set -e` without `trap` (lines 3, 54-75):** In command-mode restore (`else` branch), `set -e` is enabled without an `EXIT` trap. Line 61 spawns `"$@" > "$tmpdir/backup-data" < /dev/null &` (whose subshell blocks in `open(O_WRONLY)` on the FIFO until a reader opens it) before invoking `/usr/lib/qubes/tar2qfile "$tmpdir/backup-data" "${untrusted_paths[@]}"` at line 65. If the untrusted DispVM sends enough space-separated tokens on stdin to hit `ARG_MAX` (`E2BIG` on line 65 before `tar2qfile` opens the FIFO) or disconnects early so `tar2qfile` exits non-zero, `set -e` immediately aborts before lines 72-74: `$tmpdir` and its FIFO leak in `/tmp`, and on `E2BIG` the background subshell remains wedged indefinitely waiting for a FIFO reader. Repeated calls from `@tag:backup-restore-mgmt` can accumulate leaked `/tmp` directories and stuck processes in `@tag:backup-restore-storage`. Additionally, on normal early termination after matched filters, `wait $!` at line 72 aborts under `set -e` when `"$@"` exits with SIGPIPE (141), contradicting lines 66-70 and skipping cleanup.

### Preconditions & unverified assumptions
- **Preconditions under Qubes OS defaults:** User runs `qvm-backup-restore --paranoid-mode` on an untrusted backup stored in a higher-trust qube (`@tag:backup-restore-storage`), and the untrusted backup compromises `@tag:backup-restore-mgmt` (the exact threat model of paranoid restore). The `stderr` disclosure applies to both file and command locations; the FIFO/process leak applies when `$backup_location` is a retrieval command.
- **Unverified assumptions (source review only):** Confirm in live qrexec that `qubes.RestoreById` `stderr` is forwarded to `@tag:backup-restore-mgmt` (standard qrexec behavior unless `qubes-rpc-config` redirects stderr, and no `qubes.RestoreById.config` exists).

### Decisive verification observation
Invoke `qubes.RegisterBackupLocation` with a sentinel command/path string, then call `qubes.RestoreById+<id>` and observe (1) whether the raw `$backup_location` string appears on the caller's `stderr`, and (2) when passing an oversized space-separated `untrusted_paths` line in command mode, whether `qubes.RestoreById` exits on `E2BIG` leaving both `/tmp/tmp.*/backup-data` and a blocked background child process behind. After removing `$backup_location` from stderr and adding an `EXIT` trap + `|| retcode=$?` / `wait "$bg_pid" || true` handling, verify zero path/command disclosure and zero leaked processes or `/tmp` directories.

### Duplicate & cross-tree check
- **Duplicate check (`/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`):** **New.** `ADV:02` (`02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`) addresses `backup-restore-mgmt` tag persistence on restored qubes in `qubesadmin/backup/dispvm.py` and `85-admin-backup-restore.policy`, not `qubes.RestoreById` stderr disclosure or `set -e` FIFO/process cleanup.
- **`r43` tree status:** **Identical** (`diff -u trees/r43/qubes-core-agent-linux/qubes-rpc/qubes.RestoreById trees/r44/qubes-core-agent-linux/qubes-rpc/qubes.RestoreById` returned exit 0 with 0 diff lines).

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/qubes.RestoreById:<script-main>` top hits: `qubes.Restore:<script-main>`, `qubes.RegisterBackupLocation:<script-main>`, `qubes.Backup:<script-main>`, `tar2qfile.c:main`, `qfile-unpacker.c:main`.
- `qubesidx.py query --tree r44 'qubes-backup-location RestoreById backup_location mkfifo tar2qfile stderr set -e'` returned the same three sibling scripts plus `qubes-core-admin/qubes/backup.py` and `qubes/api/admin.py:backup_execute`.
- Sibling inspection: `qubes.Restore` (lines 16-34) does not set `set -e`, so it avoids the early-abort trap bug, and both `qubes.Restore` and `qubes.Backup` are dom0-only (unlisted in `90-default.policy` and `85-admin-backup-restore.policy`), so neither crosses an untrusted-caller boundary.

### Confidence
- **Medium.** Both defects are unambiguous in source; severity is moderate/low because they require paranoid-mode restore of an untrusted backup, stderr disclosure exposes only the backup path/command string (not arbitrary storage-VM files), and the process/FIFO accumulation requires command-mode backup retrieval.

---

## LEAD Q44-G-0152-03 | qubes-core-agent-linux/qubes-rpc/qubes.StartApp:24 | `bytes == str` mismatch in `qubes.StartApp` silently disables `app-dispvm` DisposableVM redirection for app IDs longer than 37 characters (known, still unfixed)

### Trust boundary & call chain
- **Trust boundary:** `untrusted document/URL opened inside AppVM -> AppVM` (enforcing dom0-configured `service.app-dispvm.<app>` isolation so files/URLs opened from that app are redirected to a DisposableVM instead of opening in-place).
- **Call chain:**
  1. Dom0 `qubes-core-admin/qubes/ext/services.py:68-81` (`update_app_dispvm_entry`) writes `vm.untrusted_qdb.write(f"/hash-app-dispvm/{app_hash}", app_name)` for enabled `service.app-dispvm.<app_name>` features (and skips `/qubes-service/app-dispvm.<app_name>` when `len("app-dispvm." + app_name) > 48`, i.e., `len(app_name) > 37`, at line 96).
  2. When launching the application via `qubes.StartApp+<app_id>`, `qubes-core-agent-linux/qubes-rpc/qubes.StartApp:10-53` checks QubesDB to decide whether to set `XDG_DATA_DIRS=/usr/share/qubes/xdg-override`.

### Attacker-controlled input, vulnerable code, and impact
```python
# qubes-core-agent-linux/qubes-rpc/qubes.StartApp:18-38
 18:     force_open_dvm = False
 19:     arg_hash = (
 20:         base64.urlsafe_b64encode(hashlib.sha256(arg.encode()).digest())
 21:         .decode()
 22:         .rstrip("=")
 23:     )
 24:     if qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg:
 25:         force_open_dvm = True
 26:     # legacy entry, for short app names only
 27:     if (
 28:         len(arg) <= 37
 29:         and qubes_db.read("/qubes-service/app-dispvm." + arg) is not None
 30:     ):
 31:         force_open_dvm = True
 32:     if force_open_dvm:
 ...
 38:         os.environ['XDG_DATA_DIRS'] = '/usr/share/qubes/xdg-override'
```

In Python 3, `qubes_db.read()` returns `bytes` (`qubes-core-qubesdb/python/qubesdb.c:104`: `PyBytes_FromStringAndSize(value, value_len)`) or `None`, whereas `arg` from `sys.argv` is `str`. Therefore line 24 (`bytes == str`) is unconditionally `False`. For any application whose `.desktop` ID exceeds 37 characters (where the legacy fallback at lines 27-30 is skipped), `force_open_dvm` remains `False`, `XDG_DATA_DIRS=/usr/share/qubes/xdg-override` is never applied, and untrusted attachments or links opened from that application open inside the same AppVM instead of in a DisposableVM.

(Sibling functional bug at line 29: `qubes_db.read("/qubes-service/app-dispvm." + arg) is not None` treats explicitly disabled `b"0"` written by `qubes-core-admin/qubes/ext/services.py:105-107` as truthy; this fails closed so it is a functional rather than security defect.)

### Preconditions & unverified assumptions
- **Preconditions:** User enables `service.app-dispvm.<id>` on a qube for an application whose desktop ID is longer than 37 characters (e.g., certain Flatpak or reverse-DNS desktop IDs; default Fedora/Debian template desktop IDs are generally <= 37 characters).
- **Unverified assumptions:** None; `qubesdb.c:104` return type and `services.py:78-79,96-107` QubesDB writes are verified directly in source.

### Decisive verification observation
With `qubes_db.read("/hash-app-dispvm/" + arg_hash)` returning `arg.encode()` (bytes) for a 38+-character app ID, run `qubes.StartApp:main` and check whether `os.environ['XDG_DATA_DIRS']` is set to `/usr/share/qubes/xdg-override` before `launch()` is called. Pre-fix it is not set; comparing against `arg.encode()` (and checking `== b"1"` on line 29) fixes both defects.

### Duplicate & cross-tree check
- **Duplicate check (`/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`):** **Already reported (duplicate of `ADV:01`)**, tracked in `tracker/advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md` (rated LOW / non-QSB), and **still unfixed** in `r44`.
- **`r43` tree status:** **Identical** (`diff -u trees/r43/qubes-core-agent-linux/qubes-rpc/qubes.StartApp trees/r44/qubes-core-agent-linux/qubes-rpc/qubes.StartApp` returned exit 0 with 0 diff lines).

### Cross-repo variant check
- `qubesidx.py similar r44:qubes-core-agent-linux/qubes-rpc/qubes.StartApp:main` top hits: `qubes-core-agent-linux/app-menu/qubes-desktop-run`, `qubes-core-agent-linux/qubesagent/xdg.py:launch`, `qubes-core-agent-linux/app-menu/qubes-session-autostart:main`, `qubesagent/vmexec.py:main`, `qubes.GetAppmenus`.
- `qubesidx.py query --tree r44 'qubesdb read hash-app-dispvm app-dispvm bytes string comparison force_open_dvm'` top hits: `qubes-core-admin/qubes/ext/services.py:update_app_dispvm_entry`, `qubes-core-qubesdb/python/qubesdb.c:qdbhandle_init`.
- Direct grep across `r44` for `(qubes_db|qdb)\.read\([^)]*\)\s*[!=]=` checked all other Python callers (`qubes-gui-daemon/qubesguidaemon/mic.py:273,275`), which properly compare against `b"1"`; `qubes.StartApp:24` is the only `bytes == str` instance found in `r44`.

### Confidence
- **High** (for the bug itself; note real-world security priority is low/conditional on using a >37-char desktop ID with `service.app-dispvm.<id>`, consistent with `ADV:01`).
