# qubes-core-admin-client#540: template install without the gzip round trip, end to end on bare metal

With the pull request, installing a template took 85.7 s of wall time instead of 101.7 s, and it wrote an identical root volume. The stock tool had `rpm2archive` compress the payload with gzip and `tar` decompress it again. With the PR, `rpm2archive -n` writes an uncompressed payload for `tar`. The runs were on Qubes OS 4.3.2 on physical hardware on 12 December 2026, and the log is [`raw/run-c540.log`](raw/run-c540.log).

[QubesOS/qubes-core-admin-client#540](https://github.com/QubesOS/qubes-core-admin-client/pull/540) was merged on 15 December 2026, and the commit tested here, `acd747bd6d81476fd20a16b6a8fea409363ffb0e`, is on its `main` branch. The tool changes apply unchanged to release4.3, as the PR description says. So the test used the 4.3.36 client plus this change, built as RPMs, because the `main` client needs a 4.4 dom0.

## What was run (dom0)

```text
qvm-template install --skip-start /var/tmp/.../qubes-template-debian-13-minimal-4.3.0-202607181310.noarch.rpm
dd if=/dev/qubes_dom0/vm-debian-13-minimal-root bs=4M | sha256sum      # before the template ever boots
qvm-run -p debian-13-minimal 'echo $(hostname) debian $(cat /etc/debian_version)'
echo y | qvm-template remove debian-13-minimal
```

Every 0.2 s, `ps` sampled the command lines in the process tree of `qvm-template`.

## Result

### The extract commands that `qvm-template` started

Stock 4.3.36:

- `rpm2archive -`
- `tar xz -C ... ./var/lib/qubes/vm-templates/debian-13-minimal/ ...`
- `tar xzSOf - --wildcards */root.img.part.*`

With the PR:

- `rpm2archive -n -`
- `tar x -C ... ./var/lib/qubes/vm-templates/debian-13-minimal/ ...`
- `tar xSOf - --wildcards */root.img.part.*`

### The root volume right after the install, before any boot

| Build | sha256 |
|---|---|
| stock 4.3.36 | `3bd59fca...a03c4b4` |
| with the PR | `3bd59fca...a03c4b4`, identical |

### The time of `qvm-template install`

| Build | Time |
|---|---|
| stock 4.3.36 | 101.7 s wall, 99.4 s user + 92.4 s sys |
| with the PR | 85.7 s wall, 66.2 s user + 90.4 s sys |

Each arm first removed any installed `debian-13-minimal` and installed it from the same signed RPM. Writing the 20 GiB volume takes most of the wall time.

Both arms print the same warning, `PermissionError ... vm-whitelisted-appmenus.list`, and "Failed to set default application list". The install runs as root, so the desktop user can't read the extracted list in root's temporary directory. The warning is unrelated to the PR.

### The template boots

`qvm-run -p debian-13-minimal 'cat /etc/debian_version'` printed `13.6`. The log of that check is [`raw/c540-manual.log`](raw/c540-manual.log). The script called `qvm-run` after `qvm-start` but before qrexec was ready, so the boot check was repeated by hand afterwards.

## Environment

- Tested on 2026-12-12, 14:50-14:56 UTC, with the boot check at 15:04.
- KSM was off in dom0, which matters for the times above.
- The test machine runs Qubes OS 4.3.2 on physical hardware, with Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41 and 32 GiB.
- dom0 has the stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin and qubes-core-admin-client 4.3.36, and qubes-core-qrexec-dom0 4.3.15.
- The test qubes are based on fedora-44-xfce, and dom0 has rpm 4.20.

## Earlier attempts

[`raw/run-c540-try2-postinstall-boot.log`](raw/run-c540-try2-postinstall-boot.log) installed without `--skip-start`. The boot after the install changes the root volume, so its hashes differ. It measured stock at 99.6 s user + 91.8 s sys and the PR at 67.3 s user + 94.8 s sys, with the same command lines as above.

[`raw/run-c540-try3-noremove.log`](raw/run-c540-try3-noremove.log) skipped the PR install, because the template of the stock arm was still installed.

## Not covered

A Fedora template install, `qvm-template reinstall` and `upgrade`, and downloads through the update qube were not run. The test machine has no network for qubes, so the template RPM was copied in and installed from the local file.

## Files

- [`raw/run-c540.log`](raw/run-c540.log): the run on this page.
- [`raw/c540-manual.log`](raw/c540-manual.log): the boot check by hand.
- `raw/run-c540-try*.log`: the earlier attempts.
- [`traces.md`](traces.md): the traces written for the PR description.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
