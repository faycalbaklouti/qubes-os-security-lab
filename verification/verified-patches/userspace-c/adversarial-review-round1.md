# Adversarial Security Review — Wave 2 Qubes C Userspace Patches

- **Reviewer Role:** Hostile, skeptical security code reviewer (`gemini-4-carbon`)
- **Audited Directory:** `/srv/qubes-lab/runs/wave2-userspace-c/out/*.patch` (`main` and `release4.3`)
- **Review Workspace & Reproducers:** `/srv/qubes-lab/runs/adv-review-wave2/` on `aws`

---

## Executive Verdict Table

| Patch File | Target Repo / Branch | `git am --whitespace=error` | Verdict | Blocking Issues |
|---|---|---|---|---|
| `11322-qubes-core-qubesdb-zero-hdr-main.patch` | `qubes-core-qubesdb` (`main` @ `0e21ba358084`) | OK (2 commits) | **PASS** | None |
| `11322-qubes-core-qubesdb-zero-hdr-r43.patch` | `qubes-core-qubesdb` (`release4.3` @ `aeb3c8d84866`) | OK (2 commits) | **PASS** | None |
| `11322-01-qubes-core-qubesdb-wextra-clean-main.patch` | `qubes-core-qubesdb` (`main`) | OK (commit 1/2) | **PASS** | None |
| `11322-02-qubes-core-qubesdb-zero-hdr-main.patch` | `qubes-core-qubesdb` (`main` + `11322-01`) | OK (commit 2/2) | **PASS** | None (requires `11322-01` first) |
| `11322-01-qubes-core-qubesdb-wextra-clean-r43.patch` | `qubes-core-qubesdb` (`release4.3`) | OK (commit 1/2) | **PASS** | None |
| `11322-02-qubes-core-qubesdb-zero-hdr-r43.patch` | `qubes-core-qubesdb` (`release4.3` + `11322-01`) | OK (commit 2/2) | **PASS** | None (requires `11322-01` first) |
| `11316-qubes-gui-daemon-override-redirect-border-main.patch` | `qubes-gui-daemon` (`main` @ `9d1dc9648e7f`) | OK (standalone + all-4 fwd/rev) | **PASS** | None |
| `11316-qubes-gui-daemon-override-redirect-border-r43.patch` | `qubes-gui-daemon` (`release4.3` @ `1fec627cf125`) | OK (standalone + all-4 fwd/rev) | **PASS** | None |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch` | `qubes-gui-daemon` (`main` @ `9d1dc9648e7f`) | OK (standalone + all-4 fwd/rev) | **BLOCKED** | **B-H03-1:** AudioVM (`sys-audio`) restart leaves stale client qubes in `self.attached_vms` (`qubesguidaemon/mic.py:302-308, 354-362`; patch lines `238-243, 246-253`), breaking `qvm-device mic attach` and silently re-enabling mic on later `audiovm` migration |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch` | `qubes-gui-daemon` (`release4.3` @ `1fec627cf125`) | OK (standalone + all-4 fwd/rev) | **BLOCKED** | **B-H03-1:** Same AudioVM restart desync in `qubesguidaemon/mic.py:255-261, 307-315` (patch lines `237-242, 245-252`) |
| `11330a-qubes-gui-daemon-cmdline-prop-main.patch` | `qubes-gui-daemon` (`main` @ `9d1dc9648e7f`) | OK (standalone + all-4 fwd/rev) | **PASS** | None |
| `11330a-qubes-gui-daemon-cmdline-prop-r43.patch` | `qubes-gui-daemon` (`release4.3` @ `1fec627cf125`) | OK (standalone + all-4 fwd/rev) | **PASS** | None |
| `11330c-qubes-gui-daemon-pacat-vchan-main.patch` | `qubes-gui-daemon` (`main` @ `9d1dc9648e7f`) | OK (standalone + all-4 fwd/rev) | **BLOCKED** | **B-11330c-1:** `pulseaudio_reconnect()` (`pulse/pacat-simple-vchan.c:125-156`) leaves `u->play_stdio_event` / `u->rec_stdio_event` armed while `u->play_stream == NULL`, crashing with `SIGABRT` in real `libpulse` `pa_stream_writable_size(NULL)` and leaking/duplicating `pa_io_event` watchers on PA reconnect.<br>**B-11330c-2:** `stream_drain_complete()` (`pulse/pacat-simple-vchan.c:181`) still leaks `pa_operation *` returned by `pa_context_drain()` |
| `11330c-qubes-gui-daemon-pacat-vchan-r43.patch` | `qubes-gui-daemon` (`release4.3` @ `1fec627cf125`) | OK (standalone + all-4 fwd/rev) | **BLOCKED** | **B-11330c-1 & B-11330c-2:** Same at `pulse/pacat-simple-vchan.c:125-156` and `:181` |
| `11330b-qubes-gui-agent-linux-clipboard-flags-main.patch` | `qubes-gui-agent-linux` (`main` @ `2ff799ab8542`) | OK | **PASS** | None |
| `11330b-qubes-gui-agent-linux-clipboard-flags-r43.patch` | `qubes-gui-agent-linux` (`release4.3` @ `a7528d157abe`) | OK | **PASS** | None |
| `11331a-qubes-core-qrexec-daemon-safety-main.patch` | `qubes-core-qrexec` (`main` @ `662cbf08f743`) | OK | **BLOCKED** | **B-11331a-1 (CRITICAL REGRESSION):** `strlen(buf) + 1 == len` (`daemon/qrexec-daemon.c:607`, patch line `51`) **breaks 100% of real C VM-initiated qrexec calls** (`send_service_connect()` and `run_qrexec_to_dom0()` always send `sizeof(struct service_params) == 32` zero-padded bytes, so `len == 32` while `strlen("SOCKET11") + 1 == 9`).<br>**B-11331a-2 (ASan OOB READ):** `send_service_refused()` (`daemon/qrexec-daemon.c:801-802`, patch lines `69-70`) logs `%s` on `untrusted_params->ident` when `vchan == NULL`, triggering a heap/stack buffer over-read when `validate_request_id()` rejected a 32-byte non-NUL-terminated `ident` |
| `11331a-qubes-core-qrexec-daemon-safety-r43.patch` | `qubes-core-qrexec` (`release4.3` @ `205db68abd6d`) | OK | **BLOCKED** | **B-11331a-1 & B-11331a-2:** Same at `daemon/qrexec-daemon.c:607` (patch line `37`) and `daemon/qrexec-daemon.c:801-802` (patch lines `54-55`) |
| `11327b-qubes-core-vchan-xen-init-cleanup-main.patch` | `qubes-core-vchan-xen` (`main` @ `6a629c8bd911`) | OK | **PASS** | None |
| `11327b-qubes-core-vchan-xen-init-cleanup-r43.patch` | `qubes-core-vchan-xen` (`release4.3` @ `a1337c282ffe`) | OK | **PASS** | None |
| `11327b-xen-419-libxenvchan-init-cleanup.patch` | `xen-4.19` (`1e04cd7ccb8b`) | OK | **PASS** | None |

---

## Detailed Adversarial Findings & Blocker Proofs

### 1. `11331a-qubes-core-qrexec-daemon-safety-{main,r43}.patch` — **BLOCKED**

#### Blocker B-11331a-1 (CRITICAL Functional Regression: Breaks All Real C `MSG_SERVICE_CONNECT` Calls)
- **Exact Location:**
  - `11331a-qubes-core-qrexec-daemon-safety-main.patch` lines `50-53` (`daemon/qrexec-daemon.c:606-608`)
  - `11331a-qubes-core-qrexec-daemon-safety-r43.patch` lines `36-38` (`daemon/qrexec-daemon.c:606-608`)
  ```c
  len <= sizeof(policy_pending[i].params.ident) &&
  strlen(buf) + 1 == len &&
  strcmp(policy_pending[i].params.ident, buf) == 0
  ```
- **Root Cause:**
  Every real C sender of `MSG_SERVICE_CONNECT` in `qubes-core-qrexec` transmits the full 32-byte `struct service_params` (`char ident[32]`, zero-padded by `strncpy`), **not** `strlen(ident) + 1` bytes:
  1. **VM-to-VM service calls** (`daemon/qrexec-daemon-common.c:284-294`, `send_service_connect()`):
     ```c
     hdr.type = MSG_SERVICE_CONNECT;
     hdr.len = sizeof(exec_params) + sizeof(srv_params); /* 8 + 32 = 40 */
     strncpy(srv_params.ident, conn_ident, sizeof(srv_params.ident) - 1);
     srv_params.ident[sizeof(srv_params.ident) - 1] = '\0';
     ```
  2. **VM-to-dom0 service calls** (`daemon/qrexec-daemon-common.c:517-524`, `run_qrexec_to_dom0()`, and `daemon/qrexec-client.c:292-304`):
     ```c
     negotiate_connection_params(s, 0, MSG_SERVICE_CONNECT, svc_params, sizeof(*svc_params), ...);
     ```
  In `handle_cmdline_body_from_client()`, `len = hdr->len - sizeof(*params)` is therefore **`32`**, while `buf` is e.g. `"SOCKET11\0\0...\0"` (`strlen(buf) == 8`). `strlen(buf) + 1 == len` evaluates `9 == 32` (`false`), causing `qrexec-daemon` to log `"Connection with ident SOCKET11 not requested or already handled"` and terminate the client connection!
  Why the author's test missed it: `test_qrexec_real.c` manually built a 9-byte `sizeof("SOCKET11")` buffer instead of calling `send_service_connect()` / `negotiate_connection_params()`, and upstream `qrexec/tests/socket/daemon.py` mocks the client in `TestDaemon` (9-byte `ident + b"\0"`) and mocks the daemon in `TestClient` (`struct.pack("<LL32s", ...)` at lines `933, 967`).
- **Adversarial C Reproduction (`/srv/qubes-lab/runs/adv-review-wave2/t-11331a/adv_test_qrexec.c`):**
  - **Pre-patch (`origin/main` & `origin/release4.3`):**
    ```
    adv_A_real_send_service_connect_vm2vm      -> PASS (exited=1 code=0 sig=0)
    adv_B_real_negotiate_dom0_service_connect  -> PASS (exited=1 code=0 sig=0)
    ```
  - **Post-patch (`11331a` `main` & `release4.3`):**
    ```
    handle_cmdline_body_from_client: Connection with ident SOCKET11 not requested or already handled
    ADV_FAIL: real send_service_connect("SOCKET11") REJECTED by qrexec-daemon! response_sent=0
    adv_A_real_send_service_connect_vm2vm      -> FAIL (exited=1 code=10 sig=0)
    ADV_FAIL: real run_qrexec_to_dom0 negotiate_connection_params REJECTED! ok=0 response_sent=0
    adv_B_real_negotiate_dom0_service_connect  -> FAIL (exited=1 code=11 sig=0)
    ```
- **Required Fix:** Allow trailing NUL padding up to `len` (matching `validate_request_id()` at `daemon/qrexec-daemon.c:1412`), e.g. verify that every byte `buf[j]` for `j` from `strlen(buf)` to `len - 1` is `'\0'` (which accepts both 32-byte zero-padded `struct service_params` from C clients and `strlen + 1` packets from Python tests, while still rejecting embedded NULs followed by non-NUL bytes like `"SOCKET1\0evil\0"`). Also `memset(&srv_params, 0, sizeof(srv_params))` in `send_service_connect()` / `qrexec-client.c` for cleanliness (note `strncpy` already zeroes bytes `0..30` after NUL and byte `31` is explicitly set to `'\0'`).

#### Blocker B-11331a-2 (ASan Buffer Over-Read in `send_service_refused()` When `vchan == NULL`)
- **Exact Location:**
  - `11331a-qubes-core-qrexec-daemon-safety-main.patch` lines `68-72` (`daemon/qrexec-daemon.c:800-804`)
  - `11331a-qubes-core-qrexec-daemon-safety-r43.patch` lines `53-57` (`daemon/qrexec-daemon.c:800-804`)
  ```c
  if (!vchan) {
      LOG(ERROR, "Cannot send MSG_SERVICE_REFUSED for %s: vchan is NULL",
              untrusted_params->ident);
      return;
  }
  ```
- **Root Cause:**
  In `handle_message_from_agent()` (`daemon/qrexec-daemon.c:1477-1479, 1511/1535, 1557/1581`), when `validate_request_id(&untrusted_params.request_id, ...)` rejects a 32-byte `ident` **because it contains no NUL terminator**, it immediately calls `send_service_refused(vchan, &untrusted_params.request_id)`. When `vchan == NULL`, `%s` reads past the end of `untrusted_params->ident[32]`.
- **Adversarial ASan Proof (`t-11331a/adv_test_qrexec.c`, `post-main` & `post-r43`):**
  ```
  ==20==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x503000000060
  READ of size 35 at 0x503000000060 thread T0
      #4 0x404098 in send_service_refused daemon/qrexec-daemon.c:801
  0x503000000060 is located 0 bytes after 32-byte region [0x503000000040,0x503000000060)
  ```
- **Required Fix:** Format with bounded precision `%.*s` and `(int)sizeof(untrusted_params->ident)`.
- **Other Checks on `11331a`:**
  - `buf` NUL-termination at `daemon/qrexec-daemon.c:608, 614`: Guaranteed by `hdr->len > sizeof(*params)` (`len >= 1`) at line `568` and `if (buf[len - 1] != '\0') goto terminate;` at line `593`.
  - `reap_children()` FD / double-free check: Verified across 50 `SIGKILL`-ed child iterations (`adv_D_reap_signal_children_fd_leak_check -> PASS`, `0` leaked FDs in `/proc/self/fd`, `0` LSan leaks).

---

### 2. `11330c-qubes-gui-daemon-pacat-vchan-{main,r43}.patch` — **BLOCKED**

- **Verified Safe (`stream_cork()` / `pa_operation_unref(NULL)`):**
  - All 6 `pa_stream_cork()` sites route through `stream_cork(pa_stream *s, int b)` (`pulse/pacat-simple-vchan.c:189-197`, patch lines `47-55`), which checks `if (!s) return;` and `if (o) pa_operation_unref(o);`.
  - Tested against **real `libpulse`** (`/srv/qubes-lab/runs/adv-review-wave2/t-11330c-realpa/adv_pacat_real_libpulse.c`): confirmed real `pa_operation_unref(NULL)` aborts with `SIGABRT`, confirmed real `pa_stream_cork()` returns `NULL` on an unconnected stream, and confirmed `stream_cork()` does **not** crash (`rc=0`). `start_drain()` (`:211`) and `playback_stream_drain()` (`:298`) also guard `if (!(o = ...)) return;` before `pa_operation_unref(o)`. Also confirmed real `pa_stream_is_corked(UNCONNECTED)` returns `-15` (`-PA_ERR_BADSTATE`), which is non-zero/truthy in `if (!u->play_stream || pa_stream_is_corked(u->play_stream))`.

#### Blocker B-11330c-1 (`pulseaudio_reconnect()` Leaves Active `pa_io_event` Watchers With `u->play_stream == NULL` -> `SIGABRT` & Leak)
- **Exact Location:** `pulse/pacat-simple-vchan.c:125-156` (called from `PA_CONTEXT_FAILED` at `:837-840`)
- **Root Cause:**
  While `11330c` fixed the `quit: -> goto main;` vchan reconnect path (and claims in its subject/commit message to *"fix pacat-simple-vchan reconnect lifecycle, NULL stream cork, and pa_operation leaks"*), it missed the PulseAudio daemon reconnect function `pulseaudio_reconnect(struct userdata *u)`.
  When PulseAudio restarts (`PA_ERR_CONNECTIONTERMINATED`):
  1. `stream_state_callback(PA_STREAM_FAILED)` (`:599-603`) breaks early without freeing `u->play_stdio_event`.
  2. `pulseaudio_reconnect(u)` sets `u->play_stream = NULL` (`:131`) and `u->rec_stream = NULL` (`:136`), then calls `pa_context_disconnect(u->context)` (`:140` — a no-op in `libpulse` when context state is already `PA_CONTEXT_FAILED`), leaving **`u->play_stdio_event` and `u->rec_stdio_event` armed in the GLib mainloop** while `u->play_stream == NULL`!
  3. Any playback data arriving on `play_ctrl` before the new PA stream reaches `PA_STREAM_READY` fires `vchan_play_callback()` (`:449`) -> `pa_stream_writable_size(u->play_stream)` with `u->play_stream == NULL` -> **immediate `SIGABRT` (`Assertion 'p' failed`) inside `libpulse`**!
  4. Once the new PA context/stream reaches `PA_CONTEXT_READY` (`:817`) and `PA_STREAM_READY` (`:580`), `io_new()` overwrites the non-NULL `u->rec_stdio_event` and `u->play_stdio_event` pointers, leaking both `pa_io_event` objects and leaving an unremovable duplicate `vchan_play_callback` watcher.
- **Adversarial Real-`libpulse` Proof (`t-11330c-realpa/adv_pacat_real_libpulse.c`):**
  ```
  [info] after pulseaudio_reconnect: play_stream=(nil) play_stdio_event=0x5060000000e0 rec_stdio_event=0x506000000140
  [FINDING] vchan_play_callback after pulseaudio_reconnect CRASHED with signal 6!
  ```
- **Required Fix:** In `pulseaudio_reconnect(u)` (and before `io_new()` in `PA_STREAM_READY` / `PA_CONTEXT_READY` as defense in depth), free and `NULL` out `u->play_stdio_event` and `u->rec_stdio_event`, clear stream/context state callbacks before unref/disconnect, and reset `u->draining = false` and `u->rec_stream_connect_in_progress = false` (also guard `if (!u->play_stream) return;` in `vchan_play_callback()`).

#### Blocker B-11330c-2 (`pa_context_drain()` Leaks `pa_operation *` in `stream_drain_complete()`)
- **Exact Location:** `pulse/pacat-simple-vchan.c:181-186` (post-patch)
  ```c
  if (!pa_context_drain(u->context, context_drain_complete, NULL))
      pa_context_disconnect(u->context);
  ```
- **Root Cause & Fix:** When `pa_context_drain()` returns a non-NULL `pa_operation *o`, it is discarded without `pa_operation_unref(o)` (the author's mock `__wrap_pa_context_drain` always returned `NULL`, hiding the leak). Capture `pa_operation *o = pa_context_drain(...);` and call `pa_operation_unref(o);` in the `else` branch.

---

### 3. `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-{main,r43}.patch` — **BLOCKED**

- **C Changes (`gui-daemon/xside.c`) — Verified Clean:**
  - `moveresize_vm_window()` (`xside.c:2037-2054` on `main`, `:1801-1818` on `r43`) properly guards `!vm_window->override_redirect && vm_window->local_frame_winid != 0`, validates `act_type == XA_CARDINAL && act_fmt == 32 && nitems == desktop_coordinates_size`, unconditionally calls `XFree(frame_extents)` when `ret == Success` (fixing an upstream memory leak on malformed `_NET_FRAME_EXTENTS`, verified under Xvfb + LSan), and deletes stale `_NET_FRAME_EXTENTS` on `override_redirect` moves and `MSG_UNMAP`.
  - `process_xevent_mapnotify()` (`xside.c:2755-2759` on `main`, `:2519-2523` on `r43`) zero-initializes `hdr` and `map_info.transient_for = None`.

#### Blocker B-H03-1 (AudioVM Restart Desynchronizes `self.attached_vms` in `qubesguidaemon/mic.py`)
- **Exact Location:**
  - `main`: `qubesguidaemon/mic.py:116-123, 302-308, 354-362` (`h03-...-main.patch` lines `125-133, 238-253`)
  - `release4.3`: `qubesguidaemon/mic.py:110-117, 255-261, 307-315` (`h03-...-r43.patch` lines `128-136, 237-252`)
- **Root Cause:**
  Pre-patch, `on_device_list_attached_mic()` queried `audiovm.untrusted_qdb.read(f"/audio-input-config/{vm.name}")`, so restarting a non-dom0 AudioVM (`sys-audio`) automatically reset attachment state to detached (matching `sys-audio`'s fresh empty QubesDB).
  Post-patch, `MicDeviceExtension` tracks attachments in `self.attached_vms`, but `on_domain_shutdown(self, vm, ...)` and `on_domain_qdb_create(self, vm, ...)` only call `self.attached_vms.discard(vm.name)` (discarding `"sys-audio"` itself, **not** client VMs whose `audiovm == vm`).
- **Adversarial Python Reproduction (`t-guid-all4`):**
  ```
  [main] After sys-audio restart: sys_audio QDB /audio-input-config/work=None, dom0 list_attached=1 (attached_vms={'work'})
  [r43]  After sys-audio restart: sys_audio QDB /audio-input-config/work=None, dom0 list_attached=1 (attached_vms={'work'})
  ```
  **Impact:**
  1. After `sys-audio` restarts, recording in `work` is disabled in `sys-audio` (`/audio-input-config/work` is absent), but dom0 `qvm-device mic` / GUI tray still reports `dom0:mic` attached to `work`, causing `qvm-device mic attach work dom0:mic` to fail with `DeviceAlreadyAttached`.
  2. If `work.audiovm` is subsequently changed (`on_property_set`), `subject.name in self.attached_vms` is still `True` and silently writes `/audio-input-config/work = "1"` to the new AudioVM even though `sys-audio`'s shutdown had terminated the session.
- **Required Fix:** When `vm` shuts down (`on_domain_shutdown`) or recreates its QubesDB (`on_domain_qdb_create`, unless `isinstance(vm, qubes.vm.adminvm.AdminVM)`), also discard `q.name` from `self.attached_vms` (and fire `device-detach:mic` on `on_domain_shutdown`) for every domain `q` in `vm.app.domains.values()` where `getattr(q, "audiovm", None) == vm`.

---

## Verified PASS Patches — Adversarial Test Summary

1. **`11322-qubes-core-qubesdb-zero-hdr-{main,r43}.patch` (`qubes-core-qubesdb`):**
   - Every `struct qdb_hdr` send/write site in `client/qdb-client.c` (`qdb_read`, `qdb_list`, `qdb_multiread`, `qdb_write`, `qdb__simple_cmd`, `qdb_read_watch`) and `daemon/` (`verify_hdr`, `handle_multiread`, `handle_list`, `handle_vchan_data`, `handle_client_data`, `request_full_db_sync`, `qubesdb_fire_watches`, `pipe_thread_client`) verified under **Clang MSan (`-fsanitize=memory -fsanitize-memory-track-origins=2`)** and **GCC `-O2`/`-O3` ASan+UBSan+LSan** with explicit `0xAA`/`0x5A` stack poisoning (`ADV_QDB_EDGE_FAILS=0`, `ADV_QDB_CLIENT_LEAK_BYTES=0` on both `main` and `release4.3`).
   - All `-Wextra` signedness changes verified: `ino_t` holds 64-bit inodes (`0x100000042ULL`) without 32-bit sign truncation and never uses `-1`; `write_client_buffered()` preserves `-1` return on `EAGAIN`; `discard_data()` `while (amount > 0)` prevents signed underflow UB on `data_len = 0xFFFFFFFF`; `< (ssize_t)strlen("ready")` fixes a pre-existing `-1` unsigned promotion bug.

2. **`11316-qubes-gui-daemon-override-redirect-border-{main,r43}.patch` (`qubes-gui-daemon`):**
   - Verified standalone and combined sequentially (both forward `11316 -> h03 -> 11330a -> 11330c` and reverse `11330c -> 11330a -> h03 -> 11316`) on `main` and `release4.3` under `-Wall -Wextra -Werror -fsanitize=address,undefined` + live `Xvfb`.
   - Verified `handle_map()` with `g->screen_window == NULL` and `shmseg == QUBES_NO_SHM_SEGMENT` (`1024/1024` red border pixels, `0` X11 errors), legitimate `0`-border windows (`override_redirect == 0`, `_NET_WM_STATE_FULLSCREEN`, and docked `trayicon_border == 0` -> `0` red pixels), and unmapped/off-screen `(-500, -500)` windows with `0x0` `g->screen_window` (`0` X11/sanitizer errors).

3. **`11330a-qubes-gui-daemon-cmdline-prop-{main,r43}.patch` (`qubes-gui-daemon`):**
   - Verified standalone and combined on `main` and `release4.3`. Single-element (`c:42`), multi-element (`c:1,0x10,0`), `c:-1`, `s:hello,world`, and `a:_NET_WM_STATE` parse accurately; malformed inputs (`c:`, `c:,1`, `c:1,`, `c:1,,2`, `c:1,abc`, `c: ,2`) exit cleanly with code `1` and `0` sanitizer/LSan errors.

4. **`11330b-qubes-gui-agent-linux-clipboard-flags-{main,r43}.patch` (`qubes-gui-agent-linux`):**
   - Built real `qubes-gui` on `main` and `release4.3` with `-Wall -Wextra -Werror -fsanitize=address,undefined` and ran adversarial tests against real `libX11` + `Xvfb` with **normal `return 0` so LeakSanitizer executed** (unlike the author's harness which called `_exit(0)`):
     - Missing `_NET_WM_STATE`, malformed format-8/format-16 `_NET_WM_STATE` (including `changed == 0`), unknown `winid` (verifying 8-byte `msg_window_flags` vchan consumption with zero stream desync), and 80 oversized `XA_ATOM` items + 3 flags: `ADV_11330b_XVFB_LSAN=PASS` (`0` leaks, `0` X11 errors).
     - `MSG_CLIPBOARD_DATA` with `len = 0`, `256000` (`MAX_CLIPBOARD_BUFFER_SIZE`), and `256001` (`MAX_CLIPBOARD_BUFFER_SIZE + 1`, matching `qubes-gui-protocol.h:98-103` and `xside.c:1328`) + live `XSelectionRequest` (`UTF8_STRING`): `0` overflows/errors; `len = 256002` cleanly rejected (`exit(1)`).

5. **`11327b-qubes-core-vchan-xen-init-cleanup-{main,r43}.patch` & `11327b-xen-419-libxenvchan-init-cleanup.patch`:**
   - Exhaustively tested all partial-init failure paths under ASan+LSan+UBSan (`ADV_XENVCHAN_PARTIAL_INIT_FAILS=0`, `ADV_QUBES_VCHAN_FULL_FAILS=0` on `main` and `release4.3`):
     - `qubes-core-vchan-xen`: server `xc_interface_open` fail, `libvchan_wait` -> `libvchan_close` (no `xs_path` double-free or duplicate `xs_rm`), client fail at `xs_watch` (frees `xs_path`, no `xs_rm`), client fail at `libxenvchan_client_init` (`xs == NULL`, `xs_path == NULL` safe), loopback fail, and `libvchan_close(NULL)`.
     - `xen-4.19`: all 7 server init failure steps with multi-page `8192`-byte rings (`order = 13 >= PAGE_SHIFT`, verifying zero NULL unshares and zero double-unshares when `read.buffer` succeeds and `write.buffer` fails), client partial map failure (zero double-unmaps), and full multi-page client close (`xengnttab_unmap` used instead of union-confused `xengntshr_unshare`).
