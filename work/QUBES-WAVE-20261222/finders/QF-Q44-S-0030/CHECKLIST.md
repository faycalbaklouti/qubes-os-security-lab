# Bug-Class Sweep Checklist: Q44-S-0030

Target: `qubes-core-agent-linux/qubes-rpc/qvm-actions.sh:1-80` (`<script-main>`, lines 4-80)  
Tree: `r44` (verified identical to `r43` via `diff -u` and `/srv/lanes/qubeswave/r43-delta.tsv:364`)  
Scope: Installed to `/usr/lib/qubes/qvm-actions.sh` (`qubes-rpc/Makefile:58`), invoked locally in guest AppVMs by Thunar custom actions (`qubes-rpc/thunar/uca_qubes.xml:5,19,33,46,55,64,77`) and PCManFM-Qt desktop actions (`qubes-rpc/pcmanfm-qt/qvm-*-pcmanfm-qt.desktop:9`) via `%F` absolute paths. Not registered under `/etc/qubes-rpc/` and never installed or executed in `dom0`.

## a. C memory & integer safety
- **Checked**: `qvm-actions.sh:1-80` is a Bash script (`#!/bin/bash`, verified with `bash -n` and `shellcheck -s bash -S style` with zero warnings). It performs no native memory allocation, pointer arithmetic, buffer handling, or C integer arithmetic.
- **Downstream boundary check**: Inspected native C callees reached transitively (`qubes-rpc/qopen-in-vm.c:15-134`, `qubes-rpc/qfile-agent.c:66-120`, `qubes-rpc/qubes-fs-tree-check.c:218-323`, `qubes-rpc/gui-fatal.c:16-67`) to ensure `qvm-actions.sh` does not introduce untrusted arguments that trigger format-string or length issues (confirmed QSB-119 fix in `qopen-in-vm.c:72-75`).
- **Result**: Clean.

## b. Shared memory & double-fetch
- **Checked**: `qvm-actions.sh:1-80` uses no Xen grant rings, vchan rings, X11 SHM, QubesDB keys, or XenStore paths.
- **TOCTOU review (`qvm-actions.sh:36,51,65`)**: The `[ -d "$file" ]` directory pre-check in `openvm` (line 36), `opendvm` (line 51), and `viewdvm` (line 65) runs in a separate loop before invoking `qvm-open-in-vm` / `qvm-open-in-dvm` (lines 45, 59, 73). Swapping `$file` between check and use requires local write concurrency inside the same AppVM, and `qvm-open-in-vm:74-83` independently re-checks `[ -d "$filename" ]` and `[ ! -f "$filename" ]` while `qopen-in-vm.c:20,40` fails cleanly on `read()` of a directory.
- **Result**: Clean.

## c. Path, filename & filesystem safety
- **Checked**: All path variables (`"$@"` at lines 16, 19, 22, 28, 34, 42, 49, 57, 63, 71; `"$file"` at lines 24, 30, 36, 38, 45, 51, 53, 59, 65, 67, 73) are double-quoted. No temporary files, symlinks, `chmod`/`chown`, or `rm` operations occur in `qvm-actions.sh`.
- **Symlink handling**: `[ -d "$file" ]` (lines 36, 51, 65) follows symlinks, so a symlink pointing to a directory is rejected before launching `qvm-open-in-*`. A symlink pointing to a regular file passes to `qvm-open-in-vm` / `qopen-in-vm.c:20`, which intentionally follows symlinks to regular files. Across the peer-qube boundary (`qubes.Filecopy`), `qfile-unpacker.c` / `qubes-fs-tree-check.c:144` validates symlinks with `qubes_pure_validate_symbolic_link_v2` so a peer qube cannot deliver an escaping symlink under default policy.
- **Test-builtin edge cases**: `[ "$#" -le 1 ]` (line 4) compares an integer; `[ -d "$file" ]` (lines 36, 51, 65) is an unambiguous 2-argument POSIX unary test even for filenames like `]`, `!`, `-a`, `-o`, `(`, `)`, or empty strings.
- **Result**: Clean.

## d. Protocol framing & escaping
- **Checked**: `qvm-actions.sh:1-80` performs no qrexec framing, Assuan encoding, XML/desktop generation, or regex construction.
- **Notification text (`qvm-actions.sh:38,45,53,59,67,73`)**: Untrusted `$file` is interpolated inside double-quoted strings passed to `zenity --notification --text "Directory $file found, ..." --timeout 3` and `zenity --notification --text "Opening $file in ..."` inside the same AppVM.
  - Because `--text` always begins with `"Directory "` or `"Opening "` and is a single argv element, `$file` cannot inject options into `zenity`.
  - `--listen` is not passed to `zenity`, so piping `qvm-open-in-*` stdout into `zenity` (lines 45, 59, 73) cannot feed notification commands to `zenity`.
  - Even if `$file` contains printable ASCII markup/escape sequences allowed by `qubes_pure_string_safe_for_display` (`qubes-linux-utils/qrexec-lib/unicode.c:311`, ASCII `0x20..0x7E`, e.g., `<`, `>`, `\n`), `zenity --notification` runs inside the AppVM as the unprivileged desktop user and renders only a transient 3-second notification in the AppVM's own notification daemon wrapped with the AppVM's Qubes GUI border. It cannot execute code, escape the AppVM, or spoof dom0/GuiVM/VaultVM dialogs.
- **Result**: Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `action="$1"` (line 9) is matched strictly against 7 literal case arms (`copy`, `move`, `img`, `pdf`, `openvm`, `opendvm`, `viewdvm`) with `*) exit 1 ;;` (lines 14-80).
  - Every expansion of `"$@"` and `"$file"` is double-quoted; Bash parameter expansion inside double quotes never performs word splitting, globbing, or command/backtick evaluation.
  - **Missing `--` option terminator (`qvm-actions.sh:45,59,73`)**: `qvm-open-in-vm '@default' "$file"` (line 45), `qvm-open-in-dvm "$file"` (line 59), and `qvm-open-in-dvm --view-only "$file"` (line 73) omit `--` before positional arguments (unlike `app-menu/qvm-open-in-dvm.desktop:8`).
    - Under Qubes OS defaults, Thunar (`uca_qubes.xml`) and PCManFM-Qt (`*.desktop`) invoke `qvm-actions.sh` with `%F`, which always expands to absolute paths starting with `/`, so `"$file"` never begins with `-`.
    - Even on direct CLI invocation with a `-`-prefixed relative filename, `qvm-open-in-vm:44-59` only recognizes `--`, `--help`, and `--view-only`, exiting 2 (`usage`) on all other `-*` flags; `--view-only` in `viewdvm` cannot be unset, and no code execution or policy bypass is possible (in `openvm` with literal relative filename `--view-only` or `--`, `qvm-open-in-vm:65-68` shifts `@default` into `filename`, failing unless a local file literally named `@default` exists in CWD). Recorded as a non-security CLI hardening note only.
  - **Other callees**: `copy`/`move` (lines 16, 19) cannot pass `--` to `qvm-copy-to-vm.gnome` because `qvm-copy-to-vm.gnome:68` already supplies `--` before `"$@"` to `qubes-fs-tree-check` (note: `qvm-copy-to-vm.gnome:38` omits `--` before `"$@"` to `qfile-agent`, which is outside this chunk and also unreachable via `%F`). `img` (line 24) calls `/usr/lib/qubes/qvm-convert-img.gnome "$file"` which requires `$# -eq 1` and takes no `--`. `pdf` (line 30) calls `/usr/lib/qubes/qvm-convert-pdf.gnome "$file"`, which only checks `$1` for `--pdf`/`--file` (never matched by `%F` absolute paths, and exits 1 with 0 remaining args if passed alone).
  - **`$PATH` lookup (`qvm-actions.sh:38,45,53,59,67,73`)**: `qvm-open-in-vm`, `qvm-open-in-dvm`, and `zenity` rely on `$PATH` rather than `/usr/bin/...`, whereas lines 16, 19, 24, 30 use `/usr/lib/qubes/...`. Because `qvm-actions.sh` runs locally in the user's desktop session inside an AppVM (never setuid, never via qrexec, never in dom0), an attacker controlling `$PATH` already has code execution inside that AppVM.
- **Result**: Clean (minor non-security CLI hardening notes only).

## f. Policy, authorization & state machine
- **Checked**: `qvm-actions.sh` is an unprivileged local AppVM convenience script, not a policy decision point or qrexec RPC handler. All cross-qube authorization (`qubes.Filecopy`, `qubes.Filecopy+allow-all-names`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.GetImageRGBA`, PDF converter RPC) is enforced by `dom0` qrexec policy when the callees invoke `qrexec-client-vm`.
- `viewdvm` (line 73) unconditionally passes `--view-only` to `qvm-open-in-dvm`, which cannot be overridden by `"$file"`.
- Line 45 hardcodes `'@default'` as the target for `openvm`, forcing dom0's qrexec policy / confirmation dialog.
- **Result**: Clean.

## g. Network & firewall
- **Checked**: `qvm-actions.sh:1-80` performs no networking, routing, DNS, nftables/iptables, or NetVM/ProxyVM operations.
- **Result**: Clean (not applicable).

## h. Error paths & resource exhaustion
- **Missing `exit 1` (`qvm-actions.sh:4-6`)**: `if [ "$#" -le 1 ]; then echo "Not enough arguments provided. Aborting..."; fi` prints an abort message but falls through without `exit 1`.
  - With 0 args: `action=""`, `shift` fails non-fatally, `case` hits `*) exit 1`.
  - With 1 arg (`copy`/`move`): invokes `qvm-copy-to-vm.gnome` with 0 args; `qubes-fs-tree-check:274` exits 1 (`"No paths provided"`) before any copy or `rm -rf` trap fires.
  - With 1 arg (`img`/`pdf`/`openvm`/`opendvm`/`viewdvm`): `for file in "$@"` executes 0 iterations and exits 0.
  - Functional bug only; unreachable from `%F` desktop callers when files are selected, and no security impact.
- **Pipe to `zenity` and background spawning (`qvm-actions.sh:45,59,73`)**: Piping `qvm-open-in-*` into `zenity --notification --timeout 3 &` discards stdout errors from `qvm-open-in-vm:75,81` and always shows `"Opening $file ..."` even if `qvm-open-in-*` fails; `qvm-open-in-vm:114` redirects `>/dev/null 2>&1 </dev/null` on `exec`, so `qopen-in-vm` does not inherit the pipe. Spawning one background `qvm-open-in-*` per file is bounded by the local user's file selection, not remotely triggerable.
- **Result**: Clean (minor non-security functional/UX defects only).

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-009` (`qubes.OpenInVM` info leak, 2014), `QSB-014` (`qubes.Filecopy` race, 2015), `QSB-118` (`gui-fatal.c` dom0 error reporting, 2026), `QSB-119` (`qopen-in-vm.c` format string in `gui_nonfatal`, 2026 — verified fixed in `r44` `qopen-in-vm.c:72-75`).
  - Prior tracker advisories/PRs touching downstream callees: `QubesOS/qubes-app-linux-img-converter#27` (`mv -fT` in `qvm-convert-img.gnome`), `ADV:33` (`qvm-convert-pdf` / `qvm-convert-img`), `QubesOS/qubes-core-agent-linux#716` (`qvm-copy-to-vm.gnome`), `exp-u38-2026-12-14.md` (dom0 Pango/zenity crash; does not apply here because `qvm-actions.sh` runs only in AppVMs), `h04-rpc-filecopy-result.json`, and `h06-proxies-input-usb-result.json`.
  - Confirmed `r43` and `r44` copies of `qubes-core-agent-linux/qubes-rpc/qvm-actions.sh` are byte-for-byte identical.
  - Cross-repo semantic index (`qubesidx.py similar` and `qubesidx.py query --tree r44`) checked against sibling file-manager integrations (`nautilus/qvm_*_nautilus.py`, `caja/qvm_*_caja.py`, `kde/qvm-*.desktop`, `qvm-open-in-vm`, `qvm-copy`, `qvm-copy-to-vm.gnome`); no security regression or unpatched QSB variant affects `qvm-actions.sh`.
- **Result**: Clean.
