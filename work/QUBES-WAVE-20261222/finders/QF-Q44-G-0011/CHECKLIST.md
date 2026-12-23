# Bug-Class Audit Checklist: Q44-G-0011 (`qubes-gui-daemon/gui-daemon/xside.c:3447-4274`)

Scope: all 20 functions in `qubes-gui-daemon/gui-daemon/xside.c:3447-4274` (`r44`, verified against `r43` parity).

## a. C memory & integer safety
- `sanitize_string_from_vm` (`xside.c:3450-3467`): In-place loop terminates on NUL; callers guarantee NUL termination (`handle_wmname:3481`, `handle_wmclass:3531,3533`). When `allow_utf8 != 0`, `validate_utf8_char` (`xside.c:3365-3444`) checks each continuation byte before advancing past NUL and returns `0` for invalid bytes (note: `case 0xF4` omits setting `total_size`, returning `0` and failing closed to `'_'`). No OOB read or write.
- `handle_wmname` (`xside.c:3471-3509`): `buf` is `sizeof(untrusted_msg.data) + sizeof(g->vmname) + 3` (`128 + 32 + 3 = 163`), fitting `"[<31>] <127>\0"` (`162 <= 163`). Trailing U+2026 replacement guards `name_len > 3` (`3485`) before `strcmp`/`strcpy` of equal 3-byte length (`"..."`). Minor hardening gap (not guest-triggerable under default UTF-8 dom0 locale): `XTextProperty text_prop` (`3473`) is uninitialized and `Xutf8TextListToTextProperty` return value (`3499`) is unchecked before `XSetWMName`/`XFree(text_prop.value)`.
- `handle_wmclass` (`xside.c:3513-3544`): `res_class` and `res_name` are `64 + 32 + 3 = 99` bytes, fitting `"<31>:<63>\0"` (`96 <= 99`); both untrusted fields are NUL-terminated at index 63 (`3531,3533`) before sanitization.
- `handle_wmhints` (`xside.c:3548-3622`): `size_hints` zeroed with `memset` (`3553`); all `uint32_t` fields bounded `<= MAX_WINDOW_WIDTH` (`16384`) / `MAX_WINDOW_HEIGHT` (`6144`) before narrowing to `int`. Minor signedness mismatch logging `uint32_t` with `%d` (`3564-3606`) and asymmetric omission of `> 0` on `width_inc`/`height_inc` (`3584-3585`).
- `handle_wmflags` (`xside.c:3626-3742`): `Atom state_list[10]` (`3647`) receives at most 3 elements (`maximized_vert`, `maximized_horz`, `demands_attention`). `XClientMessageEvent ev` zeroed (`3695`).
- `restack_windows` (`xside.c:3780-3831`): `Window *children_list` (`3784`) is uninitialized if `XQueryTree` (`3790`) fails (return value unchecked); only reachable on fatal X11 error. Loop casts `children_count` (`unsigned int`) to `int` (`3804`).
- `qubes_xcb_send_xen_fd` (`xside.c:3973-4053`): `shm_args_len <= SHM_ARGS_SIZE` enforced (`3988`). `s->count <= MAX_GRANT_REFS_COUNT` (`98,304`), so `s->count * sizeof(struct ioctl_gntdev_grant_ref) + offsetof(...)` (`98,304 * 8 + 16 = 786,448`) cannot overflow `size_t`. `memset` tail zeroing (`4030-4031`) cannot underflow due to `3988`. Outgoing `struct msg_hdr hdr` (`4042-4046`) initializes all 3 `uint32_t` fields with no uninitialized struct padding leaked over vchan.
- `handle_mfndump` (`xside.c:4092-4162`): `num_mfn <= MAX_MFN_COUNT` (`98,304`), `width <= 16384`, `height <= 6144`, `off < 4096`. `mfns_len = num_mfn * 4 <= 393,216`; `num_mfn * 4096 <= 402,653,184`; `image_width * image_height * 4 + off <= 402,657,279 < INT_MAX`. No integer overflow; `num_mfn == 0 && off > 0` rejected at `4153-4158` before reaching `shmoverride.c:shm_segsz_mfns`.
- `handle_window_dump_body_grant_refs` (`xside.c:4164-4202`): `static_assert`s enforce `sizeof(struct msg_window_dump_grant_refs) == 0` and `MAX_GRANT_REFS_COUNT < INT32_MAX / 4096`; `untrusted_wd_body_len` checked `<= MAX_GRANT_REFS_COUNT * 4` and `% 4 == 0` (`4178-4179`). `*img_data_size = count * 4096 <= 402,653,184`.
- `handle_window_dump` (`xside.c:4218-4267`): Caller (`handle_message:4369`) verifies `untrusted_len >= MSG_WINDOW_DUMP_HDR_LEN` before subtraction. `width <= 16384`, `height <= 6144`, so `image_width * image_height * 4 <= 402,653,184 < INT_MAX`.
- `too_big_window_error` (`4055-4062`), `bad_length` (`4064-4078`), `msg_too_short_error` (`4269-4274`): All use fixed format strings with exact `PRIu32`/`%zu` specifiers; no format string defects.

## b. Shared memory & double-fetch
- `g->shm_args` (`/var/run/qubes/shm.id.<display>`, 0660 root/qubes) is shared strictly between dom0/GuiVM `qubes-guid` processes and dom0 Xorg (`shmoverride.so`), never mapped by guests.
- `qubes_xcb_send_xen_fd` (`xside.c:3991-4039`) holds `inter_appviewer_lock(g, 1)` across `memcpy`/`memset` into `g->shm_args`, `xcb_shm_attach_fd_checked`, `xcb_aux_sync`, and `xcb_request_check`, preventing concurrent `qubes-guid` processes from clobbering `g->shm_args` before Xorg finishes `fstat`/`mmap`.
- `shm_args->domid` (`3982`) and `gref->refs[i].domid` (`4017`) are overwritten with trusted `g->domid`, ignoring guest-supplied `untrusted_shmcmd.domid`; guests cannot map pages of another domain.
- Guest framebuffer pages mapped read-only (`PROT_READ` in `shmoverride.c:101,117`, `read_only=true` in `xcb_shm_attach_fd_checked` at `4035`) are only blitted as raw pixel data via `xcb_shm_put_image` (no trusted control structures read from guest-shared pages).

## c. Path, filename & filesystem safety
- `qubes_xcb_send_xen_fd` (`xside.c:3995,4004`): Uses `fcntl(g->xen_fd, F_DUPFD_CLOEXEC, 3)` on pre-opened `O_PATH` fd (`mkghandles:689`) for MFNs and `openat(g->xen_dir_fd, "gntdev", O_RDWR|O_CLOEXEC|O_NOCTTY)` on pre-opened `O_DIRECTORY` `/dev/xen` fd (`mkghandles:687`) for grant refs; no guest-controlled paths, no symlink traversal.
- `inter_appviewer_lock` (`xside.c:3949-3960`): Operates on pre-opened `g->inter_appviewer_lock_fd` (`/run/qubes/appviewer.lock`, 0660).
- No other filesystem operations exist in `xside.c:3447-4274`.

## d. Protocol framing & escaping
- All message handlers are dispatched by `handle_message` (`xside.c:4277-4380`) after `CHECK_LEN` or explicit minimum-length checks (`4340,4369`).
- Legacy protocol `< 1.6` allows `bad_length` (`4064-4078`) to warn and continue, but every fixed-size handler reads exact `sizeof(struct ...)` bytes and `handle_mfndump` reads `mfns_len = num_mfn * 4` from bounded `num_mfn` rather than trusting `untrusted_len`.
- `handle_wmname` (`3471-3509`) and `handle_wmclass` (`3513-3544`) restrict titles/classes to printable ASCII under default `allow_utf8_titles = 0` (`xside.c:4935`), and `handle_wmclass` unconditionally prefixes both `res_name` and `res_class` with `<vmname>:` (`3535-3536`). Note: when opt-in `allow_utf8_titles = 1` is enabled, `validate_utf8_char` permits C1 controls (`U+0080..U+009F`) and BiDi override characters (`U+202A..U+202E`).

## e. Command & option injection (Shell/C/Python)
- No `system()`, `popen()`, `exec*()`, or shell invocations occur directly in `xside.c:3447-4274`.
- `handle_wmflags:3634` calls `VERIFY(...)`, which invokes `ask_whether_verify_failed` (`xside.c:154-228`) passing trusted `g->vmname` and compile-time macro string `__STRING(...)` directly via `execlp`/`execl` (no shell).

## f. Policy, authorization & state machine
- `handle_wmflags` (`3626-3742`): Enforces `g->allow_fullscreen` on both unmapped (`3649-3665`) and mapped (`3705-3724`) paths; never emits `_NET_WM_STATE_ADD` for `_NET_WM_STATE_FULLSCREEN` when `!g->allow_fullscreen`. Minor non-security bug at `3730`: checks `msg.flags_set & WINDOW_FLAG_DEMANDS_ATTENTION` instead of `flags_all`, so mapped windows cannot clear `DEMANDS_ATTENTION`.
- `handle_unmap` (`3898-3914`): Properly calls `XWithdrawWindow` (ICCCM 4.1.4, QSB-132 / PR #193 fix) and leaves `map_request_pending` intact (fails closed against override-redirect framing races).
- `handle_dock` (`3919-3945`): Rejects mapped windows (`3926`) and clears `override_redirect = 0` (`3936-3938`) before docking into the system tray.
- `handle_map` (`3836-3894`): Enforces `validate_override_redirect` (`3869`) and `force_on_screen` (`3876`) and scopes `transient_for` to `g->remote2local` (`3857`).
- **LEADS FOUND**:
  - `LEAD Q44-G-0011-03` (`restack_windows:3780-3831`, `handle_map:3880-3892`): `restack_windows` stops scanning `XQueryTree` upon hitting `vm_window->local_winid`, returning `-1` whenever the popup is already stacked below an active screen locker (e.g. remapped via `MSG_UNMAP` + `MSG_MAP`), causing `handle_map` to call `XRaiseWindow` above the locker; `handle_map` also maps/draws before restacking. (Already reported in `QubesOS/qubes-gui-daemon#201` / `ADV:43`, still unmerged in `r44` and `r43`.)
  - `LEAD Q44-G-0011-04` (`should_keep_on_top:3746-3775`, `handle_map:3887-3891`): `should_keep_on_top` only protects `override_redirect` windows matching `g->screensaver_names[]` (defaulting solely to `"xscreensaver"` at `xside.c:4923`), leaving default `"xfce4-screensaver"` and non-override-redirect dom0 security prompts (`qrexec-policy-agent`) unprotected against untrusted qube popup overlays. (Already reported in `QubesOS/qubes-gui-daemon#201` / `ADV:43` and `ADV:90` / `ADV:91` / `qubes-issues#6768`, still unfixed in `r44` and `r43`.)

## g. Network & firewall
- Not applicable: `qubes-gui-daemon/gui-daemon/xside.c` handles local Xen vchan GUI messages and local X11/XCB calls only; no sockets, routing, or nftables/firewall rules exist in this chunk.

## h. Error paths & resource exhaustion
- Error paths: `release_mapped_mfns` resets `shmseg = QUBES_NO_SHM_SEGMENT`; `qubes_xcb_send_xen_fd` resets `shmseg = QUBES_NO_SHM_SEGMENT` and frees `error` if `xcb_shm_attach_fd_checked` returns an X11 error (`4048-4052`); `inter_appviewer_lock` exits on `flock` failure (OS releases lock on process exit; glibc `signal()` sets `SA_RESTART` on `SIGHUP`). `handle_mfndump`/`handle_window_dump` call `errx(1)`/`exit(1)` cleanly on invalid inputs.
- **NEW LEADS FOUND**:
  - `LEAD Q44-G-0011-01` (`qubes_xcb_send_xen_fd:3973-4053`, `handle_window_dump:4218-4267`): No per-qube limit on total attached SHM segments or total mapped grant pages across windows (and unmapped windows are accepted). One untrusted qube can attach `MSG_WINDOW_DUMP` (up to `98,304` grant refs / 384 MiB per window, reusing a small set of read-only grant refs) across unmapped windows to: (1) exhaust dom0/GuiVM global `xen-gntdev` / Xen `gnttab_max_maptrack_frames` (`4096` frames = `2,097,152` global entries, filled in ~22 windows or fewer at default `gntdev.limit`), causing **peer qubes' `qubes-guid` processes to crash** on `err(1, "ioctl(IOCTL_GNTDEV_MAP_GRANT_REF)")` at `xside.c:4020-4021` and breaking dom0 vchan/qrexec/blkback/netback grant mappings; (2) exhaust shared dom0 Xorg `vm.max_map_count` (`65,530`) via ~65k `1x1` unmapped windows (1 unmergeable VMA per window, unaffected by `RLIMIT_NOFILE`); and (3) starve global `inter_appviewer_lock` (`/run/qubes/appviewer.lock`) held across `openat`/`ioctl`/`memcpy`/synchronous Xorg `mmap`+`xcb_aux_sync` (`3991-4039`).
  - `LEAD Q44-G-0011-02` (`handle_mfndump:4092-4162`, `qubes_xcb_send_xen_fd:3994-3999`): Deprecated `MSG_MFNDUMP` (deprecated since protocol 1.2) remains unconditionally enabled for all guests in default dom0 (`g->in_dom0 == true`) with no per-qube window/page cap, no mapped-window check, and no duplicate-MFN rejection. Because `SHM_ARGS_TYPE_MFNS` maps foreign pages in dom0 Xorg via `xc_map_foreign_pages` (`/dev/xen/privcmd`, `shmoverride.c:89-110`), a single untrusted qube bypasses `xen-gntdev` and Xen grant maptrack limits completely and can exhaust dom0's 4 GiB RAM (`dom0_mem=max:4096M`) via unswappable kernel page tables (~3,000–4,000 unmapped 384 MiB windows repeating a single guest GFN -> ~2.3–3.1 GiB of L1 PTE pages in dom0 Xorg) or exhaust dom0 Xorg `vm.max_map_count` (`65,530`).

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/` (`qubes-secpack` QSB-010/011/013/026/034/072/073/127/128/132 and `tracker/` advisories `02-HIGH`, `08-MEDIUM`, `23-MEDIUM`, `27-LOW`, `43-LOW`, `47-MEDIUM`, `90-MEDIUM`, `91-MEDIUM`, `06-LOW-DOS`, `28-LOW-LOCAL`, plus `qubes-gui-daemon` PRs `#190`–`#201`).
- Verified fixes already present in `r44` (and `r43`) inside this chunk:
  - QSB-128 (`ADV:02-HIGH`): `handle_map` calls `do_shm_update` after `map_vm_window` (`3880-3886`), and `do_shm_update` draws border even on `1x1`/absent SHM.
  - QSB-132 (`ADV:08-MEDIUM`, merged PR `#193`): `handle_unmap` calls `XWithdrawWindow` (`3911`), and `validate_override_redirect` blocks switching `override_redirect` while `map_request_pending || local_frame_winid`.
- Known unfixed / unmerged items still present in `r44` (and `r43`):
  - `QubesOS/qubes-gui-daemon#201` / `ADV:43`: `restack_windows` early break + pre-map drawing + default `screensaver_names` missing `xfce4-screensaver` (`LEAD Q44-G-0011-03`, `LEAD Q44-G-0011-04`).
  - `ADV:90` / `ADV:91` / `qubes-issues#6768`: `should_keep_on_top` ignoring non-override-redirect dom0 qrexec prompts (`LEAD Q44-G-0011-04`).
- New leads with no match in `history.tsv` or `ref/tracker/`:
  - `LEAD Q44-G-0011-01` (unbounded `MSG_WINDOW_DUMP` grant mappings / Xorg VMA / `inter_appviewer_lock` exhaustion & victim `qubes-guid` `err(1)` crash).
  - `LEAD Q44-G-0011-02` (deprecated `MSG_MFNDUMP` still enabled in dom0 bypassing `gntdev`/maptrack via `privcmd` to OOM dom0 page tables or exhaust Xorg `vm.max_map_count`).
