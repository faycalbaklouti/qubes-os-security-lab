# Bug-Class Sweep Checklist: Chunk Q43-D-0093

Target tree: `r43` (`/srv/lanes/qubeswave/trees/r43`)
Files reviewed (530 lines, 10 functions):
- `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:1-243`
- `qubes-core-agent-linux/qubes-rpc/qubes.Backup:1-26`
- `qubes-core-agent-linux/qubes-rpc/qubes.Filecopy:1-11`
- `qubes-core-agent-linux/qubes-rpc/qubes.WaitForSession:1-13`
- `qubes-core-agent-linux/qubes-rpc/qvm-open-in-vm:1-105`
- `qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:1-132`

## a. C memory & integer safety
- Checked `qfile-unpacker.c:25-47` (`prepare_creds_return_dir`): `getpwuid(uid)` NULL check (line 31), `pwd->pw_uid != uid` check (line 37), static `pwd->pw_dir` returned without intervening `getpw*` calls; no buffer overflow or UAF.
- Checked `qfile-unpacker.c:49-65` (`set_wait_for_space_str`): rejects leading non-`1..9` (except exact `"0"`), checks `errno == 0 && *endp == '\0' && res > 0 && res <= INT_MAX` before `(int)res` cast to `set_wait_for_space(unsigned long)`. Constant `errx` format string (line 64).
- Checked `qfile-unpacker.c:84-96` (`parse_uid`): rejects leading non-`1..9` (except exact `"0"`), checks `errno == 0 && *end == '\0' && uid == u` against `strtoull` truncation. Note `UINT_MAX` (`(uid_t)-1`) passes `parse_uid` but fails `getpwuid((uid_t)-1)` and exits 1.
- Checked `qfile-unpacker.c:98-243` (`main`): `argc < 1` guard (line 109); legacy parser `argv[i + 1]` safely reads trailing `argv[argc] == NULL` (line 121); `getopt_long` loop checks `optind` bounds (line 135), verifies `argc - optind <= 2` (line 147), reads `argv[optind + 1]` safely (`NULL` at `argc`), checks `strncmp(expected, last + 2, strlen(expected))` only when `longindex != -1` (`last` starts with `--`, NUL-terminated). All `asprintf` return values checked `< 0` (lines 192, 198, 215). All `gui_fatal` format strings are compile-time constants (lines 29, 38, 40, 42, 45, 94, 127, 189, 193, 199, 204, 207, 213, 216, 226, 235, 238, 240).
- Result: clean (no C memory corruption, integer overflow, or format string defects in `qfile-unpacker.c`).

## b. Shared memory & double-fetch
- No vchan, Xen grant rings, X11 SHM, or shared memory mappings in any of the 6 files.
- Checked QubesDB reads in `qubes.WaitForSession:4-5` (`/qubes-gui-enabled`, `/default-user`): both keys are dom0-authored, not untrusted guest memory.
- Checked filesystem/mount TOCTOU in `qfile-unpacker.c:203-238`: `chdir(incoming_dir)` runs before `mount(".", ".", MS_BIND ...)` and without concurrency locking or `MS_PRIVATE`, causing mount races and `chroot(".")` running underneath the bind mount -> recorded under **LEAD Q43-D-0093-03**.

## c. Path, filename & filesystem safety
- `qfile-unpacker.c:186-238`:
  - Line 206 `mount(".", ".", NULL, MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID, NULL)` silently ignores `MS_NODEV | MS_NOEXEC | MS_NOSUID` on Linux without a separate `MS_BIND | MS_REMOUNT` call; line 203 `chdir` precedes `mount`, so line 225 `chroot(".")` stays underneath the bind mount; `r43` lacks `flock`/`is_mounted` and `MS_PRIVATE` around `mount`/`umount2` -> **LEAD Q43-D-0093-03**.
  - Intra-VM setuid hardening gaps (`QREXEC_REMOTE_DOMAIN` not checked for `/` or `..`, `incoming_dir` opened without `O_NOFOLLOW`, missing `st_uid == uid` check): outside default Qubes threat model (default AppVMs have passwordless root), previously recorded in `ADV:41` (`S6-01`) and upstream `#8633`; noted under **LEAD Q43-D-0093-03**.
- `qvm-template-repo-query:30-46`:
  - `filename="${line:1}"` -> `mkdir -p "$(dirname "$filename")"` -> `base64 -d > "$filename"` has no path containment check restricting writes to `$repodir/keys/` and permits `..` traversal (under default policy only dom0 calls `qubes.TemplateSearch`/`qubes.TemplateDownload`; becomes arbitrary file write in UpdateVM if a non-dom0 management qube is granted access). Previously patched in tracker `patches/qubes-core-agent-linux.patch` Patch 07/13, unmerged upstream in both `r43` and `r44`; documented under **LEAD Q43-D-0093-02**.
  - `qvm-template-repo-query:71-73`: predictable `/tmp/qvm-template-<b2sum>` timestamp file (intra-VM only; runs as `user`).
- `qubes.Backup:6-11`: uses `sync --file-system -- "$args"`, `of="$TARGET"`, and `sync -- "$args"`; safe against leading `-` on directory branch.
- `qubes.Filecopy:2-5`: calls parameterless `/usr/lib/qubes/qvm_nautilus_bookmark.sh` (static bookmark append).
- `qvm-open-in-vm:67-78`: checks `-d` and `! -f`, neutralizes `expr` operators with `"@$filename"` prefix, passes `-- "$filename"` to `qopen-in-vm`.

## d. Protocol framing & escaping
- `qvm-template-repo-query:93-95`: `dnf5 download --url --allmirrors` uses space `' '` as delimiter between URLs; `readarray -d ' ' -t urls <<<"$space_separated_urls"` splits on every space inside a URL/href, and unquoted `$(shuf -e "${urls[@]}")` further splits on `$IFS` (spaces, tabs, newlines) and performs glob expansion (`*`, `?`, `[...]`) -> **LEAD Q43-D-0093-01**.
- `qvm-template-repo-query:79,81`: `|`-delimited `repoquery --qf=...` output is consumed by dom0 `qvm_template.py:621-689` (rich-text escaping of UpdateVM-controlled `description` in `qubes-manager` was previously tracked in `EXP-U38`).
- `qvm-open-in-vm:99-100`: `printf %s\\n "$1"` writes `$filename` verbatim to `qubes.OpenURL` stdin, where `qubes.OpenURL` reads only line 1 via `read -r url` and restricts schemes to `http://`, `https://`, `ftp://`.
- `qubes.Backup:4,14`: `read -r args` reads one line; `COMMAND=$(echo "$args" | cut -d ' ' -f 1)` uses non-portable `echo` (dash/sh escape interpretation), but only dom0 invokes `qubes.Backup` under defaults.

## e. Command & option injection (Shell/C/Python)
- `qvm-template-repo-query:95`: **MISSING `--` on `shuf -e "${urls[@]}"`** plus unquoted `$(shuf ...)` word-splitting and glob expansion -> option injection (`-o/path` / `--output=/path` arbitrary file write in UpdateVM `sys-firewall`/`sys-whonix`) -> **LEAD Q43-D-0093-01**.
- `qvm-template-repo-query:115`: **MISSING `--`, `--proto`, and `--proto-redir` on `curl --fail --silent --continue-at "$downloaded" -L "$url" -o -`** (and missing `--urlprotocols` on DNF4 `dnf downloadurl` at line 107) -> option injection, `file://`/`gopher://`/`dict://` scheme smuggling, and HTTP 302 redirect SSRF to loopback services in UpdateVM -> **LEAD Q43-D-0093-02**.
- `qvm-template-repo-query:79,81,93,99,107`: **MISSING `--` before `"$SPEC"`** bypasses the lines 11-18 DNF option allowlist for stdin callers (dom0-only under default policy; noted under **LEAD Q43-D-0093-02**).
- `qubes.Backup:20-21`: `eval "set -- $args"; "$@"` executes arbitrary commands from stdin line 1 by design (explicitly commented `# Dangerous method if args are uncontrolled`), but default qrexec policy denies all non-dom0 callers (`qubes-core-admin/qubes/backup.py:880` is the sole caller in `r43`, and `admin.backup.Execute` reads only dom0-owned `/etc/qubes/backup/*.conf`). Clean under Qubes OS defaults.
- `qubes.Filecopy:6-11`: strict `case $1 in ('') ... (allow-all-names) ... (*) exit 1;; esac` allowlist; passes only empty or hardcoded `--allow-all-names` to `qfile-unpacker`. Clean.
- `qubes.WaitForSession:1-13`: no external args/stdin/env used in commands; QubesDB outputs are double-quoted. Clean.
- `qvm-open-in-vm:26-105`: unsets internal variables (line 26), parses options with `--` support (lines 44-60), uses `-- "$target"` and `-- "$filename"` (lines 99, 101-102), single-quotes `sh -c 'printf %s\\n "$1"; exec cat >/dev/null' sh "$filename"` (line 100). Clean (line 87 `kdialog "--yesno=$prompt_text"` is only a fail-closed KDE bug fixed in `r44`).

## f. Policy, authorization & state machine
- Verified default qrexec policies (`qubes-core-admin/qubes-rpc-policy/90-default.policy`):
  - `qubes.Filecopy * @anyvm @anyvm ask` (line 31): peer qube reaches `qubes.Filecopy` -> `qfile-unpacker` upon user approval or custom `allow` rule.
  - `qubes.OpenInVM * @anyvm @dispvm allow` / `@anyvm ask` (lines 48-49); verified `qrexec-daemon.c:1233` always appends trailing `+` to `QREXEC_SERVICE_FULL_NAME`, so `qvm-open-in-vm:83` DispVM recursion prompt `(qubes.OpenInVM+*|qubes.OpenURL+*)` matches as intended.
  - `qubes.Backup`, `qubes.WaitForSession`, `qubes.TemplateSearch`, `qubes.TemplateDownload`: no default VM-to-VM allow/ask rules (default deny for peer qubes; invoked by dom0 or local `qrexec-agent`).
- Checked `qubes-core-admin/qubes/api/admin.py:1856-2011` (`admin.backup.Execute`): enforces `self.dest.name == "dom0"` and loads profiles strictly from dom0's `backup_profile_dir`.

## g. Network & firewall
- No nftables/iptables/routing rules in this chunk.
- Checked outbound network handling in `qvm-template-repo-query:115`: `curl -L` inside `sys-firewall`/`sys-whonix` follows redirects without `--proto` or `--proto-redir` restrictions, allowing an HTTP/HTTPS mirror to redirect `curl` to `127.0.0.1` (e.g., `tinyproxy` on `127.0.0.1:8082`, Tor/Whonix loopback ports) or non-HTTP protocols -> **LEAD Q43-D-0093-02**.

## h. Error paths & resource exhaustion
- `qfile-unpacker.c:206-213,237`: `fork()` failure at line 212-213 calls `gui_fatal()` without calling `umount2(".", MNT_DETACH)`, permanently leaking the bind mount; concurrent `qubes.Filecopy` calls on `MS_SHARED` `/rw`/`/home` multiply mounts exponentially (`O(2^N)`), risking mount-table exhaustion (`fs.mount-max`) in the target VM -> **LEAD Q43-D-0093-03**.
- `qvm-template-repo-query:113-126`: `while true` retries the same mirror indefinitely as long as >= 1 byte is received per attempt (minor DoS during template download); `grep '^[0-9]\+ bytes' "$status_file"` under `set -eo pipefail` aborts mirror failover on localized `dd` output or failed `dd`.
- `qvm-template-repo-query:48`: `command -v dnf5 dnf dnf4 | head -1` fails under `set -eo pipefail` whenever any one of the three names is absent (functional bug fixed in `r44`).
- `qubes.WaitForSession:11`: `systemctl --user --wait --quiet is-system-running` under `set -eu` exits non-zero if the user manager is `degraded` (functional/reliability issue; `r44` migrated this script to `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession`).

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/`:
  - `QSB-014` (2015): `qfile-unpacker.c` `chroot()` race mitigated via bind mount + `O_TMPFILE`. Verified `qfile-unpacker.c:206` in `r43` and `r44` still fails to enforce `MS_NODEV|MS_NOEXEC|MS_NOSUID` (missing `MS_REMOUNT`) and runs `chroot(".")` underneath the bind mount, and `r43` lacks concurrency locking/`MS_PRIVATE`.
  - `QSB-119` (2026): format string in `qopen-in-vm.c` (outside this chunk; fixed in `r43` `4.3.48-1`). `qvm-open-in-vm` shell wrapper itself has no format string or injection defect.
  - `ADV:41` (`S6-01`, `patches/verified/saturation/s6-ipc-unpacker-usb-auth/`): covered intra-VM setuid hardening (`QREXEC_REMOTE_DOMAIN`, `O_NOFOLLOW`, ownership check) and `r44` cross-device unmount + `chroot(".")` under bind mount, but did NOT fix single-call `MS_BIND | MS_NODEV | MS_NOEXEC | MS_NOSUID` (missing `MS_REMOUNT`) or `r43`'s missing concurrency/`MS_PRIVATE` protection.
  - `ref/tracker/patches/qubes-core-agent-linux.patch` (Patches 07/13 and 08/13, unmerged in `r43`/`r44`): covered `qvm-template-repo-query` wrapper key traversal (lines 39-43) and `set -f` globbing on line 95, but MISSED `shuf -e` missing `--` option injection (line 95), unquoted word splitting (line 95), `curl` missing `--` and `--proto`/`--proto-redir` (line 115), `dnf downloadurl` missing `--urlprotocols` (line 107), and missing `--` before `"$SPEC"`.
  - `ADV:50` (`unpack.c:272` `path_dup` memory leak) and `EXP-U38` (`qubes-manager` rich-text escaping of `qubes.TemplateSearch` description): distinct files outside this chunk.
