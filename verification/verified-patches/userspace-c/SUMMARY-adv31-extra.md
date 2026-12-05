# Wave 2 Extra Remediation Summary — Advisory 31 (`W2-5-05`, `M2-04`, `LIBXL-QMP-01`)

> **5 December 2026 status note:** On 5 December 2026, upstream `QubesOS/qubes-gui-daemon` merged 9 clipboard fixes + `border-bypass` in `v4.3.20` (`0542143` on `release4.3`, `4d8c251` on `main`; `4.3.20-1.fc41` in R4.3 `current-testing`/`security-testing`, while `current` ships `4.3.18-1.fc41`), so `w2-5-05-*` applies only on `<= v4.3.18` (see [`p4-gui-x11/`](../../../patches/verified/post-saturation/p4-gui-x11/README.md)); `m2-04` and `libxl-qmp-01` also stack cleanly on `qubes-vmm-xen` `v4.19.6-7` ([`p1-xen-419/`](../../../patches/verified/post-saturation/p1-xen-419/README.md)).

All patches, real-source sanitizer test harnesses, build/test logs, and checksums are stored in `/srv/qubes-lab/runs/wave2-extra-31/out/`.

- **Zero compiler warnings suppressed** (`-Wno-*` strictly absent across all patches and test builds).
- **Every commit** carries `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.
- **Clean `git am --whitespace=error` & `patch --fuzz=0 -p1` verified**, including sequential `git am --whitespace=error` of all 6 `qubes-gui-daemon` patches (`11316 + h03 + 11330a + 11330c + 11326e + w2-5-05`) on `main` and `release4.3`, and sequential `git am --whitespace=error` of `m2-04 + libxl-qmp-01` on `xen-4.19`.

## Patch Inventory & Checksums

| Patch File | Target Repository / Tree | Branch / Base | SHA-256 | Test Harness | Verification Log |
|---|---|---|---|---|---|
| `w2-5-05-qubes-gui-daemon-clipboard-clear-main.patch` | `qubes-gui-daemon` | `main` (`9d1dc9648e7f`) | `3f8f11f2e13d82a61eba155299475e955d75968bb4c9339bcb7a088bbcde2156` | `test_w2_5_05_real_xside.c` | `w2-5-05-gui-daemon-clipboard-build-and-test.log` |
| `w2-5-05-qubes-gui-daemon-clipboard-clear-r43.patch` | `qubes-gui-daemon` | `release4.3` (`1fec627cf125`) | `2c7292b3916e6d1ae8052c7a2575ca3ea5900abbd0e3c4e357533b7f25c8a5ed` | `test_w2_5_05_real_xside.c` | `w2-5-05-gui-daemon-clipboard-build-and-test.log` |
| `m2-04-xen-419-vchan-socket-proxy.patch` | `xen-4.19` (`tools/vchan/vchan-socket-proxy.c`) | `1e04cd7ccb8b` | `d5d93efcc39d4c7fa91f68645a11b5f87471fa1442b471df59efbdec85b21012` | `test_m2_04_real_vchan_proxy.c` | `m2-04-vchan-socket-proxy-build-and-test.log` |
| `libxl-qmp-01-xen-419-qmp-txbuf-guard.patch` | `xen-4.19` (`tools/libs/light/libxl_qmp.c`) | `1e04cd7ccb8b` | `6c2404a0f2349fe99c41507fe156942dc06456b1efca6d11c9328882db25b771` | `test_libxl_qmp_01_real.c`, `test_libxl_qmp_poll.c` | `libxl-qmp-01-build-and-test.log` |

## Findings, Fixes & Pre-Fix FAIL -> Post-Fix PASS Results

### 1. Item 8 (`W2-5-05`) — `qubes-gui-daemon` (`gui-daemon/xside.c`)
- **Fix:** In `handle_clipboard_data()` (`main` & `release4.3`) and `handle_clipboard_data_image()` (`main`), acquire `inter_appviewer_lock(g, 1)` and validate `clipboard_file_xevent_time` before calling `clear_clipboard(&metadata)` on empty (`sent_size == 0`) or oversized requests, route empty/oversized clears through `goto error;` so `umask`, `inter_appviewer_lock(g, 0)`, `g->clipboard_requested = 0`, and `free(untrusted_data)` always execute, and on the stale-timestamp discard path reset `g->clipboard_requested = 0` and call `free(untrusted_data)`.
- **Component Build:** Real `qubes-guid` built cleanly with `-Wall -Wextra -Werror` both standalone and combined with `11316 + h03 + 11330a + 11330c + 11326e` on `main` and `release4.3`.
- **Sanitizer Verification (`-Wall -Wextra -Werror -fsanitize=address,undefined` + LSan `detect_leaks=1`):**
  - `main`: **PRE FAIL (`4/4` failures: `LeakSanitizer: Direct leak of 65536 byte(s)` at `xside.c:1345`, cross-VM vault clipboard wiped by stale 0-byte `MSG_CLIPBOARD_DATA`, lockless `clear_clipboard()`, and oversized image wipe)** -> **POST PASS (`4/4` PASS, `W2_5_05_FAILS=0`, `0` LSan leaks)**.
  - `release4.3`: **PRE FAIL (`3/3` failures: `LeakSanitizer: Direct leak of 65536 byte(s)` at `xside.c:1264`, cross-VM vault clipboard wipe, and lockless `clear_clipboard()`)** -> **POST PASS (`3/3` PASS, `W2_5_05_FAILS=0`, `0` LSan leaks)**.

### 2. Item 3 (`M2-04`) — `xen-4.19` (`tools/vchan/vchan-socket-proxy.c`)
- **Fix:** Check `if (ret > 0) insiz += ret;` (and `if (verbose && ret > 0)`) in `data_loop()` so `EAGAIN` (`ret == -1`) never decrements `insiz` negative into an out-of-bounds `memmove()` in `vchan_wr()`; restrict incoming `reconnect_marker_value` parsing in `data_loop()` to server mode (`state->is_server`) and clear `insiz = 0; outsiz = 0;` across client-mode sessions; deduplicate `output_fd`/`input_fd` closes via `close_socket_fds()`; guard `FD_ISSET` against `-1`; add `'r:'` to `getopt_long()`; and cast `(int)sizeof(marker_buf)` for `-Wextra` cleanliness.
- **Component Build:** Real `vchan-socket-proxy` binary built cleanly via `make -C tools/vchan APPEND_CFLAGS="-Wall -Wextra -Werror" vchan-socket-proxy`.
- **Sanitizer Verification (`-Wall -Wextra -Werror -fsanitize=address,undefined`):**
  - **PRE FAIL (`3/3` failures: `AddressSanitizer: unknown-crash READ of size 18446744073709550591` in `memmove <- vchan_wr` at `vchan-socket-proxy.c:117`, `2` `EBADF` double-closes + cross-session `outbuf` smuggling in dom0 client mode, and `1` `EBADF` double-close in server mode)** -> **POST PASS (`3/3` PASS, `M2_04_FAILS=0`, `exit=0`)**.

### 3. Item 7 (`LIBXL-QMP-01`) — `xen-4.19` (`tools/libs/light/libxl_qmp.c`)
- **Fix:** Reject QMP replies (`LIBXL__QMP_MESSAGE_TYPE_RETURN` / `ERROR`) with `ERROR_PROTOCOL_ERROR_QMP` in `qmp_ev_handle_message()` when `ev->tx_buf != NULL` in `qmp_state_capability_negotiation` or when `ev->tx_buf != NULL || ev->msg != NULL` in `qmp_state_waiting_reply`, and replace reachable `ev->tx_buf` assertions in `qmp_ev_handle_message()` and `qmp_ev_callback_writable()` with clean protocol-error handling so a stubdomain pipelining replies against deterministic QMP ID `0x786c7101` cannot abort `virtxend` or forge pre-send completions.
- **Component Build:** Real `libxl_qmp.o`, `libxl_qmp.opic`, `libxenlight.so.4.19.0`, and `libxenlight.a` built cleanly in `tools/libs/light` with `-Werror`.
- **Sanitizer Verification (`-Wall -Wextra -Werror -fsanitize=address,undefined` linked against real `libxenlight` + `libyajl`):**
  - **PRE FAIL (`case1` aborts with `SIGABRT` `Assertion '!ev->tx_buf' failed` at `libxl_qmp.c:1461`; `case2` accepts forged pipelined reply before caller command is transmitted)** -> **POST PASS (`case1` and `case2` cleanly return `ERROR_PROTOCOL_ERROR_QMP` and dispose `ev`; `case3` legitimate QMP roundtrip succeeds with `rc == 0`; `LIBXL_QMP_01_FAILS=0`)**.
