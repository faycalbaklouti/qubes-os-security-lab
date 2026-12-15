# Shape round context: QubesOS/qubes-gui-agent-windows#15

PR: https://github.com/QubesOS/qubes-gui-agent-windows/pull/15 ("gui-agent: sync screen size from capture before grants [bug:mid]")
Base: master e32cf3a072f760793d6d1440830a6216ca95faf8 (unchanged since 2026-12-08). Head: 582914b63b483b152e00bcb162e5f7d548975f27, one commit.
Tree under review: 8c30669529b5ca649e7c070cfc5ed9d5d230a2e7 (`git rev-parse HEAD^{tree}` of the head). The artifact is `git format-patch -1` of that commit.

Source trees to search (exported copies, read only; please don't write there):
- base: /srv/lanes/RESUBMIT-CODE-gui-agent-windows/work/critic-src/base
- head: /srv/lanes/RESUBMIT-CODE-gui-agent-windows/work/critic-src/pr15
- qubes-gui-protocol.h (qubes-gui-common main): /srv/lanes/RESUBMIT-CODE-gui-agent-windows/work/critic-src/qubes-gui-common-include

## The bug

When the Windows desktop resolution changes outside the agent's own SetVideoMode() (for example from Windows display
settings), DXGI duplication fails, the main loop restarts capture, and CaptureInitialize() builds a new capture context
whose grant_refs array is sized from the new desktop size. On master, g_ScreenWidth/g_ScreenHeight are written only by
SetVideoMode() (resolution thread, and HandleXconf() at connect), so they still hold the old size. StartFrameProcessing()
then passes FRAMEBUFFER_PAGE_COUNT(g_ScreenWidth, g_ScreenHeight) and the old size to SendScreenGrants(): it reads past
grant_refs when the desktop shrank (too few refs when it grew) and announces the old size in MSG_WINDOW_DUMP.

Live result (bare-metal Qubes OS 4.3.2, Windows 11 qube, seamless, stock QWT 4.3.0-1 vs gui-agent.exe built from this
head with the EWDK): after an in-guest change 1024x768 -> 800x600 the stock agent's window goes blank in dom0 and the
GUI daemon logs `xcb_shm_attach_fd failed` / `BadAccess`; with this head the window keeps rendering and the agent then
asks for the host size again (SetSeamlessMode() now sees the real size). Proof:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/579e3156fe4a2736c63d3aa21b5f2713785bb613/proofs/QubesOS__qubes-gui-agent-windows__15/README.md

## What the maintainer asked for (omeg, 10 Dec 2026; he approved this head at 18:48 the same day)

- Review body, CHANGES_REQUESTED, https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#pullrequestreview-6284104768 :
  "Good catch. While fixing this let's also make `SetVideoMode()` write correct dimensions to the registry config
  (capture path should own active dimensions, resize thread handle mode changing and registry)."
- Inline on gui-agent/capture.h line 31 (the ALIGN / FRAMEBUFFER_PAGE_COUNT macros),
  https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#discussion_r4875759309 :
  "We can replace these with `NUM_PAGES` from `qubes-gui-protocol.h`"
- Inline on gui-agent/send.c line 118 of the first version (the GetSystemMetrics() lines in SendWindowCreate(NULL)),
  https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#discussion_r4875851119 :
  "While we're at it, this should use the capture context dimensions  in case display mode changes after capture initialization."
- Approval, https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#pullrequestreview-6286145595 (no text). No comment by
  anyone else since. The first version he reviewed already passed width and height to SendScreenGrants() explicitly; it
  is in the tracker at patches/verified/expansion/v3-windows-gui/qubes-gui-agent-windows-gw1.patch.

## Owner note (qubes-code-quality C1.2)

1. Owner: the capture context (CAPTURE_CONTEXT: GetDuplication() sets width/height, ShareFramebuffer() sizes grant_refs
   from them). StartFrameProcessing() on the main loop is the one path that publishes a new capture context to the GUI
   daemon (screen window, grants).
2. Reused: NUM_PAGES() from qubes-gui-protocol.h; the C4200 include wrapper of gui-agent/vchan.h:27-30; CfgWriteDword().
3. Other readers of g_ScreenWidth/g_ScreenHeight: HandleButton()/HandleMotion() (pointer scaling), SetSeamlessMode()
   (match host size), SendWindowMap() (fullscreen flag), HandleConfigure() and SetVideoMode() (no-change checks),
   ProcessNewFrame() (fullscreen damage), PageToRect().
4. Places this patch changes: StartFrameProcessing() (main.c), SendScreenGrants() and SendWindowCreate() (send.c, send.h),
   SetVideoMode() (resolution.c), ShareFramebuffer() and an include (capture.c), the two macros (capture.h).

Counts (base -> head): page count from width*height computed in 2 places -> 2 (same two functions); writers of
g_ScreenWidth/g_ScreenHeight 1 (SetVideoMode, resolution thread) -> 1 (StartFrameProcessing, main thread); the C4200
wrapper around `#include <qubes-gui-protocol.h>` 1 (vchan.h) -> 2 (vchan.h, capture.c). 35 changed non-test lines.

## Must keep working (C1.5)

Startup: HandleXconf() applies the saved or host size before the first StartFrameProcessing(). Seamless mode keeps
matching the host size without a loop (SetVideoMode() returns "No change" for the best supported mode). Fullscreen mode
keeps a user-chosen size and saves it to the registry. Pointer coordinates, fullscreen damage, the fullscreen flag and
resolution requests from the GUI daemon use the current size. Build: MSVC /W4 /WX, C17, no new warning.

The repository has no unit tests (guide: test/ holds manual tools); verification is the EWDK build and a live Windows qube.
