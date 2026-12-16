The sender streams the default camera even after it reports an unsupported webcam port. For example, `qvc.Webcam+dev-video1` streams `dev-video0`. The sender now exits with status 1 after the message, like the function's other invalid-argument checks. Commit 4dcf565 says to reject ports other than `dev-video0`. The normal share uses the default port and isn't affected.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 on 12 Dec, with sender RPMs built from `release4.3` with and without this change, a throwaway webcam qube using the `vivid` virtual webcam, and a second throwaway qube calling it under a temporary allow policy. The stock sender streamed about 1 GB for `qvc.Webcam+dev-video1` before the 10-second timeout stopped it. The patched sender logs the unsupported-port message and exits with status 1 without sending any video. The normal share `qubes-video-companion webcam <webcam qube>` still prints "Receiving video stream at 3840x2160 15 FPS" and shows the picture on dom0's screen. I didn't test a physical webcam. Full logs, scripts and a screenshot of the regression check: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c4ca704385d90627b0f0ba319b5db6e0a38c78d/proofs/QubesOS__qubes-video-companion__48/README.md

</details>

<details><summary>Stock sender (release4.3)</summary>

```text
$ timeout 10 qrexec-client-vm <webcam-qube> qvc.Webcam+dev-video1 > /tmp/q.bin; echo $?; wc -c < /tmp/q.bin
[stock-video1] qvc.Webcam+dev-video1: exit code 124, 1073733632 bytes of video received in 10 s
```

</details>

<details><summary>With this change</summary>

```text
[pr48-video1] qvc.Webcam+dev-video1: exit code 1, 0 bytes of video received in 10 s
[pr48-video1] sender messages: ... Unsupported webcam port (dev-video1), only 'dev-video0' supported
```

</details>

<details><summary>Normal share with this change</summary>

```text
receiver: Receiving video stream at 3840x2160 15 FPS...
frames from /dev/video0: gst exit 0
```

</details>

Fixes QubesOS/qubes-issues#11380

Written with AI assistance: AI models found the bug, wrote the fix and this text, and ran the tests on bare-metal Qubes OS 4.3.2, with nothing checked by hand.
