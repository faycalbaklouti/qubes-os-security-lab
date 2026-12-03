# Wave 2 Remediation Summary — Qubes C Userspace Daemons

All patches, component build logs, and real-source sanitizer **pre-fix FAIL -> post-fix PASS** verification logs (including adversarial review regression fixes) are stored in `/srv/qubes-lab/runs/wave2-userspace-c/out/`.

- **Zero compiler warnings suppressed** (`-Wno-*` strictly absent across all patches and build invocations).
- **Every commit** carries `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`.
- **Applicability verified** against exact upstream `origin/main` and `origin/release4.3` commits via both `git am --whitespace=error` and `patch --batch --forward --fuzz=0 -p1` (and all four `qubes-gui-daemon` patches apply both standalone and sequentially in both forward and reverse order on `main` and `release4.3`, verified in `guid-all4-combined-and-fc44-verify.log`).

## Patch Inventory & Checksums

| Patch File | Repository | Branch | Base Commit SHA | SHA-256 | Verification Log |
|---|---|---|---|---|---|
| `11322-qubes-core-qubesdb-zero-hdr-main.patch` *(2-commit series)* | `qubes-core-qubesdb` | `main` | `0e21ba358084e873812e14065633cbc4d3cf6971` | `8d9729dbd3c56fb506f03dc098d011f9d2a29fc3153584f1f2c51081b8ccec52` | `11322-qubesdb-build-and-test.log` |
| `11322-qubes-core-qubesdb-zero-hdr-r43.patch` *(2-commit series)* | `qubes-core-qubesdb` | `release4.3` | `aeb3c8d8486673636964bc3beb4819d981dd3920` | `2f19f569a8e12d19afbcfc5840229dacfdb1294fd666b225e0b6c8777a207675` | `11322-qubesdb-build-and-test.log` |
| `11322-01-qubes-core-qubesdb-wextra-clean-main.patch` *(commit 1/2)* | `qubes-core-qubesdb` | `main` | `0e21ba358084e873812e14065633cbc4d3cf6971` | `618d6cd1d83a8ab789a47e819b76187e95695748a7ba267ebd05a96a5c7924d5` | `11322-qubesdb-build-and-test.log` |
| `11322-02-qubes-core-qubesdb-zero-hdr-main.patch` *(commit 2/2)* | `qubes-core-qubesdb` | `main` (+`11322-01`) | `0e21ba358084e873812e14065633cbc4d3cf6971` | `dadebfb87b3c289e588110ed2fc578ebcf389c337550f16615674a28525b1c61` | `11322-qubesdb-build-and-test.log` |
| `11322-01-qubes-core-qubesdb-wextra-clean-r43.patch` *(commit 1/2)* | `qubes-core-qubesdb` | `release4.3` | `aeb3c8d8486673636964bc3beb4819d981dd3920` | `2ce124573c860cf571f3c0c973c501fd5fd6ab19ce8093476ca5d79a38ea225b` | `11322-qubesdb-build-and-test.log` |
| `11322-02-qubes-core-qubesdb-zero-hdr-r43.patch` *(commit 2/2)* | `qubes-core-qubesdb` | `release4.3` (+`11322-01`) | `aeb3c8d8486673636964bc3beb4819d981dd3920` | `5daf32239e42b643f52ac1630f6d14518cd5e5f99c80aaf18678cb7285267b7d` | `11322-qubesdb-build-and-test.log` |
| `11316-qubes-gui-daemon-override-redirect-border-main.patch` | `qubes-gui-daemon` | `main` | `9d1dc9648e7f71dc13eb33726cf3a28baa1e4fc5` | `01a338917df7e9e5d1a0534bd9f9717ee55999057bde5b6a0012084b80cb7bf3` | `11316-gui-daemon-border-build-and-test.log` |
| `11316-qubes-gui-daemon-override-redirect-border-r43.patch` | `qubes-gui-daemon` | `release4.3` | `1fec627cf125f00d7fa31242895f98a87d31da7d` | `4eb977ea53150fb4a722995d428ec734c8d4cebbb221644dfae7f4378d76bf3d` | `11316-gui-daemon-border-build-and-test.log` |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch` | `qubes-gui-daemon` | `main` | `9d1dc9648e7f71dc13eb33726cf3a28baa1e4fc5` | `081e12082b41acb4f6b92eb3414383466256dd765b6e82f1cea701959f463d26` | `h03-gui-daemon-invariants-build-and-test.log` |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch` | `qubes-gui-daemon` | `release4.3` | `1fec627cf125f00d7fa31242895f98a87d31da7d` | `85f272b53d7fcde5db84a6c08652860a1def420ceaa3fa093af9f70cc758959c` | `h03-gui-daemon-invariants-build-and-test.log` |
| `11330a-qubes-gui-daemon-cmdline-prop-main.patch` | `qubes-gui-daemon` | `main` | `9d1dc9648e7f71dc13eb33726cf3a28baa1e4fc5` | `aab289399cc56edad9623d13aabbc8c437cbcb2840007958bff8d153df21b7dc` | `11330a-gui-daemon-cmdline-prop-build-and-test.log` |
| `11330a-qubes-gui-daemon-cmdline-prop-r43.patch` | `qubes-gui-daemon` | `release4.3` | `1fec627cf125f00d7fa31242895f98a87d31da7d` | `4623567de0cd8fa81f9bf164fb652a6af18331c8effe26ebfd97968e34dd8e71` | `11330a-gui-daemon-cmdline-prop-build-and-test.log` |
| `11330b-qubes-gui-agent-linux-clipboard-flags-main.patch` | `qubes-gui-agent-linux` | `main` | `2ff799ab85421dcbb34a2983c8c4e23dd611fc28` | `b8d891ced0094cea02083707368edd3b1b054637d05f8760f9d1dece8c6c59ae` | `11330b-gui-agent-build-and-test.log` |
| `11330b-qubes-gui-agent-linux-clipboard-flags-r43.patch` | `qubes-gui-agent-linux` | `release4.3` | `a7528d157abea4fef71dacf64bb1981e24ef1a1d` | `5144159ed4e30428b1de636fdf2367074a97fc917361422ed7cc885b401ebbcb` | `11330b-gui-agent-build-and-test.log` |
| `11330c-qubes-gui-daemon-pacat-vchan-main.patch` | `qubes-gui-daemon` | `main` | `9d1dc9648e7f71dc13eb33726cf3a28baa1e4fc5` | `db0310d4b42a892f3ce4685c1c63d01514ff9b343805587a54fe79512b4939fe` | `11330c-gui-daemon-pacat-build-and-test.log` |
| `11330c-qubes-gui-daemon-pacat-vchan-r43.patch` | `qubes-gui-daemon` | `release4.3` | `1fec627cf125f00d7fa31242895f98a87d31da7d` | `12a44eaafe0b26ffb2d70861306871e8eb3412f8b163de9da811897244a60854` | `11330c-gui-daemon-pacat-build-and-test.log` |
| `11331a-qubes-core-qrexec-daemon-safety-main.patch` | `qubes-core-qrexec` | `main` | `662cbf08f7433633470d34b5cd05676b035c609f` | `c027d8daaadca593d03f8ad5247acf7cf541dd81e2153c737521dad6824ad1ea` | `11331a-qrexec-build-and-test.log` |
| `11331a-qubes-core-qrexec-daemon-safety-r43.patch` | `qubes-core-qrexec` | `release4.3` | `205db68abd6d89dff1bc03bce8ce0c88749b7248` | `0867121ebe8ae495504146b4efc090b9eef892c9c6a8eabf9c6d1d91f69faaa7` | `11331a-qrexec-build-and-test.log` |
| `11327b-qubes-core-vchan-xen-init-cleanup-main.patch` | `qubes-core-vchan-xen` | `main` | `6a629c8bd9117281cfc1d2852f27bf42fa6a2e71` | `4562e1cdca12c5a2d47b502c73ac0d84f2f0fbabe8c8c68fecb5cda80114d8d7` | `11327b-vchan-build-and-test.log` |
| `11327b-qubes-core-vchan-xen-init-cleanup-r43.patch` | `qubes-core-vchan-xen` | `release4.3` | `a1337c282ffefcfc13a570683c57bc04813038db` | `cfb03af4a030913a2a559a0a9f6e626535c204cae0d95247b59f459a5d169559` | `11327b-vchan-build-and-test.log` |
| `11327b-xen-419-libxenvchan-init-cleanup.patch` *(Xen 4.19 `tools/libs/vchan`)* | `xen-4.19` (`/srv/qubes-lab/tcb/xen-4.19`) | `4.19.6 + 0602` | `1e04cd7ccb8b` | `c223c8549ddedfc75921a2f2f3c5a1e372c8fb685f8ea2b935f745970f0f7315` | `11327b-vchan-build-and-test.log` |

## Build Commands & Pre-Fix FAIL -> Post-Fix PASS Results

### 1. Issue #11322 — `qubes-core-qubesdb` (`11322-qubes-core-qubesdb-zero-hdr-{main,r43}.patch`)
- **Structure:** Clean 2-commit `git format-patch` series (also exported individually as `11322-01` and `11322-02`):
  1. `daemon: fix -Wextra sign-compare and unused-parameter warnings` (`ino_t` for `st_ino` fields in `qubesdb_internal.h`, signed/unsigned fixes in `db-cmds.c` and `db-daemon.c`, `-Wextra` enabled in `daemon/Makefile`).
  2. `Zero-initialize struct qdb_hdr across client and daemon to prevent stack/padding infoleak` (`memset(&hdr, 0, sizeof(hdr))` across `client/qdb-client.c`, `daemon/db-cmds.c`, `daemon/db-core.c`, `daemon/db-daemon.c`; `verify_hdr()` reconstruction into zeroed `clean_hdr`).
- **Pre-Fix (`HEAD~1`) -> Post-Fix (`HEAD`) Results (`main` & `release4.3`, FC41 & FC44):**
  - **GCC strict & GCC ASan/UBSan:** PRE **FAIL (`exit=1`, `FAIL_UNINIT_STACK_LEAKED_TO_VM: 112 nonzero header-tail bytes`)** -> POST **PASS (`exit=0`, `PASS_ZERO_UNINIT_LEAK`, `0` nonzero bytes)**.
  - **Clang MSan:** PRE **FAIL (`exit=1`, `MemorySanitizer: use-of-uninitialized-value` on stack `hdr`)** -> POST **PASS (`exit=0`, `0` MSan findings)**.

### 2. Issue #11316 (`H03-01`) & `H03-02..04` — `qubes-gui-daemon` (`main` + `release4.3`)
- **Split into two orthogonal patches:**
  1. `11316-qubes-gui-daemon-override-redirect-border-{main,r43}.patch`: Enforces `do_border = border_width > 0` in `do_shm_update()`, fixes the `g->screen_window` off-image early-return bypass, replaces the 4 border-clipping early returns with `w = 0`/`h = 0` so `XDrawRectangle` always paints the 2px colored border, and moves initial `override_redirect` `do_shm_update()` after `XMapWindow()` in `handle_map()`.
  2. `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-{main,r43}.patch`: Guards `_NET_FRAME_EXTENTS` on `!vm_window->override_redirect && vm_window->local_frame_winid != 0` with `XA_CARDINAL`/format-32 check, unconditional `XFree()`, and `MSG_UNMAP` cleanup (`H03-02`); zero-initializes `hdr` and `map_info.transient_for = None` in `process_xevent_mapnotify()` (`H03-03`); tracks authorized mic attachments in dom0 `self.attached_vms`, detaches and clears client VMs whose `audiovm == vm` when a non-dom0 AudioVM (`sys-audio`) shuts down or recreates its QubesDB (`B-H03-1`), handles `property-reset:audiovm`, and enforces `devices_denied` (`H03-04`).
- **Pre-Fix -> Post-Fix Results (`main` & `release4.3`):**
  - **`11316` (Real `xside.c` + Xvfb + ASan/UBSan):** PRE **FAIL (`0 / 1264` red border pixels)** -> POST **PASS (`1264 / 1264`)** + combined adversarial `adv_xside_combined.c` (`COMBINED_XSIDE_FAILS=0`).
  - **`h03` (`H03-02` Xvfb + `H03-03` Clang MSan + `H03-04`/`B-H03-1` `pytest`):** `H03-02` PRE **FAIL (`(-2, 0)` panel overlap)** -> POST **PASS (`(0, 28)`)**; `H03-03` PRE **FAIL (`MemorySanitizer: use-of-uninitialized-value`)** -> POST **PASS (`transient_for=0x00000000`)**; `H03-04` + `B-H03-1` PRE **FAIL (`3 failed`)** -> POST **PASS (`4 passed`, including `sys-audio` shutdown + QubesDB recreate regression tests, plus upstream `test_mic.py` `9/9 OK`)**.

### 3. Issue #11330a (`M2-01`) — `qubes-gui-daemon` (`11330a-qubes-gui-daemon-cmdline-prop-{main,r43}.patch`)
- **Fixes:** Allocates `nelements * sizeof(*value_c)` in `parse_cmdline_prop()`, validates empty/malformed comma-separated cardinal tokens upfront before `strtok` + `strtoul`, and replaces `strncpy(g->config_path, ...)` with bounded `snprintf()`.
- **Pre-Fix -> Post-Fix Results (`main` & `release4.3`):** PRE **FAIL (`AddressSanitizer: heap-buffer-overflow WRITE of size 8` and `SIGABRT` on `c:1,`)** -> POST **PASS (`exit=0` on valid props, clean `exit=1` on malformed props, `0` leaks/errors)**.

### 4. Issue #11330b (`W2-5-01` / `W2-5-02`) — `qubes-gui-agent-linux` (`11330b-qubes-gui-agent-linux-clipboard-flags-{main,r43}.patch`)
- **Fixes:** Rejects `MSG_CLIPBOARD_DATA` `len > MAX_CLIPBOARD_BUFFER_SIZE + 1` via `errx()`, computes `(size_t)len + 1` without 32-bit wraparound, guards `read_data()`/`write_data()` against negative signed sizes, validates `lookup_window()` and `XA_ATOM`/format-32, clamps `nitems <= MAX_WM_STATE_ITEMS (64)`, and sizes `new_state_list[MAX_WM_STATE_ITEMS + 3]`.
- **Pre-Fix -> Post-Fix Results (`main` & `release4.3`, FC44 & FC41):** PRE **FAIL (`4/4` ASan/UBSan overflows)** -> POST **PASS (`4/4` PASS, `0` LSan leaks)**.

### 5. Issues #11330c, #11331a, & #11327b
- **`11330c-qubes-gui-daemon-pacat-vchan-{main,r43}.patch` (`pulse/pacat-simple-vchan.c`):**
  - Resets all freed I/O events (`play_stdio_event`, `rec_stdio_event`), streams, callbacks, context, QubesDB handles, `GMainLoop`, and state flags across both `pulseaudio_reconnect()` (`B-11330c-1`) and `quit: -> goto main;`, guards NULL/non-ready streams in `vchan_play_callback()` / `send_rec_data()` / `playback_stream_drain()`, avoids double-closing `control_socket_fd`, guards `!u->play_stream` before `pa_stream_is_corked()`, and unrefs `pa_operation*` in `stream_cork()` and `pa_context_drain()` (`B-11330c-2`).
  - Real `pacat-simple-vchan` built on FC41 (`gcc 14.3.1`) and FC44 (`gcc 16.2.1`) with `-Wall -Wextra -Werror -fsanitize=address,undefined`; 6-mode ASan/LSan/UBSan suite: PRE **FAIL (`6/6` failures)** -> POST **PASS (`6/6` PASS, `exit=0`)** + adversarial `adv_pacat_real_libpulse.c` linked against real `libpulse` (`3/3` PASS, `0` leaks) on both `main` and `release4.3`.
- **`11331a-qubes-core-qrexec-daemon-safety-{main,r43}.patch` (`daemon/qrexec-daemon.c`, `daemon/qrexec-daemon-common.c`):**
  - Validates `MSG_SERVICE_CONNECT` `ident` payloads up to `sizeof(struct service_params)` with trailing-NUL padding checks via `is_valid_connect_ident()` (`B-11331a-1`, accepting both 32-byte zero-padded C `struct service_params` from `send_service_connect()`/`negotiate_connection_params()` and `strlen + 1` client buffers while rejecting embedded non-NUL bytes after NUL), logs `buf` instead of OOB `policy_pending[256]`, makes `reap_children()` strictly fail-closed on signal/nonzero exit, and guards `vchan != NULL` in `send_service_refused()` with bounded `%.*s` formatting (`B-11331a-2`, plus `cmd != NULL` in `handshake_and_go()` on `main`).
  - Real `libqrexec-utils.so.4`, `qrexec-daemon`, and `qrexec-client` built on FC41 and FC44 with `-Wall -Wextra -Werror -fsanitize=address,undefined`; Wave 2 ASan/UBSan suite: PRE **FAIL** -> POST **PASS (`5/5` PASS)** + adversarial `adv_test_qrexec.c` (`4/4` PASS, `FAILURES=0`, `0` FD/LSan leaks) + upstream `libFuzzer` targets (`1000` runs OK) + upstream `pytest` (`136 passed` on `main`, `135 passed` on `release4.3`).
- **`11327b-qubes-core-vchan-xen-init-cleanup-{main,r43}.patch` & `11327b-xen-419-libxenvchan-init-cleanup.patch`:**
  - `qubes-core-vchan-xen` and `xen-4.19/tools/libs/vchan` partial-init cleanup and zero-init fixes: PRE **FAIL (`3/3` each)** -> POST **PASS (`3/3` PASS, `0` LSan leaks)**.
