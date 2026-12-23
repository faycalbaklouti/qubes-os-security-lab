# Bug-Class Sweep Checklist: Q43-D-0097

Chunk: `Q43-D-0097` (`r43`, class `R43D`)
File: `qubes-core-agent-linux/vm-systemd/user-environment-generators/30-qubes.sh:1-6` (6 lines, 1 script block `<script-main>` at lines 4-6)
Comparison vs `r44`: `r43` line 4 checks `[ -f /run/qubes-service/minimal-netvm ] || [ -f /run/qubes-service/minimal-usbvm ]`; `r44` line 4 checks only `[ -f /run/qubes-service/minimal-netvm ]` (matching `vm-systemd/user/gvfs-daemon.service.d/30_qubes.conf` in `r43` vs `r44`).

## a. C memory & integer safety
- Checked: `30-qubes.sh:1-6` (POSIX `/bin/sh` script, no C code, no allocations, no length arithmetic, no format strings, no sockets/vchan I/O).
- Result: Clean (not applicable to this shell script).

## b. Shared memory & double-fetch
- Checked: `30-qubes.sh:4` performs two `stat(2)`-backed `[ -f ... ]` existence checks on `/run/qubes-service/minimal-netvm` and `/run/qubes-service/minimal-usbvm`. No shared memory, Xen grant pages, or X11 SHM are accessed. `/run/qubes-service` is created root-owned (`0755`, tmpfs) by `qubes-sysinit.sh:22` from dom0-populated QubesDB keys (`qubes-core-admin/qubes/ext/services.py:88-112`) before `sysinit.target` (`qubes-sysinit.service:4`). No TOCTOU window affects a trust boundary.
- Result: Clean.

## c. Path, filename & filesystem safety
- Checked: `30-qubes.sh:4` tests only two hardcoded absolute paths (`/run/qubes-service/minimal-netvm` and `/run/qubes-service/minimal-usbvm`), performs no directory traversal, does not follow untrusted filenames, does not create or modify any file or temp file, and does not read file contents. Packaging installs the script `0755` root-owned (`Makefile:170`, `debian/qubes-core-agent.install:127`, `rpm_spec/core-agent.spec.in:1271`).
- Result: Clean.

## d. Protocol framing & escaping
- Checked: `30-qubes.sh:5` emits a single hardcoded `KEY=VALUE` line (`echo "GIO_USE_VFS=local"`) to stdout for `systemd.environment-generator(7)`. Verified raw bytes (`170` bytes, LF line endings, no BOM, no CR/NUL/control characters). No dynamic data is formatted or escaped.
- Result: Clean.

## e. Command & option injection (Shell/C/Python)
- Checked: `30-qubes.sh:1-6` uses `#!/bin/sh`, invokes only shell builtins (`[` and `echo`) on fixed literal arguments, references zero shell variables, command substitutions, globs, `eval`, or stdin/argv/environment inputs (`QREXEC_*`, `PATH`, `LD_*`, `IFS` cannot alter execution of `[` / `echo` builtins with hardcoded arguments). Verified `sh -n` and `shellcheck` pass with zero warnings.
- Result: Clean.

## f. Policy, authorization & state machine
- Checked: `30-qubes.sh:4-6` runs inside the VM's `systemd --user` instance, not in dom0 or across any inter-VM boundary. Its only effect is setting `GIO_USE_VFS=local` in that VM's user-manager environment when dom0 enables `minimal-netvm` or `minimal-usbvm` (`qubes/ext/services.py`), disabling GVFS for GIO clients inside minimal NetVMs/USBVMs (reducing attack surface / preventing D-Bus timeouts while `gvfs-daemon.service` is conditioned off in `vm-systemd/user/gvfs-daemon.service.d/30_qubes.conf:2-3`). No qrexec policy, `qubesd` authorization, or cross-qube privilege state is involved.
- Result: Clean.

## g. Network & firewall
- Checked: `30-qubes.sh:1-6` configures no network interfaces, routes, conntrack, DNS, proxy, or nftables/iptables rules.
- Result: Clean.

## h. Error paths & resource exhaustion
- Checked: `30-qubes.sh:4-6` performs at most two `stat` calls and one 18-byte write to stdout, holds no locks/FDs/grants, has no loops, and cannot be triggered remotely or across a trust boundary to exhaust memory, CPU, or FDs. If neither flag exists, `if` evaluates false and the script exits 0 cleanly without error output.
- Result: Clean.

## i. Historical QSB & duplicate check
- Checked: Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `30-qubes`, `user-environment-generator`, `minimal-netvm`, `minimal-usbvm`, `GIO_USE_VFS`, `gvfs`, `qubes-service`, `setup-minimal-vm`, and `vm-systemd`.
- Result: No historical QSB, advisory, or audit finding relates to `30-qubes.sh` or `user-environment-generators`. Checked `qubesidx.py callers`, `callees`, `similar`, and `query`: no callers in the index (invoked directly by `systemd --user`) and no sibling defects in this chunk.
