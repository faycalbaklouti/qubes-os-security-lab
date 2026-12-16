# QubesOS/qubes-gui-agent-windows#15: end-to-end test in a real Windows qube

PR head tested: `582914b63b483b152e00bcb162e5f7d548975f27` (base `e32cf3a0`).

## Environment
- Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1.qubes.fc41, `qubes-gui-daemon-4.3.20` (dom0 screen 1024x768). No KSM in dom0. dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- Windows qube `e2e-l7-win`: Windows 11 Enterprise Evaluation 10.0.26300.9457 in seamless mode, stock Qubes Windows Tools `qubes-windows-tools-4.3.0-1` (built from gui-agent-windows `e32cf3a`, this PR's base).
- PR build: `gui-agent.exe` built with the EWDK through qubes-builderv2's local Windows build script, installed over the stock file by a SYSTEM task, qube rebooted, hashes logged (`runs/l7b-seq-pr15.txt`); stock restored afterwards.

| `gui-agent.exe` | sha256 |
|---|---|
| stock QWT 4.3.0-1 | `dee69d138507108d72fc38527596e810e9bbd6e1894273b6f2a0414943e28b24` |
| this PR | `6f01cdada8cf00193d7eedc1278fae75d416a40edebae12a4963af8bccdf6cbc` |

## Test
`l7b-run-pr15.sh`: Notepad is opened in the Windows qube (seamless window). Then, inside Windows, the desktop resolution is lowered from 1024x768 to 800x600 with `ChangeDisplaySettings()` (`l7b-res.ps1`, the call the Display settings page makes), and 20 s later set back to 1024x768. After each step: a full-screen capture of dom0 `:0`, the gui-agent log, and new lines of the dom0 GUI daemon log `/var/log/qubes/guid.e2e-l7-win.log`.

| after the in-guest change to 800x600 | stock QWT 4.3.0 | this PR |
|---|---|---|
| Notepad window in dom0 | blank white, no content (`screen-2-800x600.png`) | content shown normally |
| dom0 GUI daemon log | `xcb_shm_attach_fd failed for window 0x380018f(remote 0x0)` and `ErrorHandler: BadAccess (attempt to access private resource denied)` | nothing new |
| gui-agent log | capture restarts, no resolution sync | capture restarts, then `ResolutionChangeThread: resolution change: 1024x768` / `SetVideoModeInternal: New resolution: 1024 x 768` (the agent follows the host size again) |

Stock QWT announces the old 1024x768 size and sends the grant count for it, while the new capture only has grants for 800x600; the dom0 daemon then fails to map the screen. With the PR the announced size matches the capture.

After setting 1024x768 again both versions show Notepad normally (`screen-3-1024x768.png`).

Regression with the PR (`runs/reg-pr15/`): after a fresh boot the agent applies the host resolution at startup (`HandleXconf: host resolution: 1024x768` / `SetVideoModeInternal: New resolution: 1024 x 768` in the log), qubes.VMShell and qubes.Filecopy work, and a seamless Notepad window renders (`runs/reg-pr15/screen.png`).

## Notes and not covered
- The first line `current mode: 0x0` printed by `l7b-res.ps1` is a display bug in the test script's first `EnumDisplaySettings()` call; the `mode now:` lines after each change are correct.
- Only shrinking (1024x768 to 800x600) was run live; growing beyond the host size, multi-monitor layouts and a dom0-side layout change were not.
- Windows 10 and Server; a full QWT installer built from this branch (only `gui-agent.exe` was replaced).

<!-- models: QubesOS/qubes-gui-agent-windows#15 -->
## Models used for each step of QubesOS/qubes-gui-agent-windows#15

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json: no lane or session record names the finder; earliest write-up is a Gemini 4 Carbon verification-and-patch session of 9 Dec) |
| verification | Claude Opus 5.5 (lane L7b, live end-to-end run on bare-metal Qubes OS 4.3.2, 12 Dec, on head 582914b6); GitLab CI pipeline 3181760946 passed on the merge of 582914b6 into master |
| code | head 582914b6 unchanged (approved by omeg 2026-12-10T18:48:52Z): first version c852f80597 by Gemini 4 Carbon; revision 582914b6 writer unknown (attribution.json); its tree 8c306695 was retyped byte-identically by Claude Opus 5.5 in this lane on 16 Dec (held item RESUBMIT-V3-gui-agent-windows-PR-15), but that copy is not pushed |
| review | pre-posting review of the original PR: unknown (attribution.json), maintainer review: omeg (human), changes requested 2026-12-10T16:50:50Z, approved 2026-12-10T18:48:52Z, council RESUBMIT-CODE-gui-agent-windows-15 round 1 plan (15 Dec): GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out), council RESUBMIT-V3-gui-agent-windows-PR-15 round 1 plan and round 2 shape on tree 8c306695 (ship): GPT 6.3 Astra, council RESUBMIT-V3-gui-agent-windows-PR-15-body round 1 prose (cut and reader, clean): GPT 6.3 Astra |
| text | PR body by Claude Opus 5.5 (prose_writer; the writer gate found Fable unavailable) with cuts by GPT 6.3 Astra; FACTS-body.md and the disclosure sentence by Claude Opus 5.5; the current title and the body it replaces by Gemini 4 Carbon |
| kind judgement | Claude Opus 5.5 (this lane, bug:mid kept), agreed by GPT 6.3 Astra in plan round 1 of RESUBMIT-V3-gui-agent-windows-PR-15; original tag set with the Gemini 4 Carbon text |
<!-- /models: QubesOS/qubes-gui-agent-windows#15 -->
