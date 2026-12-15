# FACTS: QubesOS/qubes-gui-agent-windows#15 (D1 fact list for the prose step)

PR https://github.com/QubesOS/qubes-gui-agent-windows/pull/15, title `gui-agent: sync screen size from capture before grants [bug:mid]` (keep it), branch `fix/screen-grants-size`, head `582914b63b483b152e00bcb162e5f7d548975f27`, tree `8c30669529b5ca649e7c070cfc5ed9d5d230a2e7`, base `master` `e32cf3a0`. The code stays; only the body is written again (D2.9: from these facts and the final diff, not from the current body). Placement hints: V visible, F folded, P proof page only, X leave out.

## Symptom (V)
- In a Windows qube in seamless mode, the qube's windows go blank in dom0 after the user changes the resolution inside Windows (for example in Windows display settings).
- At that moment the dom0 GUI daemon logs `xcb_shm_attach_fd failed for window ...` and `ErrorHandler: BadAccess (attempt to access private resource denied)`.

## Who and when (V, one clause)
- Users of Qubes Windows Tools 4.3.0 (gui-agent 4.2.3) who change the resolution inside Windows. A resize that starts in dom0 is not affected, because the agent applies it through its own mode switch, which updates the size it announces.

## Cause (V, one or two sentences; at most two identifiers per sentence)
- A mode change makes the agent restart its screen capture, and the new capture shares a framebuffer and a grant list sized for the new desktop.
- The size and grant count the agent then sends to the GUI daemon came from two variables that only the agent's own mode switch updates. After an in-guest change they still held the old size: on a shrink the agent read past the end of the grant list and announced the old size; on a grow it sent too few grants.

## The change (V in behaviour terms; the diff shows the rest)
- The capture path is now the one place that sets the active screen size. Each time capture starts, the agent takes the size from the new capture and announces that size and that capture's grants.
- The full-screen window announcement uses the same size instead of asking Windows again.
- The mode switch no longer sets the active size. It still saves the mode it set to the registry for the next start, with the same values as before.
- The local page-count macros are replaced by `NUM_PAGES` from qubes-gui-protocol.h.

## Why this design (V, one sentence with links, only because a reader would ask why the diff is larger than the grants call)
- The maintainer asked for exactly this on 10 Dec: `NUM_PAGES` instead of the local macros (https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#discussion_r4875759309), the capture context's dimensions for the screen window (https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#discussion_r4875851119), and "capture path should own active dimensions, resize thread handle mode changing and registry" (https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#pullrequestreview-6284104768). He approved this head the same day.
- (F or X) The grant message takes its size and count from the same capture that made the grant list, so the two can't disagree again.

## Behaviour beyond the bug (V, one sentence)
- In seamless mode, after a resolution change inside Windows, the agent now sees the new size and asks for the host's size again (the live run shows it returning to 1024x768). That is the existing rule of seamless mode (match the host size), which used to miss in-guest changes.

## Verification (V: one or two sentences plus the proof link; F: the traces)
- Live end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6), Windows 11 qube in seamless mode, stock Qubes Windows Tools 4.3.0-1 against this head's `gui-agent.exe` built with the EWDK (0 warnings, 0 errors under `/W4 /WX`). With Notepad open, the resolution was lowered to 800x600 inside Windows and set back 20 s later.
- Stock: the Notepad window is blank, and the daemon logs the two errors above. This head: the window keeps rendering, and the agent then follows the host size back to 1024x768.
- Regression with this head: startup resolution sync, qubes.VMShell, file copy into the qube, a seamless Notepad window.
- Proof page with all traces, scripts, hashes and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/579e3156fe4a2736c63d3aa21b5f2713785bb613/proofs/QubesOS__qubes-gui-agent-windows__15/README.md . The before/after screenshot pair and the folded traces in the current body come from that page and can be reused byte for byte (D1.3: one example).
- (F or P) GitLab CI on this head: success (pipeline 3181760946).
- (X) The Wine guard-page driver of 10 Dec ran the first version of this PR, before the maintainer's review, not this head. Don't cite it as a test of this head.

## Limits (V: at most one sentence)
- Run live: a shrink in seamless mode on Windows 11. Not run: growing past the host size, multi-monitor layouts, fullscreen mode, Windows 10 or Server, and a full QWT installer built from this branch (only `gui-agent.exe` was replaced).
- (F or X) Pointer scaling uses the previous size until the capture restarts, which follows every mode change.

## References (V)
- No issue on qubes-issues; there is no `Fixes` line.

## Kind and priority
- `[bug:mid]`, as on the PR. A functional bug with a visible effect (blank windows) in an opt-in component, with no security claim. The bug came from code analysis, not from a user report.

## Models (for the `Models used:` line; from the records, not memory)
- Finding: unknown. The attribution record names no finder. The earliest write-up holding the bug is a Gemini 4 Carbon verification-and-patch session of 9 Dec, which is not a finding.
- Verification: the live end-to-end run of 12 Dec by Claude Opus 5.5 (lane L7b, per the attribution record). Reviews of the first patch (GW-1) by Gemini 4 Carbon and Claude Fable 5.2 (tracker review files). The 15 Dec re-check (source review, style checks, three-way tree comparison) by Claude Opus 5.5.
- Patch: first version by Gemini 4 Carbon (commit c852f80597, attribution record). The revision for the maintainer (582914b6): the writing session isn't recorded. Re-derived on 15 Dec by Claude Opus 5.5 with a byte-identical tree.
- Review: council plan round by GPT 6.3 Astra and Gemini 4 Neon (Gemini 4 Carbon timed out). Shape round 2: see DECISION.md.
- Text: whoever the prose step uses. Write the line from the records at posting time.
