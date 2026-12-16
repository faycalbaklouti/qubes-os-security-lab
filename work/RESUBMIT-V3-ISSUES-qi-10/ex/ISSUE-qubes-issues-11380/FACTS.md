# Facts for QubesOS/qubes-issues#11380 (body rewrite)

Title (new, kind and priority unchanged): Qubes Video Companion streams video for an unsupported webcam port [bug:low]

- What the user sees: Qubes Video Companion's webcam sender supports only the port `dev-video0`. When a qube calls `qvc.Webcam` with another port, for example `qvc.Webcam+dev-video1`, the sender doesn't refuse: it streams `/dev/video0` to the caller anyway.
- Who hits it and when: only a call that names a port other than `dev-video0`. The normal share (`qubes-video-companion webcam <qube>`) uses `dev-video0` and is not affected. Policy: the test used a temporary policy that allowed the receiver to call the webcam qube; the default prompt was not part of the test. (Don't describe the default policy in the issue.)
- Design source for Expected: the sender's own comment "currently support only a single port: \"dev-video0\"" right above the check, https://github.com/QubesOS/qubes-video-companion/blob/59c77ad47812a9d540879420c1687540ee093257/sender/webcam.py#L38-L42 (release4.3, 4.3.2-1). The check prints "Unsupported webcam port" but doesn't exit, so the stream starts.
- Release: R4.3, qubes-video-companion 4.3.2 (release4.3, 59c77ad4).
- Steps (the commands of the bare-metal run on Qubes OS 4.3.2, 12 Dec 2026, with the qube names replaced by roles): two test qubes, `webcam-qube` with `qubes-video-companion` installed and a webcam at `/dev/video0` (the run used the `vivid` virtual webcam, no physical one), and `receiver`. Say where each command runs. Last step: remove the temporary policy file in dom0 (`sudo rm /etc/qubes/policy.d/29-test.policy`).
  1. In the webcam qube as root: `modprobe vivid n_devs=1 node_types=0x1` (only without a real webcam).
  2. In dom0, allow the calls as the run did (this policy file held three lines):
```
qvc.Webcam * receiver webcam-qube allow
qvc.WebcamDetach * webcam-qube receiver allow
qvc.WebcamAttach * webcam-qube receiver allow
```
     (written to `/etc/qubes/policy.d/29-test.policy`, removed after the test)
  3. In the receiver qube: `timeout 10 qrexec-client-vm webcam-qube qvc.Webcam+dev-video1 > /tmp/q.bin; echo $?; wc -c < /tmp/q.bin`
- Expected: the sender rejects the unsupported port without sending video. (The patched result, exit status 1 and 0 bytes with the log line "Unsupported webcam port (dev-video1), only 'dev-video0' supported", is evidence for Additional information or the fold, not Expected.)
- Actual (decisive line of the run): the receiver got 1,073,733,632 bytes of video before `timeout` stopped the call after 10 seconds (exit status 124). Trace line: `[stock-video1] qvc.Webcam+dev-video1: exit code 124, 1073733632 bytes of video received in 10 s`; with the fix: `[pr48-video1] qvc.Webcam+dev-video1: exit code 1, 0 bytes of video received in 10 s`.
- Cause pointer: the same permalink as the design source above.
- Fix: QubesOS/qubes-video-companion#48 (open). It adds the missing exit. With it the normal share still streams (regression check on the proof page).
- Proof page (bare-metal Qubes OS 4.3.2, before and after, regression): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c4ca704385d90627b0f0ba319b5db6e0a38c78d/proofs/QubesOS__qubes-video-companion__48/README.md
- Limitation: no physical webcam was tested.
- Dropped on purpose: the container unit-test fold (it mixed in #11381's tests), the QubesDB `connected-to` detail, how the bug was found.
- Disclosure sentence facts: an AI agent ran the test on a Qubes OS 4.3.2 system and wrote this text; no person checked them by hand.

Placement (council round 1): Actual keeps the observed result visible in plain words. Put the decisive trace lines in exactly one <details><summary>...</summary> fold under Additional information, then the proof link. No fold anywhere else. No security claim; the test showed no access beyond what the policy allowed.

Format: QubesOS/qubes-issues, an edit in place of our own open issue (filed with the Minor bug report template). Use the six template headings exactly, nothing else: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information. Our fix PR is open, so the issue stays short and points to it; the PR carries the explanation. Brief summary: what the user sees, who hits it and when, in one to three sentences, the first with no file, function or variable name. Expected and Actual are observations. Additional information points (cause, fix link, workaround, affected releases, proof), it doesn't narrate. At most one <details> fold with the decisive lines of the observed trace; full logs stay on the proof page. No mentions (the issue is already open). No lab host or lab qube names, no lane or audit IDs, no model names. This is a bug, not a security issue: no security-grounds paragraph and no security claim. The body ends with exactly one line: `Written with AI assistance: <what the AI did and what was checked by hand>.`
