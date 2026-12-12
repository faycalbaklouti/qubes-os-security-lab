# QubesOS/qubes-core-admin-client#540: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/540 ("perf(qvm-template): extract the payload without a
gzip round trip"), head `acd747bd6d81476fd20a16b6a8fea409363ffb0e`, base `main`. The tool changes apply unchanged to
release4.3 (PR body), so the 4.3.36 client + this change was built as RPMs (the `main` client needs a 4.4 dom0).
Tested 2026-12-12 14:50-14:56 UTC (boot check 15:04).

Evidence tier: live, bare metal. KSM: off in dom0.

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce. rpm 4.20 in dom0.

## What was run (dom0)

```
qvm-template install --skip-start /var/tmp/.../qubes-template-debian-13-minimal-4.3.0-202607181310.noarch.rpm
dd if=/dev/qubes_dom0/vm-debian-13-minimal-root bs=4M | sha256sum      # before the template ever boots
qvm-run -p debian-13-minimal 'echo $(hostname) debian $(cat /etc/debian_version)'
echo y | qvm-template remove debian-13-minimal
```
`rpm2archive`/`tar` command lines of the `qvm-template` process tree were sampled with `ps` every 0.2 s.

| | stock 4.3.36 | with the PR |
|---|---|---|
| `rpm2archive` / `tar` started by `qvm-template` | `rpm2archive -`, `tar xz -C ... ./var/lib/qubes/vm-templates/debian-13-minimal/ ...`, `tar xzSOf - --wildcards */root.img.part.*` | `rpm2archive -n -`, `tar x -C ... ./var/lib/qubes/vm-templates/debian-13-minimal/ ...`, `tar xSOf - --wildcards */root.img.part.*` |
| root volume sha256 right after install (before any boot) | `3bd59fca...a03c4b4` | `3bd59fca...a03c4b4` (identical) |
| `qvm-template install` time | 101.7 s wall, 99.4 s user + 92.4 s sys | 85.7 s wall, 66.2 s user + 90.4 s sys |

Each arm removed any installed `debian-13-minimal` first and installed it from the same signed RPM. Both arms print
the same `PermissionError ... vm-whitelisted-appmenus.list` / "Failed to set default application list" warning: the
install runs as root, so the desktop user can't read the extracted list in root's temporary directory. That is
unrelated to the PR (same in both arms).

The template boots and runs commands: `qvm-run -p debian-13-minimal 'cat /etc/debian_version'` printed `13.6`
(`raw/c540-manual.log`). Inside the scripted runs the `qvm-run` right after `qvm-start` came too early (qrexec not up
yet), so the boot check was repeated by hand after the run.

Earlier attempts: `raw/run-c540-try2-postinstall-boot.log` installed without `--skip-start` (the post-install boot
changes the root volume, so its hashes differ), stock 99.6 s user + 91.8 s sys, PR 67.3 s user + 94.8 s sys, with the
same command lines as above; `raw/run-c540-try3-noremove.log` skipped the PR install because the stock arm's template
was still installed. Wall time is dominated by writing the 20 GiB volume.

## Not covered

A Fedora template install, `qvm-template reinstall`/`upgrade` and downloads through the update qube were not run
(bare-metal host has no network for qubes; the template RPM was copied in and installed from the local file).

Files: `raw/run-c540.log` (this run), `raw/c540-manual.log`, earlier attempts `raw/run-c540-try*.log`, `traces.md`.
