# qubes-gui-agent-windows#15: with the PR, a Windows qube's window kept its content after an in-guest resolution change

The Notepad window of a Windows qube turned blank white in dom0 after the resolution inside the qube changed from 1024x768 to 800x600. This happened with stock Qubes Windows Tools 4.3.0. The dom0 GUI daemon logged that it could not map the screen. With the PR, the window kept its content, and the agent followed the host size again. The test ran in a real Windows 11 qube on bare-metal Qubes OS 4.3.2. The raw logs are in [`runs/`](runs/).

Pull request: [QubesOS/qubes-gui-agent-windows#15](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15), open on 18 December 2026. omeg approved it on 10 December 2026. Its head is still `582914b63b483b152e00bcb162e5f7d548975f27` (base `e32cf3a0`), the head tested here.

## Result

| After the in-guest change to 800x600 | stock QWT 4.3.0 | this PR |
|---|---|---|
| Notepad window in dom0 | blank white, no content | content shown normally |
| dom0 GUI daemon log | two errors (below) | nothing new |
| gui-agent log | capture restarts, no size sync | capture restarts, then the agent follows the host size again |

Stock QWT does no resolution sync. The new lines of the dom0 GUI daemon log after the change, with stock QWT, from [`runs/pr15-before-stock/run.log`](runs/pr15-before-stock/run.log):

```text
xcb_shm_attach_fd failed for window 0x380018f(remote 0x0)
ErrorHandler: BadAccess (attempt to access private resource denied)
```

The gui-agent log after the same change with the PR, from [`runs/pr15-after-pr15/run.log`](runs/pr15-after-pr15/run.log):

```text
[20261212.143804.499-1468-I] ResolutionChangeThread: resolution change: 1024x768
[20261212.143804.500-1468-I] SetVideoModeInternal: New resolution: 1024 x 768
```

Stock QWT 4.3.0 after the change: Notepad is blank white in dom0.

![Stock QWT 4.3.0: the Notepad window is blank after the change to 800x600](runs/pr15-before-stock/screen-2-800x600.png)

The same step with the PR: Notepad renders normally.

![With the PR: Notepad renders normally after the change to 800x600](runs/pr15-after-pr15/screen-2-800x600.png)

Stock QWT announces the old 1024x768 size and sends the grant count for it, while the new capture only has grants for 800x600. The dom0 daemon then fails to map the screen. With the PR the announced size matches the capture.

After setting 1024x768 again both versions show Notepad normally (`screen-3-1024x768.png`).

The regression run with the PR is in [`runs/reg-pr15/`](runs/reg-pr15/). After a fresh boot the agent applies the host resolution at startup: the log has `HandleXconf: host resolution: 1024x768` / `SetVideoModeInternal: New resolution: 1024 x 768`. qubes.VMShell and qubes.Filecopy work, and a seamless Notepad window renders (`runs/reg-pr15/screen.png`).

## How the test was run

[`l7b-run-pr15.sh`](l7b-run-pr15.sh) opens Notepad in the Windows qube as a seamless window. Then, inside Windows, the desktop resolution is lowered from 1024x768 to 800x600 with `ChangeDisplaySettings()` ([`l7b-res.ps1`](l7b-res.ps1), the call the Display settings page makes). 20 s later it is set back to 1024x768. After each step the script took a full-screen capture of dom0 `:0`, the gui-agent log, and the new lines of the dom0 GUI daemon log of the Windows qube (`/var/log/qubes/guid.<qube>.log`).

The `gui-agent.exe` of the PR was built with the EWDK through the local Windows build script of qubes-builderv2. A SYSTEM task installed it over the stock file, the qube was rebooted, and the SHA-256 hashes were logged. The stock file was restored afterwards. Stock and PR file hashes, respectively, from [`runs/l7b-seq-pr15.txt`](runs/l7b-seq-pr15.txt):

```text
gui-agent.exe        dee69d138507108d72fc38527596e810e9bbd6e1894273b6f2a0414943e28b24
[...]
gui-agent.exe        6f01cdada8cf00193d7eedc1278fae75d416a40edebae12a4963af8bccdf6cbc
```

## Environment

- Bare-metal Qubes OS 4.3.2, Xen 4.19.6 from `xen-hypervisor-4.19.6-7.fc41`, dom0 kernel 6.18.64-1.qubes.fc41, `qubes-gui-daemon-4.3.20`, dom0 screen 1024x768. dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- No KSM in dom0, and no result here is a timing or memory figure.
- The Windows qube: Windows 11 Enterprise Evaluation 10.0.26300.9457 in seamless mode, with stock Qubes Windows Tools `qubes-windows-tools-4.3.0-1` (built from gui-agent-windows `e32cf3a`, this PR's base).

## Notes and not covered

- The first line `current mode: 0x0` printed by `l7b-res.ps1` is a display bug in the test script's first `EnumDisplaySettings()` call. The `mode now:` lines after each change are correct.
- Only shrinking (1024x768 to 800x600) was run live. Growing beyond the host size, multi-monitor layouts and a dom0-side layout change were not.
- Windows 10 and Server were not tested, nor a full QWT installer built from this branch (only `gui-agent.exe` was replaced).

## Files

- [`runs/pr15-before-stock/`](runs/pr15-before-stock/) and [`runs/pr15-after-pr15/`](runs/pr15-after-pr15/): `run.log` and the screenshots `screen-1-start.png`, `screen-2-800x600.png` and `screen-3-1024x768.png` of each run.
- [`runs/reg-pr15/`](runs/reg-pr15/): the regression run.
- [`runs/l7b-seq-pr15.txt`](runs/l7b-seq-pr15.txt) and [`runs/l7b-seq-stockA.txt`](runs/l7b-seq-stockA.txt): the swaps of `gui-agent.exe` with their hashes.
- [`l7b-run-pr15.sh`](l7b-run-pr15.sh), [`l7b-seq.sh`](l7b-seq.sh), [`l7b-res.ps1`](l7b-res.ps1), [`l7b-swap.ps1`](l7b-swap.ps1), [`doswap.ps1`](doswap.ps1), [`l7b-guilog.ps1`](l7b-guilog.ps1), [`fullshot.sh`](fullshot.sh) and [`guistart.sh`](guistart.sh): the scripts.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces in folded blocks, and the summary written for the pull request.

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

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
