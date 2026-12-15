# Evidence for PR-484 (code as read on 15 Dec 2026)

## qubes-manager main 55a87fe7ae5d

`qubesmanager/clipboard.py`: `copy_text_to_qubes_clipboard(text)` opens `/var/run/qubes/appviewer.lock`
(0o0666), `flock`s it, writes `qubes-clipboard.bin` (text mode, utf-8) and `.source` ("dom0"), unlocks.
Nothing else. Its only caller is `LogDialog.copy_to_clipboard_triggered()` (button "Copy to global clipboard",
`ui/logdlg.ui:59`), which passes the selection or the whole displayed log; `set_current_log()` reads up to
`LOG_DISPLAY_SIZE = 1024*1024` bytes of the file. No test covers `clipboard.py` (coverage 27% on main).

## qubes-gui-daemon main 4d8c2519 (`gui-daemon/xside.c`)

- Paste key (1836-1867): takes the lock; `get_clipboard_xevent_timestamp()` returns `METADATA_NO_FILE`
  ("no other operation happened yet"), `METADATA_ERROR` (paste dropped) or the file's `xevent_timestamp`;
  `if (clipboard_file_xevent_time - (uint32_t)ev->time < (1U<<31))` drops the paste ("some other clipboard
  operation happened in the meantime"). Then `clipboard_holds_image()` (1117-1129): true when the metadata
  parses, `data_type == 1` and `cleared == 0`; the image path sends `.image`.
- Copy reply from a qube (1397-1414): the same check against the time of that qube's Ctrl+Shift+C drops a
  reply that arrives after a newer operation. On success it truncates `.image`, writes `.bin`, `.source`,
  `.xevent` and `.metadata` (`save_clipboard_metadata()`, 863-895: one `"key":value` per line, braces on
  their own lines, 16 keys).
- `evaluate_clipboard_policy()` (1729-1752): the source qube comes from `.source`; only `+text`/`+image`
  comes from the metadata. With a stale image metadata and `.source` = dom0, the old image is pasted
  under dom0's `+image` policy.
- The lock is a blocking `flock(LOCK_EX)` (3911-3922).
- release4.3 0542143e has the same `METADATA_NO_FILE` handling (d8f9bba) and no image support.

## qubes-desktop-linux-manager main 364dc8a9 (`qui/clipboard.py`)

- `copy_dom0_clipboard()` text branch (fepitre, 3c27009): writes `.bin`, truncates `.image` if it exists,
  writes `.source`, `.xevent` (`Gtk.get_current_event_time()`) and calls `write_metadata(successful=1,
  copy_action=1, cleared=0, sent_size=..., data_type=0, image_width=0, image_height=0)`; `write_metadata()`
  writes the 16 keys in qubes-guid's layout with `protocol_version_*` 0x00010009 and `buffer_size` 256000.
- Reader `process_IN_CLOSE_WRITE()` (watch on `.source` only): parses `.metadata` only when
  `getmtime(METADATA) >= ` the data file's mtime; otherwise it synthesizes legacy metadata from `.source` with
  `oversized_request = sent_size >= 65000` and shows "Global clipboard size exceeded" for such a copy.
  release4.3 has the same guard (`getmtime(METADATA) >= getmtime(DATA)`).
- `gtk_utils.copy_to_global_clipboard()` (Global Config, updater) writes `.bin`, `.source`, `.xevent` only.
- Open PR #361 (Simon Gaiser, "clipboard: Enforce size limits for copies from dom0"): `text_enc =
  text.encode("utf-8")`, refuse `len(text_enc) > MAX_CLIPBOARD_BUFFER_SIZE` (256000) with a notification,
  write `text_enc` in binary mode.

## qubes-gui-agent-linux

main 2ff799ab: `handle_clipboard_data()` mallocs and reads any length. Open PR #278 (Simon Gaiser, "Exit on
MSG_CLIPBOARD_DATA with invalid size"): "the remote guid should never send a too big size".

## X server time

xserver `os/utils.c` `GetTimeInMillis()`: CLOCK_MONOTONIC_COARSE when `clock_getres()` is at most 1 ms, else
CLOCK_MONOTONIC, in milliseconds, as CARD32. dom0 kernel 6.18.64-1.qubes.fc41 has CONFIG_HZ=1000.
Python's `time.monotonic()` reads CLOCK_MONOTONIC. The 12 Dec live log of #484 shows a qube copy stamped
180925571 by qubes-guid and the PR's dom0 copy stamped 180945189 by `time.monotonic()` about 20 s later.
