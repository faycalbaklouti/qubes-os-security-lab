In a Windows qube in seamless mode, the qube's windows go blank in dom0 after the resolution is changed inside Windows, for example in display settings. At that moment the GUI daemon logs `xcb_shm_attach_fd failed` and `BadAccess`. A resize that starts in dom0 is not affected.

A mode change makes the agent restart its screen capture. The new capture shares a framebuffer and a grant list sized for the new desktop. The agent computes the size it announces, and the grant count, from `g_ScreenWidth` and `g_ScreenHeight`, and only `SetVideoMode()` updates those. After an in-guest change they still hold the old size. On a shrink the agent reads past the end of the new grant list, and on a grow it sends too few grants.

With this change, the capture start is the only place that sets the active screen size. Each time capture starts, the agent takes the size from the new capture and announces it with that capture's grants. The full-screen window uses the same size instead of asking Windows again. This keeps the screen window, the grant list and the announced size describing the same framebuffer. `SetVideoMode()` still saves the mode it set to the registry, with the same values as before. The local page-count macros are replaced by `NUM_PAGES` from qubes-gui-protocol.h.

In seamless mode the agent now sees the in-guest change and asks for the host size again. That is seamless mode's existing rule, which used to miss in-guest changes. I only ran a shrink, not a grow.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 with a Windows 11 qube in seamless mode. The qube had stock Qubes Windows Tools 4.3.0-1, with only `gui-agent.exe` replaced by a build of this head. With Notepad open, I lowered the resolution inside Windows from 1024x768 to 800x600 and set it back 20 s later. With the stock agent, the Notepad window in dom0 went blank and the GUI daemon logged both errors. With this branch, the window kept rendering, dom0 logged nothing new, and the agent went back to 1024x768.

Startup resolution sync, qubes.VMShell, file copy into the qube and a seamless Notepad window still work. I didn't test a grow past the host size, fullscreen mode, the saved size after a restart, pointer coordinates after a resize, multi-monitor, Windows 10 or Server, or a full installer built from this branch. [GitLab CI](https://gitlab.com/QubesOS/qubes-gui-agent-windows/-/pipelines/3181760946) passed on this head. The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-agent-windows__15/README.md) has the commands, logs and full screenshots.

Before, after the change to 800x600:
![before: Notepad window blank](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-before-stock/screen-2-800x600.png)

After, same change:
![after: Notepad window renders](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-after-pr15/screen-2-800x600.png)

</details>

<details><summary>Before: stock QWT 4.3.0-1, dom0 GUI daemon log</summary>

```
ChangeDisplaySettings(800x600) returned 0 (0 = DISP_CHANGE_SUCCESSFUL)
xcb_shm_attach_fd failed for window 0x380018f(remote 0x0)
ErrorHandler: BadAccess (attempt to access private resource denied)
```

</details>

<details><summary>After: this branch, gui-agent log (no new lines in the dom0 GUI daemon log)</summary>

```
ChangeDisplaySettings(800x600) returned 0 (0 = DISP_CHANGE_SUCCESSFUL)
ResolutionChangeThread: resolution change: 1024x768
SetVideoModeInternal: New resolution: 1024 x 768
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and built and ran the live test on bare-metal Qubes OS 4.3.2; no step was checked by hand.
