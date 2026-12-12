# quBSD: `qb-cmd` X11 probe ran jail files as host root (fixed upstream, checked on FreeBSD 14.5)

Until 12 Dec 2026, `qb-cmd`'s `_is_x11_app` decided whether a command needs an X11 window by running `chroot <jail root> /bin/sh` from the host. The shell, `which`, `pkg` or `ldd` and the dynamic linker then ran from the jail's own files as host root, outside the jail (`security.jail.jailed=0`). Upstream fixed this in [`ac75170`](https://github.com/BawdyAnarchist/quBSD/commit/ac75170) ("Fix the insecure chroot to test for X11 app, and use jexec instead") and [`e1a07c9`](https://github.com/BawdyAnarchist/quBSD/commit/e1a07c9) (same change in `exec.created`), before we had tested the lead. This folder records a live check of both versions on a real FreeBSD system. No security impact was demonstrated by us and nothing needs to be submitted.

## What was run

| | |
|---|---|
| OS | FreeBSD 14.5-RELEASE-p5 amd64, official `BASIC-CLOUDINIT-zfs` qcow2 under QEMU/KVM, SHA-256 matched `CHECKSUM.SHA256` (`sha256-check.txt`); jail `base.txz` matched the release `MANIFEST` |
| quBSD before | `341f635` (parent of `ac75170`) |
| quBSD after | `ff1a077` (upstream `main` on 12 Dec 2026) |
| Layout | rootjail `0base` (`SCHG=none`, `SECLVL=-1`), appjails `work` (defaults: `SCHG=sys`, `SECLVL=1`) and `worknoschg` (`SCHG=none`), cloned by quBSD's own `exec.prepare`; `xclock` installed with pkg; a FreeBSD userland at `/compat/fbsd` to exercise the `-L` (ldd) path |
| Probe | the real `qb cmd -D -r [-L fbsd -s /bin/sh] work <xclock or ls>` under `ktrace -di` |

The installer (`Install/qubsd-install.sh`) still refers to the old `zroot/` and `zusr/` repo folders, so its steps were done by hand (`setup.sh`). Two settings the current tree expects but doesn't ship for a new cell were added: `P_ZFS="zusr"` and `DEVFS_RULE="4"`. `/etc/devfs.rules` and `kern.racct.enable=1` were set as the installer does.

## Results

Security context of the probe (`02-...txt`, `06-...txt`):

| Version | System calls of the probe | Where jail files run |
|---|---|---|
| before `341f635`, native | `chdir("/qubsd/work")`, `chroot(".")`, `execve("/bin/sh")`, no `jail_attach` | host root, `security.jail.jailed=0` |
| before `341f635`, `-L fbsd` | `chdir("/qubsd/work//compat/fbsd")`, `chroot(".")`, `execve("/bin/sh")`, then `ldd` | host root, `security.jail.jailed=0` |
| after `ff1a077`, native | `jexec`: `jail_attach(3)` first, then `sh`, `which`, `pkg` | inside the jail, `security.jail.jailed=1` |
| after `ff1a077`, `-L fbsd` | `jail_attach(3)`, then `chroot /compat/fbsd` inside the jail, then `ldd` | inside the jail, `security.jail.jailed=1` |

Classification is the same before and after (`04-...txt`, `05-...txt`):

| Command | before `341f635` | after `ff1a077` |
|---|---|---|
| `qb cmd -D -r work xclock` | X11 (stops at "Xorg is not running") | X11 |
| `qb cmd -D -r work ls` | not X11 (`jexec ... /bin/sh -c 'ls'`) | not X11 |
| `qb cmd -D -r -L fbsd -s /bin/sh work xclock` | X11 | X11 |
| `qb cmd -D -r -L fbsd -s /bin/sh work ls` | not X11 | not X11 |

Which files the old probe ran that root inside a running appjail (securelevel 1) can change (`03-...txt`, checked with `touch -c` through `jexec`):

| File | `SCHG=sys` (default) | `SCHG=none` |
|---|---|---|
| `/bin/sh`, `/usr/bin/which`, `/usr/bin/ldd`, `/usr/local/sbin/pkg` | blocked (schg) | writable |
| `/compat/fbsd/bin/sh`, `/compat/fbsd/usr/bin/ldd` | blocked (schg) | writable |
| `/var/run/ld-elf.so.hints`, `/compat/fbsd/var/run/ld-elf.so.hints` | writable | writable |
| `/usr/local/bin/xclock` | writable | writable |
| `/libexec/ld-elf.so.1` | schg in both (set by `base.txz` itself) | schg |

So with the default `SCHG=sys` the old probe's binaries were protected, but the linker hints file it read was still jail-writable; with `SCHG=none` (the default for the shipped rootjails `0gui`, `0net`, `0serv`) every file it ran was jail-writable. We did not build or run anything that abuses this, so no exploit is claimed. The point is moot now: since `ac75170` the probe runs inside the jail.

## Verdict

Tracker only. The lead was real in the code (host-root `chroot` into a jail-controlled root) and upstream fixed it on 12 Dec 2026, in the way a maintainer would (`jexec`), before any report from us. A static `readelf -d` check isn't needed: once the probe runs inside the jail, running jail files is harmless to the host, and `pkg info -d` gives the package-level dependency answer that static `DT_NEEDED` reading alone wouldn't. The live run shows the fix keeps classification the same.

One follow-up for our own open PR: `BawdyAnarchist/quBSD#14` (head `86d7cc8`) is based on `f433e66` and still contains the old host-`chroot` `_is_x11_app` (it only quotes `$_SHELL` there). It now conflicts with `main` in `exec.created`, `exec.poststart` and `qb-cmd`, so a rebase must take upstream's `jexec` version of that function.

## Files

- `01-environment.txt`: versions, checksums, datasets, cell configs, running jails
- `02-schg-flags-and-security-context.txt`: `ls -lo` flags and `security.jail.jailed` under `chroot` vs `jexec`
- `03-jail-root-writable-files.txt`: what root inside each jail can modify
- `04-qa-before-341f635.txt`, `05-qa-after-ff1a077.txt`: classification runs with syscall summary
- `06-ktrace-probe-excerpts.txt`: `kdump` excerpts of the probe
- `boot.sh`, `setup.sh`, `qa.sh`, `flags.sh`, `collect.sh`: the scripts used
