# Audit Summary — Chunk Q44-G-0021

- **Chunk:** `Q44-G-0021` (`tree: r44`, `class: G`, `670` lines across `qubes-gui-daemon/shmoverride/X-wrapper-qubes.c:1-46`, `Xwayland-wrapper.in:1-4`, `shmoverride.c:1-620`)
- **Comparison tree (`r43`):** Byte-for-byte identical across all 3 chunk files and `qubes-gui-daemon/include/shm-args.h`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Exact Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** `13`
- **clean:** `9` (`X-wrapper-qubes.c:main`, `Xwayland-wrapper.in:<script-main>`, `shmoverride.c:shm_segsz_mfns`, `shm_segsz_grant_refs`, `cmp_strings`, `parse_display_name`, `get_display`, `initfunc`, `descfunc`)
- **lead:** `4` (`shmoverride.c:mmap_mfns`, `mmap_grant_refs`, `assign_off`, `try_init` — covering `2` distinct leads in `FINDINGS.md`)
- **unreachable:** `0`
- **not-built:** `0`

## Leads Grouped by Confidence (`FINDINGS.md`)

### High Confidence (0)
- None

### Medium Confidence (2)
1. **`LEAD Q44-G-0021-01`** (`qubes-gui-daemon/shmoverride/shmoverride.c:91`, covering `mmap_mfns` and `mmap_grant_refs`): Unbounded per-domain foreign-page (`MSG_MFNDUMP` via `/dev/xen/privcmd`) and grant-ref (`MSG_WINDOW_DUMP` via fresh `/dev/xen/gntdev` fd per window) mappings in dom0/GuiVM `Xorg` allow an untrusted guest to exhaust unswappable dom0/GuiVM kernel page tables and `gntdev` slab/balloon memory and OOM-kill `Xorg`, crashing the graphical session for all qubes. **Status:** New (not in `history.tsv` or `ref/tracker/`); present identically in `r43`.
2. **`LEAD Q44-G-0021-02`** (`qubes-gui-daemon/shmoverride/shmoverride.c:572`, covering `try_init`, `assign_off`, and interposed `fstat`/`mmap`): Failed `try_init()` after `real_fstat(gntdev_fd, &global_buf)` (line `504`) logs `"running without override"` and sets `shm_args = NULL` without zeroing `global_buf`, leaving `fstat`/`assign_off` (`427`) and `mmap` (`194`) armed to crash Xorg/Xwayland with a NULL pointer dereference (`SIGSEGV`) on the first `/dev/xen/gntdev` descriptor (alongside the inverted `if (!xc_hnd)` bug at line `575`). **Status:** Latent NULL deref previously noted in `ref/tracker/audit/phase1/gui-daemon.md:133` and inverted `!xc_hnd` / privcmd failure addressed by open PR `QubesOS/qubes-gui-daemon#199` and `ADV:43`, **but clearing `global_buf` / checking `if (!shm_args)` remains unpatched in both**; present identically in `r43`.

### Low Confidence (0)
- None

## Local-Only / Defense-in-Depth Notes (Not Guest-Reachable)
- `shmoverride.c:125-131` (`shm_segsz_mfns`): Missing `count == 0`, `off >= XC_PAGE_SIZE`, and underflow guards (blocked for untrusted guests by `xside.c:4119,4128,4153`; already tracked in `ADV:43`).
- `shmoverride.c:195,202` (`mmap` inter-function hook): `len == shm_segsz_*()` does not reject `len == 0` error sentinel (blocked for guests by `xside.c` count caps and Xorg's prior `fstat` -> `assign_off` check).
- `shmoverride.c:541` (`try_init`): `open(__shmid_filename, ...)` lacks `O_NOFOLLOW` (unlike `xside.c:5274`).
- `shmoverride.c:611-613` (`descfunc`): `close(idfd)` releases `flock` before `unlink(shmid_filename)`.
