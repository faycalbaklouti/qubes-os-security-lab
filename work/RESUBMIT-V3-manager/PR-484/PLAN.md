# PLAN: QubesOS/qubes-manager#484 (rewrite of the code, new text)

Problem. After a qube copies an image to the global clipboard, Log Viewer's "Copy to global clipboard" rewrites only
qubes-clipboard.bin and .source. qubes-guid from main (image clipboard, protocol 1.9) still finds the old .metadata with
data_type 1, so the next paste into a qube sends that image instead of the log text. Log Viewer can also copy up to 1 MiB,
and QubesOS/qubes-gui-agent-linux#278 (Simon Gaiser, open) makes a qube's GUI agent exit above 256000 bytes.

Maintainer (marmarta, 10 Dec, MAINTAINER-THREAD.md): "we forgot this when adding support for images"; no ctypes; "the
cleanest and least over-engineered solution"; "please do write as a person".

Why the code is written again. The head (4d4202a4, +286/-24) started as a Gemini 4 Carbon commit (RESUBMIT-ATTRIB), and
no transcript exists for the 10 Dec revision or for the 15 Dec draft of RESUBMIT-CODE-manager. It also does far more than
the two problems: two helpers with one caller each, umask 0007, empty-text refusal, lock file 0660, an error-message state
machine, .xevent, 193 test lines.

## Options

A. Keep the head's behaviour, retyped. Rejected: everything listed above is beyond both problems (C3.2, C3.3), and the
   maintainer asked for the least over-engineered fix.
B. (chosen) Do what qui-clipboard's own dom0 text copy does (fepitre, desktop-linux-manager 3c27009): empty .image if it
   exists and write .metadata for a dom0 text copy, plus the size check in the shape of Simon Gaiser's
   desktop-linux-manager#361 (encode once, refuse above MAX_CLIPBOARD_BUFFER_SIZE, write the bytes). The record is one
   module constant in qubes-guid's layout (16 keys, the same order as save_clipboard_metadata() in xside.c), so there is
   no helper with one caller. xevent_timestamp is time.monotonic() in ms, masked to 32 bits: Xorg's GetTimeInMillis()
   uses CLOCK_MONOTONIC, and qubes-guid compares this time with every later copy and paste. No .xevent (nothing reads it
   on main or release4.3; qubes-manager never wrote it), no umask, no change to the error paths.
C. Delete .metadata. Rejected: qubes-guid would lose the time it uses to drop a late reply to an older Ctrl+Shift+C, and
   qui-clipboard would fall back to its legacy path (warns at 65,000 bytes).
D. Fix the reader in qubes-gui-daemon (ignore metadata older than .source). Covers every writer but is another
   repository and a new PR; tracker note.

Size limit in this PR or not: kept, as its own commit. The PR title already names it, the maintainer saw it, and dropping
it would leave Log Viewer the only dom0 writer without the limit once #278 and #361 land.

## Commits (tests in their own commit)

1. clipboard: refuse copies over 256000 bytes (fix, passes the existing suite)
2. clipboard: update the metadata on a copy from dom0 (fix, passes the existing suite)
3. tests: cover copying text to the global clipboard (new test_clipboard.py, 2 tests, plus its line in
   rpm_spec/qmgr.spec.in and debian/install, inserted in order so it doesn't clash with open #451)

Diff against main: 4 files, +127/-3 (head: +286/-24); clipboard.py +45/-3, 22 of those lines are the record.

## Text

Visible: what breaks (the old image is pasted after a Log Viewer copy, only with the image clipboard from main), the
cause in one sentence, what the change does, why qui-clipboard's way. Testing fold: 3-5 sentences, decisive lines only,
proof link. Trailer: the one-sentence disclosure. A short reply to marmarta: the code was rewritten to do only what
qui-clipboard does, without ctypes (she asked for the least over-engineered solution).

## Maintainers' preference, with evidence

- qui-clipboard's text copy is the maintainers' own writer for this file set (3c27009 by fepitre).
- #361 is Simon Gaiser's shape for the size check; #278 is why it is needed.
- Repository guide: no helper with one caller, no ctypes (#484), no black, both package lists name every test file (#400).

## Proof

CI jobs (pylint, make ui res + run-tests.sh, screenshots) on main and each commit; three arms for the tests; live on
bare-metal Qubes OS 4.3.2: official qubes-manager-4.3.25-1, release4.3 plus the three commits, official again, with
qubes-gui-daemon and qubes-gui-agent from main for the image clipboard; plus a qube text copy after the dom0 copy and a
300 KB log copy (warning).

## Decision

Option B, as revised in rounds 1-3: three commits (size limit, metadata with .source written last and an empty copy recorded as cleared, tests). Final tree 88d84766; shape round 3: ship.
