In seamless mode, changing the resolution inside Windows makes the qube's windows go blank in dom0. The dom0 GUI daemon logs `xcb_shm_attach_fd failed for window ...` and `ErrorHandler: BadAccess (attempt to access private resource denied)`. A resize started from dom0 is not affected.

A mode change restarts capture with a framebuffer sized for the new desktop. Only the agent's own mode switch updates the two globals used to announce the size and grant count to the GUI daemon. After an in-guest change, both still describe the old desktop. When the desktop shrinks, the agent reads past the new grant list. When it grows, the agent sends too few grants.

Only capture startup now sets the active screen size. The agent announces the capture's size with its grants. The full-screen window announcement uses the same size instead of asking Windows again. The mode switch still saves the selected mode to the registry. The screen window, grant list and announced size must describe the same framebuffer. `NUM_PAGES` from qubes-gui-protocol.h replaces the local page-count macros.

Seamless mode's existing rule to match the host size now also applies after an in-guest resolution change: the agent sees the new size and requests the host size again. 

<details><summary><strong>Testing and verification</strong></summary>

I tested a Windows 11 qube in seamless mode on bare-metal Qubes OS 4.3.2, replacing only `gui-agent.exe` in stock Qubes Windows Tools 4.3.0-1 with this branch's build. With Notepad open, I lowered the resolution to 800x600 inside Windows with `ChangeDisplaySettings()` and set it back to 1024x768 20 s later. With the stock agent the Notepad window in dom0 goes blank and the GUI daemon logs the two errors above; with this branch the window keeps rendering, dom0 logs nothing new, and the agent follows the host size back to 1024x768. Startup resolution sync, qubes.VMShell, file copy into the qube and a seamless Notepad window still work; I did not test a grow past the host size, fullscreen mode and the saved size after a restart, pointer coordinates after a resize, multi-monitor layouts, Windows 10 or Server, or a full QWT installer built from this branch. GitLab CI on this tree passed (https://gitlab.com/QubesOS/qubes-gui-agent-windows/-/pipelines/3181760946), and the full commands, logs, hashes and screenshots are at PROOF_URL.

Before (stock, Notepad window blank):

![before](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/579e3156fe4a2736c63d3aa21b5f2713785bb613/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-before-stock/screen-2-800x600.png)

After (this branch, window renders):

![after](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/579e3156fe4a2736c63d3aa21b5f2713785bb613/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-after-pr15/screen-2-800x600.png)

</details>

<details><summary>Before: dom0 GUI daemon log right after the change to 800x600 (stock)</summary>

```
ChangeDisplaySettings(800x600) returned 0 (0 = DISP_CHANGE_SUCCESSFUL)
xcb_shm_attach_fd failed for window 0x380018f(remote 0x0)
ErrorHandler: BadAccess (attempt to access private resource denied)
```

</details>

<details><summary>After: gui-agent log after the same change (this branch; dom0 GUI daemon log has no new lines)</summary>

```
ChangeDisplaySettings(800x600) returned 0 (0 = DISP_CHANGE_SUCCESSFUL)
ResolutionChangeThread: resolution change: 1024x768
SetVideoModeInternal: New resolution: 1024 x 768
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch, the commit message and this text, and ran the build and the live test on bare-metal Qubes OS 4.3.2; the proof page lists the model for each step, and nothing was checked by hand.
