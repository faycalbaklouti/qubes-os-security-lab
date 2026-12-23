# Bug-Class Sweep Checklist — Chunk Q44-G-0153

Chunk scope: 7 shell scripts (`495` lines, `13` functions) in `qubes-core-agent-linux/qubes-rpc/` (`r44`):
- `qvm-copy-to-vm.gnome:1-93` (5 functions)
- `qvm-open-in-vm:1-115` (2 functions)
- `qvm-run-vm:1-82` (2 functions)
- `qvm-sync-clock:1-23` (1 function)
- `qvm-template-repo-query:1-132` (1 function)
- `resize-rootfs:1-38` (1 function)
- `sync-ntp-clock:1-12` (1 function, not built/installed)

## (a) C Memory & Integer Safety
- Checked: All 7 files in this chunk are POSIX `sh` / `bash` scripts; no C code resides in chunk Q44-G-0153.
- Bash integer/arithmetic expressions inspected:
  - `qvm-copy-to-vm.gnome:51,64` (`$((100 * pos / size))`): `$size == 0` is explicitly guarded at line 85; `$size` is `%llu` from local `qubes-fs-tree-check --machine`, and `$pos` is `%lld` written to `SAVED_FD_1` by local `qfile-agent.c:45` (remote peer bytes go to `qfile-agent`'s stdin via `inpipe`, never to `SAVED_FD_1`). Clean.
  - `qvm-template-repo-query:121,125` (`[ "$now_downloaded" -eq 0 ]`, `downloaded=$(( downloaded + now_downloaded ))`): `$now_downloaded` is extracted via `grep '^[0-9]\+ bytes'` from local `dd` stderr (`$status_file`). Clean (note: non-C locales could localize `"bytes"`, causing `grep` to fail under `set -e` — functional bug only).
- Result: No C memory or cross-boundary integer/arithmetic injection defects found.

## (b) Shared Memory & Double-Fetch / TOCTOU
- Checked:
  - No vchan, Xen grant rings, X11 SHM, or QubesDB/XenStore reads in any of the 7 scripts.
  - `qvm-copy-to-vm.gnome:69-76` -> `38` (`qubes-fs-tree-check` followed by `qfile-agent`) and `qvm-open-in-vm:77-87` -> `113` (`[ -d ]`/`[ ! -f ]` followed by `qopen-in-vm`): both check and use run under the same user inside the same VM on local files; no cross-boundary untrusted concurrent writer exists.
  - `qvm-template-repo-query:71-73` (`/tmp/qvm-template-<b2sum>`): predictable filename in shared `/tmp`, mitigated intra-VM by `fs.protected_symlinks=1` and Qubes' single-user VM trust model (noted in prior tracker F10).
- Result: No cross-boundary shared-memory or TOCTOU security defects.

## (c) Path, Filename & Filesystem Safety
- Checked:
  - `qvm-copy-to-vm.gnome:69-80`: passes `-- "$@"` to `qubes-fs-tree-check` (which checks `..`, escaping symlinks via `qubes_pure_validate_symbolic_link_v2`, and display safety) and `rm -rf -- "$@"` gated on `$? == 0`. Clean.
  - `qvm-open-in-vm:77-87,112-113`: rejects directories and non-regular non-URL files; passes `-- "$filename"` to `qopen-in-vm`. Clean.
  - **`qvm-template-repo-query:31,34-46` (LEAD Q44-G-0153-01)**: `sed -i "s~/etc/qubes/repo-templates/keys/~$repodir/keys/~"` rewrites only the first occurrence per line and does not reject paths outside `/etc/qubes/repo-templates/keys/`; then lines 39-43 take `filename="${line:1}"` verbatim, call `mkdir -p "$(dirname "$filename")"` (without `--`), and write decoded base64 bytes with `> "$filename"`. No confinement to `$repodir/keys/` and no `..` or symlink check -> arbitrary file write if a non-dom0 caller is authorized to invoke `qubes.TemplateSearch` or `qubes.TemplateDownload` (dom0-only under default policy; already in tracker F10 / PATCH 07/13, still unfixed in r44/r43).
  - `qvm-template-repo-query:25-26`: uses `mktemp -d` and `trap 'rm -r "$repodir"' EXIT`. Clean.
  - `resize-rootfs:5-38`: uses fixed `/proc/devices`, `/dev/mapper/dmroot`, `/dev/xvda`, `/dev/xvdc2`, `/sys/block/xvda/{size,ro}`. Clean.
- Result: 1 lead (`qvm-template-repo-query:39-43`, defense-in-depth under default dom0-only policy).

## (d) Protocol Framing & Escaping
- Checked:
  - `qvm-copy-to-vm.gnome:37`: passes `--filter-escape-chars-stderr` to `qrexec-client-vm`. Clean.
  - `qvm-open-in-vm:81,107-115`: prefixes `"@$filename"` in `expr` so leading operators/dashes cannot break `expr`; sends URLs via `/bin/sh -c 'printf %s\\n "$1"; exec cat >/dev/null' sh "$filename"` (literal format string `%s\n`, no format-string injection; remote stdout/stderr discarded via `>/dev/null 2>&1 </dev/null`; receiver `qubes.OpenURL` reads only one line via `read -r url` and restricts schemes to `http://`, `https://`, `ftp://`). Clean.
  - `qvm-open-in-vm:78,84`: `printf 'Error! "%s" ...' "$filename"` prints local filename without escape stripping (intra-VM only).
  - `qvm-run-vm:30-33,82`: stdout/stderr passthrough from `qubes.VMShell` is unfiltered on stdout via `qrun-in-vm` and explicitly documented in `print_usage` (lines 31-33); `qrexec-client-vm` still filters stderr when `isatty(2)`. Clean.
  - `qvm-sync-clock:22-23`: passes `--filter-escape-chars-stderr` to `qrexec-client-vm`; stdout is validated strictly by `/usr/lib/qubes/qubes-sync-clock`. Clean.
  - `qvm-template-repo-query:79,81`: uses `|` field delimiter in DNF `repoquery --qf=...` (downstream dom0 parsing is in `qubes-core-admin-client`/`qubes-manager`, outside this chunk; `DOM0-BOM-03` tracked separately).
  - **`qvm-template-repo-query:93-95,115` (LEAD Q44-G-0153-02)**: DNF5 `--allmirrors` output is split by space (`readarray -d ' '`) and re-split unquoted by `urls=( $(shuf -e "${urls[@]}") )` (whitespace splitting + pathname globbing in `/home/user`), and line 115 invokes `curl -L "$url"` without `--proto`/`--proto-redir` restrictions.
- Result: 1 lead (`qvm-template-repo-query:95,115`).

## (e) Command & Option Injection (Shell / C / Python)
- Checked:
  - `qvm-copy-to-vm.gnome:38`: `/usr/lib/qubes/qfile-agent "$@"` omits `--` before `"$@"`, unlike `qvm-copy:112`. Checked `qfile-agent.c:87-97`: only exact literal strings `"--ignore-symlinks"` and `"--"` are recognized as options, and all default GUI callers (Nautilus, Caja, Thunar `%F`, PCManFM-Qt `%F`, KDE `%U`) pass absolute paths starting with `/`. Minor inconsistency/local CLI quirk, not a cross-boundary security issue.
  - `qvm-copy-to-vm.gnome:47`: `ref=( $(kdialog --progressbar "$description") )` splits local `kdialog` D-Bus output; `$description` is hardcoded (`"Moving files..."`/`"Copying files..."`). Clean.
  - `qvm-open-in-vm:26,44-60,110-113`: unsets internal variables (`qopen_opts target filename seen_dashdash i`); rejects unknown `-*` flags; passes `-- "$target"` to `qrexec-client-vm` and `$qopen_opts -- "$filename"` to `qopen-in-vm` (`$qopen_opts` can only be unset or literal `--view-only`). Clean.
  - `qvm-run-vm:45-60,82`: uses util-linux `getopt -o +htd` (which single-quotes arguments) before `eval set -- "$OPTS"`; line 82 omits `--` before `"$VMNAME"`, which is only reachable if a local CLI user explicitly passes `qvm-run-vm -- -opt cmd` (local CLI tool, no untrusted cross-boundary caller). Clean.
  - `qvm-sync-clock:22-23`: ignores argv; hardcoded arguments only. Clean.
  - **`qvm-template-repo-query:11-22,79,81,93,99,107` (LEAD Q44-G-0153-01)**: allowlists five DNF options in `OPTS`, but assigns any other line before `---` to `SPEC` and passes `"$SPEC"` to `$DNF` without `--`, allowing arbitrary DNF option injection by the RPC caller (dom0-only under defaults).
  - **`qvm-template-repo-query:95,115` (LEAD Q44-G-0153-02)**: line 95 `urls=( $(shuf -e "${urls[@]}") )` performs unquoted word-splitting and pathname globbing on DNF5 mirror URLs; line 115 `curl --fail --silent --continue-at "$downloaded" -L "$url" -o -` omits `--` before `"$url"`.
  - `resize-rootfs:5-38`: no external/untrusted arguments; `$dm_major` is hex output of `printf %x`; `$new_size` and `$ro` come from dom0-backed `/sys/block/xvda/`. Clean.
  - `sync-ntp-clock:3-12`: not built/installed; no arguments accepted.
- Result: 2 leads in `qvm-template-repo-query` (`LEAD Q44-G-0153-01`, `LEAD Q44-G-0153-02`).

## (f) Policy, Authorization & State Machine
- Checked:
  - `qvm-copy-to-vm.gnome:69-76`: selects `qubes.Filecopy` vs `qubes.Filecopy+allow-all-names` based on `qubes-fs-tree-check` exit code (0 vs 2); dom0 policy enforces authorization (`ask` by default) and `qfile-unpacker` re-enforces filename rules on the receiver. Clean.
  - `qvm-open-in-vm:89-105`: checks `case $target in (@dispvm|@dispvm:*)` and `case ${QREXEC_SERVICE_FULL_NAME-} in (qubes.OpenInVM+*|qubes.OpenURL+*)`. Verified in `qrexec-daemon.c:1231` that `qrexec-daemon` always appends `+` when no argument is supplied, so `QREXEC_SERVICE_FULL_NAME` is `qubes.OpenInVM+` / `qubes.OpenURL+` and matches. Prompt fails closed (`|| exit "$?"` or `exit 1`). (Legacy `$dispvm` syntax doesn't match `@dispvm`, but `qvm-open-in-dvm` sets `@dispvm` and this check is only an accidental-loop guard, since a compromised DispVM can invoke `qrexec-client-vm` directly.) Clean.
  - `qvm-run-vm:75-80`: selects `qubes.VMShell` or `qubes.VMShell+WaitForSession`; dom0 policy denies `qubes.VMShell` to non-`@dispvm` targets by default. Clean.
  - `qvm-sync-clock:22-23`: calls `qubes.GetDate+nanoseconds` on `@default`; policy denies `@tag:anon-vm` and routes others to `dom0` -> `clockvm`. Clean.
  - `qvm-template-repo-query`: invoked by `qubes.TemplateSearch` and `qubes.TemplateDownload`, which have no `allow`/`ask` rule in `90-default.policy` (dom0-only under Qubes OS defaults; `qubes/tests/integ/dom0_update.py:749` documents MgmtVM usage where custom policies may be added).
  - `resize-rootfs`: invoked by `qubes.ResizeDisk` (dom0-only, no non-dom0 policy) and boot `qubes-rootfs-resize.service`. Clean.
- Result: No policy bypasses under Qubes OS defaults; non-default MgmtVM/GuiVM delegation impact documented in `LEAD Q44-G-0153-01`.

## (g) Network & Firewall
- Checked:
  - Only `qvm-template-repo-query` (network-facing DNF + `curl -L` inside UpdateVM `sys-firewall`/`sys-whonix`) and `sync-ntp-clock` (uninstalled legacy `ntpdate`) touch the network.
  - **`qvm-template-repo-query:115-126` (LEAD Q44-G-0153-02)**: `curl --fail --silent --continue-at "$downloaded" -L "$url" -o -` follows HTTP redirects (`-L`) without `--proto =http,https`, `--proto-redir =http,https`, or target restrictions. A compromised `sys-net` (MITMing a plain `http://` mirror from the metalink) or any compromised third-party mirror can redirect `curl` inside `sys-firewall`/`sys-whonix` to `ftp://`/`ftps://` or UpdateVM loopback/internal HTTP endpoints (`http://127.0.0.1:<port>/...`). No nftables/firewall rules exist in this chunk.
- Result: 1 lead (`LEAD Q44-G-0153-02`).

## (h) Error Paths & Resource Exhaustion
- Checked:
  - `qvm-copy-to-vm.gnome:22,48,60,80`: `set -e -o pipefail` ensures `rm -rf -- "$@"` in EXIT trap does not execute if `copy` or progress dialog fails; EXIT traps in progress subshells close `kdialog` / kill `zenity`. Clean.
  - `qvm-open-in-vm:110-115`: uses `exec`, no leftover child processes or temp files; rejects non-regular files (FIFOs/devices) via `[ ! -f "$filename" ]`. Clean.
  - `qvm-template-repo-query:25-26`: `trap 'rm -r "$repodir"' EXIT` cleans temporary directory. Lines 112-127: `while true` resume loop has no retry cap or curl `--max-time`/`--connect-timeout`, so a malicious mirror or `sys-net` returning 1 byte per connection can stall `qvm-template download` indefinitely (equivalent to `sys-net` stalling TCP, so not a new security boundary, noted in `LEAD Q44-G-0153-02`). Also `downloaded` is not reset between mirrors if a mirror fails after partial transfer, and non-English `LC_ALL` breaks `grep '^[0-9]\+ bytes'` under `set -e` (functional bugs).
  - `resize-rootfs:3`: `set -e` aborts before `resize2fs` if `sfdisk`, `partprobe`, or `dmsetup` fails. Clean.
- Result: No cross-boundary persistent DoS against dom0/GuiVM/other qubes.

## (i) Historical QSB & Duplicate Check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/` for all 7 files and their RPC services:
  - **QSB-009** (`qubes.OpenInVM` information leak, 2014): unrelated/already fixed in `qopen-in-vm`/`vm-file-editor`.
  - **QSB-014** (`qubes.Filecopy` race, 2015): in `qfile-unpacker.c`/`unpack.c`, outside chunk.
  - **QSB-118** (`qvm-copy-to-vm` dom0 RCE in `gui-fatal.c`/`pack.c`, 2026): fixed (`gui-fatal.c` uses `execlp` without shell/format-string; `qvm-copy-to-vm.gnome` runs in VM and filters stderr). No sibling variant in `qvm-copy-to-vm.gnome`.
  - **QSB-119** (`qvm-open-in-vm` format string in `qopen-in-vm.c`, 2026): fixed in `qopen-in-vm.c`; checked `qvm-open-in-vm` shell script (`printf %s\\n "$1"`, `printf 'Error! "%s"...' "$filename"`) — no format-string bug remains.
  - **PR `QubesOS/qubes-core-agent-linux#716`** (closed): UX dialog for `qubes-fs-tree-check` errors in `qvm-copy-to-vm.gnome`; not a security issue.
  - **Tracker `audit/phase1/core-agent.md` (F10, LOW) & `patches/qubes-core-agent-linux.patch` (PATCH 07/13, 08/13)**: previously recorded `qvm-template-repo-query:39-43` (unconstrained wrapper key write), `qvm-template-repo-query:95` (unquoted glob expansion on mirror URLs), and `qvm-template-repo-query:71-72` (`/tmp` timestamp file). Still unfixed in both `r44` and `r43`.
  - **New gaps not in `history.tsv` or `ref/tracker/`**: `qvm-template-repo-query` `$SPEC` missing `--` option terminator into `$DNF` (lines 19-21, 79, 81, 93, 99, 107) and `curl -L` missing `--` and `--proto`/`--proto-redir` restrictions (line 115, plus `dnf-plugin-downloadurl.py:141-148` not filtering schemes).
