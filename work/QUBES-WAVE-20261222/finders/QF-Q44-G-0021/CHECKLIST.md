# Bug-Class Sweep Checklist — Chunk Q44-G-0021

Chunk: `Q44-G-0021` (`r44`, class `G`, 670 lines, 13 listed functions plus inter-function `ASM_DEF`/`STAT` interposed hooks `mmap`, `mmap64`, `munmap`, `fstat`, `fstat64`, `__fxstat`, `__fxstat64`).
Files:
- `qubes-gui-daemon/shmoverride/X-wrapper-qubes.c:1-46`
- `qubes-gui-daemon/shmoverride/Xwayland-wrapper.in:1-4`
- `qubes-gui-daemon/shmoverride/shmoverride.c:1-620`

## a. C Memory & Integer Safety
- **Checked:**
  - `X-wrapper-qubes.c:34-46`: No dynamic allocations, pointer arithmetic, or integer calculations; `putenv` uses a compile-time string literal.
  - `shmoverride.c:91-113` (`mmap_mfns`): `calloc(shm_args_mfns->count, sizeof(xen_pfn_t))` checks for NULL; widens `uint32_t mfns[i]` to `xen_pfn_t`; adds `shm_args_mfns->off` to page-aligned `map`.
  - `shmoverride.c:125-131` (`shm_segsz_mfns`): Upper-bounds `count <= MAX_MFN_COUNT` (`98304 * 4096UL = 402,653,184`, no overflow), but omits `count == 0`, `off >= XC_PAGE_SIZE`, and `off >= count * XC_PAGE_SIZE`, allowing `size_t` underflow if `shm_args` contains malformed local values. Not guest-reachable through `qubes-guid` because `xside.c:4119,4128,4153` enforces `num_mfn <= MAX_MFN_COUNT`, `off < 4096`, and `num_mfn * 4096 >= image_width * image_height * 4 + off` without 32-bit overflow (`16384 * 6144 * 4 + 4095 < INT32_MAX`). Already patched as defense-in-depth in tracker `ADV:43` (`S4-05`).
  - `shmoverride.c:133-139` (`shm_segsz_grant_refs`): Upper-bounds `count <= MAX_GRANT_REFS_COUNT` (`98304 * 4096UL`, no overflow).
  - `shmoverride.c:194-208` (`mmap` inter-function block): Checks `len == shm_segsz_mfns(shm_args)` and `len == shm_segsz_grant_refs(shm_args)` without rejecting `len == 0` (the error sentinel returned when `count > MAX_*_COUNT`). If a local `qubes`-group process wrote `count > MAX_MFN_COUNT` into `shm.id.$DISPLAY` and invoked `mmap(..., len=0)` directly, `mmap_mfns()` would read `mfns[i]` past `SHM_ARGS_SIZE`. Not guest-reachable because `xside.c` caps `count` and Xorg `ProcShmAttachFd` calls `fstat` -> `assign_off()` first (rejecting `s == 0`).
  - `shmoverride.c:219-229` (`munmap` inter-function block): Guards `if (len > SIZE_MAX - XC_PAGE_SIZE) abort();` before `len + (addr_int - rounded_addr)` (`addr_int - rounded_addr < XC_PAGE_SIZE`).
  - `shmoverride.c:313-358` (`parse_display_name`): Safely checks `ptr + 1` ASCII digit, at most one `.` followed by 1-2 digits, and `strtoul` `errno` + `<= INT_MAX`.
  - `shmoverride.c:360-423` (`get_display`): `getdelim(&ptr, &size, 0, f)` handles arbitrary argument lengths; `free(ptr)` and `fclose(f)` execute on all paths.
  - `shmoverride.c:425-444` (`assign_off`) & `194` (`mmap`) & `504,572-598` (`try_init`): **FOUND (`LEAD Q44-G-0021-02`)** — NULL pointer dereference of `shm_args->type` when `try_init()` fails after `real_fstat(gntdev_fd, &global_buf)` and sets `shm_args = NULL` without zeroing `global_buf`.
  - `shmoverride.c:531-535` (`try_init`): `snprintf` into `__shmid_filename` (`SHMID_DISPLAY_MAXLEN == 20`) checks truncation (`>= sizeof __shmid_filename`).
  - Format strings: All `fprintf`/`snprintf` calls use compile-time constant format strings.

## b. Shared Memory & Double-Fetch
- **Checked:**
  - `shm_args` (`shmoverride.c:80, 565`) maps `/var/run/qubes/shm.id.$DISPLAY` (`0660 root:qubes` in `/run/qubes` `2770 root:qubes`), accessible only to dom0/GuiVM `root` and group `qubes` (`qubes-guid`), never mapped by untrusted guests.
  - Inter-process serialization: `xside.c:3991-4039` holds `flock(LOCK_EX)` on `/run/qubes/appviewer.lock` (`inter_appviewer_lock`) around `memcpy(g->shm_args)`, zero-fill of tail bytes, `xcb_shm_attach_fd_checked`, `xcb_aux_sync`, and `xcb_request_check`, preventing concurrent `qubes-guid` instances from mutating `shm_args` while Xorg runs `fstat` and `mmap`.
  - Guest composition buffers mapped by `mmap_mfns()` (`104`) and `mmap_grant_refs()` (`122`) are mapped `PROT_READ` only (also enforced at `mmap()` line `184`), preventing Xorg writes into guest memory; Xorg reads only pixel contents for display rendering.
  - Non-guest-reachable note: `shmoverride.c` reads `shm_args->type`, `count`, and `off` multiple times across `fstat` -> `mmap` -> `mmap_mfns` without snapshotting into local variables; safe under `inter_appviewer_lock` among trusted `qubes-guid` processes.

## c. Path, Filename & Filesystem Safety
- **Checked:**
  - `X-wrapper-qubes.c:29-42`: Hardcoded absolute root-owned Xorg paths (`/usr/libexec/Xorg`, `/usr/libexec/Xorg.bin`, `/usr/bin/Xorg`); binary is installed non-setuid (`0755 root:root` in `gui-daemon.spec.in:175`, `debian/qubes-gui-daemon.postinst`, `archlinux/qubes-gui-daemon.install`).
  - `shmoverride.c:365`: `/proc/self/cmdline` opened with `O_RDONLY | O_NOCTTY | O_CLOEXEC`.
  - `shmoverride.c:501-510`: `/dev/xen/gntdev` opened with `O_PATH | O_CLOEXEC | O_NOCTTY` and verified `S_ISCHR(global_buf.st_mode)`.
  - `shmoverride.c:531-563`: `__shmid_filename` formatted as `/var/run/qubes/shm.id.%d` from validated non-negative integer `display`; opened with `O_RDWR | O_CLOEXEC | O_CREAT | O_NOCTTY` (`0600`), locked via `flock(LOCK_EX | LOCK_NB)`, resized with `ftruncate`, and permissions set via `fchmod(idfd, 0660)`.
  - Minor local-only hygiene notes (no guest boundary): `shmoverride.c:541` omits `O_NOFOLLOW` (unlike `xside.c:5274`); `descfunc()` (`611-613`) calls `close(idfd)` before `unlink(shmid_filename)`, releasing `flock` briefly before unlink during local Xorg shutdown.

## d. Protocol Framing & Escaping
- **Checked:**
  - `shmoverride.c` does not directly parse guest vchan wire framing; `xside.c` validates wire headers/lengths and copies structured `shm_args_hdr` + `shm_args_mfns` / `shm_args_grant_refs` into `shm_args`.
  - Struct alignment and buffer sizing verified in `include/shm-args.h:29-55`: `sizeof(struct shm_args_hdr) == 8`, so `shm_args_grant_refs` (containing `uint64_t off`) is 8-byte aligned; `SHM_ARGS_SIZE == 397,312` (`97 * 4096`) exceeds both `SHM_ARGS_MFNS_MAX_LEN` (`393,232`) and `SHM_ARGS_GRANT_REFS_MAX_LEN` (`393,240`), enforced by `_Static_assert(SHM_ARGS_SIZE % XC_PAGE_SIZE == 0)` (`564`).
  - `get_display()` (`360-423`) parses NUL-delimited `/proc/self/cmdline` via `getdelim` and `bsearch` against 76-entry `opts_with_args[]` (`231-309`, verified strictly sorted in ASCII/`strcmp` order).

## e. Command & Option Injection (Shell/C/Python)
- **Checked:**
  - `X-wrapper-qubes.c:35-42`: Uses `putenv("LD_PRELOAD=" SHMOVERRIDE_LIB_PATH)` with compile-time path (`Makefile:33`) and `execv` directly (no shell); not setuid.
  - `Xwayland-wrapper.in:3-4`: `export PATH="${PATH#*/wrappers:}"` and `exec env LD_PRELOAD="@SHMOVERRIDE_LIB_PATH@" Xwayland "$@"` properly quote all expansions; utility name `Xwayland` precedes `"$@"`, preventing `env` option injection. (Minor local-only edge case: if `PATH` holds `/usr/libexec/qubes/wrappers` without a trailing colon, `#*/wrappers:` does not strip it; no guest input reaches `PATH`.)
  - `shmoverride.c:486`: Calls `unsetenv("LD_PRELOAD")` in `try_init()` so Xorg child processes do not inherit `shmoverride.so`.

## f. Policy, Authorization & State Machine
- **Checked:**
  - `shmoverride.c:177-189`: Interception requires `S_ISCHR`, exact `st_dev`/`st_ino`/`st_rdev` match against `/dev/xen/gntdev`, `(prot & (PROT_READ|PROT_WRITE|PROT_EXEC)) == PROT_READ`, `flags == MAP_SHARED` (rejecting `MAP_FIXED` and `MAP_PRIVATE`), and `offset == 0`.
  - Domain isolation: `xside.c:3982` always overwrites `shm_args->domid = g->domid` (ignoring guest `untrusted_shmcmd.domid`), and `xside.c:4016` binds `gref->refs[i].domid = g->domid`; Xen hypervisor refuses cross-domain MFNs/grants (verified in tracker Trace 59).
  - **FOUND (`LEAD Q44-G-0021-02`)**: State machine bug in `try_init()` (`504, 572-598`) leaves `global_buf` armed while transitioning to disabled state (`shm_args = NULL`), causing `fstat`/`assign_off` (`456, 427`) and `mmap` (`194`) to crash Xorg/Xwayland with NULL pointer dereference.

## g. Network & Firewall
- **Checked:** Not applicable; chunk contains no networking, socket routing, DNS, or nftables/iptables firewall code.

## h. Error Paths & Resource Exhaustion
- **Checked:**
  - **FOUND (`LEAD Q44-G-0021-01`)** in `shmoverride.c:91-113` (`mmap_mfns`) and `115-123` (`mmap_grant_refs`) paired with `xside.c:3249,3974-4037,4092-4267`: No per-domain or global cumulative cap on mapped foreign pages or grant-ref pages inside dom0/GuiVM `Xorg`. An untrusted guest can create thousands of unmapped windows via `MSG_CREATE` and attach `MAX_MFN_COUNT` (98,304) foreign pages per window via `MSG_MFNDUMP` (repeating one 4 KiB guest GFN, using `/dev/xen/privcmd` with no `gntdev.limit`) or fresh `/dev/xen/gntdev` mappings via `MSG_WINDOW_DUMP` (`xside.c:4004` opens a new `gntdev` fd per window, bypassing per-fd `gntdev.limit`), exhausting unswappable dom0/GuiVM kernel page tables and `gntdev` kernel slab/ballooned memory until the OOM killer terminates `Xorg` (crashing the desktop for all qubes).
  - **FOUND (`LEAD Q44-G-0021-02`)** in `shmoverride.c:458-599` (`try_init`) and `425-444` (`assign_off`) and `194` (`mmap`): Cleanup path fails to zero `global_buf` (causing SIGSEGV on any later `gntdev` `fstat`/`mmap`), has inverted `if (!xc_hnd)` at line `575` (calling `xc_interface_close(NULL)` when `xc_interface_open` fails and leaking `xc_hnd` when a later step fails), and leaves unused handle `xgt` open on cleanup failure (`522, 572-598`).
  - Legacy `#else` (`!XENCTRL_HAS_XC_INTERFACE`, not built on Xen 4.x): static `int xc_hnd` defaults to `0`, so `if (xc_hnd >= 0)` at line `581` would close fd `0` if cleanup ran before `xc_interface_open()`.

## i. Historical QSB & Duplicate Check
- **Checked `/srv/lanes/qubeswave/history.tsv` (636 rows) and `/srv/lanes/qubeswave/ref/tracker/`:**
  - Historical `qubes-gui-daemon` QSBs (`QSB-010`, `011`, `013`, `026`, `034`, `072`, `073`, `127`, `128`, `132`) all concern `xside.c` clipboard, `override_redirect`, or vchan — none cover `shmoverride/`.
  - Open PR `QubesOS/qubes-gui-daemon#199` (`shmoverride: keep mapping grant refs without privcmd`, related to `#9717`) fixes `xc_interface_open()` failing in non-root GuiVM and the inverted `if (!xc_hnd)` at line `575`, **but does NOT fix clearing `global_buf` or checking `shm_args != NULL` in `assign_off`/`mmap`** on remaining `cleanup:` failure paths (`xengnttab_open`, `get_display`, `open`, `flock`, `ftruncate`, `fchmod`, `mmap`).
  - Tracker advisory `ADV:43` (`S4-05`, `qubes-gui-daemon-{main,r43}.patch`) fixes `shm_segsz_mfns()` underflow and inverted `if (!xc_hnd)`, **but also does NOT clear `global_buf` or guard `shm_args != NULL`**.
  - Tracker `audit/phase1/gui-daemon.md:133` previously noted the `global_buf` / `shm_args = NULL` NULL deref as a latent trace-only defect.
  - `LEAD Q44-G-0021-01` (unbounded per-domain foreign-page / grant-ref mapping exhaustion in dom0/GuiVM Xorg via `mmap_mfns` and `mmap_grant_refs`) is **NEW** — absent from `history.tsv` and `ref/tracker/`.
  - `r43` comparison: `X-wrapper-qubes.c`, `Xwayland-wrapper.in`, `shmoverride.c`, and `include/shm-args.h` are byte-for-byte identical in `r43` and `r44`.
