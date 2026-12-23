No leads

All 29 functions across the 7 scripts in `qubes-core-agent-linux/vm-init.d/` were reviewed in source order (`r44`, byte-for-byte identical to `r43`) and swept across all bug classes (a-i). No cross-boundary security vulnerability is triggerable under Qubes OS defaults:

- **Packaging and reachability:** Every file in `vm-init.d/` is a legacy SysVinit script. Fedora/RHEL/openSUSE RPM builds delete them during `%install` (`rpm_spec/core-agent.spec.in:542`), Debian/Ubuntu/Whonix builds never invoke `install-sysvinit` (`debian/rules:20`, `Makefile:281`), and Arch Linux (`archlinux/PKGBUILD.in:112`) leaves them on disk via `make install-corevm` only as inert files because Arch boots systemd (`under_systemd` is true) and lacks SysVinit, `/etc/rc.d/init.d/functions`, `/etc/sysconfig/network`, `service`, and `start-stop-daemon`. Active systemd units (`vm-systemd/qubes-updates-proxy.service` and `vm-systemd/qubes-updates-proxy-forwarder.socket`) do not share the SysVinit defects below.
- **a. C memory & integer safety:** Clean (all 7 files are Bash scripts).
- **b. Shared memory & double-fetch:** Clean across Qubes trust boundaries (QubesDB values read via `have_qubesdb`/`qsvc`/`is_netvm` are dom0-controlled; the `tinyproxy`-owned PID file read by `vm-init.d/qubes-updates-proxy:stop` at line 62 is intra-VM post-`tinyproxy`-RCE only and unreachable under Qubes OS defaults).
- **c. Path, filename & filesystem safety:** Clean (all sourced scripts, executables, and lockfiles use fixed root-owned paths; `qubes-core-netvm:25` references nonexistent `/usr/lib/qubes/init/network-proxy-setup` without `.sh`, which fails closed).
- **d. Protocol framing & escaping:** Clean (no protocol parsing or untrusted string interpolation).
- **e. Command & option injection:** Clean (`case "$1"` is quoted in all 7 files; `$1` is only executed after matching exact literals; no `eval` or untrusted variable expansion).
- **f. Policy, authorization & state machine:** Clean under Qubes OS defaults. Three defects in dead SysVinit code were marked `unreachable` in `LEDGER.tsv` rather than leads:
  1. `qubes-updates-proxy:start` (`vm-init.d/qubes-updates-proxy:44-47`) inverts `if qsvc qubes-updates-proxy`, which would exit when enabled and start `tinyproxy` when disabled if executed on SysVinit.
  2. `qubes-updates-proxy:stop` (`vm-init.d/qubes-updates-proxy:62`) passes `/var/run/tinyproxy-updates/tinyproxy.pid` (inside `tinyproxy:tinyproxy`-owned `/run/tinyproxy-updates`) to root `killproc -p`.
  3. `qubes-updates-proxy-forwarder:start` (`vm-init.d/qubes-updates-proxy-forwarder:53-60`) omits `127.0.0.1` and port `8082` on `ncat -k -l` (binding wildcard `0.0.0.0:31337`/`[::]:31337`) and mixes RHEL init helpers with Debian `start-stop-daemon` so it cannot execute unmodified.
- **g. Network & firewall:** Clean under Qubes OS defaults (`network/qubes-iptables` loads `qubes-ipv4.nft` with `input` policy `drop` at priority 08; TemplateVMs default to `netvm=None`; systemd `qubes-updates-proxy-forwarder.socket` binds `127.0.0.1:8082` on `lo`).
- **h. Error paths & resource exhaustion:** Clean (no untrusted qube can trigger resource exhaustion or fail-open state via these scripts).
- **i. Historical QSB & duplicate check:** Clean (`history.tsv`, `ref/tracker/`, and `qubesidx.py` show no unfixed cross-repo variants or historical QSB regressions in `vm-init.d/*`).
