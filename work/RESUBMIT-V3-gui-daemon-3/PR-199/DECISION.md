# QubesOS/qubes-gui-daemon#199: decision

Decision: rewrite by removal. The fix in `try_init()` and its guard in `mmap_mfns()` stay; the C test harness, its `make check` target and the unrelated cleanup-path change go. Written by Claude Opus 5.5 (this lane), 16 Dec 2026.

## The PR as it is

Head `5d74d55e743fe842b1b93adeb00b59825e56675d` (tree `e0a50f33`) on `main` `4d8c2519`, one commit, no comment, no review (GitHub snapshot 2026-12-16T06:16:18Z). `git diff --shortstat`: 3 files changed, 247 insertions(+), 7 deletions(-). Code by Claude Opus 5.5 (RESUBMIT-ATTRIB, DEEP-ATTRIB transcript match, session ses_d9bde008affensCqD4iPDaDY5I); the posted body by Gemini 4 Neon and Claude Opus 5.5.

| File | Lines | What it does |
|---|---|---|
| `shmoverride/shmoverride.c` | +18 -6 | keeps the override active when `xc_interface_open()` fails; `mmap_mfns()` refuses MFN requests without a handle; flips the inverted check in the cleanup path |
| `shmoverride/Makefile` | +14 -1 | `make check` with UBSan |
| `shmoverride/test-shmoverride.c` | +215 | C test with stubbed Xen libraries |

## Owner

- Owner: `try_init()` opens the libxenctrl handle (`xc_hnd`) and decides whether the override runs. `mmap_mfns()` is the only user of `xc_hnd`.
- Places changed: `try_init()` (a failed open is logged, not fatal) and `mmap_mfns()` (EINVAL without a handle; the new state "override active, no handle" exists only because of this change, so its one consumer must handle it). The dispatch in `mmap()` already turns NULL into `MAP_FAILED`.
- Siblings: `assign_off()` sizes an MFN request without the handle; the cleanup path doesn't change.
- `#ifdef XENCTRL_HAS_XC_INTERFACE`: 3 places on base, 4 on head; the fourth is the guard, needed because the handle is a pointer in one libxenctrl API and an int in the other, and every test of it in this file uses that pair (style-check WARN same-stmt).

## What goes and why

- The harness: the repository has no C test harness (guide section 3), 215 test lines for 13 non-test lines fail test-ratio, and nobody asked for tests. It stays on the proof page as supporting material, with its result.
- The cleanup-path flip (`if (!xc_hnd)` to `if (xc_hnd)`): a separate defect on `main` (a handle opened before a later init failure leaks; `xc_interface_close(NULL)` is harmless), unchanged by this fix. One problem per PR (C1.6): tracker note.

## Code written in this lane

Lane RESUBMIT-CODE-gui-daemon-w2b made the same reduction on 15 Dec (tree `6b6f4e38`) and tested it on hardware, but its transcript is not readable (it ran on lanes4), so its code counts as unverified. I wrote the change again in this session from the PR's own commit; it differs from `6b6f4e38` only in the one comment line (wording from council round 1).

The hardware run of 15 Dec 13:50Z installed `qubes-gui-daemon-4.4.0-1.w2b199` (RPM still on the host, built 13:29:51Z, after `681f5f3a`/`6b6f4e38` was committed at 13:27:34Z; `shmoverride.so` sha256 `a50d3d842b890c83`, mapped by the X server). Its `shmoverride.so` sections `.text` `8e9f181c7f74c0df`, `.rodata` `9b23f581d12f5e42`, `.data` `12a3ae445661ce5d` are identical to those of an RPM of this commit built here from the spec; `main`'s RPM differs (`adc0cdd1fd8961bc`, `8630f3dc3104b9a1`). So that run executed this commit's code, and its logs and screenshots are reused, not re-run. The PR's stub test, run here on each exact tree: `main` privcmd PASS, no-privcmd FAIL, locked FAIL; this commit privcmd PASS, no-privcmd PASS, locked FAIL (the locked case tests the cleanup flip left out).

## Should it exist

QubesOS/qubes-issues#9717 (by adrelanos, labelled `security`) proposes tighter permissions on `/dev/xen` devices; with a root-only privcmd, an X server that can't open it loses every qube window because `shmoverride.so` turns itself off. This change keeps grant mappings working there. It makes no permission tighter and claims no security impact: `[bug:low]`.

## Size

`git diff --shortstat origin/main`: before 3 files changed, 247 insertions(+), 7 deletions(-); after 1 file changed, 11 insertions(+), 2 deletions(-). Commit `c7ffe6dabef357deacb2e8c7f51cbba9716e4148`, tree `245befb58f4fb415eacfd8cf6a711fba9ff1785a`.
