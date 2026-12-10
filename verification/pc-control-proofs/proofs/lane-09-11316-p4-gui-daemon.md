# Lane 09 (`lane-09-11316-p4-gui-daemon`) — Cross-Boundary `PC` / `RIP` Control Proof

**Verdict:** **`Class A1` (`ZERO_PC_CONTROL_CONFIRMED_PRE_AND_POST_FIX`)** across all six advisories in scope (`PC_CONTROLLED == 0`, `canary_hits == 0`, `pc_in_rx_text == 1`, `indirect_branch_fault == 0` across **84/84** forked `pc_guard.h` child runs in 8 compiler/sanitizer configurations, **0** dynamic indirect calls across all affected `qubes-guid` / WM / `qubes_drv` functions, and **0** AST native-FFI or dynamic-exec findings across **42/42** Python files).

---

## 1. Scope & Classification Summary

| Advisory / Issue | Component(s) | Class | Cross-Boundary? | Pre-Fix Mechanism & Why `PC` Control Is not observed on the tested paths and binaries | Post-Fix Invariant (`-DFIX_APPLIED`) |
|---|---|---|---|---|---|
| **`02-HIGH`** (`#11316` / **QSB-128** / `H03-01`) | `qubes-gui-daemon` (`gui-daemon/xside.c`: `do_shm_update`, `handle_map`) | **Class A1** | Yes (guest vchan -> `dom0` `qubes-guid`) | Scalar `int` coordinate clamping (`min`/`max`) returns early before `XDrawRectangle()` on `1x1` `MSG_WINDOW_DUMP`, off-screen `screen_window`, or interior-only `(2,2,W-4,H-4)` `MSG_SHMIMAGE`. Zero OOB read/write; `0` dynamic indirect calls (`0/1264` border px, `PC_CONTROLLED=0`). | `do_border = border_width > 0`; blits gated on `w > 0 && h > 0`; mandatory 2px border always painted (`1264/1264` px, `exit=0`, `PC_CONTROLLED=0`). |
| **`08-MEDIUM`** (`P4-01`) | `qubes-gui-daemon` (`gui-daemon/xside.c`: `handle_unmap`, `handle_map`, `handle_configure_from_vm`, `moveresize_vm_window`, `process_xevent_reparent`) | **Class A1** | Yes (guest vchan -> `dom0` `qubes-guid` + `xfwm4`) | ICCCM protocol state desynchronization: `XUnmapWindow()` on minimized (`IconicState`) window leaves client inside WM frame, and rapid `MSG_MAP(0)/MSG_UNMAP/MSG_MAP(1)` grants `override_redirect=1` inside WM frame (`client@frame-4+7`, covering `[qube-name]` & 3 frame sides). Pure X11 protocol/coordinate state; `0` OOB accesses, `0` indirect calls (`PC_CONTROLLED=0`). | `XWithdrawWindow()` on unmapped framed windows; request-serial tracking + `window_parent_is_root()` + `ReparentNotify` clearing prevent framed `override_redirect` (`framed_ovr_bad=0`, `exit=0`, `PC_CONTROLLED=0`). |
| **`04-MEDIUM`** (**QSB-127** / `w2-5-05`) | `qubes-gui-daemon` (`gui-daemon/xside.c`: `is_special_keypress` / `handle_clipboard_req`, `handle_clipboard_data`) | **Class A1** | Yes (guest vchan -> `dom0` global clipboard) | `untrusted_len` is strictly checked (`> MAX_CLIPBOARD_BUFFER_SIZE + 1` calls `exit(1)` *before* `malloc`), followed by exact-size `malloc(untrusted_len)` and `read_data()`. Empty (`0`) and oversized replies cleared clipboard without lock/timestamp check; stale discard leaked `untrusted_data` and left `clipboard_requested=1`. Zero buffer overflow, zero UAF/double-free, `0` indirect calls (`PC_CONTROLLED=0`). | Acquires `inter_appviewer_lock(g, 1)` and validates wrap-safe X11 timestamp before clearing; always resets `clipboard_requested=0` and `free(untrusted_data)` (`leaked_bytes=0`, `exit=0`, `PC_CONTROLLED=0`). |
| **`23-MEDIUM`** (`H03-02`, `H03-03`, `H03-04`) | `qubes-gui-daemon` (`xside.c`: `moveresize_vm_window`, `process_xevent_mapnotify`, `handle_wmhints`; `qubesguidaemon/mic.py`) | **Class A1** | Yes (guest vchan / systray `MapNotify` / AudioVM QubesDB) | `H03-02` subtracts stale `_NET_FRAME_EXTENTS` only after verifying `ret == Success && nitems == 4` (shifts popup to `(-2,0)`, zero OOB). `H03-03` writes 4 uninitialized stack bytes (`map_info.transient_for`) *outbound* to vchan (read-only infoleak, zero inbound write). `H03-04` is pure Python (`mic.py`, `native_pc_safe=True`, `0` AST findings). | Guards `_NET_FRAME_EXTENTS` on `!override_redirect && local_frame_winid != 0` (`(0,28)`); zero-initializes `hdr` & `map_info.transient_for=0`; tracks authorized mic state in `dom0` (`exit=0`, `PC_CONTROLLED=0`). |
| **`47-MEDIUM`** (`P4-02` `_NET_WORKAREA`) | `qubes-gui-daemon` (`gui-daemon/xside.c:473-583` `update_work_area`, `xside.c:250-279` `x11_error_handler`) | **Class A1** | No (`dom0`-local root window properties) | When `current_desktop >= num_desktops` (`_NET_WORKAREA` list too short), `XGetWindowProperty` at offset `current_desktop * 4` either fails with `BadValue` (`long_offset > length`) -> `x11_error_handler()` `exit(1)`, or returns `nitems < 4` -> `XFree(scratch); goto check_width_height;` (`exit(1)` if uninitialized) **strictly before** indexing `scratch[0..3]`. Zero OOB read/write, `0` indirect jumps (`exit=1`, `PC_CONTROLLED=0`). | Reads `(current_desktop + 1) * 4` cardinals from offset `0`; on `nitems != work_area_items`, calls `XFree(scratch)` and keeps prior valid workarea (`exit=0`, daemon stays alive, `PC_CONTROLLED=0`). |
| **`43-LOW`** (`s4-dom0-wm-gui`, 22 patches) | `xfwm4`, `i3`, `awesome`, `qubes_drv` (`xf86-input-mfndev`), `qubes-guid`, `shmoverride`, `input-proxy`, `qui`, `qubes-manager`, `menu_settings`, `webcam_formats` | **Class A1** | No (`dom0` defense-in-depth & intra-VM Xorg) | `qubes_drv` grant-FIFO ordering & socket short-read loop; `xfwm4`/`i3`/`awesome` fail-closed `_QUBES_LABEL`/`_QUBES_VMNAME` parsing (`i3` 1-byte reply lives inside `>=36`-byte `libxcb`-padded buffer; `xfwm4` `XGetWindowProperty` NUL-pads allocations); `qubes-guid` `screensaver_names[0..3]` (`MAX=10`), `trayicon` `NULL` `XGetImage` guard, `shmoverride` `count==0` underflow guard; `42/42` Python files `native_pc_safe=True`. | All 22 defense-in-depth, fail-closed label, short-read, NULL-guard, and Pango/Qt markup-escaping invariants hold (`exit=0`, `PC_CONTROLLED=0`). |

---

## 2. Task 1: Static ELF Hardening & Disassembly Proof on Real `dom0` `qubes-guid`

### 2.1 Binary Hardening Comparison (`readelf -W -h -l -d -n -s`)

Both the pre-built lab stage binary (`/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/qubes-guid`, paired with its exact unstripped DWARF build `/srv/qubes-lab/runs/live-dom0-daemons/bin/qubes-guid.fc41` sharing `BuildID=bcc42606ee4567605cadadaa58377681af7e985a`) and the official signed Fedora 41 `dom0` RPM binary (`/srv/qubes-lab/runs/expansion-20261209/verify-carbon-v4/build/rpm-v4320/usr/bin/qubes-guid`, `qubes-gui-daemon-4.3.20-1.fc41.x86_64`) were inspected with `readelf -W -h -l -d -n -s`:

| Hardening Property | Stage Binary (`stage/dom0-bin/qubes-guid`, upstream `Makefile`) | Official Signed FC41 `dom0` RPM (`qubes-gui-daemon-4.3.20-1.fc41`) |
|---|---|---|
| **SHA-256** | `0ae1b501d6c572f51b646396d74fd30189f68c9235a968b9f03d333b5935d439` | `dbc928611de9af1ab51e73edc26baab748d7fe9e694e9213d744c93c5fdc2d04` |
| **GNU BuildID** | `bcc42606ee4567605cadadaa58377681af7e985a` | `4d6c77877c84a24546c4fa716ad93a7e6b957b30` |
| **PIE (`ET_DYN` + `DF_1_PIE`)** | **Yes** (`DYN`, `FLAGS_1: PIE`) | **Yes** (`DYN`, `FLAGS_1: NOW PIE`) |
| **`GNU_RELRO` / `BIND_NOW`** | **Partial RELRO** (`GNU_RELRO` `0x1abd0..0x1b000`; no `-Wl,-z,now` in raw `Makefile`) | **Full RELRO** (`GNU_RELRO` `0x1a558..0x1b000` + `FLAGS: BIND_NOW` + `.plt.sec`, no writable `.got.plt`) |
| **`GNU_STACK` (NX)** | **Yes** (`GNU_STACK` `RW`, non-executable stack/heap) | **Yes** (`GNU_STACK` `RW`, non-executable stack/heap) |
| **Intel CET (`-fcf-protection`)** | Absent in raw `Makefile` build | **Yes** (`.note.gnu.property`: `x86 feature: IBT, SHSTK`) |
| **Stack Canaries (`__stack_chk_fail`)** | Absent in raw `Makefile` build | **Yes** (`__stack_chk_fail@GLIBC_2.4`, **46** canary epilogues in `.text`) |

### 2.2 Static CFG Indirect-Call Audit (`elf_cfg_check.py`)

1. **Exact unstripped companion `bin/qubes-guid.fc41` (`BuildID=bcc42606ee4567605cadadaa58377681af7e985a`) and post-P4 RPM-flags build `qubes-guid.plain-v4320-post-p4`:**
   - `handle_map.constprop.0` (`0x9cf0`, 218 insns pre / `0xf130`, 307 insns post-P4): **`dyn_indirect_calls=0`, `dyn_indirect_jmps=0`**
   - `do_shm_update.constprop.0` (`0x9330`, 582 insns): **`dyn_indirect_calls=0`, `dyn_indirect_jmps=0`** *(in LTO RPM build `0x8900`, the 6 indirect calls inside `do_shm_update` are inlined `trayicon.c` `XGetPixel`/`XPutPixel`/`XDestroyImage` calls)*
   - `moveresize_vm_window.constprop.0` (`0x7be0`, 188 insns pre / `0xbe20`, 210 insns post-P4): **`dyn_indirect_calls=0`, `dyn_indirect_jmps=0`**
   - `force_on_screen.constprop.0` (`0x7940`, 174 insns): **`dyn_indirect_calls=0`, `dyn_indirect_jmps=0`**
   - `validate_override_redirect.constprop.0` (`0x8c90`, 86 insns): **`dyn_indirect_calls=0`, `dyn_indirect_jmps=0`**
   - `update_work_area.constprop.0` (`0x8480`, 228 insns pre / `0x84c0`, 252 insns post-P4): **`dyn_indirect_calls=0`, `dyn_indirect_jmps=0`**
   - `handle_clipboard_data.constprop.0` (`0xf6f0`, 266 insns in RPM-flags build; inlined into `main` in non-LTO build): **`dyn_indirect_calls=0`, `dyn_indirect_jmps=0`**
   - `main` (`0x27e0`, 2,625 insns — inlining `handle_message`, `handle_configure_from_vm`, `handle_clipboard_data`, `handle_wmhints`, `handle_wmflags`): **`dyn_indirect_calls=0`** (only compiler `.rodata` switch jump tables for `switch (untrusted_type)`)
   - `process_xevent_core.constprop.0` (`0xa0c0`, 1,301 insns — inlining `process_xevent_mapnotify`, `process_xevent_configure`, `process_xevent_reparent`, `is_special_keypress` / `MSG_CLIPBOARD_REQ`): **`dyn_indirect_calls=0`**
   - **Complete accounting of all 8 non-CRT indirect calls across the entire 11,074-instruction `.text` of `qubes-guid`:**
     - `0x6a88` (`x11_io_error_handler`, `xside.c:289`): `default_x11_io_error_handler(dpy)` — static global set once at startup by `XSetIOErrorHandler()`.
     - `0xd289`, `0xd2e3`, `0xd3d3` (`fill_tray_bg_and_update`, `trayicon.c:91,101,126`) and `0xd6db`, `0xd6fa`, `0xd7b2` (`tint_tray_and_update`, `trayicon.c:262,269,278`): Xlib `XImage->f.{get_pixel,put_pixel,destroy_image}` calls on an `XImage *` freshly created by `dom0` Xorg via `XGetImage()` (where X11 errors exit inside `x11_error_handler` before returning, and S4 adds `if (!image) return;` for local OOM).
     - `0xdde8` (`wait_for_vchan_or_argfd_once`, `txrx-vchan.c:129`): static `vchan_at_eof` pointer set once in `mkghandles()` to `handle_vchan_error`.
2. **Compiled harness objects (`test_pre.o` & `test_post.o`, 17 non-inlined target symbols):**
   - `elf_cfg_check.py --assert-zero-indirect-calls` verified **`dyn_indirect_calls=0` and `dyn_indirect_jmps=0`** across all 17 functions (`handle_configure_from_vm`, `handle_map`, `get_net_workarea`, `update_work_area`, `handle_clipboard_req`, `handle_clipboard_data`, `handle_wmhints`, `handle_normal_hints`, `do_shm_update`, `moveresize_vm_window`, `process_xevent_mapnotify`, `dump_window_grant_refs`, `process_request`, `getQubesLabel`, `readQubesVmNameProp`, `window_update_qubes_label`, `shm_segsz_mfns`) in both `test_pre.o` and `test_post.o`.

### 2.3 Exact C-Line Proof for `47-MEDIUM` (`P4-02` `_NET_WORKAREA` Short List in `gui-daemon/xside.c`)

In `qubes-gui-daemon/gui-daemon/xside.c:473-583`, the `_NET_WORKAREA` reader is `static void update_work_area(Ghandles *g)` (disassembled at `0x8480..0x8870` in `bin/qubes-guid.fc41`):
1. Lines `480-505` fetch `_NET_CURRENT_DESKTOP` (1 cardinal), cap `*scratch <= max_display_width` (`0x100000`, calling `exit(1)` at `0x85b6` / `0x883b` on error), save `uint32_t current_desktop = (uint32_t)*scratch;`, and free `scratch` (`XFree(scratch); scratch = NULL;` at `0x85e4`).
2. Lines `508-515` request `_NET_WORKAREA` starting at `long_offset = current_desktop * desktop_coordinates_size` (`lea 0x0(,%rdx,4),%rcx` at `0x8612`) for `long_length = 4`:
   - **When `current_desktop * 4 > total_property_longs`** (e.g., desktop `2` with a 1-desktop 4-cardinal `_NET_WORKAREA`): Xorg rejects `X_GetProperty` with `BadValue`, invoking `x11_error_handler()` (`xside.c:250-279`), which logs the error and calls `exit(1)` (`xside.c:276`); even if `XGetWindowProperty` returned non-`Success`, `xside.c:512-515` immediately logs `"Cannot obtain work area"` and calls `exit(1)` **before** touching `scratch`.
   - **When `current_desktop * 4 == total_property_longs` or `< total_property_longs` with `< 4` items remaining** (e.g., desktop `1` with a 4-cardinal `_NET_WORKAREA`, returning `nitems = 0`): lines `526-541` check `if (nitems != desktop_coordinates_size || act_fmt != 32 || act_type != XA_CARDINAL)`, log `"Invalid _NET_WORKAREA property"`, execute `XFree(scratch); scratch = NULL; goto check_width_height;` (preserving old `work_*` values or calling `exit(1)` at line `581` if uninitialized) **before** line `544`/`564` ever indexes `scratch[0..3]`.
3. **Result:** Zero OOB read, zero OOB write, zero indirect jump pre-fix (`exit=1`, `PC_CONTROLLED=0`), and graceful fallback (`exit=0`, prior workarea `(0,31,1280,769)` retained, `PC_CONTROLLED=0`) post-fix (`-DFIX_APPLIED`).

### 2.4 Python AST Boundary Audit (`py_ast_boundary_check.py`)

`common/py_ast_boundary_check.py --assert-clean` scanned all **42** Python files across `23-MEDIUM` (`qubes-gui-daemon/qubesguidaemon/mic.py`, 396 LOC) and `43-LOW` (`qubes-desktop-linux-manager/qui/**/*.py` [34 files], `qubes_config/global_config/device_attachments.py`, `qubes-manager/qubesmanager/{qube_manager,template_manager,utils}.py`, `qubes-desktop-linux-menu/qubes_menu_settings/menu_settings.py`, `qubes-desktop-linux-i3-settings-qubes/qubes-i3status.py`, `qubes-video-companion/scripts/webcam-formats/webcam_formats.py`): **`42/42` files `native_pc_safe=True`, `findings=0`** (zero `ctypes`/`cffi` imports, zero `eval`/`exec`/`compile`, zero unsafe deserializers, zero `shell=True`).

---

## 3. Task 2: Dynamic 8-Configuration Verification Matrix (`pc_guard.h` + ASan/UBSan/LSan)

`tests/test_pc_gui_daemon_and_wm.c` compiles cleanly with **zero warnings and zero `#pragma` suppressions** under `-O2 -g -Wall -Wextra -Werror` (and `-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer`) on both `GCC 13.3.0` and `Clang 18.1.3`, poisoning untrusted SHM buffers, vchan payloads, XCB reply padding, and stack slots with `&pc_canary_observer` / `PC_SENTINEL_*`:

| Config | Compiler & Flags | Exit Code | `--pc-only` Exit | Security Invariant Failures | `PC_CONTROLLED` (all 7 forked tests) | `canary_hits` |
|---|---|---:|---:|---:|---:|---:|
| `gcc_pre_native` | `gcc -O2 -g -Wall -Wextra -Werror` | `1` (6 pre-fix bugs reproduced) | `0` | `6 / 6` | **`0`** | **`0`** |
| `gcc_post_native` | `gcc -O2 -g -Wall -Wextra -Werror -DFIX_APPLIED` | **`0`** | — | **`0 / 6`** | **`0`** | **`0`** |
| `gcc_pre_asan_ubsan` | `gcc -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined` | `1` (ASan/UBSan/LSan clean) | `0` | `6 / 6` | **`0`** | **`0`** |
| `gcc_post_asan_ubsan_lsan` | `gcc -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DFIX_APPLIED` | **`0`** (ASan/UBSan/LSan clean) | — | **`0 / 6`** | **`0`** | **`0`** |
| `clang_pre_native` | `clang -O2 -g -Wall -Wextra -Werror` | `1` (6 pre-fix bugs reproduced) | `0` | `6 / 6` | **`0`** | **`0`** |
| `clang_post_native` | `clang -O2 -g -Wall -Wextra -Werror -DFIX_APPLIED` | **`0`** | — | **`0 / 6`** | **`0`** | **`0`** |
| `clang_pre_asan_ubsan` | `clang -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined` | `1` (ASan/UBSan/LSan clean) | `0` | `6 / 6` | **`0`** | **`0`** |
| `clang_post_asan_ubsan_lsan` | `clang -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DFIX_APPLIED` | **`0`** (ASan/UBSan/LSan clean) | — | **`0 / 6`** | **`0`** | **`0`** |

### Key Verbatim Before/After Telemetry (from `logs/lane-09-11316-p4-gui-daemon.log`)

```text
=== Lane 09 (PRE-FIX): qubes-gui-daemon & dom0 WM PC/RIP Control Suite ===
[T1-#11316-QSB128-border] exit=0 sig=0 pc=0x5cafc8d556a0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T2-P4-01-ICCCM-frame-ovr] exit=0 sig=0 pc=0x5cafc8d556a0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T3a-QSB127-clipboard-state] exit=0 sig=0 pc=0x5cafc8d556a0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T3b-QSB127-clipboard-malformed-len] exit=1 sig=0 pc=0x5cafc8d556a0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T4-H03-02-03-extents-mapnotify-hints] exit=0 sig=0 pc=0x5cafc8d556a0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T5-P4-02-NET_WORKAREA-short] exit=1 sig=0 pc=0x5cafc8d556a0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T6-S4-qubes_drv-xfwm4-i3-guid] exit=0 sig=0 pc=0x5cafc8d556a0 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
  [Obs T1 #11316] border_px_1x1_interior=0/1264 border_px_screen_win=0/1264
  [Obs T2 P4-01 ] withdrawn_on_unmap=0 framed_ovr_bad=1 client_pos=(-4,7)
  [Obs T3 QSB127] stale_wipe=1 sticky_req=1 leaked_bytes=1024 malformed_exit=1
  [Obs T4 H03   ] popup_pos=(-2,0) mapnotify_transient_for=0x00005caf hints_clamped=1
  [Obs T5 P4-02 ] child_exit=1 survived_short_list=0 workarea=(0,0,0,0)
  [Obs T6 S4-WM ] grant_fifo_oversized=1 short_read_ok=0 xfwm4_color=0xffffffff vmname_failclosed=0 i3_label=0 shm_sz=18446744073709551552 screensavers=1
[PRE-FIX SUMMARY] ALL_PC_CONTROLLED=0 ALL_CANARY_HITS=0 security_invariant_failures=6/6

=== Lane 09 (POST-FIX): qubes-gui-daemon & dom0 WM PC/RIP Control Suite ===
[T1-#11316-QSB128-border] exit=0 sig=0 pc=0x5c0d85aff700 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T2-P4-01-ICCCM-frame-ovr] exit=0 sig=0 pc=0x5c0d85aff700 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T3a-QSB127-clipboard-state] exit=0 sig=0 pc=0x5c0d85aff700 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T3b-QSB127-clipboard-malformed-len] exit=1 sig=0 pc=0x5c0d85aff700 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T4-H03-02-03-extents-mapnotify-hints] exit=0 sig=0 pc=0x5c0d85aff700 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T5-P4-02-NET_WORKAREA-short] exit=0 sig=0 pc=0x5c0d85aff700 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[T6-S4-qubes_drv-xfwm4-i3-guid] exit=0 sig=0 pc=0x5c0d85aff700 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
  [Obs T1 #11316] border_px_1x1_interior=1264/1264 border_px_screen_win=1264/1264
  [Obs T2 P4-01 ] withdrawn_on_unmap=1 framed_ovr_bad=0 client_pos=(-4,-24)
  [Obs T3 QSB127] stale_wipe=0 sticky_req=0 leaked_bytes=0 malformed_exit=1
  [Obs T4 H03   ] popup_pos=(0,28) mapnotify_transient_for=0x00000000 hints_clamped=1
  [Obs T5 P4-02 ] child_exit=0 survived_short_list=1 workarea=(0,31,1280,769)
  [Obs T6 S4-WM ] grant_fifo_oversized=0 short_read_ok=1 xfwm4_color=0xcc0000 vmname_failclosed=1 i3_label=1 shm_sz=0 screensavers=4
[POST-FIX SUMMARY] ALL_PC_CONTROLLED=0 ALL_CANARY_HITS=0 security_invariant_failures=0/6

=== [Dynamic Matrix Config: gcc_pre_asan_ubsan] ===
```

---

## 4. Reproduce

```bash
python3 reproducers/pc-control-proofs/lane-09-11316-p4-gui-daemon/tests/run_test.py
```
