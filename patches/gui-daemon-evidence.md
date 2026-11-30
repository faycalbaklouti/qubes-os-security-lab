# qubes-gui-daemon - fixes and regression evidence (F1-F8)

> **Second review pass (30 November 2026):** this file describes the first-pass patch, which was withdrawn: its clipboard time check stopped all copy and paste once the last clipboard use was more than about 24.9 days old. The repaired 15-commit patch and its evidence: [second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-gui-daemon/summary.md).

- Repo: `/srv/qubes-lab/repos/qubes-gui-daemon`, base `main` @ `9d1dc96` (= `origin/main` after `git fetch` on 2026-11-29)
- Commit: `42108294df4f63940c3af0e79168e2f1f5ecfccf` on `fix/security-hardening` (author faycalbaklouti, trailer `Co-authored-by: sisyphus-dev-ai`)
- Patch: `/srv/qubes-lab/patches/qubes-gui-daemon.patch` (`git format-patch main..HEAD`, 63362 bytes, sha256 `fda8cc04c88d427593c713ea32f17b85874403b811ee6a0af5ca3551928fe957`), 13 files, +1177/-82. Secret regex scan: no matches.
- Report: `/srv/qubes-lab/reports/phase1/gui-daemon.md`
- Raw logs: `/srv/qubes-lab/patches/logs/gui-daemon/{pre,post}/`; runner `/srv/qubes-lab/patches/logs/gui-daemon/gd-run-tests.sh`
- Toolchain: gcc 13.3.0 (Ubuntu 24.04, AWS lab), Python 3.12.3, pytest 7.4.4. C tests: `-g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all` (LeakSanitizer on by default).

## Results

| Suite | Pre-fix (upstream code) | Post-fix (commit 4210829) |
|---|---|---|
| `gui-daemon/tests/test-double-buffer` (F3) | exit 1: `double_buffer_append: offset=0, data_count=20, req_size=9991808` (daemon `exit(1)`) | exit 0, 4/4 PASS (9991828, 9991832, 14745620, 67108884 byte pastes queued and drained) |
| `gui-daemon/tests/test-xside` (F1, F2, F5, F6, F8) | exit 1, **14/15 FAIL** (the one pass is the control case "reply within timeout is accepted") | exit 0, **15/15 PASS** |
| `pulse/tests/test-pacat` (F7) | exit 1, **6/6 FAIL** | exit 0, **6/6 PASS** |
| `window-icon-updater/tests/test_icon_receiver.py` (F4) | 1 failed, 1 passed (`ValueError not raised` for 2048x2048) | 2 passed |
| `qubesguidaemon/tests/test_mic.py` (existing) | 9 passed | 9 passed |

Production-flag builds of the changed C files (`-O2 -Wall -Wextra -Werror`, plus `-Werror=missing-prototypes` for xside.c and double-buffer.c, `-fcf-protection -fstack-clash-protection` for pacat) compile clean; `py_compile` of `icon-receiver` is clean. `git status` is clean after the post-fix run.

### Pre-fix failures, per test (from `pre/21-test-xside.log`, `pre/22-test-pacat.log`)

| Finding | Test | Pre-fix failure |
|---|---|---|
| F1 | discarded replies do not leak | `live heap growth after 100 replies: 100000 bytes` (post-fix: 0 bytes) |
| F2 | empty stale reply keeps newer clipboard | clipboard holding `from-personal` wiped by a stale empty reply |
| F2 | oversized stale reply keeps newer clipboard | same, via the oversized exit |
| F2 | reply after paste is discarded | late reply from a qube whose copy predates another qube's copy and a paste becomes the global clipboard |
| F2 | reply across X timer wrap is discarded | request at 0xFFFFFF00, newer copy at 0x50: stale reply accepted |
| F2 | expired request is discarded | reply one hour (fake CLOCK_MONOTONIC) after the copy key accepted |
| F2 | oversized stale image keeps newer clipboard | image twin of the oversized case |
| F2 | image reply after paste is discarded | image twin of the post-paste case |
| F5 | metadata round trip with dotted name | `load_clipboard_metadata` returns false for `a.b-c_d` |
| F5 | corrupt metadata does not leak fds | fd count grows on each failed load |
| F6 | cardinal property parse | UBSan: `xside.c:4602:28: runtime error: store to address ... with insufficient space for an object of type 'long int'` |
| F8 | window above screen is off screen | `force_on_screen` returns 1 and moves a window at y=-500, h=100 |
| F8 | failed _NET_WM_STATE read sends nothing | MSG_WINDOW_FLAGS sent at log level 0 after a failed read |
| F8 | WM_TRANSIENT_FOR cleared on referencing window | property deleted on 0x100 (dying window) instead of 0x200 |
| F7 | reconnect drops vchan watchers | `play_stdio_event` still set after `pulseaudio_reconnect()` |
| F7 | play vchan event without stream | libpulse `Assertion 's' failed ... pa_stream_writable_size()` (abort) |
| F7 | cork commands without play stream | `Assertion 's' failed ... pa_stream_is_corked()` |
| F7 | source start without rec stream | `Assertion 's' failed ... pa_stream_cork()` |
| F7 | setup_control failure is negative | returns 1, which `main()`'s `< 0` test never sees |
| F7 | control_cleanup twice | pointers not cleared (second call would double free) |

The pre-fix run uses the final test files against the original sources, plus the test hook only (below). The fix diff was then re-applied, and its sha256 matched the one taken before the revert.

## Fixes

| ID | Sev | File(s) | Change |
|---|---|---|---|
| F1 | MEDIUM | `gui-daemon/xside.c` | `handle_clipboard_data{,_image}`: single `unlock:`/`out:` exit; `untrusted_data` freed on every path |
| F2 | MEDIUM | `gui-daemon/xside.c`, `xside.h` | New `accept_clipboard_reply()` shared by both handlers: clears `clipboard_requested` on every reply, drops replies older than `CLIPBOARD_REQUEST_TIMEOUT` (30 s, `CLOCK_MONOTONIC` stamped by `start_clipboard_request()` at the copy key), then takes `inter_appviewer_lock` and checks the timestamp **before** any `clear_clipboard()`. `clipboard_changed_since()` compares `(int32_t)(uint32_t)(file - t) >= 0` (also used by the paste key). `get_qubes_clipboard`, `get_qubes_clipboard_image`, `paste_qubes_clipboard_using_qrexec` take the paste key's `ev->time` |
| F3 | MEDIUM | `gui-common/double-buffer.c` | `BUFFER_SIZE_MAX = MAX_CLIPBOARD_IMAGE_BUFFER_SIZE + 10000000` (keeps the old 10 MB of headroom for other queued messages); zero-length appends return early (UBSan flagged `memcpy(dst, NULL, 0)` from `write_data(vchan, NULL, 0)`, which `wait_for_vchan_or_argfd_once()` issues on every poll) |
| F4 | MEDIUM | `window-icon-updater/icon-receiver` | `retrieve_icon_for_window()` raises `ValueError` when `width*height + 8 > conn.get_maximum_request_length()`; only that client is dropped |
| F5 | LOW | `gui-daemon/xside.c` | `"\"%255[A-Za-z0-9_-]\":%255[\"A-Za-z0-9_.-]"`; every error path goes through `out:` to `fclose(file)` |
| F6 | LOW | `gui-daemon/xside.c` | `malloc(nelements * sizeof(*value_c))` |
| F7 | LOW | `pulse/pacat-simple-vchan.c` | `pulseaudio_reconnect()` frees and NULLs `play_stdio_event`/`rec_stdio_event` (they are re-added on context/stream READY); NULL after `io_free` on PA_STREAM_TERMINATED; NULL-stream guards in `vchan_play_callback`, CORK/UNCORK/SOURCE_START/STOP and `send_rec_data`; `setup_control()` returns -1; `control_cleanup()` NULLs every pointer and sets fd to -1 |
| F8 | LOW | `gui-daemon/xside.c` | `y + h <= 0`; `return` moved out of `if (g->log_level > 0)`; `XDeleteProperty(iter_window->local_winid, ...)` |

## How the tests work

- `gui-daemon/tests/test-xside.c` compiles the real `xside.c` (`#define main xside_main`). The test fakes the vchan (`read_data`/`write_data`/`real_write_message`) and stubs `libvchan_*` and `qubes_pure_is_valid_qube_name`. It uses `-Wl,--wrap` for `clock_gettime` (fake monotonic offset), `flock`/`truncate` (any clipboard truncate without the inter-appviewer lock is counted), `connect` (a socketpair dom0 policy daemon answering `result=allow`), and `XKeysymToKeycode`, `XInternAtom`, `XDeleteProperty`, `XGetWindowProperty` (returns BadWindow) and `XFree`. Copy and paste go through the real `is_special_keypress()`, with several `Ghandles` sharing one lock file to model several qubes. Each test runs in a forked child, in its own temporary directory.
- Test hook: `xside.h` wraps `QUBES_CLIPBOARD_FILENAME` in `#ifndef`. The test build passes `-DQUBES_CLIPBOARD_FILENAME='"qubes-clipboard.bin"'`; the production value is unchanged.
- `gui-daemon/tests/test-double-buffer.c` links the real `double-buffer.c` and `txrx-vchan.c` against a vchan that reports no space, then drains.
- `pulse/tests/test-pacat.c` compiles the real `pacat-simple-vchan.c` with fake libvchan, QubesDB and `pa_mainloop_api` (it tracks live io events), and wraps `pa_context_new_with_proplist`, `pa_context_set_state_callback` and `pa_context_connect`. The real libpulse supplies the NULL-stream assertions.
- `window-icon-updater/tests/test_icon_receiver.py` loads `icon-receiver` with `SourceFileLoader`, bypasses `__init__` (which opens X and qubesd), feeds a real `asyncio.StreamReader` through the real `qubesimgconverter.Image`, and uses a fake connection with `get_maximum_request_length() = 4194303`.

## Reproduce (on <redacted-ip>)

```sh
cd /srv/qubes-lab/repos/qubes-gui-daemon
L=/srv/qubes-lab/repos
make -C gui-daemon/tests check EXTRA_CFLAGS="-I$L/qubes-gui-common/include -I$L/qubes-core-vchan-xen/vchan -I/srv/qubes-lab/build/gd-inc"
make -C pulse/tests check EXTRA_CFLAGS="-I$L/qubes-core-vchan-xen/vchan -I$L/qubes-core-qubesdb/include"
PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=$L/qubes-core-admin:$L/qubes-linux-utils/imgconverter:$L/qubes-core-admin-client \
  python3 -m pytest -v -p no:cacheprovider window-icon-updater/tests/test_icon_receiver.py qubesguidaemon/tests/test_mic.py
# pre-fix: git stash or checkout 9d1dc96 sources, keep the xside.h #ifndef hook, rerun
```
(`/srv/qubes-lab/build/gd-inc/qubes/pure.h` is a copy of `qubes-linux-utils/qrexec-lib/pure.h`. Lab packages installed for the build: libx11-xcb-dev, libxcb-shm0-dev, libxcb-util-dev, libnotify-dev, libconfig-dev, libxen-dev, python3-numpy, python3-pil, python3-docutils, python3-lxml, python3-jinja2, python3-yaml, python3-pyinotify.)

## Behaviour changes and limits

- **Request timeout (F2):** a qube now has 30 s (`CLIPBOARD_REQUEST_TIMEOUT`) to answer a copy key. I chose 30 s over "a few seconds" so that slow clipboard owners still work; lower it if upstream prefers.
- **Paste stamping (F2):** a copy reply that arrives after a paste made in any qube since that copy key is now discarded. This is intended: the paste is the newer clipboard operation.
- **Timestamp 0 (F2):** a missing or unreadable metadata file reads as timestamp 0 and is treated as "no prior operation". The old code behaved the same way for X times below 2^31. With F5 fixed, dotted qube names no longer produce 0.
- **F3 memory ceiling:** the double buffer may now hold about 77 MB (was 10 MB) when a qube stops reading. Data is still bounded and dom0-produced.
- **Not verified live:** these are unit and harness proofs. They have not been exercised on the live Qubes 4.3.2 dom0 in the KVM lab, and no adversarial Fable 5.2 / Gemini review of this patch has run yet.
