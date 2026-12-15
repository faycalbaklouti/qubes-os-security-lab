TITLE (unchanged): gui-agent: sync screen size from capture before grants [bug:mid]

When the Windows desktop changes resolution outside `SetVideoMode()`, `CaptureInitialize()` allocates `(*capture)->grant_refs` for the current desktop size while `g_ScreenWidth` and `g_ScreenHeight` still hold the previous dimensions. `StartFrameProcessing()` then passes `g_ScreenWidth`/`g_ScreenHeight` to `SendScreenGrants()`, reading past `grant_refs` when the desktop shrinks (or sending too few grant refs when it grows) and announcing stale dimensions in `MSG_WINDOW_DUMP`.

This change gives the capture path ownership of the active dimensions and leaves mode switching and registry updates to `SetVideoMode()`:
- Update `g_ScreenWidth` and `g_ScreenHeight` from `*capture` in `StartFrameProcessing()` and pass those dimensions to `SendScreenGrants()`.
- Use `g_ScreenWidth` and `g_ScreenHeight` in `SendWindowCreate(NULL)` instead of re-querying `GetSystemMetrics()`.
- Stop writing `g_ScreenWidth`/`g_ScreenHeight` in `SetVideoMode()` and save the newly set `width`/`height` directly to the registry.
- Replace `ALIGN` and `FRAMEBUFFER_PAGE_COUNT` in `capture.h` with `NUM_PAGES` from `qubes-gui-protocol.h`.

### Tested

Tested end to end in a seamless Windows 11 qube on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, dom0 screen 1024x768) running stock Qubes Windows Tools 4.3.0-1, with `gui-agent.exe` from this branch built with the EWDK and swapped in. Inside Windows the resolution was lowered to 800x600 with `ChangeDisplaySettings()` while Notepad was open. With stock QWT the Notepad window in dom0 went blank and the GUI daemon logged `xcb_shm_attach_fd failed` and `BadAccess`. With this branch the window kept rendering, dom0 logged nothing new, and the agent then followed the host size back to 1024x768. Startup resolution sync, qrexec services and seamless windows still work. Record, logs and full-screen screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/579e3156fe4a2736c63d3aa21b5f2713785bb613/proofs/QubesOS__qubes-gui-agent-windows__15/README.md

QWT 4.3.0 after the change to 800x600: the Notepad window from the Windows qube is blank.

![QWT 4.3.0: blank window after the resolution change](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/579e3156fe4a2736c63d3aa21b5f2713785bb613/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-before-stock/screen-2-800x600.png)

This branch, same step: the window keeps rendering.

![This branch: window renders after the resolution change](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/579e3156fe4a2736c63d3aa21b5f2713785bb613/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-after-pr15/screen-2-800x600.png)

dom0 GUI daemon log with QWT 4.3.0 right after the change (nothing new with this branch):

```text
xcb_shm_attach_fd failed for window 0x380018f(remote 0x0)
ErrorHandler: BadAccess (attempt to access private resource denied)
```

Not covered: growing past the host size, multi-monitor layouts, Windows 10/Server, a full QWT installer from this branch.

TRACES_FROM: proofs/QubesOS__qubes-gui-agent-windows__15/traces.md (tracker 579e3156; insert the collapsed blocks here)

<details><summary>Earlier harness check (mingw-w64 test driver under Wine 10.0)</summary>

Compiled `StartFrameProcessing()`, `SendWindowCreate()`, `SendScreenGrants()`, and `SetVideoMode()` with mingw-w64 into a Win64 test driver placing `grant_refs` immediately before a guard page under Wine 10.0:

| Check | `master` | This branch |
|---|---|---|
| `SetVideoMode(1280, 720)` while active is `1920x1080` | mutates `g_ScreenWidth`/`g_ScreenHeight` before capture restarts | saves `1280x720` to registry, leaves active dims at `1920x1080` |
| Desktop shrinks `1920x1080 -> 800x600` | announces `1920x1080`, reads 8100 bytes from 1876-byte array (fault on guard page) | announces `800x600` in both `MSG_CREATE` and `MSG_WINDOW_DUMP`, sends 1876 bytes |
| `NUM_PAGES((size_t)40000 * 40000 * 4)` | 32-bit overflow | `1562500` |

</details>

Written with AI assistance.
