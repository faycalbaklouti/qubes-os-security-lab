# QubesOS/qubes-desktop-linux-common#83: end-to-end test

PR: https://github.com/QubesOS/qubes-desktop-linux-common/pull/83 ("perf(appmenus): skip menu updates for auto-cleanup
disposables"), head `9428ee94454517e6479777f2d3780efd2c2e42fa`, base `main`. Tested 2026-12-12 11:33-11:35 UTC.

Evidence tier: live, bare metal. Packages: `main` `992d022c` (merge base) before, PR head after, both built as RPMs
(qubes-desktop-linux-common + qubes-menus), installed on a Qubes OS 4.3.2 dom0 with stock qubes-core-dom0 4.3.53;
qubesd restarted after each install so it loads the appmenus extension. KSM: off in dom0.

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.

## What was run

The disposable template `e2e-l1-dvm` (menu-items `qubes-run-terminal.desktop thunar.desktop
org.mozilla.firefox.desktop xfce-settings-manager.desktop`). For each case the qubesd journal lines
`Updating appmenus for '<name>'` / `Removing appmenus for '<name>'` were counted.

| case | main `992d022c` | PR head `9428ee94` |
|---|---|---|
| unnamed disposable: `qvm-run -p --dispvm=e2e-l1-dvm -- hostname` (start, run, stop) | 2 updates + 1 removal | 1 removal |
| preloaded disposable: `qvm-features e2e-l1-dvm preload-dispvm-max 1`, until it runs | 2 updates + 1 removal | 1 removal |
| named disposable (regression): `qvm-create --class DispVM`, start, stop, remove | 2 updates + 1 removal | 2 updates + 1 removal |

In both runs the command in the unnamed disposable ran, the preloaded disposable was removed after
`preload-dispvm-max` was unset, and the dom0 menu files of the disposable templates stayed in
`~/.local/share/applications`.

Restore: signed 4.3.1 packages reinstalled, `rpm -V qubes-desktop-linux-common qubes-menus` clean, qubesd restarted,
test disposables gone.

## Not covered

The app menu was not opened on screen (no screenshot): the PR only skips updates for auto-cleanup disposables, which
never get menu entries, and the menu files of the disposable templates were checked on disk. Time saved per
disposable start was not measured.

Files: `raw/run-d83.log`, `traces.md`.
