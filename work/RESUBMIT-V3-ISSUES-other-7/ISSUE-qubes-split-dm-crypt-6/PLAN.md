# PLAN: rustybird/qubes-split-dm-crypt#6 rework (issue-edit, title kept)

## Problem
When `qvm-block-split attach` fails at the unlock (wrong key file), the device and header disposables keep running: the header disposable still holds the LUKS header and the key file copy in /run/split-dm-crypt/, and the encrypted device stays attached read-write to the device disposable. `qvm-block-split detach` then fails with "could not find dm device", so the user has to kill both disposables by hand. The current body is correct but long: environment details and a duplicate observed block sit in visible text, and the full trace fold repeats the working-case run.

## Facts that stay
- Live run on Qubes OS 4.3.2, main at cd18d42 (unchanged on 16 Dec), proof page with raw log at tracker 714d2dbd.
- Cause: header_disp() kills HEADER_DISP only after "$@" returns and set -e exits first; double_detach() exits at find_dm_dev before qvm-block detach and qvm-kill (permalinks, lines 111-118 and 210-238).
- README calls the header DisposableVM "(short-lived)" (README line 16).
- Only the wrong key file case ran; mistyped passphrase and Ctrl-C not tried.
- No patch from us (non-security; we suggest the shape in one sentence and leave the structure to the maintainer).

## Options
A. Short report in the repo's style (issue #5 by a user: symptom, cause commit, workaround in a few lines): what happens and what stays behind; three commands to reproduce; the decisive observed lines in one code block; cause pointer with two permalinks and a one-sentence fix idea; workaround (qvm-kill the two dm-*-disp* qubes); tested scope and proof link in one sentence; no fold (the observed block already is the decisive trace).
   + everything a maintainer needs in one screen; - the observed block is visible rather than folded.
B. As A, but the observed lines in a fold and only a one-line Actual in the visible text.
   + shorter visible text; - the trace is the clearest statement of the bug, and the reader then has to open a fold to see it.
C. Keep the current body, only trim the environment sentence.
   + least change; - keeps the duplicated full-trace fold and the package-version sentence that don't help the maintainer.

## Maintainers' preference (evidence)
rustybird answers tersely ("Done, it's ISC now.", #3); the user-written #5 is a few lines with the cause and a workaround. No templates in this repository. Option A matches; the README's own wording lets the reader see why leftover header disposables matter without a security claim (bug:low, no grounds paragraph).

## Choice
Option A. Title unchanged.

## Decision after council round 1
Option B. Prose outcome visible, one fold with the decisive commands and output (attach failure, running disposables, header files, read-write attachment, failed detach, still running after). Wanted behaviour instead of a prescribed fix. Workaround names the two disposables from the attach output. Untested cases in the critic's wording. Evidence: #5 (short report with cause and workaround, answered and closed by the maintainer); #3 dropped. AI sentence last.
