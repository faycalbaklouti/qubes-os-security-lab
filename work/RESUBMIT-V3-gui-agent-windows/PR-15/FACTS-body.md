# FACTS (body only): QubesOS/qubes-gui-agent-windows#15 at head 582914b6

PR https://github.com/QubesOS/qubes-gui-agent-windows/pull/15, branch `fix/screen-grants-size`, base `master` (e32cf3a0). Head 582914b63b483b152e00bcb162e5f7d548975f27, one commit, "gui-agent: sync screen size from capture before grants". The maintainer (omeg) asked for three changes on 10 Dec and approved this head the same day. Only the description is new; the title stays. Placement: V visible, T bold "Testing and verification" fold, F plain trace fold, X leave out.

## Symptom (V)
- In a Windows qube in seamless mode, the qube's windows go blank in dom0 after the resolution is changed inside Windows (for example in Windows display settings).
- At that moment the dom0 GUI daemon logs `xcb_shm_attach_fd failed for window ...` and `ErrorHandler: BadAccess (attempt to access private resource denied)`.

## Who and when (V, one clause)
- Anyone using Qubes Windows Tools 4.3.0 who changes the resolution inside Windows. A resize that starts in dom0 is not affected: the agent applies it through its own mode switch, which updates the size it announces.

## Cause (V, one or two sentences, at most two identifiers per sentence)
- A mode change makes the agent restart its screen capture, and the new capture shares a framebuffer and a grant list sized for the new desktop.
- The size the agent then sends to the GUI daemon comes from two globals that only the agent's own mode switch updates, and the grant count is computed from them. After an in-guest change they still hold the old size, so the agent announces the old size with a grant count for it. From the code: on a shrink it reads past the end of the new grant list, on a grow it sends too few grants. (Shown live: the blank window and the two daemon errors. The read past the array is what the code does, not a separately observed effect on this head.)

## The change (V in behaviour terms; the diff shows the rest)
- The capture path is now the one place that sets the active screen size: each time capture starts, the agent takes the size from the new capture and announces that size with that capture's grants.
- The full-screen window announcement uses the same size instead of asking Windows again.
- The mode switch no longer sets the active size. It still saves the mode it set to the registry for the next start, with the same values as before.
- The local page-count macros are replaced by `NUM_PAGES` from qubes-gui-protocol.h.

## Why this design (V, one sentence, technical reason, no review history)
- The screen window, the grant list and the size announced with it have to describe the same framebuffer, so they all take the size of the capture that made it, and the capture start is the only place that sets it.

## Behaviour beyond the bug (V, one sentence)
- In seamless mode, after a resolution change inside Windows, the agent now sees the new size and asks for the host size again; the live run shows it returning to 1024x768. That is seamless mode's existing rule (match the host size), which missed in-guest changes before.

## Verification (T: three to five sentences plus the screenshot pair; F: decisive lines only, one fold for before, one for after)
- Where: bare-metal Qubes OS 4.3.2, Windows 11 qube in seamless mode, stock Qubes Windows Tools 4.3.0-1 against `gui-agent.exe` built from this head (582914b6) with the EWDK and swapped in (only that file was replaced).
- Run: with Notepad open, the resolution was lowered from 1024x768 to 800x600 inside Windows with `ChangeDisplaySettings()` and set back to 1024x768 20 s later.
- Before (stock): the Notepad window in dom0 is blank and the GUI daemon logs the two errors above. After (this branch): the window keeps rendering, dom0 logs nothing new, and the agent follows the host size back to 1024x768.
- Regression with this branch: startup resolution sync, qubes.VMShell, file copy into the qube and a seamless Notepad window still work.
- Not run: a grow past the host size, fullscreen mode and the saved size after a restart, pointer coordinates after a resize, multi-monitor layouts, Windows 10 or Server, a full QWT installer built from this branch.
- GitLab CI on this head (merge of 582914b6 into master e32cf3a0): success, https://gitlab.com/QubesOS/qubes-gui-agent-windows/-/pipelines/3181760946
- Proof page with all commands, logs, hashes and full-screen screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-agent-windows__15/README.md

Decisive lines (F), from the proof page (runs/pr15-before-stock, runs/pr15-after-pr15):

Before, stock QWT 4.3.0-1, dom0 GUI daemon log right after the change to 800x600:
```
ChangeDisplaySettings(800x600) returned 0 (0 = DISP_CHANGE_SUCCESSFUL)
xcb_shm_attach_fd failed for window 0x380018f(remote 0x0)
ErrorHandler: BadAccess (attempt to access private resource denied)
```

After, this branch, gui-agent log after the same change (dom0 GUI daemon log has no new lines):
```
ChangeDisplaySettings(800x600) returned 0 (0 = DISP_CHANGE_SUCCESSFUL)
ResolutionChangeThread: resolution change: 1024x768
SetVideoModeInternal: New resolution: 1024 x 768
```

Screenshots (T, one pair, already checked and on the proof page), both the full dom0 screen after the change to 800x600:
- before: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-before-stock/screen-2-800x600.png (Notepad window blank)
- after: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-agent-windows__15/runs/pr15-after-pr15/screen-2-800x600.png (window renders)

## Limits (V at most one sentence; otherwise T)
- Only a shrink was run live (see Not run above).

## References
- No qubes-issues issue; no `Fixes` line.

## Kind and priority
- `[bug:mid]`, unchanged: a functional bug with a visible effect (blank windows) in Qubes Windows Tools, with no security claim.

## Do not use (X)
- An earlier Wine guard-page test driver ran the first version of this PR, before the maintainer's review, not this head.
- Build warning counts: not on the proof page.
- Lab qube names, host names, lane names, the review history, any later revision.
- The disclosure sentence: the lane adds it after the text is written.
