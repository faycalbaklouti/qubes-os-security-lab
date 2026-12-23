# Whole-Chunk Bug-Class Checklist — Q44-S-0036

Chunk: `Q44-S-0036` (`r44`, class `S`, 6 lines, 1 function)
File: `qubes-core-agent-linux/vm-systemd/user-environment-generators/30-qubes.sh:1-6`

Full source reviewed (`1-6`):
```sh
#!/bin/sh

# Disable GVFS usage for GIO clients
if [ -f /run/qubes-service/minimal-netvm ]; then
  echo "GIO_USE_VFS=local"
fi
```

## a. C memory & integer safety
- Checked: `30-qubes.sh:1-6` (POSIX `/bin/sh` script, 127 bytes, zero C/native code).
- Result: Not applicable; no C allocations, pointer arithmetic, format strings, or binary I/O exist in this chunk.

## b. Shared memory & double-fetch
- Checked: `30-qubes.sh:4` (`[ -f /run/qubes-service/minimal-netvm ]`) and upstream producer chain (`qubes-core-admin/qubes/ext/services.py:86-112` -> VM QubesDB `/qubes-service/` -> `qubes-core-agent-linux/vm-systemd/qubes-sysinit.sh:22,72-82` -> `/run/qubes-service/`).
- Result: Clean. No vchan/grant rings or X11 SHM are accessed. The script performs a single `stat()` regular-file check on a hardcoded path populated by `qubes-sysinit.service` (`Before=sysinit.target`) before `systemd --user` runs user-environment-generators. No TOCTOU security issue exists because the script neither reads file contents nor opens/writes the file.

## c. Path, filename & filesystem safety
- Checked: `30-qubes.sh:4` (hardcoded literal `/run/qubes-service/minimal-netvm`), `qubes-core-agent-linux/vm-systemd/qubes-sysinit.sh:22` (`mkdir "-p$selinux_flag" /run/qubes /run/qubes-service /run/xen-hotplug /run/xen`), `Makefile:172` (`install -m 0755 ... 30-qubes.sh`), `rpm_spec/core-agent.spec.in:1304`, and `debian/qubes-core-agent.install:129`.
- Result: Clean. No dynamic path construction, no `..`, no temp files, no writes, and no content reads. `/run/qubes-service` is created as root-owned (`0755` under default umask; unlike `/run/qubes`, it is not `chgrp qubes` or `chmod 0775`). Even if the path were replaced with a symlink to an arbitrary regular file, `[ -f ... ]` only tests regular-file existence and triggers no open/read/write.

## d. Protocol framing & escaping
- Checked: `30-qubes.sh:5` (`echo "GIO_USE_VFS=local"`) against `systemd.environment-generator(7)` stdout line protocol (`KEY=VALUE\n`).
- Result: Clean. Output is a static ASCII constant with no interpolated variables, no control characters, no CR/LF/NUL injection, and POSIX exit code `0` on both branches (`[ -f ... ]` true and false).

## e. Command & option injection (Shell/C/Python)
- Checked: `30-qubes.sh:1-6` manually plus `sh -n` (`SH_N_OK`) and `shellcheck` (zero warnings).
- Result: Clean. Uses only POSIX shell control syntax and builtins (`[` and `echo`) on constant literals. No shell variable expansions, no command substitutions, no globs, no external executables, no `eval`, no user-controlled argv/stdin/env.

## f. Policy, authorization & state machine
- Checked: `30-qubes.sh:4-5`, `qubes-core-agent-linux/vm-systemd/user/gvfs-daemon.service.d/30_qubes.conf:1-2`, `qubes-core-agent-linux/vm-systemd/setup-minimal-vm:20-58`, and `qubes-core-admin/qubes/ext/services.py:86-278`; also compared `r44` vs `r43` (`r43-delta.tsv` line 399).
- Result: Clean.
  - `30-qubes.sh` runs only inside Linux guest VMs (part of `qubes-core-agent`), never in `dom0`, and is invoked only by the VM's own `systemd --user`.
  - Dom0 controls `/qubes-service/*` via `qubes-core-admin/qubes/ext/services.py` (`service.*` features); `supported_services()` (`services.py:224-278`) only allows templates/standalone VMs to advertise `supported-service.*`, not enable `service.*`.
  - `r44` vs `r43` delta: `r43` had `if [ -f /run/qubes-service/minimal-netvm ] || [ -f /run/qubes-service/minimal-usbvm ]; then`, whereas `r44` removed the `minimal-usbvm` check from `30-qubes.sh:4` in lockstep with removing `ConditionPathExists=!/var/run/qubes-service/minimal-usbvm` from `vm-systemd/user/gvfs-daemon.service.d/30_qubes.conf` and removing `vm-systemd/polkit.service.d/30_qubes.conf` (and `setup-minimal-vm:29-34` already only masked `gvfs-daemon.service` for `minimal-netvm`). This is a coordinated upstream design change in `r44` for RAM-optimization flags; `sys-usb` is already the untrusted USB driver domain in Qubes OS's threat model (`USBVM -> dom0`), and leaving `GIO_USE_VFS` unset in `minimal-usbvm` does not cross any Qubes OS trust boundary.

## g. Network & firewall
- Checked: `30-qubes.sh:1-6`.
- Result: Not applicable; no network sockets, firewall rules, routing, or DNS configuration. In `sys-net` (`minimal-netvm`), setting `GIO_USE_VFS=local` restricts GIO clients to the local VFS backend (preventing D-Bus activation timeouts against masked `gvfs-daemon.service`), which only reduces local attack surface.

## h. Error paths & resource exhaustion
- Checked: `30-qubes.sh:4-6`.
- Result: Clean. Single `stat()` syscall and optional 18-byte `write()` to stdout, zero loops, zero memory growth, zero locks/FDs held, and exit status `0` whether `/run/qubes-service/minimal-netvm` exists or not.

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv` (searched for `30-qubes`, `user-environment-generators`, `GIO_USE_VFS`, `gvfs`, `minimal-netvm`, `minimal-usbvm`, `qubes-service`, and all 76 `qubes-core-agent-linux` rows), `/srv/lanes/qubeswave/ref/tracker/`, and `qubesidx.py` (`callers`, `callees`, `similar`, `query`).
- Result: Clean. No historical QSBs, prior advisories, or tracker reports affect `30-qubes.sh` or systemd user-environment-generators. Cross-repo semantic search (`qubesidx.py similar` and `query`) surfaced related `minimal-netvm`/`minimal-usbvm` scripts (`setup-minimal-vm`, `qubes-sysinit.sh`, `qubes-early-vm-config.sh`) with no defects applicable to this chunk.
