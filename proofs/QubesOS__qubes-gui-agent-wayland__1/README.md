# qubes-gui-agent-wayland#1, first head: with the PR, copying text from a Wayland qube arrived byte for byte

When dom0 asks a qube for its clipboard (Ctrl+Shift+C), the Wayland compositor in the qube reads the text from the app through a pipe. If the pipe emptied just after the buffer grew, the base code counted the new, unwritten space as data. Depending on where that happened, uninitialized compositor memory went into the clipboard sent to dom0, or the compositor aborted on an assertion and every window of the qube disappeared. With the PR the clipboard arrived byte for byte in both cases. The compositor ran in a throwaway Fedora 44 qube on bare-metal Qubes OS 4.3.2. The raw output is in [`twl2.log`](twl2.log) and [`twl1.log`](twl1.log).

Pull request: [QubesOS/qubes-gui-agent-wayland#1](https://github.com/QubesOS/qubes-gui-agent-wayland/pull/1), open on 18 December 2026, for [QubesOS/qubes-issues#11388](https://github.com/QubesOS/qubes-issues/issues/11388). This page covers head `5f4717219b39`, tested unchanged, on base `for-review` `f1d8c106`. A revision on 16 December left only the two-line change to the clipboard reader, and the head is now `51343f5d`. The revision has its own record: [QubesOS__qubes-gui-agent-wayland__1-rev2](../QubesOS__qubes-gui-agent-wayland__1-rev2/README.md).

## Result

In each case the app in the qube offers a text, the writer pauses 500 ms after N bytes, and then dom0 presses Ctrl+Shift+C.

| | base `f1d8c106` | PR `5f471721` |
|---|---|---|
| 20000-byte text, pause after 500 bytes | dom0 clipboard has 20,767 bytes: 767 bytes of leftover memory inserted at byte 501 (650 of them NUL) | 20,000 bytes, identical to the app's text |
| 40000-byte text, pause after 32,756 bytes | it aborts (SIGABRT, core dump), the qube's window is gone, and the dom0 clipboard is not updated | 40,000 bytes, the same; window still there |
| regression check: normal writer, 30000- and 60000-byte texts | identical | identical |

The inserted bytes are compositor memory. The abort is an `__assert_fail` in `qubes_on_clipboard_data`.

The 16 bytes after byte 500 in the dom0 clipboard for the 20000-byte text, with the base compositor and then with the PR, from [`trace-1-pause500.txt`](trace-1-pause500.txt):

```text
   first 16 bytes after byte 500 in the dom0 clipboard:  00 00 00 00 00 00 00 00 30 00 00 00 00 00 00 00
[...]
   first 16 bytes after byte 500 in the dom0 clipboard:  6e 65 2d 30 30 30 30 31 34 0a 6c 32 65 2d 77 61
```

The compositor after the copy of the 40000-byte text, with the base and then with the PR, from [`trace-2-pause32756.txt`](trace-2-pause32756.txt):

```text
   compositor alive: 0; compositor log tail:
     #4  0x000079b21d27dd45 __assert_fail (libc.so.6 + 0x11d45)
     #5  0x0000000000401b7d qubes_on_clipboard_data (qubes-compositor + 0x1b7d)
[...]
   compositor alive: 1; compositor log tail:
```

The dom0 screen after the copy of the 40000-byte text with the base compositor: the window of the qube is gone.

![Base compositor: the qube's window disappeared after the copy](wl2-wlbase-40000-32756-after-copy.png)

The same copy with the PR: the window is still there, and the notification says 40000 bytes were copied.

![With the PR: the window stays and 40000 bytes were copied](wl2-wlpr1-40000-32756-after-copy.png)

500 and 32,756 are where the buffer is full (512 and 32,768 bytes minus the 12-byte message header). A pause at those points needs only a slow or busy writer. Here a small `LD_PRELOAD` shim in the test app ([`l2e_wshim.c`](l2e_wshim.c)) cuts the write there, so the result is repeatable. Without the shim, neither size hit those points in this test (`twl1.log`).

## How the test was run

- Both compositors were built from source with meson and the bundled wlroots subproject in a Fedora 44 container ([`wl-build.sh`](wl-build.sh), with `-Dwerror=false` because of existing GCC 16 warnings). They ran in the throwaway qube in place of its X11 GUI agent (`qubes-compositor --xwayland=false`, started with `systemd-run --user`). dom0 runs the stock `qubes-gui-daemon` 4.3.20. The X11 agent of the qube was started again at the end.
- `l2e_clip.py srcbig N` (GTK3, `GDK_BACKEND=wayland`) owns the clipboard with an N-byte text pattern. It sets the clipboard again when it gets keyboard focus, since a Wayland app needs focus to set the selection. dom0 activated its window with `xdotool` and pressed Ctrl+Shift+C. Then `/var/run/qubes/qubes-clipboard.bin` was compared with `cmp` to the same pattern generated in the qube.
- The compositor was restarted for every case.

## Environment

- Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`, qube on fedora-44-xfce.
- KSM is off in this dom0, and no result here is a timing or memory figure.

## Not covered

- XWayland apps.
- The other two changes of the tested head (`memcpy` with length 0 in `qubes_data_source.c`, the NULL parent in `qubes_xwayland.c`) were not exercised live. The current head no longer changes those files.

## Files

- [`twl2.log`](twl2.log): the four shim cases. Its "writer:" lines show the last two shim messages of the app's systemd unit, which the two cases of one build share. So the 40000-byte case also lists the 500-byte pause of the case before it.
- [`twl1.log`](twl1.log): the normal writer, 30000 and 60000 bytes.
- Full-screen screenshots `wl2-<build>-<size>-<pause>-{source-window,after-copy}.png`.
- [`l2e_wshim.c`](l2e_wshim.c), [`l2e_clip.py`](l2e_clip.py), [`twl1.sh`](twl1.sh), [`twl2.sh`](twl2.sh), [`wl-build.sh`](wl-build.sh) and [`rpmb.sh`](rpmb.sh): the shim, the test app, the test scripts and the builds.
- [`trace-1-pause500.txt`](trace-1-pause500.txt), [`trace-2-pause32756.txt`](trace-2-pause32756.txt), [`trace-3-regression.txt`](trace-3-regression.txt), [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces as files and in folded blocks, and the summary written for the pull request.

<!-- models: QubesOS/qubes-issues#11388 -->
## Models used for each step of QubesOS/qubes-issues#11388

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | Gemini 4 Carbon (attribution.json, issue); the bare-metal proof of the fix PR #1 by Claude Opus 5.5 |
| review | earlier review: unknown (attribution.json); this lane's council: GPT 6.3 Astra (round 1 plan critic; round 2 cut and reader on body and title), GPT 6.3 Astra (round 3 cut and reader) |
| text | earlier: Claude Opus 5.5 and Gemini 4 Neon (attribution.json); this rewrite: Claude Opus 5.5 (prose_writer.py draft from FACTS.md; fact sheet, plan, restorations and wording fixes by Claude Opus 5.5 in this lane), cuts by GPT 6.3 Astra |
| kind judgement | unknown (original tag); kept unchanged by Claude Opus 5.5 in this lane, no SEC-KIND-XFAM verdict exists for this issue |
<!-- /models: QubesOS/qubes-issues#11388 -->

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
