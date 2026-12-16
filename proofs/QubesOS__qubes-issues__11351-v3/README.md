# qubes-issues#11351: the evidence behind the issue text

A qube can get its own window drawn over the title bar and coloured frame that dom0 puts around it. This page shows the evidence behind each claim of [QubesOS/qubes-issues#11351](https://github.com/QubesOS/qubes-issues/issues/11351) and lists the model for each step of that text. The full record, with every screenshot, log and the test kit, is the proof page of the fix, [QubesOS/qubes-gui-daemon#193](https://github.com/QubesOS/qubes-gui-daemon/pull/193): [proofs/QubesOS__qubes-gui-daemon__193-revision](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/README.md).

## What the runs show

In the qube, a test program ran in place of the GUI agent and spoke the GUI protocol over the real vchan. That stands in for a compromised qube, which controls its own GUI agent. It paints its windows green.

The whole dom0 screen with a build of `main`, after the qube asked to move its window to 600x450 at 0,0. The green window covers the title text and three sides of the frame, and only a thin band in the qube's colour stays visible at the top:

![main: the qube's window covers the title bar of its frame](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/screenshots/main-min-4-configure-600x450.png)

Runs of 14 Dec 2026 on bare-metal Qubes OS 4.3.2 with xfwm4 4.18.0, then with i3 4.25.1 in place of xfwm4. Each cell counts the tries in which the window ended in a frame with override-redirect set ([Result table of the full record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-gui-daemon__193-revision/README.md#result)):

| Build | Minimized window, 5 tries (xfwm4) | Timing variant, 105 tries (xfwm4) | Timing variant, 105 tries (i3) |
|---|---|---|---|
| `main` | 5 | 90 | 90 |
| with the fix | 0 | 0 | 0 |
| `main` again | 5 | 90 | 90 |

The timing variant doesn't minimize the window. It maps and unmaps the window, waits 0 to 10 ms, then maps it with override-redirect.

## The installed packages and the workaround

An earlier run used the installed `qubes-gui-daemon` 4.3.18-1 and the official 4.3.20-1 binary with xfwm4 4.18.0, five tries of the minimized case each ([trace 42](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt)). The same run checked the workaround, `qvm-features <qube> gui-override-redirect disabled`, with the stock 4.3.18-1 binary:

```text
[run1-stock-v4318] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/usr/bin/qubes-guid(9eb7fd934585c149)
[run3-stock-v4320] SUMMARY: trials=5 framed_ovr_bad_states=5/5 active_exe=/var/tmp/t42/qubes-guid.rpm-v4320(dbc928611de9af1a)
[run5-workaround-qvm-features] SUMMARY: trials=5 framed_ovr_bad_states=0/5 active_exe=/usr/bin/qubes-guid(9eb7fd934585c149)
```

## The other claims

- Cause: `qubes-guid` refuses to change override-redirect only for a window it considers mapped ([xside.c](https://github.com/QubesOS/qubes-gui-daemon/blob/4d8c2519ec7037d4cf7199404505418d343e401d/gui-daemon/xside.c#L2277-L2281)). A window the qube has unmapped can still sit in the window manager's frame.
- Steps: the "How the test works" section of the full record describes the messages the test program sends, and its `kit/` folder has the program and the dom0 scripts.

## Not covered

- KWin and other window managers, and a GuiVM other than dom0.
- A full attack that paints a fake title bar.

Models used: finding by Gemini 4 Carbon; first verification, including trace 42, by Claude Fable 5.2 and Gemini 4 Carbon; bare-metal runs of 14 Dec by Claude Fable 5.2 and Claude Opus 5.5; review of the first issue text by Claude Opus 5.5; earlier issue texts by Claude Opus 5.5 and Claude Fable 5.2; issue text of 16 Dec by Claude Opus 5.5; cuts and reader test of that text and its title by GPT 6.3 Astra; this page by Claude Opus 5.5. The steps up to the earlier issue texts come from our attribution record of the lane transcripts.

Written with AI assistance: the AI ran the tests, wrote this page and checked each quoted line against the linked logs, and no person re-ran the tests by hand.

<!-- models: QubesOS/qubes-issues#11351 -->
## Models used for each step of QubesOS/qubes-issues#11351

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | Claude Fable 5.2 and Gemini 4 Carbon (first run, trace 42); Claude Fable 5.2 and Claude Opus 5.5 (14 Dec bare-metal runs) |
| review | Claude Opus 5.5 (first issue text) |
| earlier text | Claude Opus 5.5 and Claude Fable 5.2 |
| text | Claude Opus 5.5 (prose_writer.py, writer gate; Fable 5.2 access constrained), required-fact restorations and the 16 Dec hold fixes by Claude Opus 5.5 |
| plan critique | none (no plan-kind round; see notes) |
| cuts | GPT 6.3 Astra (cut and reader, rounds 1 to 3) |
| proof page | Claude Opus 5.5 |
<!-- /models: QubesOS/qubes-issues#11351 -->
