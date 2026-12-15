# DECISION: QubesOS/qubes-video-companion#49 (core3ext: handle malformed QubesDB parent and format data [bug:low])

Decision: rewrite. The new commit is `dc1cc656b56a060dd65e110d7cd29062cf64df33` on `main` `b9a06e94`, tree `0e9e7fc0396d7c30a902489879415cfc2ab601c4`, subject "Ignore malformed webcam parent and format entries".

State read on 15 Dec: PR head `8cc65e2e`, base `main` `b9a06e94` (current), one commit, no review, no comment. QubesOS/qubes-issues#11381 has labels only (`P: minor`, `needs diagnosis`, `pr submitted`), with no maintainer comment. No reply is owed.

## Owner

`WebcamDevice._get_parent_device()` owns the parent value (`/webcam-devices/<port>/parent`), and the `WebcamDevice.formats` property owns the format values. Both read QubesDB entries the backend qube writes, so they are untrusted input.

## What was wrong with the PR head

- It wrote the format warning branch twice: a new `except UnicodeDecodeError: log.warning("Invalid format"); continue` next to the existing `if not format_re.match(...): log.warning("Invalid format"); continue` (qubes-code-quality C3.7).
- It left `_sanitize()` and `import string` with no user (dead code).
- It added `pci` as a parent class, which no sender writes, and a new warning text.
- Its identifier pattern `[A-Za-z0-9_.-]{1,64}` lets through values that the USB extension then turns into a QubesDB path of up to 83 bytes. The QubesDB client refuses paths of 64 bytes or more (`QDB_MAX_PATH`, `verify_path()`), and the Python binding then raises `qubesdb.Error` unless errno happens to be `ENOENT`. This comes from reading the code; the old head wasn't run with such a value.

## What the rewrite does

- The parent is matched in full on the raw bytes, `rb"\Ausb:[0-9]{1,2}-[0-9.]{1,15}\Z"`, then decoded. This is the file's own pattern for identifiers (`attachment` with `connected_to_re`). The bounds are the kernel's USB names, `"%d-%s"` from the bus number (below `USB_MAXBUS`, 64) and `char devpath[16]`, so the USB path stays at most 37 bytes. It accepts only USB parents, which is all `scripts/udev-handler` writes. A USB device has no parent, so the lookup can't loop.
- An invalid parent returns `None` silently, as an empty one already did. No new log text.
- The format decode uses `errors="replace"`, so the existing `format_re` check and its warning reject a non-ASCII value. There is no second handler, and the valid values next to it stay listed.
- `_sanitize()` and `import string` are deleted, because nothing uses them after the parent is matched in full.

## Size

`git diff --shortstat origin/main`: PR head `1 file changed, 15 insertions(+), 5 deletions(-)`; revision `1 file changed, 8 insertions(+), 20 deletions(-)`. Added lines go from 15 to 8, and the file is 12 lines shorter than on `main`.

## Council

Round 1 (plan): GPT 6.3 Astra blocked plan B and asked for full validation of the identifier, which the QubesDB finding confirmed. It asked for a regression test in `tests/qvctests` (rejected: SystemTestCase classes that start their own qubesd and need QVC in the template, so they can't run here; every `tests/` commit is marmarek's). It also asked for mixed-format and control cases in the live test (accepted). Both Gemini critics timed out. Later rounds are recorded in COUNCIL/RESUBMIT-CODE-video-companion-w2-49.

## Not done, and why

- No integration test, for the reason above. The live run on Qubes OS 4.3.2 covers each case alone, in three arms.
- Kind and priority stay `[bug:low]`. A qube that offers webcams can make webcam listing in dom0 fail, which is denial of service only. Qubes OS doesn't classify that as security, and qubesd stays up.

Written by Claude Opus 5.5 (the writer gate's choice while Fable 5.2 is constrained).
