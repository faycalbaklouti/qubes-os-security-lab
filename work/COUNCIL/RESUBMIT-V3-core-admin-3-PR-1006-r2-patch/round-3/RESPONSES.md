# Responses, patch round r2 (round 3), QubesOS/qubes-core-admin#1006

Author: Claude Opus 5.5, lane RESUBMIT-V3-core-admin-3, 16 Dec 2026. Tree 8bfe8b2ba2beb3809550e531f1adc7306977870a (commits 80e22790, 43a97eab). Critic: GPT 6.3 Astra.

The orchestrator's decision of 10:43Z says this was the last try: if round 3 or the shape round blocks, don't revise again, withdraw #1006 and record the open cases in a tracker note. Round 3 blocks on one new point, so the code is not changed, no shape round runs, and #1006 is queued as `pr-withdraw` (item RESUBMIT-V3-core-admin-3-PR-1006-withdraw).

## Blocking

1. A timeout target above an unchanged maxmem is never corrected. **Accepted, reproduced in this lane.** Same fixture as the critic's (two qubes holding 2000 MiB, using 1900 and 100 MiB, maxmem 3000 and 2000 MiB, 100 MiB free; the donor never shrinks; 1100 MiB free from the fifth sleep, 1300 MiB after the first balance), mocked Xen and clock in the CI container, record `PR-1006/r2c/repro-round3.txt`:

   | balance at | main fb2b66d8 | this tree |
   |---|---|---|
   | 1000 s | 3041.476 MiB, 2 target writes | 3041.476 MiB, 2 target writes |
   | 1010 s | 3041.476 MiB, 0 writes | 3041.476 MiB, 0 writes |
   | 1020 s | 3000.000 MiB, 1 write | 3041.476 MiB, 0 writes |

   The overshoot itself is main's (the timeout branch hands the qube all free memory above the reserve, without the computed target or maxmem as a bound). Main repairs it on a later balance because it counts Xen's free memory in the significance sum; this tree counts only target changes when memory is plentiful, and the recorded maximum matches, so the repair never happens. The critic's fix (`min(mem, ...)` in the timeout branch) would also change main's timeout behaviour, which is a separate change. Not done because of the decision; recorded as an open case in the tracker note.

## Non-blocking

All left as they are because nothing more is revised; each is listed in the tracker note where it bears on a future design (the new-domain check's own test, a worker that can't stay waiting after a failed assertion, the reasons for 5 s and 300 MiB in the commit message, the two commit-message wordings).

`git diff --shortstat fb2b66d8`: round 2 input c53cff10 +295 -21; this tree 8bfe8b2b +368 -25 (the two fixes of round 2 and their tests). Nothing is pushed.
