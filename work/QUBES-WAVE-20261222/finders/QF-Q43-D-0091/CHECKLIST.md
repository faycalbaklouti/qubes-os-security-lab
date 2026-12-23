# Bug-Class Checklist — Chunk Q43-D-0091

Chunk: `qubes-core-agent-linux/network/update-proxy-configs:1-193` (tree `r43`, class `R43D`, 2 functions: `<script-main>`, `update_conf`).

## a. C memory & integer safety
- Checked: entire file (`update-proxy-configs:1-193`) is a Bash script (`#!/bin/bash`); no C code, pointer math, or integer allocation logic.
- Result: clean (not applicable).

## b. Shared memory & double-fetch
- Checked: no vchan/Xen grant rings or X11 SHM. Checked filesystem TOCTOU and check-then-use races:
  - `update-proxy-configs:122-129` (Pacman) and `update-proxy-configs:145-154` (APK): `mkdir -p /run/qubes/bin` followed by `cat > /run/qubes/bin/{pacman,apk}` and `chmod +x` inside `/run/qubes`, which `vm-systemd/qubes-sysinit.sh:22-24` creates as `root:qubes` mode `0775` without the sticky bit. An unprivileged group-`qubes` user can rename `/run/qubes/bin` and substitute an attacker-owned directory both after boot (PATH hijack) and before/during re-runs (symlink/file overwrite). Recorded as `LEAD Q43-D-0091-01`.
  - `update_conf` (`update-proxy-configs:41-73`): `grep -q` -> `cp` -> `echo >>` -> `mktemp` -> `sed -i` on `/etc/dnf/dnf.conf`, `/etc/PackageKit/PackageKit.conf`, `/etc/portage/make.conf`, `/etc/hosts`. All targets are root-owned in `/etc/`; no cross-boundary or unprivileged write race.
- Result: 1 lead (`LEAD Q43-D-0091-01`).

## c. Path, filename & filesystem safety
- Checked:
  - `update-proxy-configs:122-134` and `145-159`: `/run/qubes/bin` sits inside group-`qubes`-writable, non-sticky `/run/qubes` (`0775`, `vm-systemd/qubes-sysinit.sh:22-24`) and is placed first in system-wide `PATH` via `/etc/profile.d/qubes-proxy.sh` (`export PATH=/run/qubes/bin:$PATH`). On Arch/Alpine VMs without `qubes-vm-passwordless-root`, any member of group `qubes` (`user`, added unconditionally in `archlinux/PKGBUILD.install:19`, `debian/qubes-core-agent.preinst:53`, `rpm_spec/core-agent.spec.in:466`) can rename `/run/qubes/bin` inside `/run/qubes`, recreate it owned by `user`, hijack every root login shell and root `qrexec-agent` RPC (`/bin/sh -lc`), and redirect future `cat > /run/qubes/bin/{pacman,apk}` + `chmod +x` runs through a symlink inside the non-sticky `0755` user-owned directory. Recorded as `LEAD Q43-D-0091-01`.
  - `update_conf` (`update-proxy-configs:58`): `tmpfile=$(mktemp)` creates a private `0600` file atomically.
  - `update-proxy-configs:92, 103, 109, 130, 137, 155, 162, 170, 176, 181, 189, 191`: all `/etc/*` paths are hardcoded root-owned files/directories.
  - Non-security quirk: `sed -i` at `update-proxy-configs:68-72` replaces symlinks with regular files and fails with `EBUSY` if `$CONF_PATH` is a single-file bind mount.
- Result: 1 lead (`LEAD Q43-D-0091-01`).

## d. Protocol framing & escaping
- Checked:
  - `update_conf` (`update-proxy-configs:41-54` vs `68-72`): `grep -q "$BEGIN_MARKER"` / `grep -q "$END_MARKER"` are unanchored substring matches, while `sed` uses line-anchored `/^$BEGIN_MARKER$/,/^$END_MARKER$/`. If `$CONF_PATH` lacks a trailing newline before lines `48-49`, `BEGIN_MARKER` appends to the last line and `sed` silently never matches; if `END_MARKER` is unanchored or precedes `BEGIN_MARKER`, `sed` can delete to EOF. All targets are root-owned `/etc/*`, so this is a local reliability bug rather than a security defect.
  - `update-proxy-configs:181-184` (Gentoo `/etc/portage/make.conf`): `no_proxy="${NO_PROXY:-127.0.0.1}"` and `RSYNC_PROXY="${PROXY_ADDR_BASE}"` write unescaped values into double quotes inside shell-sourced `/etc/portage/make.conf`, and `PROXY_ADDR_BASE` is not cleared in the `else` branch at lines `83-87`. Noted under `LEAD Q43-D-0091-02` as a low-confidence sibling pattern (only reachable if root runs `update-proxy-configs` with untrusted `NO_PROXY`/`PROXY_ADDR_BASE`).
  - `update-proxy-configs:61, 93, 110, 125, 131, 148, 156`: `$0` is interpolated only inside `#` comment lines.
- Result: local reliability quirk in `update_conf`; minor escaping issue noted with `LEAD Q43-D-0091-02`.

## e. Command & option injection (Shell/C/Python)
- Checked:
  - `update-proxy-configs:127` (Pacman wrapper):
    `exec env ALL_PROXY=\${ALL_PROXY:-$PROXY_ADDR} NO_PROXY=\${NO_PROXY:-127.0.0.1} /usr/bin/pacman "\$@"`
    Generates unquoted `${ALL_PROXY:-http://127.0.0.1:8082/}` and `${NO_PROXY:-127.0.0.1}` as arguments to `env`. Word splitting and globbing on `ALL_PROXY`/`NO_PROXY` allow injecting extra `env` assignments or replacing `/usr/bin/pacman` with an arbitrary command when those variables cross a privilege boundary (e.g., restricted `sudoers` keeping proxy vars). Recorded as `LEAD Q43-D-0091-02`.
  - `update-proxy-configs:149-152` (APK wrapper): quotes `"$PROXY_ADDR"` and `"$@"` properly without `env` or caller-env expansion. Clean.
  - `update-proxy-configs:26` (`. /usr/lib/qubes/init/functions`), `79` (`qsvc`), `41-73` (`grep`/`cp`/`sed`): all variable expansions are quoted and inputs are hardcoded or root-owned.
- Result: 1 lead (`LEAD Q43-D-0091-02`).

## f. Policy, authorization & state machine
- Checked:
  - `update-proxy-configs:79`: `if qsvc yum-proxy-setup || qsvc updates-proxy-setup ; then` relies on `/var/run/qubes-service/*` created by root in `vm-systemd/qubes-sysinit.sh:50-62` from dom0-controlled QubesDB `/qubes-service/` (validated against `^([[:alnum:]_][[:alnum:]._-]*)\ =\ ([01])$`). `/run/qubes-service` is `0755 root:root` (not group-writable by `qubes`).
  - Compatibility note: `vm-systemd/qubes-updates-proxy-forwarder.socket:3` only checks `/var/run/qubes-service/updates-proxy-setup`, whereas line `79` also checks legacy `yum-proxy-setup`; `qubes-core-admin/qubes/ext/r3compatibility.py:181-184` bridges them.
  - `update-proxy-configs:175-177`: writes `ProxyHTTP=$PROXY_ADDR` to `/etc/PackageKit/PackageKit.conf`; dead option since PackageKit 0.8.14 and removed in `r44` (`1ae7a59c2c`). No security impact.
- Result: clean (no policy bypass).

## g. Network & firewall
- Checked:
  - `update-proxy-configs` does not touch `nftables`, `iptables`, routing, conntrack, or `tinyproxy` (`sys-net`/`sys-whonix`). It configures client-side package managers to use `http://127.0.0.1:8082/` (`qubes-updates-proxy-forwarder.socket` -> `qubes.UpdatesProxy`).
  - `update-proxy-configs:90-105` (APT): sets `Acquire::http::Proxy` (used by APT for both `http://` and `https://` unless overridden) and `Acquire::tor::proxy` to `http://127.0.0.1:8082/`, and removes `01qubes-proxy` when disabled.
  - `update-proxy-configs:108-117` (YUM), `169-171` (DNF): sets/clears `proxy=http://127.0.0.1:8082/`.
  - `update-proxy-configs:120-164` (Pacman/APK): PATH-based wrappers only affect shells sourcing `/etc/profile.d/qubes-proxy.sh` (non-login / `sudo` with `secure_path` bypass the wrapper, which fails closed on default no-NetVM TemplateVMs; in `r44`, a `packagekit.service.d` drop-in was added for Arch).
  - `update-proxy-configs:180-193` (Portage): configures `http_proxy`, `https_proxy`, `no_proxy`, `RSYNC_PROXY`, and adds `127.0.0.1 keys.gentoo.org keys.gnupg.net` to `/etc/hosts` when proxy is enabled (workaround for QubesOS/qubes-issues#6013).
- Result: clean for cross-boundary firewall/network leaks under Qubes defaults (TemplateVMs have `netvm=None`).

## h. Error paths & resource exhaustion
- Checked:
  - `set -e` (`update-proxy-configs:31`): an error or marker-mismatch `exit 1` (`lines 45, 53`) in `update_conf` aborts later sections of `update-proxy-configs` (`misc-post.sh` lacks `set -e` and continues).
  - `update_conf` (`update-proxy-configs:58, 68-73`): no `trap` removes `${tmpfile}` if `sed -i` fails; leaks one small file in `/tmp` on failure.
  - No unbounded loops or untrusted resource amplification.
- Result: minor local error-handling quirks only, no security impact.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - No QSB, prior advisory, or open/merged PR covers `/run/qubes/bin` hijacking inside `/run/qubes` or unquoted `ALL_PROXY`/`NO_PROXY` in `/run/qubes/bin/pacman`.
  - Related items checked and confirmed distinct:
    - `EXP-U51` (`QubesOS__qubes-doc__templates-updates-proxy`): documentation overstatement about tinyproxy host filtering (not `update-proxy-configs`).
    - `QubesOS/qubes-issues#11350` / `qubes-core-agent-linux#712`: Arch template pacman master key (unrelated).
    - `r44` commits `1ae7a59c2c` (removed dead `PackageKit.conf` `ProxyHTTP`), `1990180cef` (Arch `packagekit.service.d` drop-in), `3e7886c4f2` (Gnome Software drop-in): none fix `LEAD Q43-D-0091-01` or `LEAD Q43-D-0091-02`.
- Result: both leads are new (not previously reported or fixed).
