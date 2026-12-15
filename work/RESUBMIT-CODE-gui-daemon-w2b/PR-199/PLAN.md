# Plan: QubesOS/qubes-gui-daemon#199 revision

## Problem

`shmoverride.so` turns itself off when `xc_interface_open()` fails, for example with EACCES when an X server that doesn't run as root can't open `/dev/xen/privcmd`. Then `qubes-guid` can't show any qube window on that X server, although privcmd is needed only to map MFNs, which `qubes-guid` accepts only in dom0; window contents shared with grant references go through `/dev/xen/gntdev`.

## Owner and places

- Owner: `try_init()` opens the handle (`xc_hnd`) and decides whether the override is active. `mmap_mfns()` is the only user of `xc_hnd`.
- Places this patch will change: `try_init()` (a failed open is no longer fatal), `mmap_mfns()` (fail with EINVAL without a handle).
- Sibling entry points: `assign_off()` (called by `fstat()`) only computes the size of an MFN request and doesn't use `xc_hnd`; `descfunc()` and the cleanup path don't change.
- Existing helpers and idioms: the `#ifdef XENCTRL_HAS_XC_INTERFACE` pairs that `try_init()` and the cleanup path already use; the dispatch in `mmap()` already turns a NULL from `mmap_mfns()` into `MAP_FAILED`.
- `#ifdef XENCTRL_HAS_XC_INTERFACE`: 3 places on base (declaration, open, cleanup), 4 on head; the fourth is the guard in `mmap_mfns()`, needed because the handle is a pointer in one branch and an int in the other.

## Options

A. Keep the PR head: both places, plus the cleanup-check flip, a 215-line C test harness with stubbed Xen libraries and a `make check` target (247 insertions). Fails test-ratio. The repository has no C tests; the harness is new machinery. The cleanup flip is a separate defect on `main` (a leak, since `xc_interface_close(NULL)` returns 0).
B. Only the two places: `try_init()` logs that MFN mappings are disabled and goes on; `mmap_mfns()` returns NULL with EINVAL when there is no handle. About +13 -5 in one file, no test file.
C. As B, but check the handle in the `case SHM_ARGS_TYPE_MFNS:` branch of `mmap()`. Same size; the check moves away from the function that uses the handle.
D. Withdraw the PR. The issue is user-reported and the maintainer is working with us on the same hardening, so withdrawing loses a needed step.

## Maintainers' preference, with evidence

- Repository guide (`references/repos/qubes-gui-daemon.md`, section 3): "No C unit-test harness exists in-repo; C changes require building cleanly under `-Werror` and live dom0/GuiVM verification".
- marmarek on https://github.com/QubesOS/qubes-issues/issues/9717 (11 Dec 2026): "Can you submit the kernel part upstream? The hardening part likely wants splitting into separate patch" (one change per patch); ben-grande on https://github.com/QubesOS/qubes-core-admin/pull/905 on unrelated changes in a PR; marmarek on https://github.com/QubesOS/qubes-gui-daemon/pull/178 on clean history.
- The file's own style: `try_init()` and the cleanup path pair `#ifdef XENCTRL_HAS_XC_INTERFACE` checks for the two handle types.

## Choice

B. The cleanup inversion becomes a tracker note (also on `main`). The commit keeps the posted explanation without the cleanup and test paragraphs.

## Verification

- `make all BACKEND_VMM=xen` (`-Werror`) and the CI `black` command in a Fedora 41 container with the Qubes R4.3 repositories, on `main` and on the branch; the guide's Python tests once per tree (no Python changes).
- Out of tree, not submitted: the old head's stub test of `shmoverride.c` against `main`, the revision, `main` again, and a variant of the revision without the `mmap_mfns()` guard.
- RPMs from `rpm_spec/gui-daemon.spec.in`, installed on a bare-metal Qubes OS 4.3.2 dom0 without KSM, under its package and display locks; `main`, the revision, then `main` again; the installed set is recorded first and restored at the end, checked by header digest, `rpm -V` clean.
- Case: a nested X server (`Xephyr :18`, `shmoverride.so` preloaded, started fresh after each install) runs as the desktop user in a mount namespace where `/dev/xen/privcmd` gives EACCES; `qubes-guid` for a throwaway qube runs on it. Expected: `main` turns the override off and `qubes-guid` exits; the revision shows the qube's window. Each run records the mapped `shmoverride.so` (inode, sha256) and takes a full-screen screenshot.
- Live MFN probe: a small program preloads the installed `shmoverride.so` in the same namespace, writes an MFN request into its `shm.id` file and maps `/dev/xen/gntdev`. Expected: `MAP_FAILED` with EINVAL on the revision; no `shm.id` file on `main`.
- Must keep working: the nested X server with privcmd access shows the window; a nested X server where `/dev/xen/gntdev` gives EACCES still starts and turns the override off cleanly; qube windows on the real `:0` session (a smoke test, since the running dom0 Xorg keeps the library it loaded at boot).
- `git diff --shortstat` against `main` before (3 files, 247+ 7-) and after (1 file, 13+ 5-).

## After round 1

Choice B confirmed by both valid critics. Changes: verification as above (stub test, no-guard variant, live probe, no-gntdev case, loaded-library record, screenshots, `:0` as smoke test), corrected counts and links, commit message rewritten for D0. Answers in `COUNCIL/RESUBMIT-gui-daemon-w2b-199/round-1/RESPONSES.md`.
