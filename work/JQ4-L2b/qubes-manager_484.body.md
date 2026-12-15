Fix Log Viewer's "Copy to Qubes clipboard" button leaving stale image metadata and allowing oversized copies.

`qubesmanager/clipboard.py` only writes `qubes-clipboard.bin` and `.source`, leaving `.metadata` and `.image` from earlier copies untouched. If an image from another qube was copied before, `qubes-guid` sees `data_type: 1` in `.metadata` and pastes that old image under `dom0`'s policy instead of the log text. `LogDialog` also displays up to 1 MiB, which exceeds the 256,000-byte limit checked by QubesOS/qubes-gui-agent-linux#278 (matched for `qui-clipboard` in QubesOS/qubes-desktop-linux-manager#361).

`copy_text_to_qubes_clipboard()` now rejects empty text and UTF-8 payloads over 256,000 bytes, truncates `.image`, writes `.xevent` and `.metadata` using `time.monotonic()` milliseconds (matching Xorg's `GetTimeInMillis()` clock), and sets `umask(0o007)` so files created under `sudo` stay group-writable. Error dialogs are shown only after releasing `appviewer.lock`, closing the lock fd, and restoring `umask`.

Tested with `pytest qubesmanager/tests/test_clipboard.py` and `pylint qubesmanager` in a Fedora 41 container, and in a live Qubes OS 4.3.2 `dom0` Xfce session (`:0`, `qubes-gui-daemon` 4.3.20): after seeding `data_type: 1` metadata and a 4,096-byte `.image`, copying text truncated `.image` to 0 bytes, wrote `data_type: 0` with `0660` permissions and a timestamp matching X11 server time, and rejected a 256,001-byte payload with the error dialog.

<details><summary>Live Qubes OS 4.3.2 dom0 screenshot (oversized Log Viewer copy warning)</summary>

Live PyQt6 `LogDialog` warning dialog in `dom0` when copying a >256 KB log:
![after](https://raw.githubusercontent.com/faycalbaklouti/qubes-os-security-lab/c8159c401b72e67da7f9004c2c81331ae29424bc/evidence/screenshots/qmgr-484-after.png)

</details>

Written with AI assistance.