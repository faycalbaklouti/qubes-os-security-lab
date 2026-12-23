# Bug-Class Sweep Checklist: Q44-G-0149

Chunk: `Q44-G-0149` (`trees/r44`, class `G`, 152 lines, 3 functions)
Files reviewed in full in source order:
1. `qubes-core-agent-linux/package-managers/upgrades-installed-check:1-77` (`<script-main>` 13-77, `sh`)
2. `qubes-core-agent-linux/package-managers/upgrades-status-notify:1-28` (`<script-main>` 3-28, `sh`)
3. `qubes-core-agent-linux/package-managers/yum-qubes-hooks.py:1-47` (`posttrans_hook` 31-47, `py`)

All three files are byte-for-byte identical in `/srv/lanes/qubeswave/trees/r43` and `/srv/lanes/qubeswave/trees/r44`.

## a. C memory & integer safety
- **Checked:** All three files in the chunk (`upgrades-installed-check:1-77`, `upgrades-status-notify:1-28`, `yum-qubes-hooks.py:1-47`).
- **Findings:** Clean (no C code in chunk). Shell integer comparisons (`upgrades-installed-check:35-36,47,53-54`) operate strictly on `$?` (0-255) or `wc -L` output (non-negative decimal integer). Python `str(len(filtered_updates))` (`yum-qubes-hooks.py:44`) produces a non-negative decimal integer string bounded by installed/available RPM count.

## b. Shared memory & double-fetch
- **Checked:** All three files for vchan/Xen grant access, X11 SHM, QubesDB/XenStore reads, or check-then-use races.
- **Findings:** Clean. None of the three files read vchan rings, X11 SHM, XenStore, or QubesDB directly. `upgrades-status-notify:9` tests `test -e /run/qubes/persistent-full` (created at boot by `vm-systemd/qubes-sysinit.sh:60` from `qubesdb-read /qubes-vm-persistence`); even if modified intra-VM by local group `qubes` (`/run/qubes` mode `0775`), a local VM process is in the same trust domain and can already invoke `qubes.NotifyUpdates` directly.

## c. Path, filename & filesystem safety
- **Checked:**
  - `upgrades-installed-check:18,37,49,55,62`: existence checks on root-owned distro markers (`/etc/system-release`, `/etc/debian_version`, `/etc/arch-release`, `/etc/gentoo-release`, `/etc/alpine-release`).
  - `upgrades-status-notify:9,22,25,27`: `test -e /run/qubes/persistent-full` (existence check only; never opened/read/written), absolute paths `/usr/lib/qubes/upgrades-installed-check` and `/usr/lib/qubes/qrexec-client-vm`.
  - `yum-qubes-hooks.py:43,47`: absolute paths `/usr/lib/qubes/qrexec-client-vm`, `/bin/echo`, and `/etc/qubes-rpc/qubes.PostInstall`.
  - Checked for temporary file creation, symlink following, and permission/ownership issues across all 152 lines.
- **Findings:** Clean. None of the scripts create temporary files, follow untrusted paths, or consume guest-controlled filenames. Neither `upgrades-installed-check` nor `upgrades-status-notify` is setuid (`0755 root:root` in `rpm_spec/core-agent.spec.in:1058-1059` and `archlinux/PKGBUILD.in:145-146`) or listed in sudoers (`qubes-core-agent-linux/passwordless-root/` and `config-overrides/sudoers.d_*`).

## d. Protocol framing & escaping
- **Checked:**
  - `upgrades-status-notify:24-28`: qrexec payload sent to `dom0` via `qubes.NotifyUpdates` is strictly constant `'0\n'` (`echo 0`) or `'1\n'` (`echo 1`).
  - `yum-qubes-hooks.py:42-44`: qrexec payload sent to `dom0` via `qubes.NotifyUpdates` is strictly `str(len(filtered_updates)) + '\n'`.
  - `upgrades-installed-check:47-48`: `apt_get_upgrade_output` is piped to `awk` on stdin (data, not code) and echoed to stderr.
  - `upgrades-installed-check:61`: `emerge_output` is piped to `grep -qF -- '[ebuild'` (fixed-string `-F` with `--`, no regex/option injection).
  - Checked dom0 consumer `qubes-core-admin/qubes/api/misc.py:126-184` (`qubes_notify_updates`) and `AUDIT:exp-u62-2026-12-15` for update-output escape handling.
- **Findings:** Clean. Payloads emitted to dom0 are constant single-digit integers (`0` or `1`, or `len(...)`), cannot inject newlines/control characters/oversized digit strings into `qubes.NotifyUpdates`, and `upgrades-installed-check:48` stderr output comes from GPG-verified APT simulation while dom0 update tools already sanitize VM output.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Every variable expansion, command substitution, pipeline, and `subprocess.call` in all three files:
  - `upgrades-installed-check:14`: `[ "$1" = "skip-refresh" ]` (properly double-quoted).
  - `upgrades-installed-check:26-33`: `dnf_opts` only appends hardcoded `--cacheonly` and `--skip-file-locks`; `$yum` is hardcoded `dnf` or `yum`; `"${dnf_opts[@]}"` is properly array-quoted.
  - `upgrades-installed-check:44,47-48`: `apt_get_upgrade_output` is double-quoted in `echo "$apt_get_upgrade_output"`. **Non-security shell-quoting defect observed at `upgrades-installed-check:47`:** `awk "/^Inst/{ print $2 }"` uses double quotes instead of single quotes, causing bash to expand positional parameter `$2` into the `awk` program instead of passing awk field `$2`. Verified across the entire `r44` and `r43` trees that the sole caller is `upgrades-status-notify:22`, which passes 0 or 1 argument (`""` or literal `"skip-refresh"`), so `$2` is always empty in normal operation (`awk '/^Inst/{ print  }'` prints `$0`, keeping `wc -L` behavior identical). The script is not a qrexec RPC, setuid binary, or sudoers target, so no untrusted cross-boundary caller can supply `$2`.
  - `upgrades-installed-check:51,59,61,67,69,71`: hardcoded invocations (`checkupdates`, `emerge -puDv @world`, `grep -qF -- '[ebuild'`, `sudo apk update -q`, `apk list --upgradable`, `[ -n "${upgrades}" ]`).
  - `upgrades-status-notify:5,18,22,24-27`: `"$1"` is quoted; `script_arg` is strictly empty or literal `skip-refresh` (so unquoted `$script_arg` at line 22 cannot carry metacharacters or flags; callers are trusted local root systemd/dpkg/dnf5 with standard `IFS`); `"$upgrades_installed"` is double-quoted; `qrexec-client-vm` args are constant literals.
  - `yum-qubes-hooks.py:42-44,47`: `subprocess.call` uses list argv with `shell=False` and fixed binaries/arguments.
- **Findings:** Clean for cross-boundary security. Noted the latent non-security double-quoting bug at `upgrades-installed-check:47` (`awk "/^Inst/{ print $2 }"`) and minor functional quirks (`upgrades-installed-check:28` hardcoding `dnf --help` even when `$yum=yum`; `upgrades-installed-check:67` calling `sudo apk update` which may reset `PATH` away from `/run/qubes/bin/apk` on community Alpine templates).

## f. Policy, authorization & state machine
- **Checked:**
  - `qubes-core-admin/qubes-rpc-policy/90-default.policy:45`: `qubes.NotifyUpdates * @anyvm dom0 allow` (every VM is already allowed to call `qubes.NotifyUpdates` directly).
  - `qubes-core-admin/qubes/api/misc.py:149-176`: for updateable VMs (TemplateVM/StandaloneVM), dom0 trusts `0` or `>0`; for non-updateable VMs (AppVM/DispVM), dom0 ignores `update_count == 0` (line 169) and ignores updates if the template is running or the VM has outdated volumes.
  - `upgrades-status-notify:5-15`: skips package-manager hook notifications in AppVMs (`! -e /run/qubes/persistent-full`), runs in all VMs when invoked by `qubes-update-check.service` (`started-by-init`).
  - `qubes-core-agent-linux/rpm_spec/core-agent.spec.in:529-533`, `debian/rules:25-26`, `archlinux/PKGBUILD.in:145-146,338-352`, `package-managers/Makefile:46-120`: confirmed `yum-qubes-hooks.py` (`install-yum`) is never packaged or installed in any RPM, Debian, or Arch build in `r44` or `r43`.
  - Verified no qrexec policy exposes `upgrades-installed-check`, `upgrades-status-notify`, `qubes.InstallUpdatesGUI`, or `qubes.PostInstall` to peer qubes.
- **Findings:** Clean. No privilege escalation, policy bypass, or cross-domain state corruption.

## g. Network & firewall
- **Checked:**
  - Direction `AppVM -> NetVM/ProxyVM`: none of the three files configure nftables/iptables, routing, DNS, or `vif+` rules, nor process traffic from downstream `vif+` interfaces.
  - Direction `upstream NetVM / ProxyVM / MITM -> downstream VM` (`upgrades-installed-check` invoked via `qubes-update-check.timer` in AppVMs, ProxyVMs, NetVMs, and TemplateVMs):
    - Fedora (`18-36`): `yum-qubes-r4.repo.in` enforces `https://`, `gpgcheck = 1`, `repo_gpgcheck = 1`, `skip_if_unavailable=False`; `dnf-harden.conf` disables `deltarpm` and `zchunk`; Fedora repos use HTTPS metalink with repomd hashes. Network/verification errors exit non-zero (not 0 or 100), emitting nothing.
    - Debian (`37-48`): `apt-qubes-r4.list.in` uses HTTPS with `signed-by=`; `apt-conf-41error-on-any` sets `APT::Update::Error-Mode "any"`; `set -e` aborts on any `apt-get update` or `apt-get -s upgrade` error without printing `true` or `false`.
    - Arch (`49-54`), Gentoo (`55-61`), Alpine (`62-71`): rely on distro package-manager signature verification and fail safe on errors without printing `true`.
- **Findings:** Clean. Upstream NetVM/MITM cannot inject commands, bypass signature verification, or force a false `true` (`echo 0`) update-cleared notification via network errors.

## h. Error paths & resource exhaustion
- **Checked:**
  - `upgrades-installed-check`:
    - Fedora (`33-36,77`): errors (non-0, non-100) echo nothing and propagate `$exit_code`. `yum_output` captures stdout only for upgradable installed packages; `dnf` already holds repodata in memory.
    - Debian (`39-48`): `set -e` and `set -o pipefail` abort immediately if `apt-get update` (e.g., locked or unreachable) or `apt-get -s upgrade` fails; `wc -L` drains stdin cleanly (no SIGPIPE).
    - Arch (`51-54,77`): errors (not 0 or 2) echo nothing and propagate `$exit_code`.
    - Gentoo (`57-61`) and Alpine (`64-71`): `set -e` and `set -o pipefail` abort on error; `grep -qF` on line 61 is on the LHS of `&& ... || ...`, so non-match returns 1 and prints `true` without triggering `set -e`, while `emerge` failure aborts at line 59.
  - `upgrades-status-notify:3,22,24-28`: `set -e` exits immediately if `upgrades-installed-check` fails; empty or unexpected stdout matches neither `true` nor `false` and skips `qrexec-client-vm`.
  - `yum-qubes-hooks.py:31-47`: unbuilt; `subprocess.call` waits synchronously and leaks no FDs/locks. Note minor legacy functional bug at line 40 (`x not in all_transactions` compares `YumAvailablePackage` against `TransactionMember` objects).
- **Findings:** Clean. All error paths fail safe (never erroneously clear `updates-available` on failure), and no cross-boundary resource exhaustion vector exists.

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/` for `upgrades-installed-check`, `upgrades-status-notify`, `yum-qubes-hooks`, `dnf-qubes-hooks`, `qubes.NotifyUpdates`, `qubes.PostInstall`, `package-managers`, and package-manager QSBs.
- **Findings:**
  - `QSB-028`, `QSB-046`, `QSB-067`, `QSB-122` concerned upstream APT/RPM parsers, not these Qubes notification wrappers.
  - `AUDIT:exp-u36-2026-12-14` covered dom0's `qubes.NotifyUpdates` handling of oversized (>4300 digit) payloads in `qubes-core-admin/qubes/api/misc.py:132-147`; this chunk's scripts only emit `0`, `1`, or `str(len(...))`.
  - `AUDIT:exp-u62-2026-12-15` verified dom0 update tools sanitize escape sequences sent by updated qubes.
  - No prior QSB, advisory, or open/merged PR targets defects in `upgrades-installed-check`, `upgrades-status-notify`, or `yum-qubes-hooks.py`.
