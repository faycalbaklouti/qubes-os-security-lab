Pasting an image larger than about 10 MB into a qube makes all its windows disappear. Its qubes-guid and GUI agent both exit, so the windows stay gone until the qube restarts. Only `main` is affected: `release4.3` has no image clipboard.

The daemon queues the whole image at once, but its send buffer holds at most 10000000 bytes (`BUFFER_SIZE_MAX`). Clipboard images are raw RGBA, so a 2560x1440 screenshot already takes about 15 MB.

Adding 64 MiB to the old limit leaves room for the largest image alongside the previous queue capacity. The limit covers all queued data, so qubes-guid now queues up to about 77 MB instead of 10 MB before it gives up on a qube that doesn't read its vchan.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 in a virtual machine, installing dom0 RPMs built from `main`, this commit and `main` again, in that order, with two test qubes running the GUI agent from qubes-gui-agent-linux `main`. Pasting a 2560x1600 image (16,384,000 bytes) between the two qubes ended the target qube's qubes-guid on both `main` builds, and with this commit the image arrived and the window stayed. With this commit, text, a 400x300 image and a 4096x4096 image (the protocol maximum, with the source qube's image limit raised to 64 MiB) pasted normally, and each copy to dom0 worked. With the target qube's GUI agent stopped, qubes-guid gave up on the 13th paste of a 6.4 MB image instead of the 2nd. I didn't test a GUI domain other than dom0 or the Debian and Arch packages, and the full logs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-daemon__190-revision/README.md.

![main after the paste](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-daemon__190-revision/shots/190-main-2560x1600.png)
`main`: the target qube's window is gone.

![this commit after the paste](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-gui-daemon__190-revision/shots/190-rev190-2560x1600.png)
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
