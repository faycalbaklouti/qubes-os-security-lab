# QubesOS/qubes-gui-agent-windows#16: invalid keycodes, live in a Windows 11 qube

A keypress message with a keycode of 256 or more makes the Windows GUI agent read past its 256-entry keymap tables. With a large keycode the agent crashes, and the GUI watchdog service starts a new one about a second later. With the PR, `HandleKeypress()` ignores such a keycode with a warning before anything else happens, and the agent keeps running. Normal typing behaves the same in all three builds.

The stock GUI daemon never sends such a keycode, because X11 keycodes stop at 255. So the runs below use a test build of the GUI daemon that sends F12 as keycode `0x41414141`.

## Live run, 16 Dec 2026

Bare-metal Qubes OS 4.3.2, one throwaway Windows 11 Enterprise Evaluation qube with stock Qubes Windows Tools 4.3.0, desktop mode. Only `gui-agent.exe` was replaced, and the qube was restarted before each arm. The qube's GUI daemon was qubes-guid 4.3.20 with the three-line hook in [`scripts/live/qubes-guid-test-hook.diff`](scripts/live/qubes-guid-test-hook.diff), started by hand for this qube only.

In each arm, [`scripts/live/keys.sh`](scripts/live/keys.sh) types `typed before F12. ` into Notepad and presses F12, which the test daemon sends as the bad keycode. The script then types more text, and a word with CapsLock on.

| arm | `gui-agent.exe` | at F12 | agent | Notepad at the end |
|---|---|---|---|---|
| [1-stock](live/1-stock/run.log) | stock QWT 4.3.0, `dee69d13...` | `ErrUEF: Unhandled exception c0000005` | crashed, new one started 0.9 s later | `typed before F12. typed after F12. CAPS end` |
| [2-pr16](live/2-pr16/run.log) | this PR's build, `b72b064c...` | `HandleKeypress: ignoring invalid keycode 0x41414141`, twice (press and release) | the same process from start to end | `typed before F12. typed after F12. CAPS end` |
| [3-master](live/3-master/run.log) | master's build, `6abf9860...` (the PR reverted) | `ErrUEF: Unhandled exception c0000005`, same code offset `...6DD9` as stock | crashed, new one started 1.0 s later | `typed before F12. typed after F12. CAPS end` |

These are the decisive lines of each arm, taken from its `run.log`. The agent-log step of an arm lists every agent log of the last six minutes, so the logs of older arms show up there too. The lines below belong to the arm itself:

```
1-stock   07:38:11.066584245 key F12 (sent to the qube as the test keycode)
          [20261216.073811.089-6376-E] ErrUEF: Unhandled exception c0000005 at 00007FF6D7D76DD9, flags: 0
          [20261216.073811.953-7644-I] LogInit: Log started, module name: gui-agent

2-pr16    07:40:30.046143484 key F12 (sent to the qube as the test keycode)
          [20261216.074030.111-5840-W] HandleKeypress: ignoring invalid keycode 0x41414141
          [20261216.074030.116-5840-W] HandleKeypress: ignoring invalid keycode 0x41414141
          gui-agent processes: pid=5940 started=07:39:41

3-master  07:42:51.385894272 key F12 (sent to the qube as the test keycode)
          [20261216.074251.409-6324-E] ErrUEF: Unhandled exception c0000005 at 00007FF78FDC6DD9, flags: 0
          [20261216.074252.411-7628-I] LogInit: Log started, module name: gui-agent
```

Full screen after the typing, with this PR's build:

![Notepad after the run with this PR's build](live/2-pr16/screen-3-typed-after.png)

Each arm folder also has the screens before and right after F12, and `events.log` with the time of each input. In the crashing arms, the same dom0 window received the text typed after the restart. The test GUI daemon had exited by the end of those arms, and it kept running in the PR arm. `live/first-pass/` has an earlier pass of the same three arms with the same agent results, whose screen captures failed.

## Build

EWDK, qubes-builderv2's local Windows build script, Release, MSVC `/W4 /WX`, with gui-common `f8237f66` next to the component ([`build/run-build.log`](build/run-build.log)):

```
BUILD master cfg=Release rc=0 warnings=0 errors=0 seconds=102
BUILD pr16 cfg=Release rc=0 warnings=0 errors=0 seconds=100
```

The binaries' hashes are in [`build/SHA256SUMS.txt`](build/SHA256SUMS.txt). `master` is tree `3b6ae519e55b1fdd6405633733a4f6d07d055a34` (master `e32cf3a0`, and also the PR reverted). `pr16` is tree `28c40f8126bcf6c951ca34147380ec7ff86e199d`, the PR's tree.

## Wine harness, same day

The real `IsKeyDown()`, `SynthesizeKeycode()` and `HandleKeypress()` of each tree, copied verbatim, were linked with the real keymap tables and run under Wine 10.0. Only the vchan read is replaced. This covers keycodes the live run doesn't send ([`harness/runs/`](harness/runs/), scripts in [`scripts/harness/`](scripts/harness/), driver from the tracker's `reproducers/trace49-qwt-wine10/`):

| keycode | master | PR | PR reverted |
|---|---|---|---|
| `0x26` (A) | scancode `0x1e` sent | scancode `0x1e` sent | scancode `0x1e` sent |
| `0xff` (last entry) | scancode `0x0` sent | scancode `0x0` sent | scancode `0x0` sent |
| `0x100` | scancode `0x58` sent (read past the table) | ignored with the warning | scancode `0x58` sent |
| `0x41414141` | access violation | ignored with the warning | access violation |

What `0x100` presses on master depends on what follows the table in that build.

## What this does not show

- Windows 10, seamless mode, and Ctrl+Shift+Del were not run.
- That an invalid keycode no longer toggles CapsLock isn't visible live: the next valid key synchronizes CapsLock anyway. The diff shows that the check returns before the CapsLock sync.
- A real GUI daemon never sends these keycodes. The hook in the test daemon only replaces the keycode of F12.

Written with AI assistance: AI models found the bug, wrote the patch, ran the builds, the live runs and the harness, and wrote this page, with no step checked by hand.

<!-- models: QubesOS/qubes-gui-agent-windows#16 -->
## Models used for each step of QubesOS/qubes-gui-agent-windows#16

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Neon (fourth-pass hunt lanes, 2 Dec; RESUBMIT-ATTRIB/attribution.json, evidence: document) |
| verification | Gemini 4 Neon (fourth-pass hostile verifiers, 2 Dec; attribution.json, evidence: document); the proof page's live three-arm run on bare-metal Qubes OS 4.3.2 and the Wine harness run, both on tree 28c40f81 (the PR's tree, unchanged), which the body's testing fold quotes: Claude Opus 5.5 (this lane, transcript /srv/lanes/RESUBMIT-V3-gui-agent-windows-2/out.jsonl on aws2) |
| code | unchanged head dc8ae589 (tree 28c40f81, approved by omeg 2026-12-10T16:19:48Z): first version bf24f56ad4 by Claude Opus 5.5 (Lane S7, 4 Dec; attribution.json, transcript); that commit was created on 10 Dec in a Gemini 4 Carbon session (ses_da7909c37ffe5Dsrj3QQ4YhLsW); revision dc8ae589 and its commit message: writer not recorded |
| review | omeg (maintainer, human): changes requested 2026-12-10T16:11:00Z, approved dc8ae589 (tree 28c40f81) 2026-12-10T16:19:48Z, plan round for this body edit (council RESUBMIT-V3-gui-agent-windows-2-PR-16 round 3, --kind plan): GPT 6.3 Astra, council RESUBMIT-V3-gui-agent-windows-2-PR-16-body rounds 1-3, cut and reader on body and title: GPT 6.3 Astra (round 3 clean) |
| text | new PR body: prose_writer on Claude Opus 5.5 (the writer gate's model; Fable unavailable), cuts by GPT 6.3 Astra in rounds 1-3 of RESUBMIT-V3-gui-agent-windows-2-PR-16-body; FACTS.md, the verbatim trace lines and the disclosure sentence by Claude Opus 5.5 (this lane); new title: prose_writer on Claude Opus 5.5, cut round by GPT 6.3 Astra (round 3, no cuts); commit message of dc8ae589 unchanged, writer not recorded |
| kind judgement | Claude Opus 5.5 (this lane; [bug:low] kept on omeg's words 'Input source is gui daemon, so the impact is limited'), agreed by GPT 6.3 Astra in the body-edit plan round (council RESUBMIT-V3-gui-agent-windows-2-PR-16 round 3, point 5) |
<!-- /models: QubesOS/qubes-gui-agent-windows#16 -->
