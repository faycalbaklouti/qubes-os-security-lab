# PR 365 plan: a dom0 text copy keeps the record of an earlier image copy

Item RESUBMIT-dlm-365, QubesOS/qubes-desktop-linux-manager#365. Plan and code by Claude Opus 5.5.

## Problem
Global Config's "Copy system information to global clipboard" button and the updater's copy button call `copy_to_global_clipboard()` in `qubes_config/widgets/gtk_utils.py`. It writes the text, `.source` and `.xevent`, but leaves `qubes-clipboard.bin.metadata` from the previous clipboard operation. With the image clipboard on main (fepitre's 3c27009 here, qubes-issues#9833, with gui-daemon and gui-agent main), qubes-guid decides from that record whether a paste sends text or an image (`clipboard_holds_image()` in gui-daemon `xside.c`). So after an image copy from a qube, the next paste sends that old image, checked against the policy for source dom0, instead of the text. Released 4.3 copies text only, so this is a bug on main before release. No user report exists.

## Owner note (C1.2)
1. Owner: `copy_to_global_clipboard()`, which records a dom0 copy for Global Config and the updater. The stale state is `.metadata`, which qubes-guid reads on every copy and paste.
2. Existing helpers: in `qui/clipboard.py`, `NotificationApp.write_metadata()` and the text branch of `copy_dom0_clipboard()` write a full dom0 record and empty `.image`. Nothing under `qubes_config` writes or removes the record.
3. Siblings: qui-clipboard's `copy_dom0_clipboard()` and `clear_clipboard()` write a record; qubes-guid writes one for each qube copy and paste.
4. Places this patch will change: `copy_to_global_clipboard()` plus one path constant in `gtk_utils.py`, and one test in `qubes_config/tests/test_gtk_utils.py`.

## Options
A. Remove the stale record. In `copy_to_global_clipboard()`, under the lock it already holds: `if os.path.exists(METADATA): os.remove(METADATA)`, which is the exists-check idiom `qui/clipboard.py` uses for `.image` (+5 lines with the constant and a comment). qubes-guid treats a missing record as "no other operation happened yet" on copy and paste (`METADATA_NO_FILE`, same on release4.3) and then pastes text. qui-clipboard's watcher already handles a missing record (its protocol 1.7 path), the way it reads this copy today. Truncating the file would be wrong. qubes-guid reads an empty record as an error (`METADATA_ERROR`), so it refuses the paste and drops the next qube copy, and qui-clipboard skips its notification on the JSON error.
B. Write a dom0 text record like qui-clipboard does. Move `write_metadata()` out of `NotificationApp` into `gtk_utils.py` with the paths and the text data type it needs, and call it from both modules. Empty `.image` in `copy_to_global_clipboard()`. About +35 -30 lines, and it touches `qui/clipboard.py`, where HW42's open #361 changes the same function. It also adds a timestamp that lets qubes-guid drop a qube's copy reply that arrives after the dom0 copy. And it changes qui-clipboard's notification for dom0 copies of 65,000 bytes or more.
C. Keep the current head. Rejected: it copies `write_metadata()`'s 15 fields into `gtk_utils.py` (two writers of one record). It also adds five more changes: a size limit and an empty-text check with a new error dialog in the updater, a umask on the lock file, a monotonic clock instead of the event time, and a new write order. That's 175 test lines for 74.

## Left out, and where it goes
- Size limit for dom0 copies: HW42's #361 adds it to qui-clipboard. Whether `gtk_utils` needs the same check is a separate change (tracker note), not this bug.
- umask, clock, write order, empty text: no symptom shown. Dropped.

## Maintainers' preference (evidence)
- marmarek on our #362: "this literally has a one-line fix". On our core-admin #999: "the amount of duplication". The repository guide's Avoid list has "Helpers duplicated per module".
- fepitre's own dom0 copy writes a record (3c27009), which argues for B. A writes none, but it leaves a state that qubes-guid and qui-clipboard already handle.
- B moves code in the function HW42's open #361 changes, which costs a maintainer a rebase.

Recommendation: A. It's the smallest change that fixes the symptom, touches one function, adds no second writer and doesn't touch #361's code.

## Test (C4)
One test in `qubes_config/tests/test_gtk_utils.py`. A `.metadata` from an image copy in a qube exists. Run `copy_to_global_clipboard("text")` with the module's paths patched into `tmp_path`, then check: the text is in `.bin`, `.source` says `dom0`, and no `.metadata` is left. It must fail on main, pass with the fix, and fail again with the fix reverted.

## Proof (C4.4)
Bare-metal Qubes OS 4.3.2, as the PR claims now. Stock 4.3.26-1 should paste the old image; 4.3.26 plus this commit, built as an RPM, should paste the text; stock again should paste the image again. gui-daemon and gui-agent from main, as in the first run. Regression: a Global Config copy with no earlier image, the qui-clipboard notification, and a qube text copy and paste afterwards.
