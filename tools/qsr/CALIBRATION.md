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

Final report ([`calibration/REPORT.md`](calibration/REPORT.md); the parsed answers are next to it): 0 findings accepted by both families. Gemini's finding is listed with the Claude refuter's reasons; in that saved report, Claude's own out-of-threat-model entry appears in its summary under "What each lane said" (`report.py` was updated afterward so later reports also list out-of-threat-model entries in their own section).

## What this shows

- Both families found the known bug without being told where it was, and both proved it with a sanitizer run.
- They disagreed on whether it matters for Qubes users. The cross-check settled it the same way the project's second review pass did: a real defect outside the Qubes threat model (ledger row QSB04-OOB).
- No false finding was reported.

## Trial run on a Qubes boundary target

Target: `qubes-linux-utils` `origin/main` (`a760ba7cd959`), files `qrexec-lib/unpack.c`, `qrexec-lib/ioall.c` and `qrexec-lib/libqubes-rpc-filecopy.h` (the file-copy receiver library that parses streams sent by another qube).

- **First run (1 December 2026, 01:44 to 02:13 UTC, before the retry change):** Claude Fable 5.2 completed cleanly in 16 minutes after building with `-fsanitize=address,undefined` and testing 17 traversal/symlink/limit cases plus 6,000 randomized streams. It reported 0 defects inside the Qubes threat model and 2 confirmed LOW bugs outside the threat model (`unpack.c:273` path memory leak on newly created directories; `unpack.c:264` negative error code for invalid directory names) — both match fixes already in [`patches/qubes-linux-utils.patch`](../../patches/qubes-linux-utils.patch). Gemini 4 Carbon failed after 25 minutes when its streamed reply was cut off (`Incomplete JSON segment at the end`), so this run did not get a second-lane cross-check.
- **Second run (1 December 2026, 12:06 to 12:29 UTC, with the 1-retry logic and updated report format):** the SSH tunnel to the local model gateway dropped mid-run (`ECONNRESET` on Claude, `SocketError: other side closed` / `fetch failed` on Gemini). Both lanes retried once, failed, preserved all four `.attemptN.raw.txt` files, and `REPORT.md` marked both lanes as failed rather than clean.
- **Status:** no new Qubes security vulnerability was demonstrated in this trial. Because Gemini did not complete this target, a full two-lane review of `unpack.c` requires running again with an uninterrupted gateway tunnel.

## What this does not show

- One known bug in two files is a small calibration. It does not measure how many bugs the harness misses in general.
- Any finding a harness run produces is a lead to verify independently, not a confirmed vulnerability, until demonstrated end to end.
