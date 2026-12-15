# Tracker notes from RESUBMIT-CODE-desktop-linux-manager-w2

Things noticed while revising QubesOS/qubes-desktop-linux-manager#365 and #368 that are not part of either revision. None is a security issue. None has a user report, so none becomes a submission while non-security submissions are stopped (user decision, 14 Dec). Written by Claude Opus 5.5.

## 1. Global Config's and the updater's copy buttons have no size limit
- What happens: `copy_to_global_clipboard()` (qubes_config/widgets/gtk_utils.py) writes text of any size. An update log can be larger than the 256,000-byte limit of the clipboard protocol on main. qubes-guid then sends the whole file on paste (it reads `qubes-clipboard.bin` without a size check; the qube's agent decides what to do with it).
- Related: HW42's open QubesOS/qubes-desktop-linux-manager#361 adds limits to qui-clipboard's own dom0 copy (`copy_dom0_clipboard()`), with notifications. The first head of #365 had added a separate limit and error dialog for gtk_utils; that was removed in the revision because it is a second change.
- What to do: wait for the maintainers' answer on #361. If they want the same limit for gtk_utils' callers, it belongs in `copy_to_global_clipboard()` with the constant shared with qui/clipboard.py.
- Not tested live in the revision; the PR's first head had a live check of an oversized copy (12 Dec).

## 2. A qube's late copy reply can replace a dom0 copy
- What happens: on main, qubes-guid drops a qube's clipboard reply that arrives after another clipboard operation by comparing the reply's request time with `xevent_timestamp` in `.metadata`. A dom0 copy from gtk_utils writes no record (and, with #365's revision, removes the old one), so a reply that was already on its way still lands after it. It needs the user to press the copy shortcut in a qube and then, within the reply time, a dom0 copy button.
- Same on main before and after the revision; not observed in a test.

## 3. qui-clipboard reports "size exceeded" for a large copy from Global Config or the updater
- What happens: for a copy that writes no metadata (gtk_utils' copy buttons, on main and with #365's revision alike), qui-clipboard's watcher builds the record from the file sizes and assumes the old 65,000-byte limit (`oversized_request = sent_size >= 65000` in `EventHandler.process_IN_CLOSE_WRITE()`). Copying an update log of 65,000 bytes or more from the updater then shows "Global clipboard size exceeded" although the text is in the clipboard.
- Not observed in a test; read from the code on main 364dc8a. Unchanged by #365's revision.

## 4. Clipboard path constants are defined twice
- `DATA`, `FROM`, `XEVENT`, `APPVIEWER_LOCK` (and, with #365's revision, `METADATA`) are defined in both qubes_config/widgets/gtk_utils.py and qui/clipboard.py, and `appviewer_lock()` exists in both. qui/clipboard.py could import them from gtk_utils, as other qui modules import from it. A cleanup, not a bug; only for a maintainer who wants it.
