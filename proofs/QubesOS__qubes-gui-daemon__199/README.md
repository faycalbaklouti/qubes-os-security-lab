# qubes-gui-daemon#199: with the PR, qube windows render when the X server has no privcmd access

Qube windows stay invisible when the X server that hosts them is not allowed to open the Xen privcmd device. With a build of `main`, the preloaded library turns itself off, and the GUI daemon exits. With the pull request the library keeps its grant-reference mode, and the qube's windows render.

The test simulated the situation of [QubesOS/qubes-issues#9717](https://github.com/QubesOS/qubes-issues/issues/9717), an interface qube whose X server runs without privcmd access. It ran in dom0 of Qubes OS 4.3.2 on physical hardware, with dom0 standing in for the interface qube. The full log is [`t199.log`](t199.log).

Pull request: [QubesOS/qubes-gui-daemon#199](https://github.com/QubesOS/qubes-gui-daemon/pull/199). The test used its head `5d74d55e743fe842b1b93adeb00b59825e56675d` unchanged. Its base is `main` at `4d8c2519`.

## Result

The X server is `Xephyr :18` with `shmoverride.so` preloaded. Its process gets `EACCES` on `/dev/xen/privcmd`. The grant-reference mode needs only `gntdev`. The builds are RPMs of `main` at 4d8c251 and of the PR head 5d74d55e.

### `shmoverride.so`

| Build | What happened |
|---|---|
| `main` | `xc_interface_open: Permission denied`, `running without override`, no `shm.id.18` |
| PR | `xc_interface_open (MFN mappings disabled): Permission denied`, `running with shm file /var/run/qubes/shm.id.18` |

### `qubes-guid` of the test qube

| Build | What happened |
|---|---|
| `main` | exits: `Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride` |
| PR | running, the qube's xterm is shown |

The lines are in [`trace-1-before.txt`](trace-1-before.txt) and [`trace-2-after.txt`](trace-2-after.txt).

![Build of main: the nested X server is empty](199-gdmain-noprivcmd.png)

Build of `main`, no privcmd access. The nested X server is empty.

![PR build: the nested X server shows the qube's xterm](199-gd199-noprivcmd.png)

PR build, no privcmd access. The nested X server shows the qube's xterm.

### Normal use

With the PR build, the same nested X server with privcmd access shows the window ([`199-gd199-privcmd.png`](199-gd199-privcmd.png)). On the real `:0` session, the daemon started by `qvm-start-daemon` shows the qube's xterm. The screenshot is [`199-regress-dom0.png`](199-regress-dom0.png).

## How the test was run

1. Both builds are RPMs made from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 repositories. Each was installed over the stock 4.3.20 set.
2. The nested X server is `Xephyr :18` on `:0`. It ran as the desktop user with `LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so`, like the dom0 Xorg wrapper.
3. Xephyr ran in a private mount namespace, made with `unshare -m`. There a mode-000 file is bind-mounted over `/dev/xen/privcmd`, so only that X server gets `EACCES`. The top of each case shows this: `---------- ... /dev/xen/privcmd` and `privcmd-open-denied`.
4. The installed `qubes-guid` ran for the test qube on `DISPLAY=:18`. It got the arguments of `qvm-start-daemon` plus `-f`. The qube's normal agent shares window contents with grant references.
5. `xorg-x11-server-Xephyr-21.1.23-3.fc41` was installed for the test and removed afterwards. The official RPMs were reinstalled: the header SHA-256 matches and `rpm -V` is clean.

## Environment

- Qubes OS 4.3.2 on physical hardware, with Xen 4.19.6 and dom0 kernel `6.18.64-1.qubes.fc41`.
- Kernel samepage merging (KSM) was off in dom0. Nothing in this test depends on timing or memory accounting.

## Files

- [`t199.log`](t199.log): the full log, with the script [`t199.sh`](t199.sh).
- `trace-*.txt` in [this folder](./): the parts of that log for each build. [`traces.md`](traces.md) holds the same parts.
- [`199-gdmain-noprivcmd.png`](199-gdmain-noprivcmd.png): build of `main`, the empty Xephyr.
- [`199-gd199-noprivcmd.png`](199-gd199-noprivcmd.png) and [`199-gd199-privcmd.png`](199-gd199-privcmd.png): PR build, without and with privcmd access.
- [`199-regress-dom0.png`](199-regress-dom0.png): the normal start on `:0`.

The screenshots show the full dom0 screen.

## Not covered

- A real `sys-gui` qube, with GPU or VNC, that has a root-only privcmd.
- The `SHM_ARGS_TYPE_MFNS` path. The PR makes it fail with `EINVAL` when privcmd is missing, and current agents don't use it.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
