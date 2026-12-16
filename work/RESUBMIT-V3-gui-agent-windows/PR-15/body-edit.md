In seamless mode, changing the resolution inside Windows makes the qube's windows go blank in dom0. The GUI daemon logs `xcb_shm_attach_fd failed` and `BadAccess`. Resizes from dom0 are unaffected.

A mode change restarts screen capture with a framebuffer and grant list sized for the new desktop. Only `SetVideoMode()` updates the dimensions used for the announced size and grant count, so both remain stale after an in-guest change. Shrinking the desktop makes the agent read past the new grant list; enlarging it makes the agent send too few grants.

The agent now sets the active screen size only when capture starts, taking the size and grants it announces from that capture. The full-screen window uses that size instead of querying Windows again, so the window, announced size and grants describe the same framebuffer.  

In seamless mode the agent now detects in-guest changes and reapplies the existing rule to request the host size. 

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 with a Windows 11 qube in seamless mode. The qube had stock Qubes Windows Tools 4.3.0-1, with only `gui-agent.exe` replaced by a build of this head. With Notepad open, I lowered the resolution inside Windows from 1024x768 to 800x600 and set it back 20 s later. With the stock agent, the Notepad window in dom0 went blank and the GUI daemon logged both errors. With this branch, the window kept rendering, dom0 logged nothing new, and the agent went back to 1024x768.

Startup resolution sync, qubes.VMShell, file copy into the qube and a seamless Notepad window still work. I didn't test a grow past the host size, fullscreen mode, the saved size after a restart, pointer coordinates after a resize, multi-monitor, Windows 10 or Server, or a full installer built from this branch. [GitLab CI](https://gitlab.com/QubesOS/qubes-gui-agent-windows/-/pipelines/3181760946) passed on this head. The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-agent-windows__15/README.md) has the commands, logs and full screenshots.

Before, after the change to 800x600:
![before: Notepad window blank](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-before-stock/screen-2-800x600.png)

After, same change:
![after: Notepad window renders](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-after-pr15/screen-2-800x600.png)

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
