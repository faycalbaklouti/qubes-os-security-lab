# Bug-Class Checklist — Chunk Q44-S-0003

Scope: `qubes-gui-daemon/gui-daemon/qubes-localgroup.sh:1-3` (`r44`, class `S`, 3 lines, 1 function `<script-main>`).

Exact contents inspected (`r44` and `r43`, identical 76 bytes):
- Line 1: `#!/bin/sh`
- Line 2: (blank)
- Line 3: `[ -x /usr/bin/xhost ] && xhost +si:localgroup:qubes >& /dev/null`

Packaging and caller context checked:
- `qubes-gui-daemon/Makefile:77` (`install -D gui-daemon/qubes-localgroup.sh $(DESTDIR)/etc/X11/xinit/xinitrc.d/qubes-localgroup.sh`, mode `0755`)
- `qubes-gui-daemon/rpm_spec/gui-daemon.spec.in:172,173,180` (`%defattr(-,root,root,-)`, `%attr(4750,root,qubes) /usr/bin/qubes-guid`, `/etc/X11/xinit/xinitrc.d/qubes-localgroup.sh`)
- `qubes-gui-daemon/debian/qubes-gui-daemon.install:13` (`etc/X11/xinit/xinitrc.d/qubes-localgroup.sh`)
- `qubes-gui-daemon/gui-daemon/xside.c:683,5261,5363-5368` (X11 connection and privilege handling context)
- `qubes-core-admin/qubes/api/__init__.py:652` and `qubes-core-admin/qubes/vm/adminvm.py:366-367` (`qubes` group trust level in dom0)

## Sweep Results

- **a. C memory & integer safety**: Clean (not applicable). The chunk contains only a 3-line shell script (`qubes-localgroup.sh:1-3`) with no C code, buffers, or integer arithmetic.
- **b. Shared memory & double-fetch**: Clean. No vchan rings, Xen grant pages, X11 SHM segments, QubesDB, or XenStore keys are accessed (`qubes-localgroup.sh:1-3`). The check-then-exec between `[ -x /usr/bin/xhost ]` and `xhost` on line 3 operates exclusively on root-owned `/usr/bin` inside dom0/GuiVM with no guest reachability.
- **c. Path, filename & filesystem safety**: Clean. Only hardcoded system paths `/usr/bin/xhost` and `/dev/null` appear (`qubes-localgroup.sh:3`). No temporary files, symlinks, relative paths, or untrusted filenames are handled. Installed `0755 root:root` (`Makefile:77`, `rpm_spec/gui-daemon.spec.in:172,180`).
- **d. Protocol framing & escaping**: Clean. Passes a single constant literal argument `+si:localgroup:qubes` to `xhost` (`qubes-localgroup.sh:3`). No dynamic data, protocol framing, or escaping is constructed from untrusted sources.
- **e. Command & option injection (Shell/C/Python)**: Clean for cross-boundary security (two minor non-security local shell issues noted). No shell variables, positional parameters, command substitutions, globs, or `eval` appear in `qubes-localgroup.sh:1-3`. Two minor non-security defects exist at `qubes-localgroup.sh:3`:
  1. **POSIX sh portability bug (ShellCheck SC3021, non-security)**: `>& /dev/null` is a bashism under `#!/bin/sh`. On Fedora dom0 (`/bin/sh` -> `bash`), it succeeds; under `dash` (Debian `/bin/sh`), it fails at runtime with `Syntax error: Bad fd number` (and on Debian, `/etc/X11/xinit/xinitrc.d/` is also not sourced by `/etc/X11/Xsession`). Failure is fail-closed (does not weaken X11 access control) and has no untrusted caller.
  2. **Unqualified `xhost` invocation (hygiene, non-security)**: line 3 tests `[ -x /usr/bin/xhost ]` then executes `xhost` via `PATH` rather than `/usr/bin/xhost`. `PATH` during dom0/GuiVM `Xsession` startup is entirely local and not controlled by any guest qube.
- **f. Policy, authorization & state machine**: Clean under the Qubes OS threat model. `xhost +si:localgroup:qubes` (`qubes-localgroup.sh:3`) adds a server-interpreted (`SI`) Xorg ACL entry matching local Unix-socket peer credentials (`SO_PEERCRED`) for group `qubes`, without disabling X11 access control (`xhost +`). Guest qubes cannot connect to dom0/GuiVM `/tmp/.X11-unix/X0`. Inside dom0/GuiVM, group `qubes` is already the privileged administrative desktop group (owns `/var/run/qubesd.sock` and execute rights on setuid `/usr/bin/qubes-guid`), so permitting local `qubes` group processes to connect to X11 crosses no trust boundary.
- **g. Network & firewall**: Clean. No firewall rules, routing, or network listeners are modified; `si:localgroup:qubes` applies strictly to local Unix domain socket connections.
- **h. Error paths & resource exhaustion**: Clean. Runs once per local graphical login; no loops, locks, persistent FDs, or guest-triggerable paths. If `/usr/bin/xhost` is absent or fails, the script exits silently without weakening X11 access control or blocking session startup.
- **i. Historical QSB & duplicate check**: Checked `/srv/lanes/qubeswave/history.tsv` (636 entries; 0 matches for `qubes-localgroup`, `localgroup`, `xhost`, or `xinitrc`), `/srv/lanes/qubeswave/ref/tracker/` (`work/LHF-SWEEP-SH-RUST-20261217/raw/shellcheck/repos__qubes-gui-daemon.json:6` previously recorded the non-security `SC3021` warning on `qubes-localgroup.sh:3`), `r43-delta.tsv` (`r43` and `r44` files are byte-identical), and `qubesidx.py` (`callers`/`callees`: 0 hits; `similar`/`query` reviewed). No prior QSB or open security finding applies to this script.
