# qubes-gui-daemon#199, revision of 15 Dec 2026: shmoverride without privcmd, on real hardware

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/199. The tested revision changes one file on `main` 4d8c2519, with 11 insertions and 2 deletions. Its tree is `6b6f4e381cda2e1f2605838c2a61284cc4e8d4a3`.

An X server that can't open `/dev/xen/privcmd` shows no qube windows with `main`. `shmoverride.so` turns itself off and `qubes-guid` exits. With the revision the override stays active for grant references, which need only `/dev/xen/gntdev`, and the qube's window is shown. Only MFN requests fail, with EINVAL. A GUI domain whose X server has no privcmd access would be in this situation once privcmd is made root-only (QubesOS/qubes-issues#9717).

## Result

A nested X server (`Xephyr :18`) with the override preloaded runs as the desktop user. It runs in a mount namespace where privcmd gives EACCES, and `qubes-guid` for a throwaway qube runs on it.

| Build installed in dom0 | shmoverride | `qubes-guid` |
|---|---|---|
| `main` 4d8c2519 | `xc_interface_open: Permission denied`, `running without override` | exits: `Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride` |
| revision | `xc_interface_open (MFN mappings disabled): Permission denied`, `running with shm file /var/run/qubes/shm.id.18` | running, the qube's xterm is shown |
| `main` again | `running without override` | exits, as above |

| `main`: the nested X server stays empty | Revision: the qube's xterm in the nested X server |
|---|---|
| ![main](screens/199-w2bmain-noprivcmd.png) | ![revision](screens/199-w2b199-noprivcmd.png) |

More checks in the same run:

- MFN requests: a probe program preloads the installed library in the same namespace, writes an MFN request and maps gntdev. With the revision it gets `RESULT MFN request: MAP_FAILED, errno 22 (Invalid argument)`. With `main` the override isn't active there at all.
- With privcmd access, the revision shows the qube's window as before (`screens/199-w2b199-privcmd.png`).
- With gntdev replaced by an inaccessible regular file, the X server still starts on all three builds, and the override turns itself off (`/dev/xen/gntdev is not a character special file`, `running without override`).
- The X server mapped the installed library each time (the same inode as `/usr/lib64/qubes-gui-daemon/shmoverride.so`).

Build checks (`build/`): the repository's full build with `-Werror` makes 12 compiler calls with 0 warnings, on `main` and on the revision. It ran in a Fedora 41 container with the Qubes R4.3 repositories. CI's `black` check leaves 4 files unchanged, and the Python unit tests pass 9 of 9.

Out of tree, not part of the PR: the first version of this PR carried a C test with stubbed Xen libraries (`kit/test-shmoverride.c`). Its case without privcmd fails on `main` and passes on the revision (`build/stubtest-199.log`). With the 9 guard lines of `mmap_mfns()` removed from the revision, it fails at `errno == EINVAL`. The `locked` case fails on all of them: it tests the inverted check in the cleanup path, which this revision leaves alone.

## How it was run

- [`kit/t199w.sh`](kit/t199w.sh) with [`kit/w2b-lib.sh`](kit/w2b-lib.sh), as root in dom0. It takes the package and display locks of the host and installs the RPMs of each build over the installed set. It installs Xephyr for the test and removes it afterwards, creates the throwaway qube and removes it at the end. It installs the recorded set again at the end (header SHA-256 match, `rpm -V` clean).
- Builds: [`kit/rpmb.sh`](kit/rpmb.sh) builds the RPMs of each ref from the repository's spec file, in the container from [`kit/Containerfile`](kit/Containerfile) and [`kit/Containerfile.builddeps`](kit/Containerfile.builddeps). Build dependencies come from the Qubes R4.3 host repository. The GUI protocol headers come from `qubes-gui-common` `main` f8237f66.
- Screenshots: [`kit/shot.sh`](kit/shot.sh), full dom0 screen (1024x768).

## Environment

Qubes OS 4.3.2 on real hardware, dom0 kernel 6.18.66-2.qubes.fc41, Xen 4.19.6. Installed before and after the test: qubes-gui-daemon 4.3.20-1.fc41 and its subpackages. The throwaway qube uses the fedora-44-xfce template.

## Not covered

- A real sys-gui qube with a root-only privcmd.
- dom0's own running X server with the new library. The running server keeps the library it loaded at boot, and restarting the session of a shared host wasn't possible.
- A check of `qubes-guid` on the real `:0` session. In this dom0 session `qvm-start-daemon` started no daemon, so that step didn't run.

## Files

The whole run is in `logs/t199w.log`. The X server, `qubes-guid` and probe logs of each case are beside it. Screenshots are in `screens/`, build logs in `build/`, scripts in `kit/`, checksums in `SHA256SUMS`.

Models used: finding by unknown, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
