# FACTS: nil0x42/qubes-screenshooter#4

Title: Don't send the screenshot if stripping fails [bug:low]
Kind: bug, low. No attacker controls an input and no isolation boundary is crossed. The tool's own OPSEC promise fails open when a README dependency is missing.

## Symptom (visible)

- Both scripts ignore the exit status of `mogrify`, and the active-window script also ignores `xwininfo`'s. So a missing package or a failing `mogrify` still sends the screenshot to the qube, and the notification says "Screenshot sent".
- Active-window script (Print shortcut): without `xwininfo`, or when the crop fails, the image keeps the window border: the title bar with the qube name in brackets, and the label color.
- Either script: when the strip fails (no ImageMagick), metadata stays in the image. Shown live for the chosen-qube script with a test image carrying a PNG comment.

## Who hits it and when (visible, one clause)

- The README says Qubes 4.2 dom0 needs `xwininfo` and `ImageMagick` installed separately. Anyone who skipped that step gets unstripped screenshots without being told. Qubes OS 4.3.2 dom0 doesn't have them either (checked: `package xwininfo is not installed`, `package ImageMagick is not installed` before the run).
- PR #2 (merged) already described this as "silently fail-open". Issue #3 reports that stripping "is not working" with ImageMagick installed; whether `xwininfo` was installed isn't known, so this is `Related to #3`, not `Fixes`.

## The change (visible)

- Check `xwininfo`'s exit status and each `mogrify` call's result in `vm_screenshot`, before `qvm-move-to-vm`. On failure, show a notification saying what failed and that nothing was sent, then exit.
- Notifications: "Could not get window geometry, screenshot not sent", "Could not strip window border, screenshot not sent", "Could not strip EXIF info, screenshot not sent".
- With both tools installed nothing changes.
- A small `fail` helper in the active-window script (three checks); the chosen-qube script has one check and handles it inline.

## Not in this change (limits)

- A successful `xwininfo` whose output doesn't match the geometry patterns isn't checked (existing behaviour).
- `qvm-move-to-vm` and clipboard errors aren't checked.
- Argument handling of the `mogrify` calls stays as upstream has it.

## Verification (T: Testing fold; F: decisive lines; P: proof page)

- Built as shipped: two scripts copied to `/opt/qubes-screenshooter` as the README says.
- Live: real Qubes OS 4.3.2 dom0 on real hardware, Xfce, xfce4-screenshooter 1.11.1. Test qube is an AppVM of fedora-44-xfce. `xwininfo` 1.1.5 and ImageMagick <public-ip> (Fedora 41, signature-checked) were added and removed with dnf for three states: both installed, no xwininfo, no ImageMagick. Arms: upstream master `8ac06ad`, this branch, and the branch with the commit reverted.
- The active-window script was started like the README's Print shortcut (`xfce4-screenshooter -m -w -o .../send-screenshot-to-active-vm`). The chosen-qube script got a test PNG with a comment, and the qube was picked in its zenity list.
- Results (ss-run.log, 16 Dec 2026), stock and reverted arms identical:
  - Both tools installed: active-window sends a 379x160 image (client area only) in all three arms; chosen-qube sends 120x80 with the marker removed in all three arms. Normal use is unchanged.
  - No xwininfo: stock active-window sends a 387x188 image with the title bar "[qube] SCREENSHOT TEST WINDOW" and border, and shows "Screenshot sent". The branch sends nothing and shows "Could not get window geometry, screenshot not sent". Chosen-qube is unaffected (it doesn't use xwininfo).
  - No ImageMagick: stock active-window sends 387x188 with border; stock chosen-qube sends the test image with `secret-metadata-marker` still in it. The branch sends nothing from either and shows "Could not strip window border, screenshot not sent" or "Could not strip EXIF info, screenshot not sent".
- Decisive lines for the fold (verbatim from ss-run.log, state B, active-window):
```
### B-no-xwininfo / stock scripts (stock: upstream master 8ac06ad8e06a)
  stderr: sh: line 1: xwininfo: command not found
  received in qube: ~/QubesIncoming/dom0/Screenshot_2026-12-16_06-23-38.png (387x188), metadata marker present: no

### B-no-xwininfo / patched scripts (patched: branch ef322ba894e1)
  stderr: sh: line 1: xwininfo: command not found
  stderr: Could not get window geometry, screenshot not sent
  received in qube: nothing
```
  and state C, chosen-qube:
```
### C-no-imagemagick / stock scripts (stock: upstream master 8ac06ad8e06a)
  received in qube: ~/QubesIncoming/dom0/region-C-no-imagemagick-stock.png (120x80), metadata marker present: yes

### C-no-imagemagick / patched scripts (patched: branch ef322ba894e1)
  stderr: Could not strip EXIF info, screenshot not sent
  received in qube: nothing
```
- The desktop captures show other test sessions' windows (shared machine), so screenshots stay on the proof page; don't embed them.
- Stub run (`stubtest.sh`): fake tools on PATH, 5 cases x 2 scripts, upstream versus branch. On the branch every failure (geometry, crop, strip after a successful crop, chosen-qube strip) exits non-zero, notifies, and doesn't call `qvm-move-to-vm` or `qvm-run`; both normal paths are unchanged. The strip-after-crop case exists only in the stub run (ImageMagick can't be half removed).
- Proof page: PROOF_URL

## Disclosure

The disclosure sentence is added after the writer, from the lane records. Don't write one.
