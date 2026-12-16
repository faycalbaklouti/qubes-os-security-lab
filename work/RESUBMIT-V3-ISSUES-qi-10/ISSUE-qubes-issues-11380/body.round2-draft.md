### Qubes OS release

R4.3 (qubes-video-companion 4.3.2)

### Brief summary

Qubes Video Companion supports only one webcam port, `dev-video0`. When a qube asks the webcam qube for another port, such as `qvc.Webcam+dev-video1`, the webcam qube doesn't refuse it. It streams `/dev/video0` to the caller anyway. The normal share with `qubes-video-companion webcam <qube>` uses `dev-video0` and isn't affected.

### Steps to reproduce

1. Create two qubes. The first is `webcam-qube`, with `qubes-video-companion` installed and a webcam at `/dev/video0`. The second is `receiver`.
2. If there's no real webcam, run this in `webcam-qube` as root: `modprobe vivid n_devs=1 node_types=0x1`
3. In dom0, allow the calls for the test by writing these lines to `/etc/qubes/policy.d/29-test.policy`:
   ```
   qvc.Webcam * receiver webcam-qube allow
   qvc.WebcamDetach * webcam-qube receiver allow
   qvc.WebcamAttach * webcam-qube receiver allow
   ```
4. In `receiver`: `timeout 10 qrexec-client-vm webcam-qube qvc.Webcam+dev-video1 > /tmp/q.bin; echo $?; wc -c < /tmp/q.bin`
5. In dom0, remove the test policy: `sudo rm /etc/qubes/policy.d/29-test.policy`

### Expected behavior

The webcam qube rejects `dev-video1` and sends no video.

### Actual behavior

`receiver` got 1,073,733,632 bytes of video before `timeout` stopped the call after 10 seconds (exit status 124).

### Additional information

The sender prints "Unsupported webcam port" but doesn't exit, so the stream starts anyway: https://github.com/QubesOS/qubes-video-companion/blob/59c77ad47812a9d540879420c1687540ee093257/sender/webcam.py#L38-L42

QubesOS/qubes-video-companion#48 adds the missing exit. With the fix, the call ends with exit status 1 and sends 0 bytes, and the normal share still streams. I tested only with the `vivid` virtual webcam, not a physical one.

<details><summary>Decisive lines from the run</summary>

```
[stock-video1] qvc.Webcam+dev-video1: exit code 124, 1073733632 bytes of video received in 10 s
[pr48-video1] qvc.Webcam+dev-video1: exit code 1, 0 bytes of video received in 10 s
```

</details>

Proof (Qubes OS 4.3.2 on bare metal, before and after the fix, regression check): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c4ca704385d90627b0f0ba319b5db6e0a38c78d/proofs/QubesOS__qubes-video-companion__48/README.md

Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 system and wrote this text; no person checked the results by hand.
