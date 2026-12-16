# qubes-gui-agent-wayland#1: clipboard read in `qubes-compositor`, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-agent-wayland/pull/1, head `5f4717219b39` (tested unchanged), base `for-review` `f1d8c106`.

When dom0 asks a qube for its clipboard (Ctrl+Shift+C), `qubes-compositor` reads the text from the Wayland app through a pipe. If the pipe runs empty right after the compositor has grown its buffer, the base code has already counted the new, unwritten buffer space as data. Depending on where that happens, uninitialized compositor memory goes into the clipboard sent to dom0, or the compositor aborts on an assertion and every window of the qube disappears. With the PR the clipboard arrives byte for byte in both cases.

| app in the qube offers a text, the writer pauses 500 ms after N bytes, then Ctrl+Shift+C in dom0 | base `f1d8c106` compositor | PR `5f471721` compositor |
|---|---|---|
| 20000-byte text, pause after 500 bytes | dom0 clipboard has 20,767 bytes: 767 bytes of compositor memory inserted at byte 501 (650 of them NUL) | 20,000 bytes, identical to the app's text |
| 40000-byte text, pause after 32,756 bytes | compositor aborts (`__assert_fail` in `qubes_on_clipboard_data`, SIGABRT, core dump); the qube's window is gone (`wl2-wlbase-40000-32756-after-copy.png`) and the dom0 clipboard is not updated | 40,000 bytes, identical; window still there (`wl2-wlpr1-40000-32756-after-copy.png`) |
| regression: 30000- and 60000-byte texts, normal writer | identical | identical |

500 and 32,756 are where the buffer is full (512 and 32,768 bytes minus the 12-byte message header). A pause at those points needs only a slow or busy writer; here a small `LD_PRELOAD` shim in the test app (`l2e_wshim.c`) cuts the write there, so the result is repeatable. With the normal writer (no shim) neither size hit those points in this test (`twl1.log`).

## How the test was run

- Both compositors were built from source with meson and the bundled wlroots subproject in a Fedora 44 container (`wl-build.sh`; `-Dwerror=false` because of existing GCC 16 warnings), and run in the throwaway Fedora 44 qube `e2e-l2-wl` in place of its X11 GUI agent (`qubes-compositor --xwayland=false`, started with `systemd-run --user`). dom0 runs the stock `qubes-gui-daemon` 4.3.20. The qube's X11 agent was started again at the end.
- `l2e_clip.py srcbig N` (GTK3, `GDK_BACKEND=wayland`) owns the clipboard with an N-byte text pattern (it sets it again when it gets keyboard focus, since a Wayland app needs focus to set the selection). dom0 activated its window with `xdotool` and pressed Ctrl+Shift+C; `/var/run/qubes/qubes-clipboard.bin` was compared with `cmp` to the same pattern generated in the qube.
- The compositor was restarted for every case.

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`, qube on fedora-44-xfce. KSM is off in this dom0.

## Files

`twl2.log` (the four shim cases), `twl1.log` (normal writer, 30000 and 60000 bytes), full-screen screenshots `wl2-<build>-<size>-<pause>-{source-window,after-copy}.png`, `l2e_wshim.c`, `l2e_clip.py`, `twl1.sh`, `twl2.sh`, `wl-build.sh`, `trace-*.txt`, `traces.md`. In `twl2.log` the "writer:" lines show the last two shim messages of the app's systemd unit, which the two cases of one build share, so the 40000-byte case also lists the 500-byte pause of the case before it.

## Not covered

XWayland apps; the other two changes in the PR (`memcpy` with length 0 in `qubes_data_source.c`, the NULL parent in `qubes_xwayland.c`) were not exercised live.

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
