# PR 484: rewrite the code, split it into three commits, new text

QubesOS/qubes-manager#484 "clipboard: enforce size limit and update metadata on dom0 copy [bug:mid]". PR head 4d4202a4
(tree 5b32d868), base main 55a87fe7. Decided by Claude Opus 5.5 (writer gate; Fable 5.2 unavailable), 16 Dec 2026.

## State of the PR

marmarta, 10 Dec 12:31 UTC (MAINTAINER-THREAD.md): "we forgot this when adding support for images"; no ctypes; "the
cleanest and least over-engineered solution"; "please do write as a person". The ctypes removal was answered the same day.
Nothing from a maintainer since (GitHub snapshot of 16 Dec 05:11 UTC). A short reply goes with this revision because it
answers her request for the least over-engineered fix.

## Why the code is written again

- Provenance: the PR's original commit was written by Gemini 4 Carbon (RESUBMIT-ATTRIB/DEEP-ATTRIB), its 10 Dec revision
  and the 15 Dec draft of lane RESUBMIT-CODE-manager have no transcript on aws2. No line of them is reused; every line of
  the new commits was written in this session (transcript /srv/lanes/RESUBMIT-V3-manager/out.jsonl).
- Shape: the head did far more than the two problems (two helpers with one caller, umask 0007, empty-text refusal, lock
  file 0660, an error-message state machine, .xevent, 193 test lines), against the maintainer's request.

## Owner note (C1.2)

1. Owner: copy_text_to_qubes_clipboard() in qubesmanager/clipboard.py, qubes-manager's only writer of the global
   clipboard (Log Viewer's button and do_dom0_copy()). The .metadata file belongs to qubes-guid, which writes it after
   every copy and paste and reads the clipboard type from it.
2. Existing code that does part of it: the function's own lock and error paths (kept as they are); qui-clipboard's dom0
   text copy in desktop-linux-manager (fepitre, 3c27009) writes the same record and empties .image, but it is GTK code in
   another package, so it can't be imported here. Simon Gaiser's desktop-linux-manager#361 gives the size-check shape.
3. Siblings: gtk_utils.copy_to_global_clipboard() in desktop-linux-manager has the same gap (our desktop-linux-manager#365,
   not this PR). qubes-guid's reader ignores no stale metadata; fixing the reader would cover every writer but is another
   repository (tracker note).
4. Places changed: copy_text_to_qubes_clipboard() (encode once, refuse above the limit, empty .image, write .metadata,
   write .source last), four module constants, one new test file, its line in debian/install and rpm_spec/qmgr.spec.in.

## Duplication counts (C3.7)

- `QMessageBox.warning(None, translate("Clipboard", "Warning!"), ...)` block: 4 places on base (the access, lock and write
  errors, and get_qubes_clipboard_formatted_size()), 5 on head. The new size warning follows the file's own pattern;
  folding all five into a helper would change unrelated code (C3.3), so it isn't done.
- Writes of the clipboard files: .bin 1 and .source 1 on base and head; .metadata 0 -> 1; .image truncation 0 -> 1.
- The metadata layout: one constant here, as in qubes-guid's save_clipboard_metadata() and qui-clipboard's
  write_metadata(); a third copy of the protocol layout is the trade-off of a writer in this package.
- style-check shape: prod-copy at clipboard.py 44-48/53-56 matches the repeated `"key":0,` lines of the record (different
  keys); prod-copy 69-73 and same-stmt at line 71 are the warning block above.

## Size (C3.1, C6.4)

`git diff --shortstat origin/main`: before 4 files, +286/-24 (4d4202a4); after 4 files, +141/-3 (052a34f). Non-test code:
clipboard.py +46/-3, of which 22 lines are the record (one line per key, the layout qubes-guid writes) and about 20 the
logic; 2 packaging lines. Tests: 93 lines (16 of them the license header).

## Commits (C4.7)

a19cb56 "clipboard: refuse copies over 256000 bytes", 7055b0e "clipboard: update the metadata on a copy from dom0",
052a34f "tests: cover copying text to the global clipboard". CI on each: pylint 10.00/10; 422, 422, 427 passed, 1 skipped;
screenshot job passed. Arms: the new tests on main with only the two path constants added: 4 failed, 1 passed; with the
change reverted: 4 failed, 1 passed (the 256000-byte copy passes on main too).

## Review triage (C3.8)

Plan round 1: .source written last (fixed in the owner); permissions checked live, no umask (rejected with evidence);
base arm (documented adjustment); live comparison isolated (payload diff, GUI packages fixed per arm). Patch round 2:
empty copy recorded as cleared (fixed in the owner, 1 line), base arm with assertion results. Shape round 3: ship;
one commit-message wording note applied. Growth across rounds: +2 then +12 lines (test assertions, the empty-copy test,
one production line), each from an accepted point.

## Proof

Live on bare-metal Qubes OS 4.3.2 (perf2bm, KSM off), run 3 on the final clipboard.py: official 4.3.25-1 pastes the old
image, the change pastes the log text, official again pastes the image; normal use and the refusal checked; stock packages
restored, rpm -V clean, qubes removed. proof-for-publish/QubesOS__qubes-manager__484-v3/.
