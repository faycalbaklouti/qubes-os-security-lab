If ImageMagick is missing from dom0, or `mogrify` fails, both scripts still send the screenshot to the qube and report "Screenshot sent". The active-window script (Print shortcut) also sends it when `xwininfo` is missing. The image retains the label-colored border and the qube name in the title bar. Without ImageMagick, the image also retains metadata.

If `xwininfo` or any ImageMagick call fails, the script now reports what failed, says nothing was sent and exits without moving the file.

<details><summary><strong>Testing and verification</strong></summary>

On real Qubes OS 4.3.2 hardware, I installed both scripts in dom0's `/opt/qubes-screenshooter` and sent screenshots to a fedora-44-xfce AppVM. I used dnf to test with both tools installed and with each missing in turn. On master, the Print shortcut without `xwininfo` sent the image with the title bar and border, and the chosen-qube script without ImageMagick sent a test PNG with its comment still in it. With this branch, both scripts sent nothing and showed the failure notification. With both tools installed, both scripts sent the same stripped images as master. Only stub tools tested stripping failure after a successful crop. Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/nil0x42__qubes-screenshooter__unstripped-send-v3/README.md

</details>

<details><summary>No xwininfo (Print shortcut) and no ImageMagick (chosen qube): master, then this branch</summary>

```
### B-no-xwininfo / stock scripts (stock: upstream master 8ac06ad8e06a)
  stderr: sh: line 1: xwininfo: command not found
  received in qube: ~/QubesIncoming/dom0/Screenshot_2026-12-16_06-23-38.png (387x188), metadata marker present: no

### B-no-xwininfo / patched scripts (patched: branch ef322ba894e1)
  stderr: sh: line 1: xwininfo: command not found
  stderr: Could not get window geometry, screenshot not sent
  received in qube: nothing
```

```
### C-no-imagemagick / stock scripts (stock: upstream master 8ac06ad8e06a)
  received in qube: ~/QubesIncoming/dom0/region-C-no-imagemagick-stock.png (120x80), metadata marker present: yes

### C-no-imagemagick / patched scripts (patched: branch ef322ba894e1)
  stderr: Could not strip EXIF info, screenshot not sent
  received in qube: nothing
```

</details>

Related to #3

Written with AI assistance: AI wrote the patch and this text, ran the tests on Qubes OS 4.3.2, and nothing was checked by hand.
