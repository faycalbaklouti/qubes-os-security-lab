# Bug-Class Sweep Checklist: Q44-S-0028

Chunk: `Q44-S-0028` | tree `r44` (identical to `r43`) | class `S` | 68 lines | 2 functions
Files:
- `qubes-core-agent-linux/misc/qvm-service-wrapper:1-12` (`<script-main>` lines 5-12)
- `qubes-core-agent-linux/misc/set-default-text-editor:1-56` (`<script-main>` lines 3-55)

## a. C memory & integer safety
- Checked: both files are POSIX `/bin/sh` scripts (`misc/qvm-service-wrapper:1`, `misc/set-default-text-editor:1`); no C code, pointers, buffers, integer allocation math, or vchan/socket I/O.
- Result: clean (not applicable to shell scripts).

## b. Shared memory & double-fetch
- Checked: `misc/qvm-service-wrapper:7` (`[ -r "/run/qubes-service/$service" ]`) reads from `/run/qubes-service/` (root-owned tmpfs populated at boot by `vm-systemd/qubes-sysinit.sh:22,68,76` from dom0-written `/qubes-service/` QubesDB keys). `misc/set-default-text-editor:3,6,13,17,31-55` reads `xdg-mime` output and files under root-owned `/usr/share/applications/`.
- No Xen grant rings, vchan rings, X11 SHM, or guest-writable QubesDB/XenStore TOCTOU double-fetch across a trust boundary.
- Result: clean.

## c. Path, filename & filesystem safety
- Checked `misc/qvm-service-wrapper:5-7`:
  - `service="$1"` is interpolated into `"/run/qubes-service/$service"` without rejecting `/` or `..` or checking `-f` instead of `-r` (for example, `service=""` makes `"/run/qubes-service/"` a readable directory and passes `[ -r ... ]`).
  - Reachability check: all callers in `r44` and `r43` are root-owned XDG autostart drop-ins (`autostart-dropins/blueman.desktop:2`, `autostart-dropins/volumeicon.desktop:2`, `autostart-dropins/pasystray.desktop:2`) executed by `app-menu/qubes-session-autostart` inside the VM user session with hardcoded service names (`blueman`, `audiovm`). Not invoked via qrexec, RPC, or any cross-VM path. No trust-boundary violation.
- Checked `misc/set-default-text-editor:5-7,13-24,31-55`:
  - Line 6 tests `[ -e "/usr/share/applications/$text_plain_app" ]`. `xdg-mime query default text/plain` runs during root package postinst (`debian/qubes-core-agent.postinst:205`, `rpm_spec/core-agent.spec.in:639`, `archlinux/PKGBUILD.install:123` via `post_install`/`post_upgrade`). In a template/VM package upgrade, `$HOME` is root's home (`/root`) and `/usr/share/applications` is root-owned (`0755 root:root`).
  - Line 13 runs `grep -rl '^MimeType=.*text/plain;' "/usr/share/applications"`: recursive grep follows directory entries and line 16 takes `basename "$app"` (minor non-security quirk: a `.desktop` file inside a subdirectory like `/usr/share/applications/kde4/foo.desktop` loses its `kde4-` desktop ID prefix; also `while read -r app` splits on newlines if a filename contained one, and line 17 does not pass `--` to `grep`, mitigated because `$app` begins with `/usr/share/applications/...`).
  - Lines 31-32 and 54-55 write to `/usr/share/applications/mimeapps.list.new` and `mv` it onto `/usr/share/applications/mimeapps.list`. Because `/usr/share/applications` is root-owned (not world-writable), unprivileged local users cannot plant symlinks or race `.new` there, and no remote/peer qube controls filenames in `/usr/share/applications`.
  - Note: `/usr/share/applications/mimeapps.list` is only modified in the VM where the package is installed/upgraded; it does not cross a VM boundary, and `qubes.StartApp` / `xdg-override` handles `app-dispvm` redirection separately via `/usr/share/qubes/xdg-override`.
- Result: clean (no cross-boundary security issue; only minor local hygiene/edge-case notes).

## d. Protocol framing & escaping
- Checked `misc/qvm-service-wrapper:8`: `echo "Not starting '$1', qvm-service '$service' is not enabled" >&2` writes only to stderr inside the VM; no protocol framing or cross-domain consumer.
- Checked `misc/set-default-text-editor:33-54`:
  - `awk -v apps="$text_plain_apps"` interprets C-style backslash escapes (`\n`, `\t`, etc.) inside `-v` variable assignments in POSIX/GNU `awk`. If a filename under `/usr/share/applications` contained a backslash followed by `n`, it could inject a newline into `mimeapps.list`. However, `/usr/share/applications` is root-owned and populated only by trusted distro packages inside the VM; no untrusted qube controls filenames there.
  - Line 13 regex `^MimeType=.*text/plain;` requires a trailing semicolon (standard desktop spec), and line 41 matches `/^\[Default Applications\]/` without `$` anchor (benign local INI handling).
  - Line 31-55 reads/writes local INI file `/usr/share/applications/mimeapps.list`; not parsed by dom0 or another qube.
- Result: clean.

## e. Command & option injection (Shell/C/Python)
- Checked `misc/qvm-service-wrapper:5-12`:
  - All variable expansions are properly double-quoted (`service="$1"`, `"/run/qubes-service/$service"`, `exec "$@"`).
  - Line 6 `shift` without checking `$# -ge 2` would fail under `sh` if invoked with 0 arguments (in dash, `shift` exits non-zero; with 1 argument, `exec "$@"` runs with empty argv).
  - Line 12 `exec "$@"` lacks `--`, so if `$2` started with `-` (e.g. `-a` in bash or `-c` in dash) `exec` could interpret it as an option. Not reachable from untrusted input because all callers pass literal binary names (`blueman-applet`, `volumeicon`, `pasystray`).
  - No `eval`, `sh -c`, unquoted expansions, or PATH/LD_* smuggling across a privilege boundary (runs as the session user, same privilege level as caller).
- Checked `misc/set-default-text-editor:3-55`:
  - All variable expansions are properly double-quoted (`"$text_plain_app"`, `"$app"`, `"$app_name"`, `"$text_plain_apps"`, `"$mimeapps_file"`).
  - `basename "$app"` (line 16) and `grep -q '^Terminal=[tT]' "$app"` (line 17) always receive paths starting with `/usr/share/applications`, so they cannot start with `-`.
  - No `eval`, `sh -c`, or command execution on filenames.
  - Runs as root inside the VM during package postinst with standard package-manager environment; no untrusted peer qube input reaches it.
- Result: clean.

## f. Policy, authorization & state machine
- Checked `misc/qvm-service-wrapper:5-12`:
  - Enforces dom0-configured Qubes service opt-in (`/run/qubes-service/<service>`) for VM autostart applets (`blueman-applet`, `volumeicon`, `pasystray`).
  - Runs as unprivileged user inside the VM; `/run/qubes-service/` is created `0755 root:root` by `vm-systemd/qubes-sysinit.sh:22` from dom0 QubesDB `/qubes-service/*` (`qubes-core-admin/qubes/ext/services.py:106,172`). Note that an attacker who already has code execution inside the VM can start `blueman-applet`/`volumeicon`/`pasystray` directly without using `qvm-service-wrapper`, because the wrapper is a convenience/resource-saving toggle rather than a security boundary.
- Checked `misc/set-default-text-editor:3-55`:
  - Runs only during package installation/upgrade to avoid LibreOffice Writer being chosen as the default `text/plain` handler when a lighter GUI text editor is installed.
  - Note on `qubes.OpenInVM` / `qubes-open`: a peer qube sending a `text/plain` file via `qubes.OpenInVM` opens it in the target VM/DispVM using `xdg-open`, which consults `mimeapps.list`. Because `set-default-text-editor` only selects installed non-terminal `.desktop` files from root-owned `/usr/share/applications/` that already advertise `MimeType=...text/plain;`, and excludes `libreoffice-writer.desktop` (reducing attack surface rather than increasing it), it introduces no policy bypass or unsafe handler selection.
  - Minor non-security edge case: `debian/qubes-core-agent.postinst:205` and `archlinux/PKGBUILD.install:123` call `/usr/lib/qubes/set-default-text-editor` unconditionally (relying on `xdg-utils` package dependency), whereas `rpm_spec/core-agent.spec.in:638` guards with `if command -v xdg-mime >/dev/null;`; and if `xdg-mime` fails with empty output, lines 5-10 fall through and pick an editor from `/usr/share/applications`. Not a security defect.
- Result: clean.

## g. Network & firewall
- Checked: neither `misc/qvm-service-wrapper` nor `misc/set-default-text-editor` touches network interfaces, routing, nftables/iptables, DNS, proxies, or conntrack state.
- Result: clean (not applicable).

## h. Error paths & resource exhaustion
- Checked `misc/qvm-service-wrapper:7-12`:
  - Returns exit code `0` cleanly when service is disabled (appropriate for XDG autostart drop-ins). No locks, temp files, or retained descriptors.
- Checked `misc/set-default-text-editor:31-55`:
  - Writes to `$mimeapps_file.new` and only overwrites `$mimeapps_file` if `awk` succeeds (`&& mv`). If `awk` fails, `$mimeapps_file.new` may remain on disk, leaving the original file intact.
  - If `/usr/share/applications` does not exist or is unreadable, `grep -rl` yields empty output and line 26 exits 0.
  - Only invoked during root package install/upgrade; cannot be triggered repeatedly by an untrusted qube for DoS.
- Result: clean.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - Zero QSBs, prior advisories, or open/merged issues target `misc/qvm-service-wrapper` or `misc/set-default-text-editor`.
  - References in `ref/tracker/` are only file-hash inventories (`EXP-U59`, `LHF-SWEEP-SH-RUST-20261217`) and incidental mentions in `RESUBMIT-CODE-core-agent-linux-w2b/PR-715` noting that `misc/set-default-text-editor:3` already invokes `xdg-mime`.
  - Checked `r43` vs `r44`: both files are byte-for-byte identical between `r43` and `r44` (`r43-delta.tsv` lines 283-284, verified via `diff -u`).
  - Checked `qubesidx.py similar` and `qubesidx.py query` for both scripts: no cross-repo vulnerability pattern or sibling defect found.
- Result: clean.
