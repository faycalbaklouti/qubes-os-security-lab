### Qubes OS release

R4.3 (tested on 4.3.2 with `qubes-video-companion-sender` 4.3.2-1, built from `release4.3`)

### Brief summary

The webcam sender streams video from the first camera even when the receiving qube asks for a port the sender doesn't support. For example, `qvc.Webcam+dev-video1` streams `/dev/video0`. The qrexec policy must still allow the call. For `sys-usb`, the [default policy](https://github.com/QubesOS/qubes-video-companion/blob/59c77ad47812a9d540879420c1687540ee093257/qubes-rpc/policies/90-default-video-companion.policy#L14) asks the user first.

### Steps to reproduce

1. Use two running qubes, `webcam` and `viewer`. `webcam` needs the video companion sender and a camera at `/dev/video0`. Without a camera, run `sudo modprobe vivid n_devs=1 node_types=0x1` in `webcam` to get a virtual one.
2. In dom0, check that `/etc/qubes/policy.d/30-test.policy` doesn't exist yet. Then allow the call in that file:

   ```sh
   echo 'qvc.Webcam * viewer webcam allow' | sudo tee /etc/qubes/policy.d/30-test.policy
   ```

3. In `viewer`, ask for a port the sender doesn't support. The output file can reach about 1 GiB in the 10 s:

   ```sh
   timeout 10 qrexec-client-vm webcam qvc.Webcam+dev-video1 > /tmp/video; echo "exit=$? bytes=$(wc -c < /tmp/video)"
   ```

4. Remove the test files. In `viewer`, run `rm /tmp/video`. In dom0, run `sudo rm /etc/qubes/policy.d/30-test.policy`.

### Expected behavior

The sender rejects the unsupported port and sends no video.

### Actual behavior

The sender streams `/dev/video0` until `timeout` ends the call. When I ran the same call from a test script, `timeout` ended it after 10 s with exit status 124. The receiving qube got 1,073,733,632 bytes of video.

### Additional information

[The sender](https://github.com/QubesOS/qubes-video-companion/blob/59c77ad47812a9d540879420c1687540ee093257/sender/webcam.py#L38-L42) reports the unsupported port but goes on streaming. QubesOS/qubes-video-companion#48 makes it exit instead. I tested the stock sender and the fixed one with a `vivid` virtual camera, not with a physical webcam ([test record](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/1c4ca704385d90627b0f0ba319b5db6e0a38c78d/proofs/QubesOS__qubes-video-companion__48)).

<details><summary>Result lines of that test</summary>

The test script labels its runs. `stock-video1` is the stock sender, and `pr48-video1` is the sender with the fix. The [script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c4ca704385d90627b0f0ba319b5db6e0a38c78d/proofs/QubesOS__qubes-video-companion__48/t48.sh) and the [whole log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1c4ca704385d90627b0f0ba319b5db6e0a38c78d/proofs/QubesOS__qubes-video-companion__48/t48.log) are in the test record.

```
   [stock-video1] qvc.Webcam+dev-video1: exit code 124, 1073733632 bytes of video received in 10 s
   [pr48-video1] qvc.Webcam+dev-video1: exit code 1, 0 bytes of video received in 10 s
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and unknown, text by Claude Opus 5.5, Claude Fable 5.2 and unknown.

Written with AI assistance.
