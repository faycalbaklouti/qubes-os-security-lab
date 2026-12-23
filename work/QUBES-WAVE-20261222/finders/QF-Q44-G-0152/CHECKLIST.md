# Bug-Class Sweep Checklist — Chunk Q44-G-0152

Chunk: `Q44-G-0152` | Tree: `r44` | Class: `G` | Scope: 30 files, 31 functions, 686 lines under `qubes-core-agent-linux/qubes-rpc/`.

## a. C Memory & Integer Safety
- **Checked:** All 30 files in chunk `Q44-G-0152` are shell (`sh`/`bash`) scripts (29 files) or Python 3 (`qubes.StartApp`, 1 file); there is no C source in this chunk.
- **Boundary cross-checks on invoked C binaries (outside chunk):** Verified `qubes-core-agent-linux/qubes-rpc/tar2qfile.c:957-1015` (called by `qubes.Restore:11,24` and `qubes.RestoreById:49,65`) to confirm `argv[2..]` are strictly tar prefix filters with no option parsing; verified `qubes-core-qrexec/daemon/qrexec-daemon.c:861-879` (`sanitize_name`) and `qubes-core-qrexec/agent/qrexec-client-vm.c:104` (`--filter-escape-chars-stderr`, called by `qvm-copy:111`).
- **Integer / arithmetic shell checks:**
  - `qubes.GetImageRGBA:29,40`: `[ "$w" -gt 0 ]`, `[ "$w" -gt "$forcemaxsize" ]` use values parsed from `gm identify -format '%w %h %m'`; non-SVG paths skip `forcemaxsize` downscaling and pass unbounded `${w}x${h}` to `gm convert` (`qubes.GetImageRGBA:50`).
  - `qubes.SetDateTime:6-7`: arithmetic `$(( $(date -u +'+%Y%m%d%H%M%S') - $(date -u -d "$timestamp" +'+%Y%m%d%H%M%S') ))` consumes dom0-only input (service unlisted in `90-default.policy`), and `date` command substitution only yields digits or fails cleanly.
  - `qubes.PostUpdate:32-35`, `qubes.WaitForNetworkUplink:13-19`, `qubes.WaitForRunningSystem:5`, `qvm-copy:74,87,106`: all numeric comparisons operate on local exit codes, counters, or `$#`.
- **Result:** Clean for C memory safety; integer/dimension limits gap noted under `qubes.GetImageRGBA` (`LEAD Q44-G-0152-01`).

## b. Shared Memory & Double-Fetch
- **Checked:** No Xen grant/vchan rings or X11 SHM mappings appear in this chunk.
- **QubesDB / `/proc` / filesystem TOCTOU checks:**
  - `qubes.RegisterBackupLocation:22-25` and `qubes.RestoreById:14-34`: checks `$REGISTRY_DIR/$backup_location_id` existence then reads PID and `/proc/$check_pid/stat` field 22 (`starttime`) to guard against PID reuse. Because `$REGISTRY_DIR` resides in user-private `$XDG_RUNTIME_DIR` (`0700`) and entries are written only by dom0-only `qubes.RegisterBackupLocation`, an external caller cannot race or forge registry contents.
  - `qubes.StartApp:24-31`: reads QubesDB keys `/hash-app-dispvm/<hash>` and `/qubes-service/app-dispvm.<arg>` written by dom0 (`qubes-core-admin/qubes/ext/services.py:68-107`). No cross-boundary double-fetch (dom0 writes these keys).
  - `qvm-copy:100-116`: TOCTOU between `qubes-fs-tree-check` (line 100) and `qfile-agent` (line 112) is inside the sender VM only; the receiving VM (`qubes.Filecopy` / `qfile-unpacker`) enforces filename rules independently.
- **Result:** Clean.

## c. Path, Filename & Filesystem Safety
- **Checked every path handling site:**
  - `qubes.GetImageRGBA:7-22,28-57` (**LEAD Q44-G-0152-01**):
    - Line 20 (`elif ! [ -r "${filename}" ]`) allows any readable local path in the target VM without verifying `QREXEC_REMOTE_DOMAIN` is `dom0`, letting an approved peer VM (`90-default.policy:42`) rasterize arbitrary readable files (including `.txt`, `.pdf`, `.ps`, images) into RGBA.
    - Lines 12-19 (`${filename%:*}:${tmpfile}`) allow arbitrary GraphicsMagick coder prefixes (`msl:`, `mvg:`, `x:`, `text:`, etc.), enabling arbitrary file write/read/deletion via MSL scripts.
    - Lines 13-14, 28, 52-57: `mktemp /tmp/qimg-XXXXXXXX` is safe against symlink prediction, but `cat > "${tmpfile}"` has no size cap and `set -e` (line 2) skips cleanup on failure, leaking `/tmp/qimg-*`.
  - `qubes.RestoreById:14-23`: `$REGISTRY_DIR/$backup_location_id` uses `$1` without local regex validation, relying on `qrexec-daemon.c:861` (`sanitize_name`) to replace `/` with `_`; `.` and `..` are directories and fail `read` with `EISDIR` under `set -e`. Still, `mktemp -d` + `mkfifo` at lines 54-55 leak under `set -e` without `trap` (**LEAD Q44-G-0152-02**).
  - `qubes.RegisterBackupLocation:9-27`: uses `mktemp "$REGISTRY_DIR/XXXXXXXX"` and `trap "rm -f '$REGISTRY_FILE'" EXIT`.
  - `qubes.ShowInTerminal:4-18`: sets `umask 0077`, creates `mktemp -d`, validates `$tmpdir` against `^/[/A-Za-z0-9._-]+$`, and removes on `EXIT` trap.
  - `qubes.StartApp:39-51`: enumerates `.desktop` files via `os.walk` (`followlinks=False`) and compares exact string `the_id == arg`; no path traversal.
  - `qubes.PostInstall:24-28`, `qubes.PostUpdate:28-38`, `qubes.SuspendPostAll:24-28`, `qubes.SuspendPreAll:24-28`: iterate only root-owned `/etc/qubes/*.d/*.sh` with `[ -x "$script" ]` guard.
  - `qvm-copy:98-116`: passes `-- "${SOURCE[@]}"` to `qubes-fs-tree-check`, `qfile-agent`, and `rm -rf`.
- **Result:** Findings in `qubes.GetImageRGBA` (`LEAD Q44-G-0152-01`) and `qubes.RestoreById` (`LEAD Q44-G-0152-02`).

## d. Protocol Framing & Escaping
- **Checked:**
  - `qubes.GetImageRGBA:12-19,24-26,49-50` (**LEAD Q44-G-0152-01**): GraphicsMagick filename syntax treats `<coder>:` prefixes as format/scripting directives (`msl:`, `mvg:`, `x:`, `text:`); passing unvalidated `${filename%:*}:${tmpfile}` breaks framing between format selector and file path. Also `svg:-` produces `svg:/tmp/qimg-XXXXXXXX`, which fails when passed to `rsvg-convert` at line 30/32.
  - `qubes.OpenURL:3-15`: `read -r url` reads one line (no `\n`), `case "$url"` enforces `http://*`, `https://*`, or `ftp://*`, and passes quoted `"$url"` to `qubes-open`. Note (outside chunk): `qubes-open:26` passes `$1` to `pidwait -A -f "$1"` as an ERE regex, so a URL containing `|.` causes `qubes-open` to linger waiting on unrelated processes (minor non-security hang in `qubes-open`, not in `qubes.OpenURL`). Checked `/usr/bin/xdg-open` `open_generic` (`DE=generic`) and confirmed `"$target"` is quoted into the browser invocation.
  - `qubes.RestoreById:40-41,56` (**LEAD Q44-G-0152-02**): line 41 sanitizes `untrusted_paths` with `tr -c '[:print:]' '_'` before echoing to stderr, while lines 40 and 56 echo raw `$backup_location` to stderr, exposing the registered path/command to the untrusted paranoid-restore caller.
  - `qvm-copy:111`: passes `--filter-escape-chars-stderr` to `qrexec-client-vm` to prevent target-VM terminal escape injection (QSB-118 mitigation verified present).
- **Result:** Findings in `qubes.GetImageRGBA` (`LEAD Q44-G-0152-01`) and `qubes.RestoreById` (`LEAD Q44-G-0152-02`).

## e. Command & Option Injection (Shell/C/Python)
- **Checked every shell invocation, `eval`, variable expansion, and CLI call:**
  - `qubes.GetImageRGBA:8,25,30,32,41,50` (**LEAD Q44-G-0152-01**):
    - Missing `--` option terminator before `"$filename"` in `gm identify` (line 25), `rsvg-convert` (lines 30, 32), and `gm convert` (line 50), allowing `-<opt>:-` prefixes or leading-`-` readable paths to be interpreted as CLI options.
    - Unvalidated `${filename%:*}` prefix enables `msl:` (XML script execution / arbitrary file write -> code execution) and delegate coders (`InvokeDelegate` -> `system()`).
  - `qubes.Restore:21` and `qubes.RestoreById:59`: `eval "set -- $args"` / `eval "set -- $backup_location"` execute shell splitting on the backup location string. In `qubes.Restore`, caller is dom0-only (unlisted in `90-default.policy`). In `qubes.RestoreById`, `$backup_location` originates exclusively from dom0-only `qubes.RegisterBackupLocation`, not from the untrusted `@tag:backup-restore-mgmt` caller.
  - `qubes.ShowInTerminal:14-16,19`: interpolates `$sock` into `/bin/sh -c "..."` and `socat "UNIX-LISTEN:\"$sock\"" -`, guarded by strict `[[ $tmpdir =~ ^/[/A-Za-z0-9._-]+$ ]]` regex check at line 7.
  - `qubes.InstallUpdatesGUI:20`: interpolates `$update_cmd`, which is chosen exclusively from hardcoded literals (lines 8-18); service is dom0-only.
  - `qubes.GetDate:21-23`: `case ${1-}` runs fixed `exec date` commands without interpolating `$1`.
  - `qubes.ResizeDisk:7-22`: `case $disk_name` matches only literal `private` and `root`; dom0-only.
  - `qubes.SetDateTime:6,11`: passes quoted `"$timestamp"` as option-argument to `-d` and `-s`; dom0-only.
  - `qubes.VMExec:3`, `qubes.VMRootExec:3`: `exec /usr/bin/qubes-vmexec "$@"` properly quotes `"$@"`; verified `qubesagent/vmexec.py:46-55` checks `len(argv) == 2` and parses `argv[1]` without option flags.
  - `qubes.VMShell:2`, `qubes.VMRootShell:4`, `qubes.OpenInVM:2`, `qubes.SelectFile:2`, `qubes.SelectDirectory:2`, `qubes.SuspendPre:2`, `qubes.SuspendPost:2`, `qubes.TemplateDownload:3`, `qubes.TemplateSearch:3`: fixed `exec` / command invocations with zero variable interpolation.
  - `qubes.WaitForNetworkUplink:7,14-15`: quotes `"$iface"` derived from local QubesDB `/qubes-mac` and `/sys/class/net`; dom0-only.
  - `qvm-copy:74-116`: unsets internal variables (line 24), restricts `ignore_symlinks` to empty or literal `--ignore-symlinks` (lines 78-79), and passes `--` before `"$VM"` (line 111) and `"${SOURCE[@]}"` (lines 102, 112, 115).
- **Result:** Finding in `qubes.GetImageRGBA` (`LEAD Q44-G-0152-01`).

## f. Policy, Authorization & State Machine
- **Checked default qrexec policies (`90-default.policy`, `85-admin-backup-restore.policy`) and `*.config` files for every service:**
  - Services exposed to peer VMs under defaults:
    - `qubes.GetDate`: `@tag:anon-vm -> @anyvm deny`, `@anyvm -> @anyvm allow target=dom0` (`90-default.policy:34-35`). VM-side script is called by dom0 on ClockVM.
    - `qubes.GetImageRGBA`: `@anyvm -> @dispvm allow`, `@anyvm -> @anyvm ask` (`90-default.policy:41-42`) — exposes arbitrary coder prefix / file-write / arbitrary file read on approved peer VMs (**LEAD Q44-G-0152-01**).
    - `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`: `@anyvm -> @dispvm allow`, `@anyvm -> @anyvm ask` (`90-default.policy:48-60`).
    - `qubes.VMShell`, `qubes.VMExec`, `qubes.VMExecGUI`: `@anyvm -> @dispvm allow`, `@anyvm -> @anyvm deny` (`90-default.policy:102-136`).
    - `qubes.VMRootShell`: `@anyvm -> @anyvm deny` (`90-default.policy:107`, `force-user='root'`).
    - `qubes.RestoreById`: `@tag:backup-restore-mgmt -> @tag:backup-restore-storage allow` (`85-admin-backup-restore.policy:29`) — leaks `$backup_location` on stderr and leaks `/tmp` FIFOs/processes under `set -e` (**LEAD Q44-G-0152-02**).
    - All other services (`InstallUpdatesGUI`, `PostInstall`, `PostUpdate`, `RegisterBackupLocation`, `ResizeDisk`, `Restore`, `SelectDirectory`, `SelectFile`, `SetDateTime`, `ShowInTerminal`, `SuspendPost`, `SuspendPostAll`, `SuspendPre`, `SuspendPreAll`, `TemplateDownload`, `TemplateSearch`, `VMRootExec`, `WaitForNetworkUplink`, `WaitForRunningSystem`) are unlisted in default policies (default `deny` for peer VMs; dom0-only). `qubes.SyncNtpClock` is not installed (`not-built`).
  - **Policy/isolation enforcement state bug (`qubes.StartApp:24`, `LEAD Q44-G-0152-03`):**
    - `qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg` compares `bytes` (`qubesdb.c:104`) against `str`, always evaluating `False` and bypassing `service.app-dispvm.<id>` DisposableVM redirection for app IDs > 37 chars.
    - Line 29 (`qubes_db.read("/qubes-service/app-dispvm." + arg) is not None`) also treats explicitly disabled `b"0"` (`qubes/ext/services.py:105-107`) as enabled (fail-closed functional bug).
- **Result:** Findings in `qubes.GetImageRGBA`, `qubes.RestoreById`, and `qubes.StartApp`.

## g. Network & Firewall
- **Checked:** None of the 30 files in chunk `Q44-G-0152` configure firewall rules, routing, DNS, or network proxies. `qubes.WaitForNetworkUplink:3-21` only polls `systemctl is-active` and `ip link show "$iface"` for the VM's own managed interface on dom0's behalf.
- **Result:** Not applicable / clean.

## h. Error Paths & Resource Exhaustion
- **Checked:**
  - `qubes.GetImageRGBA:2,13-14,28-32,50-57` (**LEAD Q44-G-0152-01**): `cat > "${tmpfile}"` writes unbounded attacker stdin to `/tmp` (tmpfs), `set -e` lacks an `EXIT` trap so failed `gm`/`rsvg-convert` calls permanently leak `tmpfile` and `tmpfile2`, and non-`xdgicon:` SVG/raster conversions have no dimension cap (`forcemaxsize` is unset).
  - `qubes.RestoreById:3,54-75` (**LEAD Q44-G-0152-02**): `set -e` lacks an `EXIT` trap to kill `$!` and clean up `$tmpdir`; `E2BIG` from oversized `untrusted_paths` at line 65 (or early error / `wait $!` EPIPE at line 72) aborts before cleanup and can leave background retrieval commands blocked indefinitely on the FIFO.
  - `qubes.ShowInTerminal:18` and `qubes.RegisterBackupLocation:27`: properly use `trap ... EXIT` for cleanup.
  - `qubes.WaitForNetworkUplink:13-20`: bounded to 11 iterations (~3.3s), no hang.
  - `qubes.PostUpdate:27-39`: intentionally runs all hooks and tracks worst exit status (`1` > `10` > `0`).
- **Result:** Findings in `qubes.GetImageRGBA` (`LEAD Q44-G-0152-01`) and `qubes.RestoreById` (`LEAD Q44-G-0152-02`).

## i. Historical QSB & Duplicate Check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QSB-009` (`qubes.OpenInVM`), `QSB-014` (`qfile-unpacker`), `QSB-045` / `QSB-106` (`qubes.VMShell`), `QSB-118` (`qvm-copy-to-vm` stderr escape filtering — verified mitigated in `qvm-copy:111` via `--filter-escape-chars-stderr`).
  - `ADV:01` (`01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md`): **matches `LEAD Q44-G-0152-03` (`qubes.StartApp:24`)**, still unfixed in `r44` and `r43`.
  - `ADV:02` (`02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`): covers `backup-restore-mgmt` tag persistence in `qubesadmin/backup/dispvm.py` and `85-admin-backup-restore.policy`, **not** `qubes.RestoreById` stderr disclosure or `set -e` FIFO/process leaks (`LEAD Q44-G-0152-02` is **new**).
  - `ADV:61` (`qubes.GetDate`): covers dom0 `qubes.GetDate` hanging on stalled ClockVM, not VM-side `qubes.GetDate` (clean).
  - `qubes.GetImageRGBA` (`LEAD Q44-G-0152-01`): **not** present in `history.tsv` or `ref/tracker/` (**new**).
- **Result:** 2 new leads (`LEAD Q44-G-0152-01`, `LEAD Q44-G-0152-02`) and 1 known-unfixed lead (`LEAD Q44-G-0152-03`).
