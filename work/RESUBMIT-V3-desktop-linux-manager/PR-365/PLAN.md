# PR 365 plan: a dom0 text copy pastes an image copied earlier in a qube

Item RESUBMIT-V3-desktop-linux-manager-PR-365, QubesOS/qubes-desktop-linux-manager#365. Plan, code and commit messages by Claude Opus 5.5. The PR head's code was written by Gemini 4 Carbon (attribution record), so the code is written again in this lane.

## Problem
Global Config's "Copy system information to global clipboard" button and the updater's copy button call `copy_to_global_clipboard()` (`qubes_config/widgets/gtk_utils.py`). It writes the text, `.source` and `.xevent`, but keeps `qubes-clipboard.bin.metadata` of the previous operation. With the image clipboard on main (fepitre's 3c27009, gui-daemon and gui-agent main), qubes-guid decides from that record whether a paste sends text or an image (`clipboard_holds_image()` in gui-daemon `xside.c`). So after an image copy in a qube, the next paste sends that old image instead of the text. Released 4.3 copies only text. No user report.

## Owner note (C1.2)
1. Owner: `copy_to_global_clipboard()`, which records a dom0 copy for both callers.
2. Existing helpers: `qui/clipboard.py` `NotificationApp.write_metadata()` writes a full dom0 record; its `os.path.exists()` check before touching `.image` is the idiom reused here.
3. Siblings: qui-clipboard's `copy_dom0_clipboard()` and `clear_clipboard()` write a record; qubes-guid writes one per qube copy or paste and treats a missing file as "no other operation happened yet" (`METADATA_NO_FILE`) on copy and paste. qui-clipboard's watcher already synthesizes a record when the file is missing or older than the data.
4. Places this patch will change: `copy_to_global_clipboard()` and one path constant. Metadata writers: 1 on base, 1 on head (the PR head had 2).

## Options
A. Remove the stale record under the lock the function already holds: `if os.path.exists(METADATA): os.remove(METADATA)` (+5 lines with the constant and a comment). qubes-guid then pastes the text, as before the first clipboard operation. Truncating instead would be wrong: an empty record is `METADATA_ERROR`, and the paste is refused.
B. Write a dom0 text record: move `write_metadata()` out of `qui/clipboard.py` into `gtk_utils.py` and call it from both (about +35 -30). It also lets qubes-guid drop a late qube copy reply, but it touches the function HW42's open #361 changes, and it changes qui-clipboard's notification for large dom0 copies.
C. Keep the PR head: a copy of `write_metadata()`'s 15 fields (two writers of one record), plus a size limit with a new error dialog, an empty-text check, a umask on the lock file, a monotonic clock and a new write order, none with a symptom shown; 84 changed non-test lines and 175 test lines.

Recommendation: A. It is the smallest change in the owner, adds no second writer and leaves #361's code alone (marmarek on core-admin #999: "the amount of duplication"; guide, Avoid: "Helpers duplicated per module"). The size limit and the late-reply case go to tracker notes.

## Commits
1. `Remove stale global clipboard metadata on dom0 copy` (the repository's plain capitalized style; `gtk_utils` has no prefix in the log).
2. `Test that a dom0 copy leaves no clipboard metadata`: one test in `qubes_config/tests/test_gtk_utils.py`, module paths patched into `tmp_path`; fails without commit 1.
`git diff --shortstat` vs main: PR head 4 files +249 -10 (vs its base); revision 2 files +27.

## Proof
The production hunk is byte for byte the one in the RPM the earlier lane ran on bare-metal Qubes OS 4.3.2 on 15 Dec (v4.3.26 plus the hunk, sha256 of `gtk_utils.py` 7f4ef281). That run had gui-daemon from main in dom0 and gui-agent from main in two qubes: official 4.3.26 pasted the 400x300 image, the change pasted the text, official again pasted the image; regression: a qube text copy and paste afterwards, and a second dom0 copy after a text paste. It is published from this lane; no re-run.

## Text plan
Visible: the wrong paste, who hits it (main with the image clipboard; not 4.3), cause and fix in one sentence each, why removal and not a second record. Bold Testing fold with the three arms, the regression checks and untested scope (the updater's copy button, which calls the same function, was not pressed live; the size limit is not touched). One trace fold with the paste lines. Title: commit subject plus `[bug:mid]`. No reply: nobody reviewed the PR.

## Choice (after round 1)
B. The round-1 critic showed that A drops the record qubes-guid uses to discard a late copy reply from a qube (xside.c compares the reply with xevent_timestamp; a missing file means "no other operation happened yet"), so A weakens a guard main has. B keeps one writer, moved from qui-clipboard's NotificationApp.write_metadata() into gtk_utils.write_clipboard_metadata() (the guide's pattern from #353: a helper goes into the package's utils module and replaces local copies), and copy_to_global_clipboard() calls it. Commits: "Record dom0 text copies in the global clipboard metadata", then "Test the clipboard metadata of a dom0 text copy". New live run on bare-metal 4.3.2 with the gtk_utils part backported onto v4.3.26 (qui-clipboard 4.3.26 has its own inline writer); qui-clipboard's own callers checked for identical records in the CI image.
