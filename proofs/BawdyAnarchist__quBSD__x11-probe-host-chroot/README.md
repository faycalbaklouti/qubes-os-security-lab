# quBSD: the `qb-cmd` X11 probe ran jail files as host root (fixed upstream, checked on FreeBSD 14.5)

Until 12 December 2026, the quBSD command tool decided whether a jail program needs an X11 window by running the shell and tools of the jail as root on the host, outside the jail. Upstream fixed this in two commits that run the same check inside the jail with `jexec`. The audit demonstrated no security impact, and nothing needs to be submitted.

Before the fix, the function `_is_x11_app` ran `chroot <jail root> /bin/sh` from the host. The shell, the lookup tools and the dynamic linker then ran from the files of the jail, as host root, where `security.jail.jailed` reads 0.

Upstream fixed it in [`ac75170`](https://github.com/BawdyAnarchist/quBSD/commit/ac75170), "Fix the insecure chroot to test for X11 app, and use jexec instead". The second commit, [`e1a07c9`](https://github.com/BawdyAnarchist/quBSD/commit/e1a07c9), makes the same change in `exec.created`. Both came before the audit had tested the lead.

## What was run

| Part | Setting |
|---|---|
| System | FreeBSD 14.5-RELEASE-p5 amd64, the official `BASIC-CLOUDINIT-zfs` qcow2 under QEMU/KVM |
| Image check | the SHA-256 matched `CHECKSUM.SHA256` ([`sha256-check.txt`](sha256-check.txt)), and the jail `base.txz` matched the release `MANIFEST` |
| quBSD before | `341f635`, the parent of `ac75170` |
| quBSD after | `ff1a077`, upstream `main` on 12 December 2026 |
| Rootjail | `0base`, with `SCHG=none` and `SECLVL=-1` |
| Appjails | `work` with the defaults `SCHG=sys` and `SECLVL=1`, and `worknoschg` with `SCHG=none`, both cloned by the `exec.prepare` of quBSD |
| Programs | `xclock` installed with pkg, and a FreeBSD userland at `/compat/fbsd` for the `-L` (ldd) path |
| Probe | the real `qb cmd -D -r [-L fbsd -s /bin/sh] work <xclock or ls>` under `ktrace -di` |

The installer still refers to the old repo folders `zroot/` and `zusr/`. So the steps of `Install/qubsd-install.sh` were done by hand, with [`setup.sh`](setup.sh). Two settings that the current tree expects but doesn't ship for a new cell were added: `P_ZFS="zusr"` and `DEVFS_RULE="4"`. The run also set `/etc/devfs.rules` and `kern.racct.enable=1`, as the installer does.

## Results

The security context of the probe, from [`02-schg-flags-and-security-context.txt`](02-schg-flags-and-security-context.txt) and [`06-ktrace-probe-excerpts.txt`](06-ktrace-probe-excerpts.txt):

| Version | Where jail files run |
|---|---|
| before `341f635`, native | host root, `security.jail.jailed=0` |
| before `341f635`, `-L fbsd` | host root, `security.jail.jailed=0` |
| after `ff1a077`, native | inside the jail, `security.jail.jailed=1` |
| after `ff1a077`, `-L fbsd` | inside the jail, `security.jail.jailed=1` |

The system calls of each probe:

- Before, native: `chdir("/qubsd/work")`, `chroot(".")` and `execve("/bin/sh")`, with no `jail_attach`.
- Before, `-L fbsd`: `chdir("/qubsd/work//compat/fbsd")`, `chroot(".")` and `execve("/bin/sh")`, then `ldd`.
- After, native: `jexec` calls `jail_attach(0x3)` first, then runs `sh`, `which` and `pkg`.
- After, `-L fbsd`: `jail_attach(0x3)`, then `chroot /compat/fbsd` inside the jail, then `ldd`.

The argument of `jail_attach` is the jail ID, 3 in this run. The two old probes, as `kdump` shows them:

```text
== kdump -f kt.old.native.xclock (chdir/chroot/jail_attach/execve with the path that follows)
  5373 chroot   NAMI  "/qubsd/work"
  5373 chroot   CALL  chroot(0x17405603dcc3)
  5373 chroot   NAMI  "."
  5373 chroot   CALL  execve(0x174876e43c93,0x174876e437d0,0x174876e437e8)
  5373 chroot   NAMI  "/bin/sh"
```

The classification is the same before and after, from [`04-qa-before-341f635.txt`](04-qa-before-341f635.txt) and [`05-qa-after-ff1a077.txt`](05-qa-after-ff1a077.txt):

| Command | old, `341f635` | fixed, `ff1a077` |
|---|---|---|
| `qb cmd -D -r work xclock` | X11 (stops at "Xorg is not running") | X11 |
| `qb cmd -D -r work ls` | not X11 (`jexec ... /bin/sh -c 'ls'`) | not X11 |
| `qb cmd -D -r -L fbsd -s /bin/sh work xclock` | X11 | X11 |
| `qb cmd -D -r -L fbsd -s /bin/sh work ls` | not X11 | not X11 |

The old probe ran or read the files below. Root inside a running appjail at securelevel 1 tried to change each one with `touch -c` through `jexec`. The appjail `work` has the default `SCHG=sys`, and `worknoschg` has `SCHG=none`. From [`03-jail-root-writable-files.txt`](03-jail-root-writable-files.txt), where "blocked" means the file has `schg`:

```text
== work: can root inside the jail modify the file? (touch -c via jexec)
   /bin/sh: blocked
   /usr/bin/which: blocked
   /usr/bin/ldd: blocked
   /usr/local/sbin/pkg: blocked
   /usr/local/bin/xclock: writable
   /var/run/ld-elf.so.hints: writable
   /compat/fbsd/bin/sh: blocked
   /compat/fbsd/usr/bin/ldd: blocked
   /compat/fbsd/var/run/ld-elf.so.hints: writable
== worknoschg: can root inside the jail modify the file? (touch -c via jexec)
   /bin/sh: writable
   /usr/bin/which: writable
   /usr/bin/ldd: writable
   /usr/local/sbin/pkg: writable
   /usr/local/bin/xclock: writable
   /var/run/ld-elf.so.hints: writable
   /compat/fbsd/bin/sh: writable
   /compat/fbsd/usr/bin/ldd: writable
   /compat/fbsd/var/run/ld-elf.so.hints: writable
```

The dynamic linker `/libexec/ld-elf.so.1` is not in this list. It is schg in both appjails, set by `base.txz` itself, as the flags in [`02-schg-flags-and-security-context.txt`](02-schg-flags-and-security-context.txt) show.

With the default `SCHG=sys`, the binaries that the old probe ran were protected, but the linker hints file that it read was still writable from the jail. With `SCHG=none`, every file in these lists except the dynamic linker `/libexec/ld-elf.so.1` was writable from the jail. That setting is the default for the three shipped rootjails: `0gui`, `0net` and `0serv`. Nothing that abuses this was built or run, so no exploit is claimed.

## Verdict

This stays in the tracker. The lead was real in the code: the old probe did a host-root `chroot` into a root that the jail controls. Upstream fixed it before the audit reported it.

A static `readelf -d` check isn't needed. Once the probe runs inside the jail, running jail files is harmless to the host. Also, `pkg info -d` gives the package-level dependency answer that static `DT_NEEDED` reading alone wouldn't.

When this record was written, the audit's pull request [BawdyAnarchist/quBSD#14](https://github.com/BawdyAnarchist/quBSD/pull/14) was at head `86d7cc8`, based on `f433e66`. That head still had the old host-`chroot` version of `_is_x11_app`. It only quoted `$_SHELL` there. It also conflicted with `main` in three files: `exec.created`, `exec.poststart` and `qb-cmd`. On 12 December 2026 the pull request was rebased onto `ff1a077`. It now changes only two lines of `c_code/xephyr-xclip.c`, so it no longer touches this function.

## Files

- [`01-environment.txt`](01-environment.txt): versions, checksums, datasets, cell configs and running jails.
- [`02-schg-flags-and-security-context.txt`](02-schg-flags-and-security-context.txt): file flags from `ls -lo`, and the jail check with and without the jail.
- [`03-jail-root-writable-files.txt`](03-jail-root-writable-files.txt): what root inside each jail can modify.
- [`04-qa-before-341f635.txt`](04-qa-before-341f635.txt): the classification runs of the old probe, with a summary of its system calls.
- [`05-qa-after-ff1a077.txt`](05-qa-after-ff1a077.txt): the same for the fixed probe.
- [`06-ktrace-probe-excerpts.txt`](06-ktrace-probe-excerpts.txt): `kdump` excerpts of the probe.
- [`sha256-check.txt`](sha256-check.txt): the image checksum.

The scripts:

| Script | What it does |
|---|---|
| [`boot.sh`](boot.sh) | fetches, checks and boots the FreeBSD 14.5 image under KVM |
| [`setup.sh`](setup.sh) | builds the quBSD layout by hand, in place of the installer |
| [`qa.sh`](qa.sh) | installs the old or the fixed tree and runs the classification |
| [`flags.sh`](flags.sh) | records the file flags and the security context |
| [`collect.sh`](collect.sh) | collects the evidence files |

Models used: tests by a model that no record names, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
