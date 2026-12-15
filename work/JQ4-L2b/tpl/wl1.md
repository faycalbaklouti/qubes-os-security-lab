When dom0 asks a qube for its clipboard (Ctrl+Shift+C), `qubes_on_clipboard_data()` grows the buffer with `wl_array_add()`, which also advances `clipboard_data->size`, before the non-blocking `read()`. If the app's pipe runs empty right after a grow (`EAGAIN` before `EOF`), the unwritten space is already counted as data. Uninitialized compositor memory then goes to dom0 in `MSG_CLIPBOARD_DATA`, or, at 32,756 bytes, the compositor aborts on an assertion and all of the qube's windows close.

This advances `size` only by the bytes actually read. It also skips a 0-byte `memcpy` (undefined behaviour) in `qubes_data_source.c` and moves a `parent->data` read under the NULL check in `qubes_xwayland.c`.

| text offered by a Wayland app; writer pauses 500 ms after N bytes; Ctrl+Shift+C in dom0 | base (`for-review` `f1d8c106`) | this branch |
|---|---|---|
| 20,000 bytes, pause after 500 | dom0 gets 20,767 bytes: 767 bytes of compositor memory inserted at byte 501 (650 of them NUL) | 20,000 bytes, identical |
| 40,000 bytes, pause after 32,756 | compositor aborts (`__assert_fail` in `qubes_on_clipboard_data`, SIGABRT); the qube's window is gone; dom0's clipboard is not updated | 40,000 bytes, identical; window stays |
| 30,000 and 60,000 bytes, normal writer | identical | identical |

500 and 32,756 are the points where the buffer is full (512 and 32,768 bytes minus the 12-byte message header). Hitting them only needs a slow or busy writer. In this test a small `LD_PRELOAD` shim in the app cut the write there, so the result repeats every run.

Tested on bare-metal Qubes OS 4.3.2: both compositors were built from source and run in a Fedora 44 qube in place of its X11 GUI agent (`qubes-compositor --xwayland=false`), with dom0's stock `qubes-gui-daemon` 4.3.20. A GTK app (`GDK_BACKEND=wayland`) owned the clipboard, and dom0's `qubes-clipboard.bin` was compared with `cmp` against the app's text. Not exercised live: XWayland apps, the `memcpy` change and the NULL `parent` change. A `-Wall -Wextra -Werror -fsanitize=address,undefined` harness covering partial reads, `EAGAIN` and `EOF` fails on the base code and passes with this change.

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/README.md

In the traces, compare `size`, `sha256` and the `cmp` result. The "bytes that are not part of the expected text pattern" counter isn't meaningful (it's non-zero for identical copies too). In the base 40,000-byte case, dom0's clipboard still holds the previous 20,000-byte copy because the compositor died before sending.

<details><summary>Writer pauses after 500 bytes: base vs this branch</summary>

{{TRACE:af08329cb828f14464e5793646a722e92d8b858c:proofs/QubesOS__qubes-gui-agent-wayland__1/trace-1-pause500.txt}}

Base, full dom0 screen after Ctrl+Shift+C (notification: 20767 bytes for a 20000-byte text):

![base: 20767 bytes copied](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/wl2-wlbase-20000-500-after-copy.png)

</details>

<details><summary>Writer pauses after 32,756 bytes: base vs this branch</summary>

{{TRACE:af08329cb828f14464e5793646a722e92d8b858c:proofs/QubesOS__qubes-gui-agent-wayland__1/trace-2-pause32756.txt}}

Base, full dom0 screen after Ctrl+Shift+C: the compositor aborted and the qube's window is gone:

![base: window gone](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/wl2-wlbase-40000-32756-after-copy.png)

This branch: 40000 bytes copied, window still there:

![this branch: 40000 bytes copied](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/af08329cb828f14464e5793646a722e92d8b858c/proofs/QubesOS__qubes-gui-agent-wayland__1/wl2-wlpr1-40000-32756-after-copy.png)

</details>

<details><summary>Regression: normal writer, 30,000 and 60,000 bytes</summary>

{{TRACE:af08329cb828f14464e5793646a722e92d8b858c:proofs/QubesOS__qubes-gui-agent-wayland__1/trace-3-regression.txt}}

</details>

Fixes QubesOS/qubes-issues#11388

Written with AI assistance.
