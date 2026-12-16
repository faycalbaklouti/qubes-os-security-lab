# qubes-video-companion#48: unsupported webcam port in `qvc.Webcam`, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-video-companion/pull/48, head `63d4b5b8c828`, tested as a cherry-pick onto `release4.3` (`76269512`).

The webcam sender only supports the port `dev-video0`. When a qube calls `qvc.Webcam+dev-video1`, the `release4.3` sender logs nothing useful and streams `/dev/video0` anyway, while the webcam's QubesDB entry (`connected-to`) stays empty. With the PR the sender logs "Unsupported webcam port (dev-video1), only 'dev-video0' supported" and exits with status 1 without sending video.

| `qrexec-client-vm e2e-l2-cam2 qvc.Webcam+dev-video1` from `e2e-l2-camrx`, 10 s | `release4.3` sender | `release4.3` + PR sender |
|---|---|---|
| exit status seen by the caller | 124 (still streaming when `timeout` ended it) | 1 |
| video bytes received | 1,073,733,632 | 0 |
| sender process in `e2e-l2-cam2` during the call | 1 | 0 |
| `/webcam-devices/dev-video0/connected-to` | empty | empty |

Regression with the PR sender: the normal share, `qubes-video-companion webcam e2e-l2-cam2` in `e2e-l2-camrx`, prints "Receiving video stream at 3840x2160 15 FPS", `gst-launch-1.0` reads 30 frames from the loopback device (exit 0), and the test pattern shows in a window on dom0's screen (`48-regress-webcam-stream.png`).

## How the test was run

- `e2e-l2-cam2` (webcam backend) and `e2e-l2-camrx` (receiver) are throwaway AppVMs on a fedora-44-xfce clone with `qubes-video-companion` 4.3.2 built from `release4.3` (`59c77ad4`). The `vivid` kernel module in `e2e-l2-cam2` provides a virtual webcam at `/dev/video0`. A temporary policy file allowed `qvc.Webcam` from `e2e-l2-camrx` to `e2e-l2-cam2` and was removed afterwards.
- For the PR run, `e2e-l2-cam2` was restarted and the PR's `qubes-video-companion-sender` RPM (`4.3.2-1.vcvm48`, release4.3 + the PR commit) installed in its non-persistent root, so the template stayed unchanged.
- `t48.log` has the stock and PR calls plus a first regression attempt in which the receiver was started from a `qvm-run` session that ended right away, so it never received anything; `t48r.log` is the regression rerun with the receiver detached (`setsid -f`) from fresh qubes.

## Environment

Bare-metal Qubes OS 4.3.2, dom0 kernel `6.18.64-1.qubes.fc41`, qube kernel the same, Xen 4.19.6. KSM is off in this dom0.

## Files

`t48.log`, `t48r.log`, `48-regress-webcam-stream.png` (full dom0 screen), `t48.sh`, `t48r.sh`, `trace-*.txt`, `traces.md`.

## Not covered

A physical webcam; `dev-video0` itself is unchanged by the PR and works (regression).

<!-- models: QubesOS/qubes-video-companion#48 -->
## Models used for each step of QubesOS/qubes-video-companion#48

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (11 Dec; RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB) |
| verification | Claude Opus 5.5 (12 Dec bare-metal end-to-end run, lane L2-e2e-gui; attribution.json) |
| code | Claude Opus 5.5 (16 Dec, this lane; the line rewritten from main because the original commit was Gemini 4 Neon's per DEEP-ATTRIB; same tree); commit message by Claude Opus 5.5 |
| review | earlier: Claude Opus 5.5 (JQ4-L2b body review, 12 Dec; attribution.json), this lane: GPT 6.3 Astra (council round 1 plan, round 2 patch, round 3 shape: ship on tree 2f7bda2e; prose round 1 cuts and reader) |
| text | earlier: Gemini 4 Neon (original body) and Claude Opus 5.5 (12 Dec edit) per attribution.json; this body: Claude Fable 5.1 (prose_writer.py, MODEL.txt claude-fable-5-1), arranged (folds split, Fixes line moved, disclosure added) and one fact restored after cuts by Claude Opus 5.5, cuts by GPT 6.3 Astra |
| kind judgement | [bug:low] unchanged; original tag unknown per attribution.json; confirmed by Claude Opus 5.5 in this lane and agreed by the GPT 6.3 Astra critic (round 1 and 2) |
<!-- /models: QubesOS/qubes-video-companion#48 -->

<!-- models: QubesOS/qubes-issues#11380 -->
## Models used for each step of QubesOS/qubes-issues#11380

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | Claude Opus 5.5 (attribution.json; the #48 bare-metal proof by Claude Opus 5.5) |
| review | earlier review: unknown (attribution.json); this lane's council: GPT 6.3 Astra (round 1 plan critic; round 2 cut and reader on body and title), GPT 6.3 Astra (round 3 cut and reader) |
| text | earlier: Claude Opus 5.5 and unknown (original) (attribution.json); this rewrite: Claude Opus 5.5 (prose_writer.py draft from FACTS.md; fact sheet, plan, restorations and wording fixes by Claude Opus 5.5 in this lane), cuts by GPT 6.3 Astra |
| kind judgement | unknown (original tag); kept unchanged by Claude Opus 5.5 in this lane, no SEC-KIND-XFAM verdict exists for this issue |
<!-- /models: QubesOS/qubes-issues#11380 -->
