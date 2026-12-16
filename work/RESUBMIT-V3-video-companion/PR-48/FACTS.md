# FACTS: QubesOS/qubes-video-companion#48

Title: `webcam: exit non-zero on unsupported port IDs [bug:low]` (the commit subject plus the tag; unchanged).
Kind: bug, low. No security claim: the call still needs qrexec policy to allow it (default `ask`), and the stream is the same camera `dev-video0` gives.

## Symptom

A qube that calls the webcam service with a port other than `dev-video0` (for example `qvc.Webcam+dev-video1`) gets a stream from the default camera anyway. The sender prints "Unsupported webcam port (dev-video1), only 'dev-video0' supported", then keeps going. (Its QubesDB bookkeeping under the other port name was not observed in dom0's device list, so the text makes no claim about it.)

## Who and when

Only callers that name a port other than `dev-video0`. The normal `qubes-video-companion webcam <qube>` share uses the default port and isn't affected.

## Cause

marmarek's commit `4dcf565` ("Add placeholder for camera selection support") added the port argument and says the sender supports only `dev-video0` "and refuse others". The check prints the error but doesn't exit. The three other invalid-argument checks in the same function print and call `sys.exit(1)`.

## The change

Add the missing `sys.exit(1)` after the message. One line in `sender/webcam.py`.

## Verification (for the testing fold)

- Where: bare-metal Qubes OS 4.3.2 on 12 Dec. The sender RPM was built from `release4.3` (stock) and from `release4.3` plus this change. `sender/webcam.py` is the same on `release4.3` and `main`; the only sender difference on `main` is a stricter qube-name regex in `sender/service.py`, unrelated to this path. The webcam ran in a throwaway qube with the `vivid` virtual webcam, and a second throwaway qube made the call under a temporary allow policy.
- Before, stock sender: `timeout 10 qrexec-client-vm <webcam qube> qvc.Webcam+dev-video1 > /tmp/q.bin; echo $?; wc -c < /tmp/q.bin` gave exit status 124 (still streaming when `timeout` stopped it) and 1,073,733,632 bytes of video in 10 s.
- After, with this change: exit status 1, 0 bytes, and the sender logged "Unsupported webcam port (dev-video1), only 'dev-video0' supported".
- Regression, with this change: the normal share `qubes-video-companion webcam <webcam qube>` printed "Receiving video stream at 3840x2160 15 FPS", and the picture showed in a window on dom0's screen.
- Not tested: a physical webcam.
- The repository has no unit tests; its GitLab CI lint (shellcheck, pylint) runs on the PR itself. Do not put lint numbers in the body: they are not on the proof page.
- Proof page, with the full logs, scripts and a full-screen screenshot of the regression: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c4ca704385d90627b0f0ba319b5db6e0a38c78d/proofs/QubesOS__qubes-video-companion__48/README.md

Decisive lines, one fold per run (qube names replaced by roles; the proof page has the full logs):

Fold 1, stock sender (`release4.3`):
```text
$ timeout 10 qrexec-client-vm <webcam-qube> qvc.Webcam+dev-video1 > /tmp/q.bin; echo $?; wc -c < /tmp/q.bin
[stock-video1] qvc.Webcam+dev-video1: exit code 124, 1073733632 bytes of video received in 10 s
```

Fold 2, with this change:
```text
[pr48-video1] qvc.Webcam+dev-video1: exit code 1, 0 bytes of video received in 10 s
[pr48-video1] sender messages: ... Unsupported webcam port (dev-video1), only 'dev-video0' supported
```

Fold 3, normal share with this change (`qubes-video-companion webcam <webcam-qube>` in the receiving qube):
```text
receiver: Receiving video stream at 3840x2160 15 FPS...
frames from /dev/video0: gst exit 0
```

## References

Fixes QubesOS/qubes-issues#11380. Introduced by `4dcf565`.
