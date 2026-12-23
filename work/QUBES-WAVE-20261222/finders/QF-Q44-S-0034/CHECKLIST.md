# Whole-Chunk Bug-Class Sweep: Q44-S-0034

Chunk: `Q44-S-0034` (`r44`, class `S`, 495 lines, 29 functions across 7 files in `qubes-core-agent-linux/vm-init.d/`).

Packaging and reachability context checked across `r44`:
- RPM (`qubes-core-agent-linux/rpm_spec/core-agent.spec.in:510,542`): `make install-vm` runs `install-sysvinit`, then line 542 deletes `$RPM_BUILD_ROOT/etc/init.d/qubes-*` and `$RPM_BUILD_ROOT/etc/sysconfig/modules/qubes-core.modules`. Fedora/RHEL/openSUSE templates do not ship these scripts.
- Debian/Whonix (`qubes-core-agent-linux/debian/rules:20`, `Makefile:281`): `make install-deb` does not depend on `install-sysvinit`. Debian/Ubuntu/Whonix templates do not ship these scripts.
- Arch Linux (`qubes-core-agent-linux/archlinux/PKGBUILD.in:112`, `Makefile:288`): `make install-corevm` runs `install-sysvinit` and leaves `/etc/init.d/qubes-*` in `qubes-vm-core`, but Arch boots systemd (`under_systemd` returns 0) and lacks SysVinit, `/etc/rc.d/init.d/functions`, `/etc/sysconfig/network`, `service`, and `start-stop-daemon`.
- Runtime callers in `r44`: `network/qubes-nmhook:17` (`service qubes-updates-proxy try-restart`) only runs when `! under_systemd`; `qubes-rpc/prepare-suspend:112` (`service qubes-core-netvm start`) only runs when `! under_systemd` or `systemctl start NetworkManager.service` fails.

## a. C memory & integer safety
- Checked: all 7 files (`qubes-core:1-66`, `qubes-core-early:1-54`, `qubes-core-netvm:1-48`, `qubes-firewall:1-53`, `qubes-sysinit:1-37`, `qubes-updates-proxy:1-117`, `qubes-updates-proxy-forwarder:1-120`).
- Finding: Not applicable (all 7 files are Bash SysVinit scripts; no C code, pointer arithmetic, buffers, or integer allocations).

## b. Shared memory & double-fetch
- Checked: all QubesDB and filesystem state checks versus uses (`init/functions:7-91`, `qubes-core:16,20,30,47`, `qubes-core-early:16`, `qubes-core-netvm:16,18`, `qubes-firewall:18,20,30-33`, `qubes-updates-proxy:29,37,42,44,49-50,62`, `qubes-updates-proxy-forwarder:25,32,37,39,44,49,69`).
- Finding: No cross-boundary shared-memory or QubesDB TOCTOU defect. QubesDB keys (`/qubes-vm-type`, `/qubes-service/*` copied to `/var/run/qubes-service/*` at boot) are dom0-controlled (higher trust than the VM). In dead SysVinit code, `qubes-updates-proxy:34,62` passes `/var/run/tinyproxy-updates/tinyproxy.pid` (inside `/run/tinyproxy-updates`, owned `0755 tinyproxy:tinyproxy` per `vm-systemd/qubes-core-agent-linux.tmpfiles:1`) to root `killproc -p`; a compromised `tinyproxy` user could alter the PID file between start and stop inside the same VM, but this script is unshipped in Fedora/Debian and unused under systemd (`vm-systemd/qubes-updates-proxy.service` runs `tinyproxy -d` in foreground).

## c. Path, filename & filesystem safety
- Checked: all sourced paths, executable paths, PID files, and lockfiles across all 7 scripts (`qubes-core:8,12,20-21,26,34,41,49`, `qubes-core-early:8,12,20,25,30`, `qubes-core-netvm:8,12,19-20,25`, `qubes-firewall:8,12,14,22,30,33`, `qubes-sysinit:9,15`, `qubes-updates-proxy:18,22,26,31-39,53,56,62,65`, `qubes-updates-proxy-forwarder:14,18,22,27-34,53-63,69,72`).
- Finding: No path traversal, `/tmp` race, or attacker-controlled filename handling. All sourced scripts and lockfiles live under root-owned `/etc`, `/usr/lib/qubes`, `/var/run`, and `/var/lock/subsys`, except `/var/run/tinyproxy-updates/tinyproxy.pid` noted in (b). Non-security bit-rot: `qubes-core-netvm:25` invokes `/usr/lib/qubes/init/network-proxy-setup` (missing `.sh`; installed as `network-proxy-setup.sh`), failing closed.

## d. Protocol framing & escaping
- Checked: all command arguments and string formatting across all 7 scripts, including `qubes-updates-proxy-forwarder:60` (`-e 'qrexec-client-vm @default qubes.UpdatesProxy'`).
- Finding: Clean. None of the scripts parse network, vchan, qrexec, XML, or desktop-entry protocols or interpolate untrusted bytes into framed output.

## e. Command & option injection (Shell/C/Python)
- Checked: every variable expansion, `case` statement, command substitution, and external command invocation across all 495 lines (`qubes-core:19-21,31-34,52-66`, `qubes-core-early:40-54`, `qubes-core-netvm:34-48`, `qubes-firewall:30-33,39-53`, `qubes-sysinit:23-37`, `qubes-updates-proxy:29,32,49-57,62-66,79,86-116`, `qubes-updates-proxy-forwarder:25,28,49,53-64,69-73,86,93-119`).
- Finding: Clean. Every `case "$1"` quotes `$1`; dynamic dispatch `$1` in `qubes-updates-proxy:89,93,96,99` and `qubes-updates-proxy-forwarder:96,100,103` only runs after matching exact literal words (`start`, `stop`, `restart`, `reload`). `qubes-firewall:33` quotes `"$(cat "$PIDFILE")"` from a fixed root-owned path. Unquoted variables (`$svc` in `qubes-core:20-21`, `$PIDFILE` in `qubes-firewall:30`, `$exec`/`$pidfile`/`$lockfile`/`$retval` in `qubes-updates-proxy-forwarder:28,49,54,63,69,72`, `$RETVAL` at EOF of five scripts) hold only static constants, `$?`, or values from root-owned `/etc/sysconfig/*`. No `eval`, no untrusted environment variables, and no untrusted globbing.

## f. Policy, authorization & state machine
- Checked: service enablement gates (`have_qubesdb`, `qsvc`, `is_netvm`), action dispatchers, and daemon status/stop state machines in all 7 scripts, compared against `vm-systemd/*.service` and `vm-systemd/*.socket`.
- Finding: No defect reachable under Qubes OS defaults. Three dead-code SysVinit defects were identified and ruled unreachable under Qubes OS defaults:
  1. `qubes-updates-proxy:44-47`: inverted `if qsvc qubes-updates-proxy ; then exit 0; fi` exits when the service is enabled and starts `tinyproxy` when disabled (contrast `vm-systemd/qubes-updates-proxy.service:3`).
  2. `qubes-updates-proxy:62`: root `killproc -p "$pidfile"` reads a PID file from `tinyproxy`-owned `/var/run/tinyproxy-updates` (intra-VM post-`tinyproxy`-RCE only).
  3. `qubes-updates-proxy-forwarder:53-60`: mixes RHEL `/etc/rc.d/init.d/functions` + `/etc/sysconfig/network` + `killproc` with Debian `start-stop-daemon` and omits loopback bind/port on `ncat` (see g).
  Additional non-security bit-rot in dead SysVinit code: `qubes-updates-proxy:96` calls undefined `reload`; `qubes-updates-proxy:79` and `qubes-updates-proxy-forwarder:86` call `status "$prog"` without `-p "$pidfile"`; `qubes-firewall:30-33` looks for `/var/run/qubes/qubes-firewall.pid` which `/usr/bin/qubes-firewall` never writes.

## g. Network & firewall
- Checked: SysVinit boot ordering (`chkconfig` headers in all 7 scripts vs `network/qubes-iptables:5` priority `08`), `network/qubes-ipv4.nft`, `network/tinyproxy-updates.conf`, `qubes-rpc/Makefile:104`, `qubes-core-admin/qubes-rpc-policy/90-default.policy:72-79`, `vm-systemd/qubes-updates-proxy.service`, and `vm-systemd/qubes-updates-proxy-forwarder.socket`.
- Finding: No network or firewall bypass under Qubes OS defaults.
  - Base `network/qubes-iptables` (`chkconfig 08`) loads `qubes-ipv4.nft` (`input` policy `drop`, `oifgroup 2` `drop` on `forward`) before `qubes-core-netvm` (`90`) and `qubes-firewall` (`92`).
  - In dead SysVinit code, `qubes-updates-proxy:44-53` would start `tinyproxy` on port 8082 (`Allow 127.0.0.1`, `Allow 10.137.0.0/16`) when `qubes-updates-proxy` is disabled, and `qubes-updates-proxy-forwarder:60` runs `ncat -k -l -e 'qrexec-client-vm @default qubes.UpdatesProxy'` without `127.0.0.1` or `8082` (binding wildcard `0.0.0.0:31337` / `[::]:31337`). Neither script is packaged in Fedora/Debian or run on Arch systemd; moreover, `qubes-updates-proxy-forwarder` cannot run unmodified due to mixed RHEL/Debian tooling, TemplateVMs default to `netvm=None`, and `qubes-ipv4.nft` `input` chain defaults to `drop`.

## h. Error paths & resource exhaustion
- Checked: return-code handling (`exit $RETVAL` with unset `RETVAL` in `qubes-core:66`, `qubes-core-early:54`, `qubes-core-netvm:48`, `qubes-firewall:53`, `qubes-sysinit:37`), background execution (`qubes-firewall:22`), signal handling (`qubes-firewall:33` `kill -9`), and lockfile cleanup (`qubes-updates-proxy:56,65`, `qubes-updates-proxy-forwarder:63,72`).
- Finding: Clean for cross-boundary DoS. No untrusted qube can trigger repeated execution, FD/memory leaks, or lock wedges through these boot scripts. `qubes-firewall:33` sends `SIGKILL` (which does not run `qubesagent/firewall.py:682` `cleanup()`, so it would not drop nftables rules even if a PID file existed).

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, `qubes-core-agent-linux/debian/changelog`, `r43` vs `r44` diff, and `qubesidx.py` (`callers`, `callees`, `similar`, `query`).
- Finding: All 7 files in `vm-init.d/` are byte-for-byte identical between `r43` and `r44`. RPM SysVinit support was explicitly dropped in `qubes-core-agent` (`debian/changelog:207`). Related historical findings in `history.tsv` and `ref/tracker/` (`QSB-056`, `ADV:05-LOW-qubes-firewall-stop-and-restart-ip-leak`, `AUDIT:exp-11352-order-2026-12-14`, community Devuan 6 OpenRC traces `62-*` and `64-*`) concern systemd services, nftables rules, or Devuan's separate OpenRC scripts; no prior QSB or advisory affects upstream `vm-init.d/*`, and `qubesidx` confirmed no sibling inverted `qsvc qubes-updates-proxy` or wildcard `ncat` listener exists elsewhere in `r44`.
