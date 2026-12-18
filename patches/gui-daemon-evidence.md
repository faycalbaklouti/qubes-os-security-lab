# qubes-gui-daemon: first-pass test evidence for findings F1 to F8

The first GUI daemon patch for dom0 was withdrawn in the second review pass on 30 November 2026: its clipboard time check stopped all copy and paste once the last clipboard use was more than about 24.9 days old. The repaired patch has 15 commits. See the [second-pass evidence](../verification/adversarial-review/second-pass/patch-evidence/qubes-gui-daemon/summary.md).

## Patch status

Qubes fixed the stale clipboard replies of F2 itself in `qubes-gui-daemon` 4.3.20 ([QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt)). Three other fixes were later sent as separate pull requests, all still open: F3 as [qubes-gui-daemon#190](https://github.com/QubesOS/qubes-gui-daemon/pull/190), F6 as [#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191), and the cork commands of F7 as [#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200).

## What was tested

The base was `main` at `9d1dc96`, equal to `origin/main` after `git fetch` on 2026-11-29. The fix was commit `42108294df4f63940c3af0e79168e2f1f5ecfccf` on `fix/security-hardening`, by the author faycalbaklouti with the trailer `Co-authored-by: sisyphus-dev-ai`. The patch was made with `git format-patch main..HEAD`: 63362 bytes, 13 files, +1177/-82. The secret regex scan found no matches. The findings are from the first-pass [source report](../audit/phase1/gui-daemon.md).

The tests used gcc 13.3.0 on Ubuntu 24.04 on the lab host, Python 3.12.3 and pytest 7.4.4. The C tests were built with `-g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all`, with LeakSanitizer on by default.

The SHA-256 of that patch was `fda8cc04c88d427593c713ea32f17b85874403b811ee6a0af5ca3551928fe957`. The raw logs (`pre/` and `post/`) and the runner script `gd-run-tests.sh` stayed on the lab host and are not in this repository.

## Results

- `gui-daemon/tests/test-double-buffer` (F3): before the fix, exit 1: `double_buffer_append: offset=0, data_count=20, req_size=9991808` (daemon `exit(1)`). After it, exit 0, 4/4 PASS (9991828, 9991832, 14745620, 67108884 byte pastes queued and drained).
- `gui-daemon/tests/test-xside` (F1, F2, F5, F6, F8): before the fix, exit 1, **14/15 FAIL** (the one pass is the control case "reply within timeout is accepted"). After it, exit 0, **15/15 PASS**.
- `pulse/tests/test-pacat` (F7): before the fix, exit 1, **6/6 FAIL**. After it, exit 0, **6/6 PASS**.
- `window-icon-updater/tests/test_icon_receiver.py` (F4): before the fix, 1 failed, 1 passed (`ValueError not raised` for 2048x2048). After it, 2 passed.
- `qubesguidaemon/tests/test_mic.py` (existing): 9 passed in both runs.

The changed C files also build with production flags: `-O2 -Wall -Wextra -Werror`, plus `-Werror=missing-prototypes` for `xside.c` and `double-buffer.c`, and `-fcf-protection -fstack-clash-protection` for pacat. `icon-receiver` passes `py_compile`, and `git status` is clean after the patched run.

The baseline used the final tests against the original sources with only the test hook described below. The fix diff was then applied again, and its sha256 matched the one taken before the revert. The failures per test come from `pre/21-test-xside.log` and `pre/22-test-pacat.log`.

## Each finding

### F1 (MEDIUM): leaked clipboard replies

Files: `gui-daemon/xside.c`. Change: `handle_clipboard_data{,_image}`: single `unlock:`/`out:` exit; `untrusted_data` freed on every path.

Failing tests before the fix:

- discarded replies do not leak: `live heap growth after 100 replies: 100000 bytes` (post-fix: 0 bytes)
### F2 (MEDIUM): stale clipboard replies

Files: `gui-daemon/xside.c`, `xside.h`. Change: New `accept_clipboard_reply()` shared by both handlers: clears `clipboard_requested` on every reply, drops replies older than `CLIPBOARD_REQUEST_TIMEOUT` (30 s, `CLOCK_MONOTONIC` stamped by `start_clipboard_request()` at the copy key), then takes `inter_appviewer_lock` and checks the timestamp **before** any `clear_clipboard()`. `clipboard_changed_since()` compares `(int32_t)(uint32_t)(file - t) >= 0` (also used by the paste key). `get_qubes_clipboard`, `get_qubes_clipboard_image`, `paste_qubes_clipboard_using_qrexec` take the paste key's `ev->time`. Qubes fixed this stale-reply bug itself in `qubes-gui-daemon` 4.3.20 ([QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt), [04-MEDIUM](../advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md)).

Failing tests before the fix:

- empty stale reply keeps newer clipboard: clipboard holding `from-personal` wiped by a stale empty reply
- oversized stale reply keeps newer clipboard: same, via the oversized exit
- reply after paste is discarded: late reply from a qube whose copy predates another qube's copy and a paste becomes the global clipboard
- reply across X timer wrap is discarded: request at 0xFFFFFF00, newer copy at 0x50: stale reply accepted
- expired request is discarded: reply one hour (fake CLOCK_MONOTONIC) after the copy key accepted
- oversized stale image keeps newer clipboard: image twin of the oversized case
- image reply after paste is discarded: image twin of the post-paste case
### F3 (MEDIUM): large pastes in the double buffer

Files: `gui-common/double-buffer.c`. Change: `BUFFER_SIZE_MAX = MAX_CLIPBOARD_IMAGE_BUFFER_SIZE + 10000000` (keeps the old 10 MB of headroom for other queued messages); zero-length appends return early (UBSan flagged `memcpy(dst, NULL, 0)` from `write_data(vchan, NULL, 0)`, which `wait_for_vchan_or_argfd_once()` issues on every poll) See [qubes-gui-daemon#190](https://github.com/QubesOS/qubes-gui-daemon/pull/190).

### F4 (MEDIUM): oversized window icons

Files: `window-icon-updater/icon-receiver`. Change: `retrieve_icon_for_window()` raises `ValueError` when `width*height + 8 > conn.get_maximum_request_length()`; only that client is dropped.

### F5 (LOW): clipboard metadata parsing

Files: `gui-daemon/xside.c`. Change: `"\"%255[A-Za-z0-9_-]\":%255[\"A-Za-z0-9_.-]"`; every error path goes through `out:` to `fclose(file)`.

Failing tests before the fix:

- metadata round trip with dotted name: `load_clipboard_metadata` returns false for `a.b-c_d`
- corrupt metadata does not leak fds: fd count grows on each failed load
### F6 (LOW): cardinal property allocation

Files: `gui-daemon/xside.c`. Change: `malloc(nelements * sizeof(*value_c))`. See [qubes-gui-daemon#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191).

Failing tests before the fix:

- cardinal property parse: UBSan: `xside.c:4602:28: runtime error: store to address ... with insufficient space for an object of type 'long int'`
### F7 (LOW): `pacat-simple-vchan` without a stream

Files: `pulse/pacat-simple-vchan.c`. Change: `pulseaudio_reconnect()` frees and NULLs `play_stdio_event`/`rec_stdio_event` (they are re-added on context/stream READY); NULL after `io_free` on PA_STREAM_TERMINATED; NULL-stream guards in `vchan_play_callback`, CORK/UNCORK/SOURCE_START/STOP and `send_rec_data`; `setup_control()` returns -1; `control_cleanup()` NULLs every pointer and sets fd to -1. The cork commands without a stream were later sent as [qubes-gui-daemon#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200), which is open.

Failing tests before the fix:

- reconnect drops vchan watchers: `play_stdio_event` still set after `pulseaudio_reconnect()`
- play vchan event without stream: libpulse `Assertion 's' failed ... pa_stream_writable_size()` (abort)
- cork commands without play stream: `Assertion 's' failed ... pa_stream_is_corked()`
- source start without rec stream: `Assertion 's' failed ... pa_stream_cork()`
- setup_control failure is negative: returns 1, which `main()`'s `< 0` test never sees
- control_cleanup twice: pointers not cleared (second call would double free)
### F8 (LOW): window position and properties

Files: `gui-daemon/xside.c`. Change: `y + h <= 0`; `return` moved out of `if (g->log_level > 0)`; `XDeleteProperty(iter_window->local_winid, ...)`.

Failing tests before the fix:

- window above screen is off screen: `force_on_screen` returns 1 and moves a window at y=-500, h=100
- failed _NET_WM_STATE read sends nothing: MSG_WINDOW_FLAGS sent at log level 0 after a failed read
- WM_TRANSIENT_FOR cleared on referencing window: property deleted on 0x100 (dying window) instead of 0x200

## How the tests work

- `gui-daemon/tests/test-xside.c` compiles the real `xside.c` (`#define main xside_main`). The test fakes the vchan (`read_data`, `write_data`, `real_write_message`) and stubs `libvchan_*` and `qubes_pure_is_valid_qube_name`. It uses `-Wl,--wrap` for `clock_gettime` (a fake monotonic offset), `flock` and `truncate` (it counts any clipboard truncate without the inter-appviewer lock), `connect` (a socketpair dom0 policy daemon that answers `result=allow`), and `XKeysymToKeycode`, `XInternAtom`, `XDeleteProperty`, `XGetWindowProperty` (which returns BadWindow) and `XFree`. Copy and paste go through the real `is_special_keypress()`, with several `Ghandles` sharing one lock file to model several qubes. Each test runs in a forked child, in its own temporary directory.
- The test hook: `xside.h` wraps `QUBES_CLIPBOARD_FILENAME` in `#ifndef`. The test build passes `-DQUBES_CLIPBOARD_FILENAME='"qubes-clipboard.bin"'`, and the production value is unchanged.
- `gui-daemon/tests/test-double-buffer.c` links the real `double-buffer.c` and `txrx-vchan.c` against a vchan that reports no space, then drains.
- `pulse/tests/test-pacat.c` compiles the real `pacat-simple-vchan.c` with fake libvchan, QubesDB and `pa_mainloop_api`, which tracks the live io events. It wraps `pa_context_new_with_proplist`, `pa_context_set_state_callback` and `pa_context_connect`. The real libpulse supplies the assertions on NULL streams.
- `window-icon-updater/tests/test_icon_receiver.py` loads `icon-receiver` with `SourceFileLoader` and bypasses `__init__`, which opens X and qubesd. It feeds a real `asyncio.StreamReader` through the real `qubesimgconverter.Image`, and uses a fake connection with `get_maximum_request_length() = 4194303`.

## Reproduce on the lab host

```sh
cd /srv/qubes-lab/repos/qubes-gui-daemon
L=/srv/qubes-lab/repos
make -C gui-daemon/tests check EXTRA_CFLAGS="-I$L/qubes-gui-common/include -I$L/qubes-core-vchan-xen/vchan -I/srv/qubes-lab/build/gd-inc"
make -C pulse/tests check EXTRA_CFLAGS="-I$L/qubes-core-vchan-xen/vchan -I$L/qubes-core-qubesdb/include"
PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=$L/qubes-core-admin:$L/qubes-linux-utils/imgconverter:$L/qubes-core-admin-client \
  python3 -m pytest -v -p no:cacheprovider window-icon-updater/tests/test_icon_receiver.py qubesguidaemon/tests/test_mic.py
# pre-fix: git stash or checkout 9d1dc96 sources, keep the xside.h #ifndef hook, rerun
```

In the lab build, `qubes/pure.h` is a copy of `qubes-linux-utils/qrexec-lib/pure.h`. The lab installed these packages for the build: libx11-xcb-dev, libxcb-shm0-dev, libxcb-util-dev, libnotify-dev, libconfig-dev, libxen-dev, python3-numpy, python3-pil, python3-docutils, python3-lxml, python3-jinja2, python3-yaml and python3-pyinotify.

## Behaviour changes and limits

- Request timeout (F2): a qube now has 30 s (`CLIPBOARD_REQUEST_TIMEOUT`) to answer a copy key. I chose 30 s over "a few seconds" so that slow clipboard owners still work. Lower it if upstream prefers.
- Paste stamping (F2): a copy reply that arrives after a paste made in any qube since that copy key is now discarded. This is intended, because the paste is the newer clipboard operation.
- Timestamp 0 (F2): a missing or unreadable metadata file reads as timestamp 0 and is treated as "no prior operation". The old code behaved the same way for X times below 2^31. With F5 fixed, dotted qube names no longer produce 0.
- Memory ceiling (F3): the double buffer may now hold about 77 MB, instead of 10 MB, when a qube stops reading. The data is still bounded and produced by dom0.
- Not verified live: these are unit and harness proofs. They were not run on the live Qubes 4.3.2 dom0 in the KVM lab, and no adversarial review of this patch by other models had run yet when this page was written.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
