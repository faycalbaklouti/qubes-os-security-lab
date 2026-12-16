# Plan: QubesOS/qubes-gui-daemon#199 to the 15 Dec standard (author: Claude Opus 5.5)

## Problem

`shmoverride.so` turns itself off when `xc_interface_open()` fails, for example with EACCES when an X server that doesn't run as root can't open a root-only `/dev/xen/privcmd`; `qubes-guid` then can't show any qube window on that X server. privcmd is needed only to map MFNs, which `qubes-guid` accepts only in dom0, while grant references go through `/dev/xen/gntdev`.

## Options for the code

A. Keep the head: the fix, the cleanup-path flip, a 215-line C test with stubbed Xen libraries and a `make check` target (247+ 7-). Fails test-ratio; the flip is a second change.
B. Only the fix: `try_init()` logs "xc_interface_open (MFN mappings disabled)" and goes on; `mmap_mfns()` returns NULL with EINVAL without a handle. 1 file, 11+ 2-, braces of `try_init()` kept so only two lines change there.
C. As B, but the handle check in the `case SHM_ARGS_TYPE_MFNS:` branch of `mmap()`: same size, check away from the function that uses the handle.
D. As B without the guard: an MFN request would pass a NULL handle to `xc_map_foreign_pages()`.

## Maintainers' preference, with evidence

- Guide section 3: "No C unit-test harness exists in-repo; C changes require building cleanly under `-Werror` and live dom0/GuiVM verification".
- One change per commit and clean history: marmarek on https://github.com/QubesOS/qubes-gui-daemon/pull/178 ("One commit changes few lines and the next one reverts it. Please clean it up") and the Qubes coding guidelines ("Never mix different changes into one commit!").
- File style: `try_init()` and the cleanup path already pair `#ifdef XENCTRL_HAS_XC_INTERFACE` tests for the two handle types; the guard uses the same pair.

## Choice: B

The cleanup flip becomes a tracker note (also on `main`). One commit, the fix; no test commit because the tests are removed. It builds and passes what the repository has: `make all BACKEND_VMM=xen` (12 compiler calls with `-Werror`, 0 warnings), CI's `black`, 9 Python unit tests; same on `main`.

## Proof

Reuse the 15 Dec hardware run of tree `6b6f4e38` (lane w2b): its compiled `shmoverride.so` code sections equal this commit's (same container, same path). Arms on bare-metal Qubes OS 4.3.2, KSM off: `main`, the change, `main` again, each with a nested Xephyr that preloads `shmoverride.so` in a mount namespace where privcmd gives EACCES, plus an MFN probe (EINVAL), a privcmd-accessible check and a no-gntdev check. A new proof folder holds those logs and screenshots, my build comparison and a README I write; it is published as `proofs/QubesOS__qubes-gui-daemon__199-revision`.

## Text plan

- Title: the new subject plus the tag, "shmoverride: keep mapping grant refs without privcmd [bug:low]" (title.txt; old title said "grant-ref mode", which isn't a term the code uses).
- Visible: who loses windows and when (an X server without privcmd access, as the hardening in #9717 would create for a GUI domain; a default install isn't affected), the cause in one or two sentences, the change. No security claim.
- Fold `Testing and verification`: three to five sentences, where it ran, the three-arm result (`running without override` / `running with shm file ...` / `running without override`; `qubes-guid` exits / shows the xterm / exits), the MFN probe's EINVAL, the privcmd-accessible check, not tested (a real sys-gui qube with a root-only privcmd; dom0's own running X server with the new library), proof link. Screenshots behind the link only.
- Last lines: `Related to QubesOS/qubes-issues#9717`, then the disclosure sentence I add from the records.
