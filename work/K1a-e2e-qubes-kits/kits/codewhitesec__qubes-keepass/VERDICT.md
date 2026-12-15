# codewhitesec/qubes-keepass: READY

- Upstream: `cd22a3850988360c788c8aa3b24f31e185db86a9`. Patch: `patch/0001-Find-the-focused-window-on-Xfce.patch` (commit `1be6093`, 3+/1-).
- End-to-end (live, real hardware, Qubes OS 4.3.2, Xfce/xfwm4 4.18.0): upstream script gets id `0x0`, no `qvm-run`, no rofi, clipboard unchanged. Patched: rofi opens from the vault (KeePassXC 2.8.0 via Secret Service, rofi 2.0.0, upstream `qubes-keepass.py`), Return puts the password into the app qube's clipboard through `custom.QubesKeepass` (dom0 "Allowed" notification), cleared after the 10 s timeout. Whole-screen PNGs, MP4 recording and two GIFs.
- Because the whole flow was shown working on Xfce, "Fixes #10" stays (judge's condition met); no `[low priority]` tag.
- Not run live: i3 (not installed in this dom0); the i3 format is covered by the container run with real i3 4.24, stated in the PR.
- Setup differences from the README (stated in the PR): gnome-keyring stopped instead of the autostart edit; KeePassXC auto-lock off for the test.
- Placeholders: `<PROOF_URL>`, `<IMG_URL:...>` (commit permalinks in the public repo).
