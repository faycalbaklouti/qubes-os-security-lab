# EXP-U22 Covered-Clean Ledger: GUI Protocol Fuzzing & Source Audit

Audited shipped Qubes OS R4.3.2 packages (`qubes-gui-daemon-4.3.20-1.fc41`, `qubes-gui-agent-linux` `v4.3.21`, `qubes-gui-common-4.3.1-1.fc41`, `xfwm4-4.18.0-4.fc41`, `xorg-x11-server-Xvfb-21.1.23-3.fc41`) and current upstream `main` (`qubes-gui-daemon` `4d8c2519ec70`, `qubes-gui-agent-linux` `2ff799ab8542`, `qubes-gui-common` `f8237f662f1b`) via a 4-hour coverage-guided libFuzzer + ASan/UBSan campaign (`12,947,638` total executions across 11 daemon configurations and 6 agent configurations; `evidence/campaign-stats.txt`) combined with LLVM PC-table coverage verification (`evidence/funcs-guid-main.txt`, `evidence/funcs-agent-main.txt`) and line-by-line review of startup/opt-in paths.

Across all `11,053,858` daemon executions and `29,181` `main` + `26,309` `4.3.20` saved corpus inputs, **zero** out-of-bounds reads/writes, use-after-frees, type confusions, cross-qube window manipulations, X server crashes, zombie child leaks, or unauthorized clipboard reads/writes occurred in `dom0`.

---

## 1. `QubesOS/qubes-gui-daemon` (`4.3.20-1.fc41` & `main` `4d8c2519ec70`)

LLVM corpus coverage (`evidence/funcs-guid-main.txt`): `68` runtime functions (`813` edges on `default` + `wm=1`; `834` peak edges / `5,461` peak features across all 11 daemon variants). The remaining `28` functions in the binary are startup/CLI parsers (`mkghandles`, `parse_cmdline`, `parse_config`, `load_png`, `double_buffer_init`, `init_tray_tint` — executed in `LLVMFuzzerInitialize()` before counter reset), variant-specific callbacks exercised in dedicated worker variants (`ebuf_release_xevents` in `ebuf`, `fill_tray_bg_and_update` / `init_tray_bg` in `traybg`), process teardown/signal stubs (`guid_real_main`, `restart_guid`, `vchan_close`, `sighup_signal_handler`), and opt-in Windows qrexec clipboard helpers (`run_clipboard_rpc`, `paste_qubes_clipboard_using_qrexec`), which were audited directly in source.

### 1.1 Untrusted VM -> `dom0` vchan framing & dispatch (`gui-daemon/xside.c`, `gui-common/txrx-vchan.c`, `gui-common/double-buffer.c`)
- `get_protocol_version()` & `send_xconf()` (`xside.c:4414-4472`, `4/7` edges each): rejects incompatible major versions cleanly; bidirectional negotiation (`>= 1.7`) bounded to fixed `struct msg_xconf` (`20` bytes).
- `handle_message()` (`xside.c:4249-4360`, `77/122` edges, `1,451` corpus hits) & `bad_length()` (`xside.c:4038`, `3/3` edges):
  - Enforces exact fixed struct lengths via `CHECK_NONVAR_LEN` before reading body bytes for `MSG_CREATE`, `MSG_DESTROY`, `MSG_MAP`, `MSG_UNMAP`, `MSG_CONFIGURE`, `MSG_SHMIMAGE`, `MSG_EXECUTE`, `MSG_WMNAME`, `MSG_WMCLASS`, `MSG_DO_DUMP`, `MSG_CURSOR`, `MSG_KEYMAP_NOTIFY`, `MSG_DOCK`, `MSG_WINDOW_HINTS`, `MSG_WINDOW_FLAGS`.
  - Unknown message types or bad lengths with protocol `>= 1.6` exit cleanly; for legacy `< 1.6`, `discard_vchan_data()` drains exact `untrusted_len` bytes in chunks without unbounded allocation.
- `double_buffer_append()` / `double_buffer_substract()` (`gui-common/double-buffer.c:51-118`, `8/23` edges):
  - Rejects `size > MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` (`xside` / `gui-common` cap) before `realloc`, preventing integer overflow on `buffer_size + size`. (Note `N-D1`: `write_data(vchan, NULL, 0)` calls `double_buffer_append(NULL, 0)` -> `memcpy(dst, NULL, 0)`, a 0-byte no-op flagged only by `-fsanitize=nonnull-attribute`.)

### 1.2 Shared-memory window pixel paths (`MSG_MFNDUMP`, `MSG_WINDOW_DUMP`, `MSG_SHMIMAGE`, `shmoverride.so`)
- `handle_mfndump()` (`xside.c:4064-4150`, `10/35` edges):
  - Blocked unless `g->in_dom0` and legacy MFN mode permitted; validates `num_mfn <= MAX_MFN_COUNT`, `width <= MAX_WINDOW_WIDTH` (`16384`), `height <= MAX_WINDOW_HEIGHT` (`6144`), `off < 4096`, `untrusted_len == mfns_len + sizeof(untrusted_shmcmd)`, and 64-bit byte-size check against mapped pages.
- `handle_window_dump()` & `qubes_xcb_send_xen_fd()` (`xside.c:3949-4035, 4190-4246`, `21/89` edges):
  - Enforces `WINDOW_DUMP_TYPE_GRANT_REFS` (`type == 0`), `width <= MAX_WINDOW_WIDTH`, `height <= MAX_WINDOW_HEIGHT`, `bpp == 24`, 64-bit overflow-free `(size_t)width * height * 4` page calculation (`num_grants <= MAX_GRANT_REFS_COUNT`), and exact `CHECK_LEN` framing before `IOCTL_GNTDEV_MAP_GRANT_REF` + `xcb_shm_attach_fd`. (Cross-window per-VM grant cap and non-fatal ioctl handling already covered by `EXP-U10-01`.)
- `handle_shmimage()` & `do_shm_update()` (`xside.c:2558-2765, 3207-3223`, `80/171` edges):
  - Rejects negative `(x, y, w, h)`, clamps `(x, y, w, h)` first to `(vm_window->width, vm_window->height)` and then to `(vm_window->image_width, vm_window->image_height)`, and enforces `image_padding = BORDER_WIDTH` (`2` px) on all four sides of `override_redirect` windows before calling `put_shm_image()`. Once `vm_window->x` / `vm_window->y` remain within `[-MAX_WINDOW_WIDTH, MAX_WINDOW_WIDTH]` / `[-MAX_WINDOW_HEIGHT, MAX_WINDOW_HEIGHT]` (`EXP-U22-01` fix), zero assertions or out-of-bounds blits can occur.
- `shmoverride/shmoverride.c` (`4.3.20-1.fc41` shipped binary preloaded into `Xvfb` on every daemon worker via `stubxen.c`):
  - `mmap()` (`shmoverride.c:142-214`): intercepts only character-device fds matching `/dev/xen/gntdev` `(st_dev, st_ino, st_rdev)`, enforces `prot == PROT_READ`, `flags == MAP_SHARED`, `offset == 0`, and exact `len == shm_segsz_*` (`count <= MAX_MFN_COUNT` / `MAX_GRANT_REFS_COUNT`), blocking any writable foreign mapping or size mismatch (`EINVAL`).
  - `munmap()` (`shmoverride.c:220-230`): aborts on `len > SIZE_MAX - XC_PAGE_SIZE` overflow attempt and page-aligns MFN offset unmaps cleanly.
  - `get_display()` / `parse_display_name()` (`shmoverride.c:313-423`): strict digit/period check and `l_display <= INT_MAX` check; `shm.id.<display>` opened with `0600` + `flock(LOCK_EX | LOCK_NB)`.

### 1.3 Clipboard isolation & qrexec policy (`MSG_CLIPBOARD_REQ`, `MSG_CLIPBOARD_DATA`, `MSG_CLIPBOARD_DATA_IMAGE`)
- Custom harness oracles active on every single execution (`harness/guid_drv.c:156-167, 877-880`):
  - `U22-CLIPBOARD-LEAK`: aborts immediately if `qubes-guid` ever sends `MSG_CLIPBOARD_DATA` or `MSG_CLIPBOARD_DATA_IMAGE` to the guest without an explicit `dom0` paste keypress in that run. **0 triggers across 11.05M executions.**
  - `U22-CLIPBOARD-UNSOLICITED`: aborts immediately if `/run/qubes/qubes-clipboard.bin*` changes hash without an explicit `dom0` copy keypress since the last seeded clipboard state (exercising stale/unsolicited `MSG_CLIPBOARD_DATA` and `MSG_CLIPBOARD_DATA_IMAGE` floods, timestamp spoofing, and policy-deny variant `U22_POLICY=deny`). **0 triggers across 11.05M campaign executions.**
- `get_qubes_clipboard()` & `get_qubes_clipboard_image()` (`xside.c:1049-1180`), `load_clipboard_metadata()` (`xside.c:897-992`, `26/80` edges), `evaluate_clipboard_policy_socket()` (`xside.c:1682-1765`):
  - Requires `g->clipboard_requested == 1` (set only on `dom0` secure-copy key combo), validates monotonic X11 event timestamp, holds `inter_appviewer_lock(g, 1)` across metadata + payload writes, enforces `clipboard_buffer_size` (text) and `max_clipboard_image_size` + 64-bit `width * height * 4` RGBA length match (images), and drains excess vchan data via `discard_vchan_data()`.
- `run_clipboard_rpc()` & `paste_qubes_clipboard_using_qrexec()` (`xside.c:1183-1308`, audited in source):
  - Invokes `qrexec-client` / `qrexec-client-vm` directly via `execl()` with `"--"` before `g->vmname` (no shell parsing), sets `RLIMIT_FSIZE` to `g->clipboard_buffer_size`, and locks `inter_appviewer_lock` across copy/paste operations.

### 1.4 Window metadata, cursors, flags, tray docking, and X11 error handling
- `handle_wmname()` & `sanitize_string_from_vm()` (`xside.c:3442-3502`, `14/87` edges): validates RFC 3629 UTF-8 when `allow_utf8_titles = true` (`utf8fs` variant), replaces control/non-ASCII bytes otherwise, NUL-terminates fixed `struct msg_wmname` buffer, and prefixes `[vmname] ` via `Xutf8TextListToTextProperty`.
- `handle_wmclass()` (`xside.c:3505-3537`, `12/32` edges): sanitizes both `res_class` and `res_name` and prepends `<vmname>:` so a guest cannot spoof `xfce4-screensaver` or `xscreensaver` `WM_CLASS` values.
- `handle_cursor()` (`xside.c:1771-1806`, `9/19` edges): validates `cursor < CURSOR_X11_MAX` (`XC_num_glyphs`, even index) against pre-allocated `g->cursors[]` array or `CURSOR_DEFAULT`, preventing X11 cursor resource exhaustion or OOB index.
- `handle_wmhints()` (`xside.c:3540-3612`, `29/45` edges) & `handle_wmflags()` (`xside.c:3618-3730`, `21/74` edges): masks flags to explicit allow-lists (`PMinSize | PMaxSize | PResizeInc | PBaseSize | PPosition | USPosition | PWinGravity`, and `WINDOW_FLAG_FULLSCREEN | DEMANDS_ATTENTION | MINIMIZE`), checks `(flags_set & flags_unset) == 0`, and honors `allow_fullscreen`.
- `handle_dock()`, `dock_window()`, `tint_tray_and_update()`, `fill_tray_bg_and_update()` (`xside.c:2972-3020, 3875-3901`, `trayicon.c:34-290`): clears `override_redirect` before docking, refuses docking an already-mapped window, and processes `TRAY_TINT`, `TRAY_BG`, `TRAY_BORDER`, and `tint+whitehack` modes without memory-safety errors across `traybg`, `trayborder`, and `traytint2` workers.
- `load_png()` (`gui-daemon/png.c:11-129`, audited in source): loads only trusted `dom0`-configured `-i` icon path, enforces `width <= 128 && height <= 128`, `depth == 8`, `PNG_COLOR_TYPE_RGB_ALPHA`, preventing integer overflow in `2 + width * height`.

---

## 2. `QubesOS/qubes-gui-agent-linux` (`4.3.21` & `main` `2ff799ab8542`)

LLVM corpus coverage (`evidence/funcs-agent-main.txt`): `460` edges / `2,993` peak features across `1,893,780` executions (`amainfix` `1,257,738` across `default`, `verbose`, `uinput`, `wipe`, `nomod`, `big`; `ar43fix` `636,042` across `default`, `verbose`, `uinput`, `wipe`, `nomod`), with `0` memory leaks (`leaks-amainfix-6.log` and `leaks-ar43fix-7.log` both `0` bytes).

- Daemon -> Agent vchan messages (`handle_message()`, `vmside.c:2789`, `137/228` edges):
  - `MSG_KEYPRESS`, `MSG_BUTTON`, `MSG_MOTION`, `MSG_CROSSING`, `MSG_FOCUS`, `MSG_CONFIGURE`, `MSG_MAP`, `MSG_CLOSE`, `MSG_CLIPBOARD_REQ`, `MSG_CLIPBOARD_DATA`, `MSG_CLIPBOARD_DATA_IMAGE`, `MSG_KEYMAP_NOTIFY`, `MSG_WINDOW_FLAGS`, `MSG_WINDOW_DUMP_ACK`, `MSG_DESTROY`: all message framing and handlers exercised across both Xorg-driver socket mode and `uinput` mode (`U22_AGENT_UINPUT=1`).
  - Note `N-A1`: in `handle_motion()` and `handle_crossing()`, `attr.x + key.x` / `attr.y + key.y` can overflow signed 32-bit `int` under UBSan if the GUI daemon sends `INT_MAX` coordinates; the GUI agent trusts the GUI daemon in Qubes's architecture, and `feed_xdriver()` only formats the result as an integer over the local X driver socket without buffer indexing.
- PNG clipboard conversion (`gui-agent/clipboard-png.c:30-140`, `png_to_clipboard_image()` and `clipboard_image_to_png()`):
  - Exercised with arbitrary mutated `MSG_CLIPBOARD_DATA_IMAGE` headers/payloads from the vchan side and valid/INCR/corrupt PNG selections from the X11 client side; libpng error `setjmp`, dimension limits, and 64-bit `width * height * 4` checks held with zero ASan/UBSan faults.
- UTF-8 and window-property handling (`gui-agent/encoding.c`, `process_xevent()` `165/341` edges):
  - With the existing Tracker Advisory 09 / Advisory 29 fixes applied (`11330b` + format-32 `is_long_property` checks), `validate_utf8_char()` (`37/44` edges), `is_valid_clipboard_string_from_vm()` (`14/19` edges), `send_wmname()`, `send_wmclass()`, `retrieve_wmprotocols()`, `retrieve_wmhints()`, `send_wmnormalhints()`, `send_window_state()`, and XEMBED tray docking held with zero new memory-safety or leak issues beyond `EXP-U22-02`.
- Cursor hashing (`precompute_hashed_cursors()` & `find_cursor_by_image()`, `vmside.c:480-525`, audited in source):
  - Bounds cursor dimensions to `width <= 512 && height <= 512` (`npx <= 262,144`, overflow-free `npx * sizeof(uint32_t)`) and clamps `found < CURSOR_X11_MAX`.
