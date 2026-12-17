# nil0x42/qubes-screenshooter: READY

- Upstream: `8ac06ad8e06a56d710f1b2b40d07395c57651de7`. Patch: `patch/0001-Don-t-send-the-screenshot-if-stripping-fails.patch` (commit `4e93ca4`, 19+/3-).
- End-to-end (live, real hardware, Qubes OS 4.3.2 dom0 Xfce): README install (`/opt/qubes-screenshooter`, Print-shortcut command line), real xfce4-screenshooter 1.11.1, xwininfo/ImageMagick <public-ip> added/removed with dnf. Upstream sends 387x188 images with title bar "[qube] ..." and border when xwininfo or ImageMagick is missing (plus the comment-carrying image from chosen-vm without ImageMagick), always with a "Screenshot sent" notification. Patched sends nothing and shows a failure notification; with both tools installed both versions send the cropped 379x160 image and put `image/png` in the qube clipboard. dom0 restored (`rpm -qa` identical, `/opt` identical).
- Evidence: whole-screen PNGs (incl. the received file opened in the qube), received files, two WebM recordings with cursor and input captions drawn from the run's event log (no clicks), full traces in `traces.md`.
- Judge changes applied: #3 sentence reworded (reporter checked ImageMagick, xwininfo unknown, `rpm -q xwininfo` tells), "Refs #3", `[low priority]`, "not tested in a real dom0" replaced by the e2e result. Optional judge item (stop when geometry not parsed) not added: the `xwininfo` exit-status check already covers the missing-tool case that was tested.
- Placeholders: `<PROOF_URL>`, `<IMG_URL:...>`, `<VIDEO:...webm>` (gh_attach.py at submission).
- Maintainer inactive since Nov 2024; do not ping.
