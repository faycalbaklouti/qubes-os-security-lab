# qubes-gui-daemon#199: shmoverride keeps grant-ref mode without privcmd, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/199, head `5d74d55e743fe842b1b93adeb00b59825e56675d` (tested unchanged), base `main` `4d8c2519`.

When the X server that hosts qube windows can't open `/dev/xen/privcmd`, `shmoverride.so` on `main` turns itself off ("running without override"), so `qubes-guid` can't show any qube window. With the PR it keeps the grant-reference mode (which needs only `gntdev`), and qube windows render. This is the situation of a GUI domain whose X server runs without privcmd access (QubesOS/qubes-issues#9717).

| X server (`Xephyr :18`, `shmoverride.so` preloaded) whose process gets `EACCES` on `/dev/xen/privcmd` | `main` 4d8c251 RPM | PR 5d74d55e RPM |
|---|---|---|
| shmoverride | `xc_interface_open: Permission denied`, `running without override`, no `shm.id.18` | `xc_interface_open (MFN mappings disabled): Permission denied`, `running with shm file /var/run/qubes/shm.id.18` |
| `qubes-guid` for the test qube | exits: `Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride` | running, the qube's xterm is shown (`199-gd199-noprivcmd.png`) |

Regression with the PR build: the same nested X server with privcmd access shows the window (`199-gd199-privcmd.png`), and on the real `:0` session `qubes-guid` started by `qvm-start-daemon` shows the qube's xterm (`199-regress-dom0.png`).

## How the test was run

- dom0 stands in for the GUI domain: the nested X server is `Xephyr :18` on `:0`, run as the desktop user with `LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so`, like dom0's Xorg wrapper. It runs in a private mount namespace (`unshare -m`) where a mode-000 file is bind-mounted over `/dev/xen/privcmd`, so only that X server gets `EACCES` (shown at the top of each case: `---------- ... /dev/xen/privcmd`, `privcmd-open-denied`). `xorg-x11-server-Xephyr-21.1.23-3.fc41` was installed for the test and removed afterwards.
- `qubes-guid` (installed RPM) for `e2e-l2-app` ran on `DISPLAY=:18` with `qvm-start-daemon`'s arguments plus `-f`; the qube's normal agent shares window contents with grant references.
- Builds: RPMs from `rpm_spec/gui-daemon.spec.in` (Fedora 41 container, Qubes R4.3 repositories), installed over the stock 4.3.20 set and restored afterwards (official RPMs reinstalled, header SHA-256 match, `rpm -V` clean).

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`. KSM is off in this dom0.

## Files

`t199.log`, screenshots `199-gdmain-noprivcmd.png` (empty Xephyr), `199-gd199-noprivcmd.png`, `199-gd199-privcmd.png`, `199-regress-dom0.png` (full dom0 screen), `trace-*.txt`, `traces.md`, `t199.sh`.

## Not covered

A real `sys-gui` qube (GPU or VNC) with a root-only privcmd; the `SHM_ARGS_TYPE_MFNS` path (the PR makes it fail with `EINVAL` when privcmd is missing), which current agents don't use.
