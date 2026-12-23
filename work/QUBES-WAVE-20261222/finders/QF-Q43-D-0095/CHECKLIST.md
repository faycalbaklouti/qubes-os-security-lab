# Whole-Chunk Security Checklist — Q43-D-0095

- **Chunk:** `Q43-D-0095` (`r43`, class `R43D`)
- **File:** `qubes-core-agent-linux/qubes-rpc/post-install.d/10-qubes-core-agent-features.sh:1-138`
- **Functions audited:** `<script-main>` (`44-138`), `advertise_systemd_service` (`112-120`)
- **Delta vs `r44`:** `r44` adds lines 102-104 (`if command -v dmsetup >/dev/null; then qvm-features-request supported-feature.ephemeral-storage=1; fi`); all other lines are identical.

## Bug-Class Sweep

### a. C memory & integer safety
- **Checked:** Full file (`10-qubes-core-agent-features.sh:1-138`) and downstream `qubes-core-agent-linux/misc/qvm-features-request:83-114`.
- **Result:** Clean / not applicable to shell source (POSIX `/bin/sh`, no C code). Verified `shellcheck` passes with zero warnings, and all emitted `/features-request/<key>` paths are at most 60 bytes (`supported-service.no-qubesincoming-cleanup` at line 106), within the 63-byte QubesDB key limit enforced in `misc/qvm-features-request:93`.

### b. Shared memory & double-fetch
- **Checked:** Lines 46-138, `qubes-core-agent-linux/misc/qvm-features-request:89-96`, `qubes-core-admin/qubes/api/misc.py:51-62`.
- **Result:** Clean. No vchan/Xen grant rings or X11 SHM are accessed directly. File existence/readability checks (`[ -r /etc/os-release ]` at line 49, `[ -f /usr/share/kicksecure/marker ]` at line 63, `[ -f /usr/share/whonix/marker ]` at line 67, `[ -f "/usr/share/distro-info/$distro.csv" ]` at line 74, `[ -x /usr/bin/qubes-gui ]` at line 90, `[ -e /etc/xdg/autostart/blueman.desktop ]` at line 102) operate exclusively on root-owned system files inside the guest VM. Dom0 reads `/features-request/*` from `self.src.untrusted_qdb` as untrusted data and re-validates every value.

### c. Path, filename & filesystem safety
- **Checked:** Every path referenced at lines 46, 49, 62, 63, 66, 67, 70, 74, 77, 90, and 102.
- **Result:** Clean. The script performs read-only checks/reads on root-owned files (`/usr/share/qubes/marker-vm`, `/etc/os-release`, `/usr/share/kicksecure/marker`, `/etc/kicksecure_version`, `/usr/share/whonix/marker`, `/etc/whonix_version`, `/usr/share/distro-info/$distro.csv`, `/usr/bin/qubes-gui`, `/etc/xdg/autostart/blueman.desktop`), creates no files or temp files, and makes no permission or ownership changes. `$distro` in `/usr/share/distro-info/$distro.csv` (lines 74, 77) originates only from root-owned `/etc/os-release` or the hardcoded literals `"kicksecure"` / `"whonix"` (lines 64, 68), so no untrusted peer or non-root user can inject path traversal.

### d. Protocol framing & escaping
- **Checked:** `/etc/os-release` parsing (lines 49-62), CSV EOL lookup (lines 74-78), `qvm-features-request` calls (lines 47, 80-83, 86-88, 91, 95, 97, 100, 103, 106-108, 117), and dom0 consumers (`qubes-core-admin/qubes/api/misc.py:59-62`, `qubes-core-admin/qubes/ext/core_features.py:35-107`).
- **Result:** Clean.
  - `while IFS='=' read -r key val;` with `${val##[\"\']}` and `${val%%[\"\']}` (lines 53-55) was tested under `/bin/sh`, `/bin/dash`, and `/bin/bash` with double-quoted, single-quoted, unquoted, multi-word, and backslash-containing values and behaves identically.
  - `grep "^$version," "/usr/share/distro-info/$distro.csv" | cut -f 6 -d ,` (line 77) uses BRE rather than fixed-string matching (`$version` is root-owned, not untrusted), and an empty `$version` matching `,Sid`/`Experimental` produces empty EOL lines stripped by `$()`.
  - Dom0 enforces ASCII + `safe_set = string.ascii_letters + string.digits + "-.,_= "` on every value in `qubes/api/misc.py:59-62`, plus regex/date validation on `qubes-agent-version`, `os-version`, and `os-eol` in `qubes/ext/core_features.py:57-107`.

### e. Command & option injection (Shell/C/Python)
- **Checked:** All command invocations and expansions across lines 44-138, caller `qubes-core-agent-linux/qubes-rpc/qubes.PostInstall:24-28`, and `qubes-core-qrexec/libqrexec/exec.c:152-203,947`.
- **Result:** Clean.
  - Every shell variable expansion (`"$qubes_version"`, `"$key"`, `"$val"`, `"$eol"`, `"$distro"`, `"$distro_like"`, `"$version"`, `"$(uname -s)"`, `"$@"`, `"$unit"`, `"$qsrv"`) is double-quoted (`shellcheck` reported zero issues).
  - No `eval`, `sh -c`, unquoted globbing, or word splitting.
  - Every `qvm-features-request` argument starts with a literal non-dash `NAME=` prefix, preventing `argparse` option injection in `misc/qvm-features-request`.
  - All 15 invocations of `advertise_systemd_service` (lines 122-138) pass static non-dash Qubes service names and systemd unit names.
  - Neither `qubes.PostInstall` nor `10-qubes-core-agent-features.sh` consumes stdin, command-line arguments, or `QREXEC_*` environment variables, and `qrexec-agent` / `libqrexec/exec.c` does not allow a remote peer to smuggle `PATH` or `LD_*`.

### f. Policy, authorization & state machine
- **Checked:** `qubes-core-admin/qubes-rpc-policy/90-default.policy` (and all other `.policy` files in `r43`), `qubes-core-admin/qubes/api/misc.py:35-69`, `qubes-core-admin/qubes/ext/core_features.py:31-235`, `qubes-core-admin/qubes/ext/services.py:224-275`, `qubes-core-admin/qubes/ext/supported_features.py:34-74`.
- **Result:** Clean.
  - `qubes.PostInstall` has no allow rule in default Qubes OS policy (default deny to peer qubes). It runs locally as root from package-manager hooks (`dnf-qubes-hooks.py:103`, `yum-qubes-hooks.py:47`, `qubes-post-update.actions:4`, `debian/qubes-core-agent.postinst:206,221`, `PKGBUILD.qubes-update-desktop-icons.hook:11`) or via qrexec from dom0 (or a template-creator mgmtvm on `@tag:created-by-{vm}`).
  - Dom0 enforces trust boundaries on `qubes.FeaturesRequest`: template-based VMs are ignored by `CoreFeatures`, `ServicesExtension.supported_services`, and `SupportedFeaturesExtension.supported_features`; `qrexec`/`gui`/`gui-emulated` cannot overwrite already-set features (`core_features.py:221-225`); `supported-service.apparmor=1` (line 138) only enables `apparmor` when unset on a non-template-based VM (`services.py:260-264`).

### g. Network & firewall
- **Checked:** Lines 94-98 (`qubes-firewall`), lines 122-137 (`network-manager`, `netfilter-persistent`, `updates-proxy-setup`, `qubes-updates-proxy`, `qubes-firewall`, `qubes-network`), and `qubes-core-agent-linux/vm-systemd/75-qubes-vm.preset:104`.
- **Result:** Clean. The script configures no firewall rules, routing, DNS, or proxies; it only queries `systemctl -q is-enabled qubes-firewall.service` (lines 94, 136) to advertise firewall capability to dom0. (Non-systemd community Devuan templates reporting `qubes-firewall=0` is outside default Qubes OS templates and already documented in `tracker/docs/community-devuan-template-audit.md:63`.)

### h. Error paths & resource exhaustion
- **Checked:** `set -eu` interaction at every command from line 44 to line 138.
- **Result:** Clean for security; two minor non-security functional nuances noted:
  1. `distro` is not initialized at lines 50-52 alongside `distro_like=""`, `eol=""`, `version=""`; if a malformed root-owned `/etc/os-release` existed without an `ID=` line (and without Kicksecure/Whonix markers), `set -u` would abort at line 74 before subsequent feature advertisements. Standard Linux distros always populate `ID=`, and no untrusted qube can modify `/etc/os-release`.
  2. Line 77 (`grep "^$version," "/usr/share/distro-info/$distro.csv" | cut -f 6 -d ,`) does not abort on non-matches (no `pipefail`), and misses Ubuntu LTS entries formatted as `24.04 LTS,...` in `ubuntu.csv` (minor informational EOL metadata miss, no security impact).
  - No loops over attacker-controlled data, no unbounded memory/FD/CPU growth.

### i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, and `qubesidx.py` (`similar` and `query`).
- **Result:** Clean. No historical QSB or open security advisory targets `10-qubes-core-agent-features.sh`. Related historical/tracked items are dom0-side (`QubesOS/qubes-core-admin#1023` feature-count limit in `qubes.FeaturesRequest`, `QubesOS/qubes-core-admin#1022` `admin.Events`), Whonix addon tags/firewall (`tracker/audit/phase2/whonix-leaks.md`), and the non-systemd Devuan note (`tracker/docs/community-devuan-template-audit.md:63`).
