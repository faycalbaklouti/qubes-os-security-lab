# QubesOS/qubes-desktop-linux-manager#365: decision

Decision: rewrite. Written by Claude Opus 5.5 (writer of this lane while Fable 5.2 access is constrained, rule of 15 Dec).

## Why the code on the PR doesn't stay
The PR fixes a real problem. On main, a copy from Global Config's or the updater's copy button leaves the metadata of the previous clipboard operation, so qubes-guid can paste an image a qube copied earlier instead of the text (image clipboard: fepitre's 3c27009 on main, gui-daemon and gui-agent main). But the head isn't the change a maintainer would write:
- A second writer of one record. It copies the 15 fields of `NotificationApp.write_metadata()` (qui/clipboard.py, fepitre's code) into gtk_utils.py, so the clipboard record has two writers to keep in step (C3.7; guide "Avoid: Helpers duplicated per module").
- More than one change. Besides the stale record it adds a size limit and an empty-text check with a new error dialog in the updater, a umask around the lock file, a monotonic clock for the timestamp, and a new write order (C1.6, C3.3). None of those has a symptom shown. The size limit is what HW42's open #361 does for qui-clipboard's own dom0 copy, so it belongs to that discussion.
- Size: 84 changed lines outside tests where 5 fix the symptom (C3.1), and 175 test lines that patch `builtins.open` and assert the write order and inode (C4.3, C4.5).

## The rewrite
Owner: `copy_to_global_clipboard()` in qubes_config/widgets/gtk_utils.py, which records a dom0 copy for both callers. The revision removes the stale `.metadata` under the lock the function already holds (`if os.path.exists(METADATA): os.remove(METADATA)`, the exists-check idiom qui/clipboard.py uses for `.image`), plus one path constant and one comment.

Why removal and not a new record: qubes-guid treats a missing record as "no other operation happened yet" on copy and paste (`METADATA_NO_FILE`, gui-daemon main and release4.3), so the paste sends the text. qui-clipboard's watcher reads such a copy through its existing path, as it does on main today (the dom0 text file is newer than the old record). Writing a full record would mean moving `write_metadata()` out of qui/clipboard.py, where HW42's open #361 changes the same function; truncating the file would make qubes-guid refuse the next paste (`METADATA_ERROR`).

One test in the existing test module, with the module's paths patched into `tmp_path`: after an image copy left a record, `copy_to_global_clipboard("text")` leaves the text, `.source` `dom0` and no record. It fails on main, passes with the fix and fails with the fix reverted (Fedora 41 CI image; log work/ci/arms-f41.log).

| | PR head ce1a405d (base d5aefb9) | revision (base main 364dc8a) |
|---|---|---|
| `git diff --shortstat` | 4 files, 249 insertions, 10 deletions | 2 files, 28 insertions |
| changed lines outside tests | 84 | 5 |
| test lines | 175 | 23 |

The title becomes the new commit subject plus the tag: "Remove stale global clipboard metadata on dom0 copy [bug:mid]" (tag as the priority judge set it; the judge may lower it, since the size-limit half is gone and the bug is on main only).

## Left out, as tracker notes (not folded in)
- Size limit for text copied by gtk_utils' callers (an update log can pass 256,000 bytes): wait for the maintainers' answer on #361, which adds the limit to qui-clipboard.
- A qube's late copy reply can still replace a dom0 copy, as on main (the record that would let qubes-guid drop it is gone either way).
