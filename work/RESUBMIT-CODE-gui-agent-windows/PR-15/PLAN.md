# PLAN: QubesOS/qubes-gui-agent-windows#15 (keep or rewrite)

## Problem

When the Windows display mode changes outside `SetVideoMode()` (Windows' own display settings), the capture restarts and `CaptureInitialize()` shares a framebuffer and grant array sized for the new mode, but `StartFrameProcessing()` passes the old `g_ScreenWidth`/`g_ScreenHeight` to `SendScreenGrants()`. After a shrink it reads past `grant_refs` and announces the old size; live on Qubes OS 4.3.2 the seamless window goes blank in dom0 (`xcb_shm_attach_fd failed`, `BadAccess`).

## State of the PR

Head 582914b6 on master e32cf3a0 (unchanged since 8 Dec), 6 files +20 -15. omeg asked on 10 Dec for three things (review 6284104768, inline r4875759309 and r4875851119): `NUM_PAGES` from `qubes-gui-protocol.h` instead of the local macros; the capture context's dimensions in `send.c` ("in case display mode changes after capture initialization"); and "capture path should own active dimensions, resize thread handle mode changing and registry". The head does those and omeg approved it at 18:48 the same day. Proven live (tracker proof 579e315: stock, patched, regression).

Owner: `StartFrameProcessing()` (main.c) holds the new `CAPTURE_CONTEXT`; it is the one place that knows the size the grants were made for. Existing helpers: `NUM_PAGES` (qubes-gui-protocol.h:130), `CAPTURE_CONTEXT.width/height`. Siblings: `SendWindowCreate(NULL)` announced the screen size from `GetSystemMetrics()`; `SetVideoMode()` was the only writer of the globals. Places changed: `StartFrameProcessing()`, `SendScreenGrants()` signature, `SendWindowCreate(NULL)`, `SetVideoMode()`, `ShareFramebuffer()` page count, `capture.h` macros.

## Options

A. Keep head 582914b6 as approved. One writer of the globals (capture path), grant count and announced size from one capture context, the maintainer's three requests. 35 changed lines, over the 30-line mark only because of what omeg asked for.

B. Rewrite to the minimum: only pass `(*capture)->width/height` into `SendScreenGrants()` (about 6 lines). Smaller, but removes three changes the maintainer explicitly asked for and approved (C6.3: implement the maintainer's design), and would need a new review.

C. Pass the `CAPTURE_CONTEXT*` to `SendScreenGrants()` so count, size and refs come from one struct. Couples `send.c` to `capture.h`, not asked for, churn on an approved PR.

## Maintainers' preference

A. Evidence: omeg's review and inline comments above ask for exactly the changes in A, and his approval came after them. The repository guide (references/repos/qubes-gui-agent-windows.md, section 7) cites these two comments as this repository's reviewer preferences.

## Must keep working

Startup resolution sync from the GUI daemon (`HandleXconf` -> `SetVideoMode`), seamless and fullscreen mode, mouse coordinate scaling (reads the globals; between a successful `SetVideoMode()` and the capture restart it keeps the old size, the same window the old code had in the other direction), the registry value used on next start, qubes.VMShell and file copy. The live regression run covered startup sync, VMShell, file copy and seamless Notepad.

## Choice

A, if the shape review finds nothing to remove. Recorded after the council round.


## Choice (recorded after council round 1, 15 Dec 2026)

A: keep head 582914b6 (tree 8c306695) unchanged. Both valid round-1 critiques (GPT 6.3 Astra, Gemini 4 Neon) chose A; the Gemini 4 Carbon critique timed out and doesn't count. Their blocking points ask for more live coverage, not for different code; round-1/RESPONSES.md answers them (registry value unchanged by construction, the rest recorded as a tracker item and as limits in FACTS.md). The shape round (round 2) runs on tree 8c30669529b5ca649e7c070cfc5ed9d5d230a2e7. This plan was written at 13:17 UTC by an unsupervised copy of this lane's session (same model, Claude Opus 5.5); the lane checked its facts against the code before recording this choice. One sentence is not supported: under "Must keep working", "the same window the old code had in the other direction" has no evidence behind it, and FACTS.md says only what the code does (pointer scaling uses the previous size until the capture restarts).
