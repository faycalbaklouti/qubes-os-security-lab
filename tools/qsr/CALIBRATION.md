# Calibration: does the harness find a bug we know is there?

## Target

Split-GPG `v2.0.87` (commit `74121bc`), files `src/multiplex.c` and `src/multiplex.h`. Upstream fixed an out-of-bounds stack write in this code on 30 November 2026 (`9502b1c`, "Fix OOB write in process_in"). The reviewers got a copy of the tree without git history, so they could not read about the fix.

Run on 1 December 2026, 01:10 to 01:44 UTC: `bin/qsr-review qubes-app-linux-split-gpg --rev v2.0.87 --focus src/multiplex.c --focus src/multiplex.h --minutes 30`.

## Result

| Step | Claude lane (Claude Fable 5.2) | Gemini lane (Gemini 4 Carbon) |
|---|---|---|
| Found the bug at `src/multiplex.c:91` | Yes, 14 minutes | Yes, 22 minutes |
| Own proof | AddressSanitizer stack-buffer-overflow at `multiplex.c:91`; abort with `_FORTIFY_SOURCE=3`; no crash with level 2 | AddressSanitizer stack-buffer-overflow at `multiplex.c:91`; same fortify results |
| Placement | Outside the threat model, LOW | Inside the threat model, MEDIUM |
| Cross-check | Claude tried to disprove Gemini's finding: PARTLY, outside the threat model, LOW. It drove the real `gpg-server` binary, built four ways, with the header split 4+4, 1+7 and one byte at a time. Fedora-style builds abort; in the other builds the stray bytes land in an unused buffer and the stream only goes out of step. | Not needed: the Claude lane reported no finding inside the threat model. |

Final report ([`calibration/REPORT.md`](calibration/REPORT.md); the parsed answers are next to it): 0 findings accepted by both families. The bug is listed with the refuter's reasons, and the Claude lane's own entry is listed under "Reported outside the threat model".

## What this shows

- Both families found the known bug without being told where it was, and both proved it with a sanitizer run.
- They disagreed on whether it matters for Qubes users. The cross-check settled it the same way the project's second review pass did: a real defect outside the Qubes threat model (ledger row QSB04-OOB).
- No false finding was reported.

## What it does not show

- One known bug in two files is a small test. It does not measure how many bugs the harness misses in general.
- The second, trial run on `qubes-linux-utils` (`qrexec-lib/unpack.c`) has no planted bug; its report is a list of leads, not confirmed issues.
