# qubes-video-companion#48: the webcam sender streams video for an unsupported port

The webcam sender in a qube streams video even when the caller asks for a port it doesn't support. It supports only the port `dev-video0`. When a qube calls `qvc.Webcam+dev-video1`, the `release4.3` sender logs nothing useful and streams `/dev/video0` anyway, while the webcam's QubesDB entry (`connected-to`) stays empty. With the PR the sender logs "Unsupported webcam port (dev-video1), only 'dev-video0' supported" and exits with status 1, without sending video. This ran on bare-metal Qubes OS 4.3.2 on 12 December 2026, and the logs are [t48.log](t48.log) and [t48r.log](t48r.log).

The pull request is [QubesOS/qubes-video-companion#48](https://github.com/QubesOS/qubes-video-companion/pull/48), and its issue is [QubesOS/qubes-issues#11380](https://github.com/QubesOS/qubes-issues/issues/11380). This record tested the PR head `63d4b5b8c828`, cherry-picked onto `release4.3` as `76269512`. On 16 December the PR's commit was replaced by `298f0b31`, with the same tree, `2f7bda2e`. On 18 December the PR was open, with no review.

## Result

The receiver qube called the webcam qube for 10 s with `qrexec-client-vm <webcam qube> qvc.Webcam+dev-video1`.

| | stock sender | PR sender |
|---|---|---|
| exit status seen by the caller | 124, still streaming when `timeout` ended it | 1 |
| video bytes received | 1,073,733,632 | 0 |
| sender processes in the webcam qube during the call | 1 | 0 |
| the webcam's `connected-to` entry in QubesDB | empty | empty |

The stock sender is built from the tip of `release4.3`, `59c77ad4` (version 4.3.2-1), and the PR sender from `76269512`. The QubesDB entry is `/webcam-devices/dev-video0/connected-to`.

The normal share, `qubes-video-companion webcam <webcam qube>` in the receiver, prints "Receiving video stream at 3840x2160 15 FPS". `gst-launch-1.0` reads 30 frames from the loopback device and exits 0. The test pattern shows in a window on the dom0 screen ([48-regress-webcam-stream.png](48-regress-webcam-stream.png)).

## How the test was run

- The webcam qube and the receiver are throwaway AppVMs on a fedora-44-xfce clone, with the stock `qubes-video-companion` 4.3.2 built from `59c77ad4`. The `vivid` kernel module in the webcam qube provides a virtual webcam at `/dev/video0`. A temporary policy file allowed `qvc.Webcam` from the receiver to the webcam qube, and it was removed afterwards.
- For the PR run, the webcam qube was restarted, and the PR's `qubes-video-companion-sender` RPM (`4.3.2-1.vcvm48`, release4.3 and the PR commit) was installed in its non-persistent root.
- [t48.log](t48.log) has the stock and PR calls and a first regression attempt. In that attempt the receiver was started from a `qvm-run` session that ended right away, so it never received anything. [t48r.log](t48r.log) is the regression rerun, with the receiver detached (`setsid -f`) and fresh qubes.

In the logs the webcam qube is `cam2` and the receiver `camrx`, each with a lab prefix.

## Environment

Bare-metal Qubes OS 4.3.2, dom0 kernel `6.18.64-1.qubes.fc41`, the same qube kernel, and Xen 4.19.6. KSM is off in this dom0, and nothing here depends on timing or memory.

## Not covered

A physical webcam. The PR doesn't change the `dev-video0` path.

## Files

| File | What it holds |
|---|---|
| [t48.log](t48.log), [t48.sh](t48.sh) | the stock and PR calls, and the first regression attempt |
| [t48r.log](t48r.log), [t48r.sh](t48r.sh) | the regression rerun |
| [48-regress-webcam-stream.png](48-regress-webcam-stream.png) | the whole dom0 screen during the regression rerun |
| [trace-1-before-after.txt](trace-1-before-after.txt), [trace-2-regression.txt](trace-2-regression.txt), [traces.md](traces.md) | the traces written for the PR description |
| [tested-paragraph.md](tested-paragraph.md), [rpmb.sh](rpmb.sh) | the test summary for the PR description, and the RPM build |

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

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the tables above.

Written with AI assistance.
