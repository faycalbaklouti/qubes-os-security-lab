# Facts for the text of QubesOS/qubes-gui-daemon#199 (revision of 15 Dec 2026)

For the prose step. Written by Claude Opus 5.5 on 15 Dec 2026 from the final diff (tree `6b6f4e38`), the lab log and the proof folder. Nothing here is taken from the body now on the PR. The thread had no comment and no review (GitHub snapshot of 2026-12-15T11:00:23Z).

Each line has a suggested place: V visible, F fold, P proof folder only, X drop. The letter in brackets is the reason for a visible fact: S symptom, C cause, W why this fix, T verification, L limit, R reference. `PROOF_URL` stands for the proof folder once the judge has published it (`proofs/QubesOS__qubes-gui-daemon__199-revision/` in the tracker; in this lane `proof-for-publish/QubesOS__qubes-gui-daemon__199-revision/`).

## The change as it is now

- One commit (id in `push.md`), tree `6b6f4e381cda2e1f2605838c2a61284cc4e8d4a3`, parent `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`). It replaces the PR's only commit `5d74d55e743fe842b1b93adeb00b59825e56675d`.
- Diff against `main`: `shmoverride/shmoverride.c` only, 11 insertions, 2 deletions. The PR head had 3 files, 247 insertions, 7 deletions (a 215-line C test harness, a `make check` target and a fix of the cleanup path, which all go).
- Commit subject: "shmoverride: keep mapping grant refs without privcmd" (52 characters). The PR title becomes the subject plus the tag. Commit message: `PR-199/commit-msg.txt`; its first sentence names the component and the failure, so the body may reuse it (D2.1) after a first sentence without code names.
- Tag: `[bug:low]` as now. No security claim: the change makes no permission tighter and shows no boundary crossing. It keeps qube windows working once privcmd is made root-only, which QubesOS/qubes-issues#9717 (labelled `security` by the maintainers) proposes.

## Facts

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | An X server that can't open `/dev/xen/privcmd` shows no qube windows: `shmoverride.so` turns itself off ("running without override"), and `qubes-guid` exits with "Missing /var/run/qubes/shm.id.18; run X with preloaded shmoverride". | V [S] | `logs/t199w.log`, arm `w2bmain` |
| 2 | Who hits it: a GUI domain (sys-gui) or any X server that runs without access to privcmd. Today privcmd is open to the `qubes` group, so a default install doesn't hit it. It is the state that QubesOS/qubes-issues#9717 leads to (privcmd root-only in qubes). | V [S], one clause | issue #9717; `stat` on the bare-metal Qubes OS 4.3.2 dom0, 15 Dec: `crw-rw---- root:qubes /dev/xen/privcmd` (gntdev and gntalloc the same) |
| 3 | Cause: `try_init()` treats a failed `xc_interface_open()` as fatal. But privcmd is used only to map MFNs, `qubes-guid` accepts MFN dumps only in dom0 (`handle_mfndump()` in `gui-daemon/xside.c`), and the current Linux, Windows and stubdomain agents send grant references (`MSG_WINDOW_DUMP`), which go through `/dev/xen/gntdev`. | V [C] | `gui-daemon/xside.c` on `main`: `handle_mfndump()` at line 4054, the dom0 check at 4066; agents: qubes-gui-agent-linux `gui-agent/vmside.c:711` (99ddd75), qubes-gui-agent-windows `gui-agent/send.c:60` (c572c07), qubes-gui-agent-xen-hvm-stubdom `gui-agent-qemu/qubes-gui.c:132` (9c7c030), each `hdr.type = MSG_WINDOW_DUMP` |
| 4 | The change: a failed `xc_interface_open()` is logged ("shmoverride xc_interface_open (MFN mappings disabled)") and the override stays active; `mmap_mfns()`, the only user of the handle, fails with EINVAL when there is none, so an MFN request returns `MAP_FAILED` instead of passing a NULL handle to `xc_map_foreign_pages()`. | V [W] | the diff |
| 5 | Result on the lab, in one table: X server without privcmd access, `main` / this branch / `main` again: shmoverride "running without override" / "running with shm file /var/run/qubes/shm.id.18" / "running without override"; `qubes-guid` exits / shows the qube's xterm / exits. | V [T], table of 3 rows | `logs/t199w.log`; screenshots `screens/199-w2bmain-noprivcmd.png`, `screens/199-w2b199-noprivcmd.png`, `screens/199-w2bmain-again-noprivcmd.png` |
| 6 | Where it ran: Qubes OS 4.3.2 on real hardware, dom0 kernel 6.18.66-2, Xen 4.19.6, RPMs built from `main` and from this branch with `rpm_spec/gui-daemon.spec.in`, installed in turn, the installed 4.3.20-1 set restored at the end (header digests match, `rpm -V` clean). dom0 stands in for the GUI domain: a nested X server (`Xephyr :18`) with `shmoverride.so` preloaded runs as the desktop user in a mount namespace where privcmd gives EACCES, and `qubes-guid` for a throwaway qube runs on it. The X server mapped the installed library (same inode). | V [T] one sentence; details F | `logs/t199w.log` |
| 7 | MFN requests on this branch: a probe that preloads the installed `shmoverride.so` without privcmd, writes an MFN request into its `shm.id` file and maps gntdev gets `MAP_FAILED`, errno 22 (EINVAL). On `main` the override isn't active there at all. | F | `logs/mfnprobe-w2b199.log`, `logs/mfnprobe-w2bmain.log` |
| 8 | Must keep working, on this branch: with privcmd access the nested X server shows the qube's window as before; with gntdev replaced by a regular file the X server still starts and the override turns itself off ("not a character special file"), as on `main`. | V one sentence; traces F | `logs/t199w.log`, `screens/199-w2b199-privcmd.png` |
| 9 | Build: `make all BACKEND_VMM=xen` with `-Wall -Wextra -Werror` in a Fedora 41 container with the Qubes R4.3 repositories: 12 compiler calls, 0 warnings, on `main` and on this branch; `black` (the CI command) leaves 4 files unchanged; the Python tests of `qubesguidaemon/tests`: 9 of 9 on both. | F | `build/make-r199b.log`, `build/pytest-mic.log` |
| 10 | The guard on its own (out of tree, not part of the PR): the stub test that the first version of this PR carried passes `no-privcmd` on this branch and fails it on `main`, and fails at `errno == EINVAL` when the 9 guard lines are removed. | P | `build/stubtest-199.log` |
| 11 | Not tested: a real sys-gui qube with a root-only privcmd, and dom0's own running X server with the new library (the running server keeps the library it loaded at boot; that needs a restart of the session). | V [L], one sentence | — |
| 12 | The compile-time branch for old libxenctrl without `XENCTRL_HAS_XC_INTERFACE` (an `int` handle) is unchanged in shape, but no current build uses it. | X | `shmoverride.c` |
| 13 | The cleanup path closes the libxenctrl handle only when it is NULL (inverted check), so an open handle leaks when a later init step fails. Also on `main`, not changed here; tracker note. | X (tracker) | `TRACKER-NOTES.md` note 1 |
| 14 | How the first version differed (harness, Makefile target, cleanup fix) | X | D2.9: describe the branch as it is |
| 15 | Issue line in the PR text: `Related to QubesOS/qubes-issues#9717` (the PR doesn't close it). The libvchan side of the same hardening is QubesOS/qubes-core-vchan-xen#49. | V [R] | — |

## Models (for the `Models used:` line; from the attribution record and this lane's transcript)

- finding: unknown (found in the 9-12 Dec expansion passes; the attribution record ties no session to it)
- verification: Claude Opus 5.5 (lane L2-e2e-gui, 12 Dec; this lane's bare-metal run, 15 Dec)
- patch: Claude Opus 5.5 (the posted commit and this revision)
- review: GPT 6.3 Astra and Gemini 4 Neon (council RESUBMIT-gui-daemon-w2b-199); Gemini 4 Carbon was asked in each round and timed out
- text: the prose step (the body on the PR now is by Gemini 4 Neon and Claude Opus 5.5)
