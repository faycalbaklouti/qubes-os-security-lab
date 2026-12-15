# PLAN: QubesOS/qubes-gui-agent-windows#16 (keep or rewrite)

## Problem

`HandleKeypress()` passes the 32-bit `keycode` of `MSG_KEYPRESS` to `SynthesizeKeycode()`, which indexes the 256-entry `g_KeycodeToScancode` and `g_KeycodeName` tables without a check. The GUI daemon is the sender and is trusted, so this is defense in depth: a malformed message crashes the agent instead of being ignored. A live stock run on 12 Dec (perf2bm, Windows 11 qube, a test build of qubes-guid sending keycode 0x41414141) crashed stock gui-agent with `ErrUEF: Unhandled exception c0000005`, and the watchdog restarted it.

## State of the PR

Head dc8ae589 on master e32cf3a0, 1 file +6. omeg (review 6283644424, 10 Dec): "Input source is gui daemon, so the impact is limited. As defense in depth it's a good catch. The check should be in `HandleKeypress()` though to eliminate any other processing in case of invalid key code." The head has the check in `HandleKeypress()` right after `VchanReceiveBuffer()`; omeg approved at 16:19 the same day.

Owner: `HandleKeypress()`, where the untrusted message is read (the guide's Reuse row names it). Existing helpers: `ARRAYSIZE`, used in this repository (main.c:415, capture.c:95); the table size from `xorg-keymap.h` (both tables are `[256]`). Siblings: the other handlers ignore bad input with a warning and `ERROR_SUCCESS` (vchan-handlers.c:485 "Ignoring invalid resolution", :629 "got unknown msg type"). Places changed: `HandleKeypress()` only.

## Options

A. Keep head dc8ae589 as approved: `if (keyMsg.keycode >= ARRAYSIZE(g_KeycodeToScancode))` warn and return `ERROR_SUCCESS`, before CapsLock sync, key synthesis and the SAS check.

B. Put the check in `SynthesizeKeycode()`. The maintainer rejected that place.

C. Mask or clamp the keycode (`& 0xff`). Changes which key is pressed for a bad message instead of ignoring it; not asked for.

## Maintainers' preference

A. Evidence: omeg's review names the place, and his approval came after the move. The guide (section 2 and 7) cites this comment.

## Must keep working

Normal typing (keycodes < 256, all of which the tables cover), CapsLock sync, Ctrl+Shift+Del SAS. Unit-level evidence: the Wine test driver of 10 Dec (keycode 0x26 still sends scancode 0x1e). Not run live with the patched agent: the Windows qube used on 12 Dec was removed after the L7b lane; the EWDK build of the pr16 variant succeeded with 0 warnings.

## Choice

A, if the shape review finds nothing to remove. Recorded after the council round.


## Choice (recorded after council round 1, 15 Dec 2026)

A: keep head dc8ae589 (tree 28c40f81) unchanged. All three round-1 critiques (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon) chose A. Their blocking points ask for a live test of the patched agent and for the PR text to be written again; round-1/RESPONSES.md answers them (live test recorded as its own tracker item with the reasons it isn't done here; the text goes to the prose step from FACTS.md). The shape round (round 2) runs on tree 28c40f8126bcf6c951ca34147380ec7ff86e199d. This plan was written at 13:17 UTC by an unsupervised copy of this lane's session (same model, Claude Opus 5.5); the lane checked every statement in it before recording this choice. Correction to the plan text: the message comes from the trusted GUI daemon, so "untrusted message" in the owner note is wrong; FACTS.md says "a malformed keypress message from the GUI daemon".
