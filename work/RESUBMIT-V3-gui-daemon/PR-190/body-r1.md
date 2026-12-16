Pasting an image larger than about 10 MB into a qube makes all windows of that qube disappear. Its qubes-guid exits, and the GUI agent in the qube exits with it, so the windows stay gone until the qube is restarted. This affects `main` only, because release4.3 has no image clipboard.

Clipboard images are raw RGBA, so a 2560x1440 screenshot already takes about 15 MB. The default image limit of 32 MiB lets an image that size through. The daemon queues the whole image at once, but the send buffer refuses more than 10000000 bytes (`BUFFER_SIZE_MAX`). The protocol allows images up to 64 MiB (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`).

This change adds the largest image size to the old limit. The largest image then fits next to as much other queued data as before. The limit covers all queued data, so qubes-guid now queues up to about 77 MB, instead of 10 MB, before it gives up on a qube that doesn't read its vchan.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 in a virtual machine, installing dom0 RPMs built from `main`, then this commit, then `main` again. Two test qubes ran the GUI agent from qubes-gui-agent-linux `main`. On `main`, pasting a 2560x1600 image (16,384,000 bytes) from one qube into the other made the target qube's qubes-guid exit. With this commit, the image arrived and the window stayed. Text, a small image, copies to dom0 and a 4096x4096 image (the protocol maximum) also worked, and when the target qube stopped reading, qubes-guid still gave up, after 13 pastes of 6.4 MB instead of 2. I didn't test a GUI domain other than dom0, or the Debian and Arch packages. Full logs are on PROOF_URL.

![main](SHOT_MAIN_URL)
`main`: the target qube's window is gone after the paste.

![this commit](SHOT_REV_URL)
This commit: the image is pasted and the window stays.

</details>

<details><summary>Decisive lines from the run log</summary>

```
######## main (4d8c2519)
-- 2560x1600 image (16,384,000 bytes of RGBA)
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1746623) running: NO
     double_buffer_append: req_size=16384000
-- the target qube stops reading: 1600x1000 images (6,400,000 bytes each)
   round 2: pasted 12800000 bytes of images in all; qubes-guid of target (pid 1747696) running: NO
     double_buffer_append: offset=3920, data_count=6396352, req_size=6400000
######## revision (a1ecf0e9, tree c1befca7)
-- 2560x1600 image (16,384,000 bytes of RGBA)
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1748788) running: yes
     DST clipboard now: IMAGE 2560x1600 targets=image/png
-- the target qube stops reading: 1600x1000 images (6,400,000 bytes each)
   round 12: pasted 76800000 bytes of images in all; qubes-guid of target (pid 1754534) running: yes
   round 13: pasted 83200000 bytes of images in all; qubes-guid of target (pid 1754534) running: NO
     double_buffer_append: offset=0, data_count=76799320, req_size=6400000
######## main again (4d8c2519)
-- 2560x1600 image (16,384,000 bytes of RGBA)
   after Ctrl+Shift+V in target: qubes-guid of target (pid 1757780) running: NO
```

</details>

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.
