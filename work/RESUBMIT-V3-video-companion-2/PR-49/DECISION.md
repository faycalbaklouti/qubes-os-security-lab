# DECISION: QubesOS/qubes-video-companion#49 (core3ext: handle malformed QubesDB parent and format data [bug:low])

Decision: rewrite. Kind `pr-revision`: two new commits replace the PR's only commit `8cc65e2`.

| | |
|---|---|
| Fix commit | `Ignore malformed webcam parent and format entries` (`core3ext/qvc/__init__.py`, +8 -20) |
| Test commit | `tests: list webcams with malformed QubesDB entries` (`tests/qvctests/integ.py`, +20) |
| New title | `Ignore malformed webcam parent and format entries [bug:low]` (the fix commit subject plus the tag) |

## Why rewrite

- DEEP-ATTRIB records that Gemini 4 Carbon wrote the PR's code, so the brief requires it to be written again. The earlier Claude rework (RESUBMIT-CODE-video-companion-w2, `dc1cc656`) has no readable transcript on aws2 and isn't reused as code.
- The PR head itself doesn't meet the code rules. It writes the format rejection twice: a new `except UnicodeDecodeError` branch with the same "Invalid format" warning as the existing `format_re` branch (C3.7). It leaves `_sanitize()` and `import string` with no user. It accepts a `pci` parent, which no sender writes. Its identifier pattern `[A-Za-z0-9_.-]{1,64}` lets through malformed USB names and names too long for the QubesDB path the USB extension builds from them.
- Its commit message says "Tested with unit tests (7 fail pre-fix, pass with fix). Not tested live on dom0." The repository has no unit tests, and the 12 Dec run was live.

## Owner and change

`WebcamDevice._get_parent_device()` owns the parent value and `WebcamDevice.formats` owns the format values. Both are untrusted QubesDB input from the backend qube.

- The parent is matched in full on the raw bytes with `parent_re = rb"\Ausb:[0-9]{1,2}-[0-9]{1,3}(\.[0-9]{1,3}){0,5}\Z"`, then decoded and split on its one colon. This is the file's own idiom (`attachment` with `connected_to_re`). The grammar mirrors the USB extension's `usb_device_re` in dotted form, bounded so the QubesDB path stays below 64 bytes (the longest match gives 45). A USB device has no parent, so the lookup can't loop.
- An invalid parent returns `None`, as an empty one already does. No new warning: `parent_device` repeats the lookup while it is `None`, and the 12 Dec run of the PR head logged the warning three times per listing.
- Formats are decoded with `errors="replace"`, so the existing `format_re` check and its warning reject a non-ASCII value, and the valid formats next to it stay listed.
- `_sanitize()` and `import string` are deleted because nothing uses them after the full match.

## Test

The repository's integration tests (`tests/qvctests/integ.py`, run in openQA through `qubes.tests.extra.for_template`) have a fixture that fits: `TC_00_QVCTest` starts a source qube, and `wait_for_webcam()` lists its webcams in-process. `test_023_webcam_malformed_qubesdb` writes a self-referencing parent, a colon-less parent and a non-ASCII format next to a valid one, then checks that both webcams are listed as plain "Camera" and that only the valid format stays. It needs the fix, so it comes in its own commit after the fix (C4.7). Council round 1 asked for this and for the existing suite on both revisions.

## Size

`git diff --shortstat origin/main`: PR head `1 file changed, 15 insertions(+), 5 deletions(-)`; this branch, fix commit `1 file changed, 8 insertions(+), 20 deletions(-)`, test commit `1 file changed, 20 insertions(+)`. Added non-test lines go from 15 to 8.

## Kind and priority

`[bug:low]`, unchanged and matching QubesOS/qubes-issues#11381 (`P: minor`). A qube that offers webcams can stop dom0 from listing its webcams, and an attach that reads the formats fails too. That is denial of service, which Qubes OS doesn't count as a security issue, and qubesd keeps running.

## Not done

- The PR keeps its branch `fix/core3ext-qdb-hardening` and base `main`.
- No physical webcam: the backend values are written with `qubesdb-write`, as the udev handler would, and the normal path is covered by `test_021`/`test_022` with the `vivid` virtual webcam where it loads.

Written by Claude Opus 5.5 (the writer gate's choice while Fable 5.2 is constrained).
