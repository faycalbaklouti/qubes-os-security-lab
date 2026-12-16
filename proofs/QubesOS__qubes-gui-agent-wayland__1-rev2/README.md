# qubes-gui-agent-wayland#1, revision of 16 Dec: copying text from a Wayland qube, live on Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-agent-wayland/pull/1. This page tests commit `f30ef3e7c3b4`, a two-line
change to the clipboard reader of the compositor, on top of `for-review` at `f1d8c106`.

When dom0 copies a Wayland app's text with Ctrl+Shift+C, the compositor reads the text from the app through a pipe.
Sometimes the pipe runs empty right after the compositor has grown its buffer. The base code then counts the new,
unwritten buffer space as text. So the Qubes clipboard gets bytes the app never wrote, or the compositor aborts and
the window of the qube disappears. With the change, every copy arrives byte for byte. With the change reverted,
both failures come back.

| app in the qube offers a text, dom0 presses Ctrl+Shift+C | base `f1d8c106` | this change `f30ef3e7` | change reverted |
|---|---|---|---|
| 20,000-byte text, writer pauses 500 ms after 500 bytes | dom0 clipboard has 20,767 bytes, 650 of them NUL, first difference at byte 501 | 20,000 bytes, identical | 20,767 bytes, 650 NUL, first difference at byte 501 |
| 40,000-byte text, writer pauses 500 ms after 32,756 bytes | compositor dumps core (`status=6/ABRT`), window gone, dom0 clipboard not updated | 40,000 bytes, identical, window still there | compositor dumps core, as on base |
| regression: 30,000- and 60,000-byte texts, normal writer | identical | identical | identical |

At 500 and 32,756 bytes the buffer is full: 512 and 32,768 bytes, minus the 12-byte message header. A slow or busy
app can pause there. In this test a small `LD_PRELOAD` shim stops the app's write at that byte count for 500 ms,
so the result repeats every time. "Identical" means that `cmp` found no difference between the dom0 clipboard file
and the same text generated in the qube.

## How it was built

The build ran in a Fedora 44 container with gcc 16.2.1 and meson 1.11.2. It used `qubes-db-devel` 4.3.3 and
`qubes-gui-common-devel` 4.3.1 from the Qubes R4.3 VM repository. It built the repository's own meson project with
the bundled wlroots 0.16.2, three revisions in turn in one build tree (`build.sh`, `build.log`).

Qubes publishes no package of this compositor for R4.3. Its spec also needs a system wlroots 0.16, which Fedora 44
doesn't have. So no RPM was built.

The builds use `-Dwerror=false`. The base already fails the project's `werror=true` with gcc 16, on
`calloc()` argument order in three files (`build-base-werror-true.log`). The change adds no warning. The clipboard
file shows the same single existing warning in all three builds.

## How it was run

A throwaway Fedora 44 qube was created for this run and removed after it. The log and the screenshots show it under
its test name. The script (`twl3.sh`, log `twl3.log`) stopped its X11 GUI agent. Then it started each build's
compositor in its place, with `--xwayland=false`, a fresh one for every case.

In each case a GTK 3 app (`l2e_clip.py`) owned the clipboard with an N-byte text. The script activated its window
from dom0 and pressed Ctrl+Shift+C. Before each copy it emptied the dom0 clipboard file. After it, it recorded the
file's size, sha256 and count of NUL bytes, compared it with the text, and checked whether the compositor still ran.

The qube needed two extra steps. The compositor needs `libseat.so.1`, which was copied next to it from Fedora 44's
`libseat` 0.9.3. And `loginctl enable-linger user` keeps the systemd instance of the user running after the session of
the X11 agent ends. Without it, that instance exited and stopped the compositor in three earlier attempts, before any
copy. Those attempts tested nothing.

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel `6.18.64-1.qubes.fc41`, `qubes-gui-daemon` 4.3.20. The qube
ran on the `fedora-44-xfce` template with `qubes-gui-agent` 4.3.21 and GTK 3.24.52.

## Files

- `twl3.log`: all 12 cases as the script printed them.
- `build.log` and `build-base-werror-true.log`: the builds.
- `twl3.sh`, `build.sh`, `l2e_clip.py`, `l2e_wshim.c`: the scripts, the app and the shim.
- `shots/`: full-screen captures of the dom0 display, named `rv3-<build>-<size>-<pause>-<step>.png`, where
  `wlbase` is the base, `wlfix` this change and `wlrevert` the change reverted.

In `rv3-wlfix-40000-32756-after-copy.png` the dom0 notification reads "Copied 40000 bytes (39.1 KiB) to the
global clipboard". In the base and reverted captures of that case the window of the qube is gone. The captures also
show other test qubes and a confirmation dialog that another test on the same machine left open. They took no part
in this run.

## Not covered

This run didn't test XWayland apps, because the compositor ran with `--xwayland=false`. It didn't test a shipped
package either, since none exists for R4.3.

Written with AI assistance: an AI model built the three revisions, ran the test on bare-metal Qubes OS and wrote this page from its logs.

<!-- models: QubesOS/qubes-gui-agent-wayland#1 -->
## Models used for each step of QubesOS/qubes-gui-agent-wayland#1

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (attribution.json, inherited from QubesOS/qubes-issues#11388) |
| verification | earlier: Claude Opus 5.5 (lane L2-e2e-gui, 12 Dec bare-metal run of the old head); this revision: Claude Opus 5.5 (this lane: container builds of base, fix and revert, and the bare-metal Qubes OS 4.3.2 run) |
| code | Claude Opus 5.5 (this lane; the patch was written again in this session. The old head 5f471721 was by Gemini 4 Neon and none of its other changes are kept) |
| review | earlier: Claude Opus 5.5 (judge JQ4-L2b, 12 Dec, attribution.json), this lane's council: GPT 6.3 Astra (round 1 plan critic, round 2 shape critic, round 3 cut and reader on body and title) |
| text | earlier: Claude Opus 5.5 and Gemini 4 Neon (attribution.json); this rewrite: Claude Opus 5.5 (prose_writer.py draft from FACTS.md; edits before the round and the disclosure sentence by Claude Opus 5.5 in this lane), cuts by GPT 6.3 Astra |
| kind judgement | unknown for the original tag (attribution.json has no record); kept [bug:low] by Claude Opus 5.5 in this lane |
<!-- /models: QubesOS/qubes-gui-agent-wayland#1 -->
