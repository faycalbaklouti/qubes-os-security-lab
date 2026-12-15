from common import *
RAW = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/"
build = """# python3-qubesadmin / qubes-core-admin-client built the way they ship (rpmbuild of the repo spec, Fedora 41
# container); rebuilding v4.3.36 this way gives the same file digests as the signed 4.3.36 (except .pyc/docs).
before: signed python3-qubesadmin-4.3.36-1.fc41 + qubes-core-admin-client-4.3.36-1.fc41 (as installed)
after:  bp540 = v4.3.36 + PR head acd747bd6d81476fd20a16b6a8fea409363ffb0e (tool and test hunks apply; the spec hunk
        "Requires: rpm >= 4.17" added by hand next to the same line) -> ba70ee83a0ff5cd73b2bca112264398c2b33d140;
        changed lines identical to the PR's
  python3-qubesadmin-4.3.36-1.l1bp540.fc41.noarch.rpm       sha256 674da67c393b42c93ab26dc81be25e4e70181d63388e60620e644f950303762c
  qubes-core-admin-client-4.3.36-1.l1bp540.fc41.noarch.rpm  sha256 8dad8ed8d22f30136c9292373160e06981b5337b56a7ab9c657f3c8266978204
template package: qubes-template-debian-13-minimal-4.3.0-202607181310.noarch.rpm from yum.qubes-os.org r4.3 templates-itl
        sha256 9a43582a68aca5076de62caa229e8d82dd0958210053e1734d383c99462a4bd9 (rpm -K in dom0: digests signatures OK)
"""
readme = f"""# QubesOS/qubes-core-admin-client#540: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/540 ("perf(qvm-template): extract the payload without a
gzip round trip"), head `acd747bd6d81476fd20a16b6a8fea409363ffb0e`, base `main`. The tool changes apply unchanged to
release4.3 (PR body), so the 4.3.36 client + this change was built as RPMs (the `main` client needs a 4.4 dom0).
Tested 2026-12-12 14:50-14:56 UTC (boot check 15:04).

Evidence tier: live, bare metal. KSM: off in dom0.

Environment: {ENV} rpm 4.20 in dom0.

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
(perf2bm has no network for qubes; the template RPM was copied in and installed from the local file).

Files: `raw/run-c540.log` (this run), `raw/c540-manual.log`, earlier attempts `raw/run-c540-try*.log`, `traces.md`.
"""
tested = """Tested on a bare-metal Qubes OS 4.3.2 machine with this change on the 4.3.36 client (applies as is), built as RPMs, against the signed 4.3.36. `qvm-template install` of debian-13-minimal from the signed local RPM ran `rpm2archive -` with `tar xz`/`tar xzSOf` before and `rpm2archive -n -` with `tar x`/`tar xSOf` with this change, and the installed template boots. The root volume has the same sha256 in both runs, and the install took 66 s instead of 99 s of user CPU (sys time ~91 s both; wall 86 s vs 102 s). Raw logs and traces: <PROOF_URL>"""
write("sc540", dict(dir="QubesOS__qubes-core-admin-client__540", logs=[RAW + "logs/run-c540.log"], readme=readme, tested=tested, build=build,
      files=[[RAW + "logs/" + f, "raw/" + f] for f in ("run-c540-try1.log", "run-c540-try2-postinstall-boot.log", "run-c540-try3-noremove.log", "c540-manual.log")]))
