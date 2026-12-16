Pasting an image larger than about 10 MB into a qube makes all windows of that qube disappear. Its qubes-guid exits, and the GUI agent in the qube exits with it, so the windows stay gone until the qube is restarted. Only `main` is affected, because `release4.3` has no image clipboard.

The daemon queues the whole image at once, and the send buffer refuses more than 10000000 bytes (`BUFFER_SIZE_MAX`). Clipboard images are raw RGBA, so a 2560x1440 screenshot already takes about 15 MB. The image size limit allows 32 MiB by default and 64 MiB at most (`MAX_CLIPBOARD_IMAGE_BUFFER_SIZE`).

This adds the largest image size to the old limit, so the largest image fits next to as much other queued data as before. The limit covers all queued data, so qubes-guid now queues up to about 77 MB instead of 10 MB before it gives up on a qube that doesn't read its vchan.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 in a virtual machine, installing dom0 RPMs built from `main`, from this commit and from `main` again in turn, with two test qubes running the GUI agent from qubes-gui-agent-linux `main`. Pasting a 2560x1600 image (16,384,000 bytes) from one test qube into the other ended the target qube's qubes-guid on both `main` builds, and with this commit the image arrived and the window stayed. With this commit, text, a 400x300 image and a 4096x4096 image (the protocol maximum, with the source qube's image limit raised to 64 MiB) pasted normally, and each copy to dom0 worked. When I stopped the target qube's GUI agent, qubes-guid still gave up, but on the 13th paste of a 6.4 MB image instead of the 2nd. I didn't test a GUI domain other than dom0 or the Debian and Arch packages, and the full logs are at PROOF_URL.

![main after the paste](SHOT_MAIN_URL)
`main`: the target qube's window is gone.

![this commit after the paste](SHOT_REV_URL)
This commit: the target qube's window shows the image.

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
