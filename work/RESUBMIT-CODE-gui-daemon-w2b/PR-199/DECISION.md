# QubesOS/qubes-gui-daemon#199: rewrite

Decision: rewrite. The fix stays, the test harness and the cleanup change go.

## The PR as it is (head 5d74d55e, tree e0a50f33)

`git diff --shortstat origin/main...pr199`: 3 files changed, 247 insertions(+), 7 deletions(-).
Nobody has commented on or reviewed it (GitHub snapshot of 2026-12-15T11:00:23Z).
The code and commit message were written by Claude Opus 5.5 (RESUBMIT-ATTRIB).

| File | Lines | What it does |
|---|---|---|
| `shmoverride/shmoverride.c` | +18 -6 | keeps the override active when `xc_interface_open()` fails, refuses MFN mappings without a handle, flips the inverted cleanup check |
| `shmoverride/Makefile` | +14 -1 | new `check` target with UBSan |
| `shmoverride/test-shmoverride.c` | +215 | new C test harness with stubbed Xen libraries |

`style-check --kind shape`: FAIL test-ratio (134 test code lines for 9 non-test lines).

## Why rewrite

- Owner: `try_init()` opens the libxenctrl handle and decides whether the override runs. `mmap_mfns()` is the only user of the handle. The fix needs exactly those two places and nothing else computes the same thing.
- The repository has no C test harness. Its guide says C changes are checked by a `-Werror` build and a live dom0 or GUI domain run. A 215-line harness with stubbed libraries is new machinery the maintainer would have to carry (C3.2, C4.3), and it fails the test-ratio check.
- The inverted check in the cleanup path is a separate defect that is also on `main`. `xc_interface_close(NULL)` returns 0 (Xen 4.19 `tools/libs/ctrl/xc_private.c`), so the inversion only leaks a handle that was opened when a later step fails. The PR doesn't make it worse. The commit message needed "Also" for it, which is the sign of a second change (C1.6). It goes into a tracker note.
- The guard in `mmap_mfns()` stays. Without it, a request to map MFNs on an X server that has no handle would pass NULL to `xc_map_foreign_pages()`. `qubes-guid` accepts `MSG_MFNDUMP` only in dom0 (`xside.c`, `handle_mfndump()`), and current Linux, Windows and stubdomain agents send `MSG_WINDOW_DUMP` (grant references). The new state "override active, no handle" exists only because of this change, so its one consumer must handle it.

## Should it exist (C0)

QubesOS/qubes-issues#9717 (filed by adrelanos, labelled `security`, `P: default`) proposes tighter permissions on the `/dev/xen` devices. With a root-only privcmd, an X server that can't open it would lose qube windows too, because `shmoverride.so` turns itself off; this change keeps grant mappings working there. marmarek answered on 11 Dec about the related kernel part. No security claim is made for this PR: it changes no permission and shows no boundary crossing. It stays `[bug:low]`.

## Revision

One commit, `shmoverride/shmoverride.c` only: `1 file changed, 11 insertions(+), 2 deletions(-)` (before: 3 files, 247+ 7-; 13+ 5- until round 2 of the council, when `try_init()` kept its braces). Commit `681f5f3a`, tree `6b6f4e38`. The commit message is rewritten from the posted one without the cleanup and test paragraphs, with the bare issue line.

Verified on Qubes OS 4.3.2 on real hardware with RPMs built from `main`, this commit and `main` again (`proof-for-publish/QubesOS__qubes-gui-daemon__199-revision/`): an X server without privcmd access shows the qube's window only with this commit; MFN requests get EINVAL.
