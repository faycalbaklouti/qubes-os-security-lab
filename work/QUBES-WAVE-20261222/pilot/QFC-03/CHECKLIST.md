# Bug-Class Sweep Checklist — Chunk QC-03

Scope: `calib/QC-03/network/vif-route-qubes` (1–172), `calib/QC-03/network/qubes-iptables` (1–75), `calib/QC-03/network/setup-ip` (1–225).

## a. C memory & integer safety
- Checked: All three files are Bash scripts; no C code or manual memory management.
- Checked `vif-route-qubes:112-116`: `metric=$(( 32752 - domid ))` computes route metric from dom0-provided `vif<domid>.<devid>`; valid Xen domids (`< 32752`) keep metric positive.
- Result: No C memory/integer security defects.

## b. Shared memory & double-fetch
- Checked: No shared memory or Xen grant ring access.
- Checked XenStore/QubesDB reads at `vif-route-qubes:37,68-77`, `qubes-iptables:34-35`, `setup-ip:141-144,166-198,211`: all read dom0-owned backend XenStore or local VM QubesDB keys, not guest-writable keys.
- Result: Clean.

## c. Path, filename & filesystem safety
- Checked `vif-route-qubes:40-44`: iterates root-owned `/rw/config/network-hooks.d/*` with `[ -x "$hook" ]`.
- Checked `vif-route-qubes:87,96,100`: procfs writes/reads use dom0-controlled `${vif}`.
- Checked `qubes-iptables:31,39,43`: rules paths constructed from hardcoded `iptables`/`ip6tables` under `/etc/qubes/`.
- Checked `setup-ip:42-47,145-146,151-157`: root-owned `/etc/resolv.conf` (guarded by `is_protected_file`), `/var/run/qubes/qubes-ns`, and `/rw/config/qubes-ip-change-hook`.
- Checked `setup-ip:74-75,134,222-223`: `nm_config="/etc/NetworkManager/system-connections/qubes-uplink-$INTERFACE"` and `rm -rf "$nm_config"`. Kernel `dev_valid_name` rejects `/`, `.`, `..`, and whitespace, preventing traversal; `chmod 600` after creation (`setup-ip:75,134`) exposes only non-secret IP/MAC/DNS settings.
- Result: Clean.

## d. Protocol framing & escaping
- Checked `vif-route-qubes:129-136`: `iptables-restore`/`ip6tables-restore` rules embed dom0-sourced `${vif}` and `${addr}`; no guest-controlled rule input.
- Checked `setup-ip:75-132`: NetworkManager keyfile heredoc embeds kernel-formatted hex `$MAC`, kernel-validated `$INTERFACE` (no newlines), and dom0-sourced QubesDB values.
- Result: Clean.

## e. Command & option injection (Shell/C/Python)
- Checked quoting across all three scripts: `vif-route-qubes:44` quotes all hook args; `qubes-iptables:54` quotes `"$CMD-restore"` and `"$IPTABLES_DATA"`; `setup-ip:20-36,75-136,201-208,223` quotes `$INTERFACE`, `$MAC`, `$nm_config`, and QubesDB values.
- Checked unquoted expansions: `vif-route-qubes:58,121,146` (`${ip}`) intentionally word-splits dom0-supplied space-separated IPs; `$iptables_cmd`, `${cmdprefix}`, `$ipt`, `$ipt_arg`, `$CMD_ARGS` hold script constants.
- Result: Clean.

## f. Policy, authorization & state machine
- **Lead found (`LEAD QC-03-01`)** at `calib/QC-03/network/setup-ip:162-218`: identifies the trusted Qubes uplink solely by matching `$MAC` against `/net-config/$MAC/*`, `/qubes-mac` (default static `00:16:3e:5e:6c:00`), or any MAC when `/qubes-mac` is unset (`setup-ip:176`), without verifying that `$INTERFACE` is a Xen `vif`/`xen-netfront` device. A compromised `sys-usb` presenting a spoofed-MAC USB NIC can trigger uplink configuration and NetworkManager UUID collision (`setup-ip:73-74,136`) if udev invokes `setup-ip` on non-Xen netdevs.
- Checked `vif-route-qubes:94-110`: `case "$command"` covers `online` and `offline` only; `offline` calls `do_without_error ifdown "${vif}"` (line 104) rather than `ip link set down`, relying on dom0-triggered backend teardown (`xen-netback` disconnect).
- Result: 1 lead (`setup-ip:<script-main>`).

## g. Network & firewall
- Checked `vif-route-qubes:118-141`: installs `raw PREROUTING` IPv4/IPv6 anti-spoofing rules and blocks IPv6 when unassigned before `ifconfig "${vif}" up`.
- Noted non-default/defense-in-depth gaps (not triggerable under Qubes OS defaults):
  - `vif-route-qubes:121-137`: IPv6-only `${ip}` without IPv4 adds no IPv4 DROP rule (asymmetric with lines 134-137); multiple IPs of the same family would install mutually blocking `! -s` rules (fail-closed functional bug).
  - `setup-ip:128-131`: unconfigured IPv6 writes `method=ignore` rather than `method=disabled` in NM keyfile (mitigated by `ip6tables.rules` and `vif-route-qubes`).
  - `qubes-iptables:54,66`: restores without `--noflush` (boot-time oneshot only); `start iptables && start ip6tables` skips IPv6 if IPv4 restore fails.
- Result: Clean under Qubes OS defaults (noted non-default hardening items above).

## h. Error paths & resource exhaustion
- Checked `vif-route-qubes:27,51`: `set -o pipefail` with `"iptables-restore" --help 2>&1 | grep -q wait=` can fail via `SIGPIPE`, clearing `ipt_arg` and risking xtables lock contention during concurrent vif startup (fail-closed if `set -e` in `vif-common.sh`).
- Checked `setup-ip:144,46,221-224`: minor error/cleanup quirks (`secondary_dns` stderr, bare `nameserver ` line if empty, `ACTION=="remove"` omits `nmcli connection reload`).
- Result: No cross-boundary DoS or fail-open vulnerability triggered by an untrusted qube.

## i. Historical QSB & duplicate check
- Skipped per mandatory blind calibration isolation (`history.tsv`, `ref/`, `trees/`, and `qubesidx.py` are prohibited for chunk `QC-03`).
