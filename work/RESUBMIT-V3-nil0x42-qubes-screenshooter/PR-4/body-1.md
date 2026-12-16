If ImageMagick is missing from dom0, or `mogrify` fails, both scripts still send the screenshot to the qube and the notification says "Screenshot sent". The active-window script (Print shortcut) also sends it when `xwininfo` is missing. The image then keeps the window border, including the title bar with the qube name and the label color. Without ImageMagick, metadata also stays in the image. The README says Qubes 4.2 dom0 needs both packages installed separately.

The scripts now check that `xwininfo` and each ImageMagick call succeeded before they move the file. If one fails, the script shows a notification that says what failed and that nothing was sent, then exits. When both tools are installed, nothing changes.

<details><summary><strong>Testing and verification</strong></summary>

I installed both scripts in `/opt/qubes-screenshooter` as the README says, on Qubes OS 4.3.2 dom0 on real hardware, and sent screenshots to a fedora-44-xfce AppVM. I used dnf to test three states: both tools installed, no `xwininfo`, and no ImageMagick. On master, the Print shortcut without `xwininfo` sent the image with the title bar and border, and the chosen-qube script without ImageMagick sent a test PNG with its comment still in it. With this branch, both scripts sent nothing and showed the failure notification. With both tools installed, both scripts sent the same stripped images as master. A strip that fails after a working crop was checked only with stub tools. Proof: PROOF_URL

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
