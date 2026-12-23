# Security Audit Checklist — Chunk Q43-D-0007

Chunk: `qubes-gui-daemon/gui-daemon/xside.c:3578-4461` (`r43`, class `R43D`, 25 functions, 884 lines)

## a. C memory & integer safety
- **Checked:**
  - `qubes_xcb_send_xen_fd` (`xside.c:3734-3777`): `shm_args_len <= SHM_ARGS_SIZE` verified before `memcpy` and zero-fill `memset`; `malloc(s->count * sizeof(struct ioctl_gntdev_grant_ref) + offsetof(struct ioctl_gntdev_map_grant_ref, refs))` has `s->count <= MAX_GRANT_REFS_COUNT (98304)` so `98304 * 8 + 16 = 786448` cannot overflow `size_t`.
  - `handle_mfndump` (`xside.c:3864-3905`): `num_mfn <= MAX_MFN_COUNT (98304)`, `width <= MAX_WINDOW_WIDTH (16384)`, `height <= MAX_WINDOW_HEIGHT (6144)`, `off < 4096`. `num_mfn * 4096 <= 402,653,184` and `width * height * 4 + off <= 402,657,279` both fit cleanly in signed 32-bit `int` without signed or unsigned overflow. `mfns_len = num_mfn * SIZEOF_SHARED_MFN <= 393,216` fits in `SHM_ARGS_SIZE`.
  - `handle_window_dump_body_grant_refs` (`xside.c:3916-3947`): `static_assert(MAX_GRANT_REFS_COUNT < INT32_MAX / 4096)` and `untrusted_wd_body_len <= MAX_GRANT_REFS_COUNT * SIZEOF_GRANT_REF` plus `% SIZEOF_GRANT_REF == 0` guard `refs_len`, `calloc`, and `img_data_size = count * 4096`.
  - `handle_window_dump` (`xside.c:3986-4008`): `width <= 16384`, `height <= 6144`, `width * height * 4 <= 402,653,184` (no int overflow); `img_data_size >= width * height * 4` verified before mapping.
  - `handle_message` (`xside.c:4081-4086, 4107-4110`): checks `untrusted_len < MSG_WINDOW_DUMP_HDR_LEN` before subtracting `untrusted_len - MSG_WINDOW_DUMP_HDR_LEN` (no unsigned underflow). On `MSG_MFNDUMP`, under protocol < 1.6 `CHECK_LEN` only warns, but `handle_mfndump` reads exact fixed `sizeof(untrusted_shmcmd)` and sanitized `mfns_len = num_mfn * 4`, never trusting `hdr.untrusted_len` for allocation or `read_data`.
  - `send_xconf` (`xside.c:4173-4190`): `struct msg_xconf` consists of four `uint32_t` fields with no struct padding; all four are initialized before `write_struct`.
  - `guid_fs_flag` (`xside.c:4125-4131`): fixed `snprintf(buf, 256, ...)` with trusted inputs.
  - `parse_cmdline_config_path` (`xside.c:4365-4371`): bounded `strncpy` + explicit NUL + `strcmp` truncation check.
  - `parse_cmdline_prop` (`xside.c:4409, 4415, 4433-4453`): **FOUND LEAD (`Q43-D-0007-03`, known ADV-27 / PR #191):** `value_c = malloc(nelements * 4)` allocates 4 bytes per element for `long *value_c` (8 bytes per element on x86_64), causing heap buffer overflow on `c:` cardinal properties in setuid-root `qubes-guid` before privilege drop (local `root:qubes` CLI only; outside guest->dom0 threat model). Also missing NULL checks on `strdup(value)` (L4409) and `malloc(sizeof(Atom))` (L4415), and `assert(i == nelements)` (L4449) aborts on leading/trailing/consecutive commas.
  - `print_backtrace` (`xside.c:4162`): `backtrace_symbols()` return value not checked for NULL (local-only debug exit path under `log_level > 1`, not security-relevant).

## b. Shared memory & double-fetch
- **Checked:**
  - `qubes_xcb_send_xen_fd` (`xside.c:3728-3785`): copies `shm_args` into shared `/var/run/qubes/shm.id.<display>` (`g->shm_args`), zeroes trailing bytes (`SHM_ARGS_SIZE - shm_args_len`), overwrites `shm_args->domid = g->domid`, holds `inter_appviewer_lock(g, 1)` across `memcpy`, `xcb_shm_attach_fd_checked`, `xcb_aux_sync`, and `xcb_request_check` before unlocking at L3785. This prevents cross-VM races on `g->shm_args`.
  - `shmoverride.c` (`mmap` L140-209, `fstat` L445-456) and `xside.c:3752-3773`: `shm_args->type` and `count` come from `qubes-guid` (trusted), and `dup_fd` is passed over Unix socket `SCM_RIGHTS` via `xcb_shm_attach_fd_checked` (which closes `dup_fd` in libxcb). In `shmoverride.c`, `mmap_grant_refs` maps guest grant pages `PROT_READ` only (`MAP_SHARED`).
  - `handle_mfndump` (`xside.c:3849`): refuses `MSG_MFNDUMP` when `!g->in_dom0`. Note that `handle_mfndump` and `handle_window_dump` both detach any existing `vm_window->shmseg` first via `release_mapped_mfns`.
  - Double-fetch / TOCTOU: guest pages mapped into Xorg are pixel buffers read as `ZPixmap` data (`PROT_READ`), never parsed as control structures by `qubes-guid`. No double-fetch vulnerability found in this chunk.

## c. Path, filename & filesystem safety
- **Checked:**
  - `guid_fs_flag` (`xside.c:4125-4131`) and `unset_alive_flag` (`xside.c:4134-4137`): operates on `/run/qubes/guid-running.<domid>` with trusted constant `"running"` and integer `ghandles.domid`.
  - `qubes_xcb_send_xen_fd` (`xside.c:3750`): opens `gntdev` relative to pre-opened `g->xen_dir_fd` (`/dev/xen` with `O_DIRECTORY`) using `O_RDWR|O_CLOEXEC|O_NOCTTY`.
  - `parse_cmdline_config_path` (`xside.c:4365-4371`): local dom0 CLI `-C` path only, bounded to 64 bytes with NUL termination.
  - No guest-controlled path, filename, or symlink dereference exists in this chunk.

## d. Protocol framing & escaping
- **Checked:**
  - `handle_message` (`xside.c:4023-4122`): enforces allowlisted `msg_hdr.type` values, rejects duplicate `MSG_CREATE` window IDs (`L4040-4046`), rejects non-`MSG_CREATE` messages for nonexistent windows (`L4048-4054`), and applies `CHECK_LEN` or header-minimum checks to every message type.
  - `bad_length` (`xside.c:3810-3824`): terminates for protocol >= 1.6; for protocol < 1.6 warns and lets handlers proceed, which is safe because all fixed-size handlers read `sizeof(struct msg_*)` and `handle_mfndump` validates `num_mfn <= MAX_MFN_COUNT` independently of `untrusted_len`.
  - `get_protocol_version` (`xside.c:4194-4231`): requires `version_major == PROTOCOL_VERSION_MAJOR` and clamps `version_minor` to `min(version_minor, PROTOCOL_VERSION_MINOR)`.
  - `txrx-vchan.c`: `read_data` loops until exact `size` bytes are read (no partial read bugs).

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `get_protocol_version` (`xside.c:4208-4229`): calls `system(message)` on protocol major mismatch with `kdialog`/`zenity` path, `--sorry`/`--error --text`, `%u` integers `version_major`/`version_minor`, and `g->vmname`. Verified `g->vmname` is passed by trusted dom0 (`-N`) and validated by Qubes VM naming rules (`[a-zA-Z0-9_-]`), never guest-controlled; `snprintf` truncation triggers `abort()`.
  - No other `system()`, `popen()`, `exec*()`, or shell invocation exists in this chunk.

## f. Policy, authorization & state machine
- **Checked:**
  - `handle_map` (`xside.c:3582-3640`): **FOUND LEAD (`Q43-D-0007-01`, known PR #201 / `qubes-issues#10465`):** for override-redirect windows, `handle_map` calls `map_vm_window()`, then `do_shm_update()`, then `if (restack_windows(g, vm_window) == -1) XRaiseWindow(g->display, vm_window->local_winid);`. Because `restack_windows()` (`xside.c:3549-3555`) breaks as soon as `children_list[i] == vm_window->local_winid`, any window already below an active screensaver in the root stacking order (created before screen lock, or previously unmapped after being restacked below the lock screen) causes `restack_windows()` to return `-1`, making `handle_map()` raise the untrusted qube popup above the lock screen. Also note `map_vm_window()` runs before `restack_windows()`, briefly mapping the popup above the locker if newly created above it.
  - `handle_map` (`xside.c:3601-3614`): `transient_for` is validated via `list_lookup(g->remote2local, ...)` so a guest can only reference its own windows, never another VM's or dom0's windows.
  - `handle_map` (`xside.c:3616-3625`) & `handle_unmap` (`xside.c:3644-3660`): `handle_unmap` calls `XWithdrawWindow` without clearing `map_request_pending` or `local_frame_winid`, preserving `validate_override_redirect()` QSB-132 protections against turning a WM-managed window into an override-redirect window.
  - `handle_dock` (`xside.c:3665-3691`): refuses already-mapped windows and clears `override_redirect` before docking. Omitting `if (g->invisible) return;` is non-default (`-I` is unused in Qubes) and `process_xevent_xembed` guards `XMapWindow` with `!g->invisible`.
  - `handle_unmap` (`xside.c:3658-3659`): skips `release_mapped_mfns` for `FULLSCREEN_WINDOW_ID` (0), preserving `g->screen_window` SHM when windows rely on whole-screen composition.

## g. Network & firewall
- **Checked:** Not applicable — `xside.c` is the dom0/GuiVM X11 GUI daemon communicating over Xen vchan and local X11/XCB sockets; it has no network interfaces, firewall rules, or conntrack state.

## h. Error paths & resource exhaustion
- **Checked:**
  - `qubes_xcb_send_xen_fd` (`xside.c:3719-3799`): **FOUND LEAD (`Q43-D-0007-02`, tracked in `proofs/QubesOS__qubes-gui-daemon__window-dump-grant-cap/`):** each `MSG_WINDOW_DUMP` (or `MSG_MFNDUMP`) opens a new `/dev/xen/gntdev` fd, invokes `IOCTL_GNTDEV_MAP_GRANT_REF` for up to 98,304 grant refs (even aliasing a single guest page up to 64x), and attaches a persistent VMA in the shared dom0/GuiVM `Xorg` process via `xcb_shm_attach_fd_checked`. Neither `qubes_xcb_send_xen_fd`, `handle_window_dump`, nor `handle_create` caps the number of windows, active SHM segments (`vm.max_map_count` VMAs in Xorg), or cumulative mapped grant pages per qube. A compromised qube can exhaust Xorg's VMA table, `gntdev`/Xen grant maptrack slots, or dom0 kernel memory (causing cross-qube GUI DoS or Xen grant mapping failures for other qubes).
  - `qubes_xcb_send_xen_fd` (`xside.c:3751, 3766`): `err(1, ...)` exits while holding `inter_appviewer_lock`, which is safe because the OS releases `flock` when the process exits and fd closes. `xcb_shm_attach_fd_checked` consumes and closes `dup_fd` internally in `libxcb`. On XCB error (`L3794-3798`), `qubes_xcb_handler` logs via `dummy_handler` and `shmseg` is reset to `QUBES_NO_SHM_SEGMENT`.
  - `inter_appviewer_lock` (`xside.c:3702`): `flock` without `EINTR` retry only exits this VM's `qubes-guid` if interrupted by `SIGHUP`, not a cross-qube DoS.
  - `dummy_signal_handler` (`xside.c:4140-4144`): calls `unset_alive_flag()` -> `guid_fs_flag()` -> `snprintf()` inside a signal handler (technically not async-signal-safe), but `SIGTERM`/`SIGUSR1` come only from trusted dom0/GuiVM management processes.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-026, QSB-072, QSB-073, QSB-128, QSB-132** (override-redirect border bypass / WM state confusion): checked `handle_map`, `handle_unmap`, `handle_dock`, `validate_override_redirect`, and `do_shm_update`. The QSB-128 and QSB-132 fixes (`map_request_pending`, `local_frame_winid`, `XWithdrawWindow`, `do_shm_update` border check) are present in `r43` `xside.c`.
  - **QSB-011, QSB-013, QSB-127** (clipboard): `inter_appviewer_lock` and `handle_message` dispatch for `MSG_CLIPBOARD_DATA` checked; no regression in this chunk.
  - **Open PR `QubesOS/qubes-gui-daemon#201`** (`43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md`, `proofs/QubesOS__qubes-gui-daemon__201-rebase/`): directly covers Lead `Q43-D-0007-01` (`handle_map` + `restack_windows` raising override-redirect popup above active lock screen). Still unmerged in both `r43` and `r44`.
  - **Tracker held proof `proofs/QubesOS__qubes-gui-daemon__window-dump-grant-cap/`**: directly covers Lead `Q43-D-0007-02` (unbounded per-VM grant page / Xorg VMA mapping via `MSG_WINDOW_DUMP` -> `qubes_xcb_send_xen_fd`). Still unfixed in both `r43` and `r44`.
  - **ADV-27 / `qubes-issues#11330` / open PR `QubesOS/qubes-gui-daemon#191`**: directly covers Lead `Q43-D-0007-03` (`parse_cmdline_prop` `malloc(nelements * 4)` heap buffer overflow for `long *value_c`). Still unmerged in both `r43` and `r44`.
  - **r43 vs r44 delta check**: the only changes between `r43` and `r44` inside chunk lines `3578-4461` are adding `MSG_CLIPBOARD_DATA_IMAGE` dispatch in `handle_message` (`r44` L4291-4294) and `--max-clipboard-image-size` in `longopts`/`usage` (`r44` L4541, 4565, 4598). None of the three leads are fixed in `r44`.
