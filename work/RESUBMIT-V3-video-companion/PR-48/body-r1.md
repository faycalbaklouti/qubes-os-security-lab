The sender streams the default camera even after it reports an unsupported webcam port. A qube that calls `qvc.Webcam+dev-video1` gets "Unsupported webcam port (dev-video1), only 'dev-video0' supported" on the sender side and then a stream from `dev-video0` anyway. With this change the sender exits with status 1 after the message, as the other invalid-argument checks in the same function do. Commit 4dcf565 says only dev-video0 is supported and others refused. The normal `qubes-video-companion webcam <qube>` share uses the default port and isn't affected.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 on 12 Dec, with the sender RPM built from `release4.3` and from `release4.3` plus this change, a throwaway webcam qube using the `vivid` virtual webcam, and a second throwaway qube calling it under a temporary allow policy. With the stock sender, `qrexec-client-vm <webcam qube> qvc.Webcam+dev-video1` was still streaming when `timeout 10` stopped it and had sent about 1 GB of video. With this change, the same call exits with status 1, sends 0 bytes, and the sender logs the unsupported-port message. The normal share `qubes-video-companion webcam <webcam qube>` still prints "Receiving video stream at 3840x2160 15 FPS" and shows the picture on dom0's screen. I didn't test a physical webcam. Full logs, scripts and a screenshot of the regression check: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c4ca704385d90627b0f0ba319b5db6e0a38c78d/proofs/QubesOS__qubes-video-companion__48/README.md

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
