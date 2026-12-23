# Bug-Class Audit Checklist: Q44-S-0025

Target: `qubes-core-agent-linux/boot/redhat/qubes-serial-login:1-7` (r44; identical in r43)
Functions: 1 (`<script-main>`, lines 2-7, POSIX `/bin/sh`)

## Reachability & Packaging Context

- `boot/redhat/Makefile:10-11` installs `serial.conf` to `/usr/share/qubes/serial.conf` (mode `0644`) and `qubes-serial-login` to `/usr/bin/qubes-serial-login` (default mode `0755`, non-setuid).
- `rpm_spec/core-agent.spec.in:513,1020,1084` packages `/usr/bin/qubes-serial-login` (no `%attr(4755)` setuid bit) and `/usr/share/qubes/serial.conf` on RPM templates only. `rpm_spec/core-agent.spec.in:555-558` (`%triggerin -- initscripts`) copies `/usr/share/qubes/serial.conf` to `/etc/init/serial.conf` only if `/etc/init/serial.conf` already exists (legacy Upstart; see `README.md:50`).
- `debian/rules` and `archlinux/PKGBUILD.in` do not run `make -C boot/redhat install` and do not ship `qubes-serial-login`.
- Supported Qubes OS 4.3/4.4 templates use systemd (`vm-systemd/serial-getty@.service.d/30_qubes.conf:3` runs `/sbin/agetty -o '-f -p -- \u' --keep-baud 115200,38400,9600 %I $TERM` directly, never calling `qubes-serial-login`).
- `qubesidx.py callers` and tree-wide `grep` confirm zero active callers in r44 or r43; the only reference is dormant Upstart `boot/redhat/serial.conf:21`.

## Whole-Chunk Bug-Class Sweep

### a. C memory & integer safety
- Checked: `boot/redhat/qubes-serial-login:1-7`.
- Finding: Clean (not applicable). The chunk is a 7-line POSIX `/bin/sh` script with no C memory operations, integer arithmetic, or format strings.

### b. Shared memory & double-fetch
- Checked: `boot/redhat/qubes-serial-login:2` (`/proc/self/fd/0`).
- Finding: Clean. No vchan/Xen grant rings, X11 SHM, QubesDB, or XenStore reads. Stdin symlink inspection is local to the process and crosses no trust boundary.

### c. Path, filename & filesystem safety
- Checked: `boot/redhat/qubes-serial-login:2,6`.
- Finding: Clean for cross-boundary security. Line 2 runs `/bin/ls -l /proc/self/fd/0 | grep -q /dev/hvc0`, which is an unanchored substring match (would match paths containing `/dev/hvc0`, such as `/tmp/dev/hvc0` or `/dev/hvc01`). Because the script is non-setuid (`0755`) and never invoked by any privileged service under Qubes OS defaults, a local user cannot gain privileges by redirecting fd 0 to a crafted path (`exec su - "$2"` runs with the caller's own UID). No temporary files, symlinks, or permission changes are created.

### d. Protocol framing & escaping
- Checked: `boot/redhat/qubes-serial-login:2-6`.
- Finding: Clean. No RPC, network, Assuan, XML, `.desktop`, or X11 protocol parsing. Unanchored regex matching on `ls -l` output at line 2 has no cross-boundary attack surface.

### e. Command & option injection (Shell/C/Python)
- Checked: `boot/redhat/qubes-serial-login:1-7`.
- Finding: Clean for cross-boundary security (latent shell-hygiene issues only in dormant code).
  - Line 2 uses absolute `/bin/ls` but resolves `grep` via `PATH`; line 3 resolves `su` via `PATH`.
  - Line 3 (`exec su - "$2"`) double-quotes `"$2"` (no word splitting or globbing) but lacks `--` before `"$2"`, allowing a leading `-` in `$2` to be parsed as an `su` option, and assumes the username is always `$2`.
  - Line 6 (`exec /bin/login "$@"`) uses an absolute path and properly quotes `"$@"`.
  - Impact assessment: No untrusted cross-boundary caller can supply `PATH` or argv under Qubes OS defaults (Upstart `boot/redhat/serial.conf:21` is never active on systemd templates). Even on a legacy Upstart guest, `/dev/hvc0` is owned by dom0 (`xenconsoled` / `qubes-core-admin/qubes-rpc/admin.vm.Console` / `qubes/api/admin.py:861-879`), which is higher-trust than the VM and is intentionally granted passwordless root console login. Direct local execution inside a Fedora VM is non-setuid (`0755`) and grants no privileges beyond calling `su` directly.

### f. Policy, authorization & state machine
- Checked: `boot/redhat/qubes-serial-login:1-7`, `boot/redhat/serial.conf:15-21`, `vm-systemd/serial-getty@.service.d/30_qubes.conf:1-3`, `passwordless-root/pam.d_su.qubes:1-20`, `qubes-core-admin/qubes-rpc/admin.vm.Console:1-22`, `qubes-core-admin/qubes/api/admin.py:861-879`, `qubes-core-admin/qvm-tools/qvm-console-dispvm:1-52`.
- Finding: Clean. The script implements no qrexec policy, `qubesd` admin check, or GuiVM/DispVM state machine. Its legacy Upstart behavior (passwordless `su - "$2"` on `/dev/hvc0`) mirrors the intended trust model of `serial-getty@.service.d/30_qubes.conf` (`agetty -o '-f -p -- \u'`), since `/dev/hvc0` access requires dom0 or `admin.vm.Console` permission.

### g. Network & firewall
- Checked: `boot/redhat/qubes-serial-login:1-7`.
- Finding: Clean (not applicable). No network interfaces, nftables rules, routing, DNS, or proxy logic.

### h. Error paths & resource exhaustion
- Checked: `boot/redhat/qubes-serial-login:2-7`.
- Finding: Clean. If `/bin/ls` or `grep` fails at line 2, control enters the `else` branch and execs `/bin/login "$@"` (fail-closed to standard login). Line 4 (`exit`) prevents fallthrough if `exec su` fails. No loops, locks, grants, or unbounded resource allocations.

### i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, `r43` comparison tree, `qubesidx.py similar` / `query`.
- Finding: Clean. Zero QSBs, advisories, or open PRs in `history.tsv` or `ref/tracker/` target `boot/redhat/qubes-serial-login` (`EXP-U40/covered-clean.md` notes it as a Fedora-only file with no finding). `r43` and `r44` copies are byte-for-byte identical (`r43-delta.tsv:272`). No sibling copies exist in other repositories.
