Fix `copy_to_global_clipboard()` in `qubes_config/widgets/gtk_utils.py` (used by Qubes Update and Global Config's "copy to global clipboard" buttons) leaving stale image metadata and allowing oversized copies, matching QubesOS/qubes-desktop-linux-manager#361 and QubesOS/qubes-manager#484.

`copy_to_global_clipboard()` wrote `qubes-clipboard.bin`, `.source`, and `.xevent`, leaving `.metadata` and `.image` from earlier copies untouched and closing `.source` before `.xevent`. Since `qubes-guid` reads the operation timestamp and `data_type` from `.metadata`, an earlier image copy from a qube caused pasting to deliver that stale image under `dom0`'s policy instead of the `dom0` text (and a delayed qube copy reply could overwrite the `dom0` copy). Update logs over 256,000 UTF-8 bytes also exceeded the 256,000-byte clipboard protocol limit.

`copy_to_global_clipboard()` now rejects empty text and UTF-8 payloads over 256,000 bytes, sets `umask(0o007)` (`0660`) around `appviewer.lock`, truncates `.image`, writes `.xevent` and `.metadata` using `time.monotonic()` milliseconds, and writes `.source` last in place so `qui-clipboard`'s inode watch fires after all files are ready. `QubeUpdateDetails.copy_content()` catches `ValueError` and `OSError` and shows an error dialog when a log exceeds the limit.

### Verification

- Unit tests & linters: 448 tests passing (`100%` diff coverage), `pylint 4.2.0` 10.00/10, `mypy` clean, `black -l 88 --check` clean, and `git merge-tree` conflict-free with #361, #362, #363, and #364. Also tested against real ASan/UBSan `qubes-guid` 4.3.20 under `Xvfb` (`release4.3` cherry-picks cleanly with 379 tests passing).
- Live Qubes OS 4.3.2 `dom0` (`qubes-gui-daemon` 4.3.20): after seeding `data_type: 1` metadata and a 4,096-byte `.image`, `copy_to_global_clipboard()` truncated `.image` to 0 bytes, wrote `data_type: 0` with `0660` permissions and `.source` last in place, and rejected empty and >256,000-byte UTF-8 inputs.

<details><summary>Live Qubes OS 4.3.2 dom0 screenshot (oversized copy error dialog)</summary>

Live GTK3 error dialog in `qui-updater` `QubeUpdateDetails` on a >256 KB update log:
![after](https://raw.githubusercontent.com/faycalbaklouti/qubes-os-security-lab/c8159c401b72e67da7f9004c2c81331ae29424bc/evidence/screenshots/dlm-365-after.png)

</details>

Written with AI assistance.