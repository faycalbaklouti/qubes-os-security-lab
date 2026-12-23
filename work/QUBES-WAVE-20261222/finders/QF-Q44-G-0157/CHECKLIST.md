# Security Bug-Class Sweep — Chunk Q44-G-0157

Chunk: `Q44-G-0157` (`r44`, class `G`, 216 lines, 7 functions across 6 shell scripts in `qubes-core-agent-linux/qubes-rpc/post-install.d/`).
Caller chain: `/etc/qubes-rpc/qubes.PostInstall:24-28` executes every executable `*.sh` in `/etc/qubes/post-install.d/` as `root` inside the guest VM, triggered either by guest package-manager hooks (`dnf-qubes-hooks.py:103`, `yum-qubes-hooks.py:47`, `qubes-post-update.actions:4`, `debian/qubes-core-agent.postinst:208,223`, `archlinux/PKGBUILD.qubes-update-desktop-icons.hook:11`) or by dom0 / an authorized management VM via qrexec (`qubes.PostInstall` has no allow rule in `qubes-core-admin/qubes-rpc-policy/90-default.policy`, so peer qubes are denied by default).

## a. C memory & integer safety
- **Checked**: All 6 files (`10-qubes-core-agent-appmenus.sh:1-3`, `10-qubes-core-agent-features.sh:1-142`, `10-qubes-core-agent-memory-hotplug.sh:1-23`, `10-qubes-core-agent-rpc.sh:1-26`, `90-qubes-core-agent.sh:1-6`, `95-fstrim.sh:1-16`).
- **Result**: Clean (not applicable — all 6 files are POSIX `sh` / `bash` scripts; no C code, memory allocations, pointer arithmetic, or vchan/socket I/O).

## b. Shared memory & double-fetch
- **Checked**: All QubesDB read/write paths: `10-qubes-core-agent-rpc.sh:8` (`qubesdb-read /qubes-vm-persistence`), and all `qvm-features-request` writes in `10-qubes-core-agent-features.sh:47,80-83,86-88,91,95,97,100,103,107,110-112,121`, `10-qubes-core-agent-memory-hotplug.sh:23`, `10-qubes-core-agent-rpc.sh:24`, and `90-qubes-core-agent.sh:6`.
- **Result**: Clean. No Xen grant rings or X11 SHM are accessed. `/qubes-vm-persistence` is written by dom0 before guest boot and read once. Guest-written `/features-request/*` entries are read in dom0 via `src.untrusted_qdb` and strictly validated in `qubes-core-admin/qubes/api/misc.py:56-75`; no cross-boundary TOCTOU exists in these guest-side scripts.

## c. Path, filename & filesystem safety
- **Checked**:
  - `10-qubes-core-agent-appmenus.sh:3`: hardcoded `/usr/lib/qubes/qubes-trigger-sync-appmenus.sh`.
  - `10-qubes-core-agent-features.sh:46,49,61-69,74,77,90,106`: root-owned guest paths (`/usr/share/qubes/marker-vm`, `/etc/os-release`, `/usr/share/{kicksecure,whonix}/marker`, `/etc/{kicksecure,whonix}_version`, `/usr/share/distro-info/$distro.csv`, `/usr/bin/qubes-gui`, `/etc/xdg/autostart/blueman.desktop`).
  - `10-qubes-core-agent-memory-hotplug.sh:6,11-15`: `shopt -s nullglob` with `for kernel in $(ls /boot/vmlinuz-* | sort -rV)` and `"/boot/config-$kver"`.
  - `10-qubes-core-agent-rpc.sh:3,10-25`: `services_dir` is `/etc/qubes-rpc` or `/usr/local/etc/qubes-rpc` (root-owned); `shopt -s nullglob`, `-f`/`-x`/`-S` test, basename (`${srv##*/}`) and `+arg` (`${srv_name%%+*}`) stripping.
  - `95-fstrim.sh:6`: `/run/qubes/persistent-full` marker created by `qubes-sysinit.sh:60` inside `/run/qubes` (`chgrp qubes`, `chmod 0775` at `qubes-sysinit.sh:23-24`).
- **Result**: Clean (no cross-boundary security issue).
  - Non-security intra-VM note 1: In `10-qubes-core-agent-memory-hotplug.sh:6,11`, `shopt -s nullglob` causes `ls /boot/vmlinuz-*` to invoke bare `ls` on `cwd` when no `/boot/vmlinuz-*` file exists (e.g., dom0-provided kernel). Because Linux filenames cannot contain `/`, `kver` cannot contain `/`, so `"/boot/config-$kver"` cannot traverse outside `/boot/` and only `/boot/config-*` can be checked with `grep -q`.
  - Non-security intra-VM note 2: `/run/qubes` is group-writable by group `qubes` inside the guest, so a non-root user in group `qubes` could toggle `/run/qubes/persistent-full` to skip or trigger `fstrim -av` inside the same VM; purely intra-VM.

## d. Protocol framing & escaping
- **Checked**:
  - `10-qubes-core-agent-features.sh:55-56` (quote stripping `${val##[\"\']}` / `${val%%[\"\']}` on `/etc/os-release`), line 77 (`grep "^$version,"` without `-F`), lines 47,80-83 (`qvm-features-request key="$val"`).
  - `10-qubes-core-agent-rpc.sh:22-24` (`supported-rpc."${srv_name}"=1`).
  - Downstream QubesDB/dom0 parsing in `qubes-core-agent-linux/misc/qvm-features-request:92-97` (`<=63` byte key limit), `qubes-core-admin/qubes/api/misc.py:56-75` (strict ASCII safe-set enforcement), `qubes/ext/core_features.py:55-107`, and `qubes/ext/supported_features.py:35-106`.
- **Result**: Clean. All guest feature values cross into dom0 through QubesDB `/features-request/*` where dom0 treats them as untrusted and validates every key and character.

## e. Command & option injection (Shell/C/Python)
- **Checked**: Every command invocation and variable expansion across all 6 files:
  - `10-qubes-core-agent-appmenus.sh:3`: hardcoded command, no variables.
  - `10-qubes-core-agent-features.sh:46-142`: all variable expansions double-quoted; every `qvm-features-request` argument has a fixed non-dash prefix (`qubes-agent-version=`, `os-distribution=`, `supported-service.`, etc.) preventing `argparse` option injection; `grep "^$version,"` has fixed `^` prefix; `advertise_systemd_service` (`116-124`) quotes `"$unit"` and `"$qsrv"` and is called only with 15 hardcoded literal tuples (`126-142`).
  - `10-qubes-core-agent-memory-hotplug.sh:11-23`: unquoted `$(ls /boot/vmlinuz-* | sort -rV)` at line 11 undergoes word splitting and pathname expansion on `ls` output, but the resulting `kernel` values are never executed and are only used inside quoted `"/boot/config-$kver"` (`13-15`, fixed `/boot/config-` prefix prevents `grep` option injection) and boolean `mem_hotplug_supported=1` (`16,23`).
  - `10-qubes-core-agent-rpc.sh:8-26`: all expansions quoted; `supported-rpc."${srv_name}"=1` has fixed prefix preventing option injection.
  - `90-qubes-core-agent.sh:6` and `95-fstrim.sh:6-16`: literal commands and flags only.
  - Stdin and `QREXEC_*` environment variables are unused across all 6 scripts.
- **Result**: Clean. No command, argument, or environment-variable injection across any trust boundary.

## f. Policy, authorization & state machine
- **Checked**:
  - `qubes-core-admin/qubes-rpc-policy/90-default.policy`, `91-admin-default-deny.policy`, `qubes-core-qrexec/policy.d/35-compat.policy`, `90-admin-policy-default.policy`: `qubes.PostInstall` has no default allow rule for peer qubes (`@anyvm`), so cross-qube invocation is denied by default.
  - `qubes-core-agent-linux/vm-systemd/qubes-firewall.service:1-14`: has `[Install] WantedBy=multi-user.target`, so `10-qubes-core-agent-features.sh:94` (`systemctl -q is-enabled qubes-firewall.service`) accurately detects enabled status and does not spuriously advertise `qubes-firewall=0`.
  - `qubes-core-admin/qubes/ext/core_features.py:35` and `supported_features.py:39`: dom0 ignores core and `supported-feature.*` requests from template-based AppVMs; `supported-rpc.*` applies only to the calling VM.
- **Result**: Clean.

## g. Network & firewall
- **Checked**: All 6 scripts for any nftables, iptables, routing, DNS, proxy, or interface configuration.
- **Result**: Clean (not applicable — no network or firewall rules exist in this chunk; `10-qubes-core-agent-features.sh:94-98,126-141` only queries systemd unit enablement to advertise features).

## h. Error paths & resource exhaustion
- **Checked**:
  - `10-qubes-core-agent-features.sh:44-83`: `set -eu` is active, but `distro` is not initialized before the `/etc/os-release` read loop (`50-61`). If `/etc/os-release` exists without an `ID=` line, line 74 (`"/usr/share/distro-info/$distro.csv"`) fails with an unbound variable error and aborts before lines 85-142 (`qrexec=1`, `qubes-firewall`, `supported-service.*`). Similarly, missing `/usr/share/qubes/marker-vm` (line 46) or missing `/etc/{kicksecure,whonix}_version` when the marker file exists (lines 65, 69) exits early under `set -e`. Because `qubes.PostInstall:24-28` does not set `-e`, subsequent scripts still run. Purely intra-VM robustness edge case on malformed template files; not attacker-triggerable across a trust boundary.
  - `10-qubes-core-agent-rpc.sh:20-26`: iterates over root-owned `services_dir` inside the guest; no untrusted resource exhaustion.
  - `95-fstrim.sh:6-16`: `fstrim -av` runs only in persistent-full guests on package updates / dom0 post-install; not triggerable by untrusted peers.
- **Result**: Clean.

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` (635 entries) and `r43` vs `r44` diff for all 6 files.
- **Historical matches examined**: `QSB-066` (dom0 libvirt XML injection via features), `QubesOS/qubes-core-admin#1022` and `#1023` (dom0 `qubes.FeaturesRequest` handling/limits), `QubesOS/qubes-issues#11324` / `ADV:21-LOW-dom0-appicons-path-traversal` / `qubes-desktop-linux-common#84` (dom0 `appicons_create`), `AUDIT:exp-u36-2026-12-14` (R4.4 deferred templates / preloaded disposables / `qubes.Log`). None involve defects in `qubes-core-agent-linux/qubes-rpc/post-install.d/*.sh`.
- **r43 vs r44 diff**: 5 of 6 files are identical between `r43` and `r44`; `10-qubes-core-agent-features.sh` adds lines 102-104 (`if command -v dmsetup >/dev/null; then qvm-features-request supported-feature.ephemeral-storage=1; fi`), which is clean.
- **Result**: Clean.
