# QubesOS/qubes-gui-daemon#197: decision

Decision: withdraw (close the PR with one short comment, push nothing). Written by Claude Opus 5.5 (writer while Fable 5.2 is unavailable, 15 Dec rule), 2026-12-15.

## Thread state

Open, one commit (aa2cd140 on `main` 4d8c2519), no review, no comment, no label (snapshot 2026-12-15T13:08:50Z). No linked issue. Title tag `[perf:low]`. The commit carries a `Co-authored-by: sisyphus-dev-ai` trailer. Patch author by the attribution record: Claude Opus 5.5.

## What the change does

`write_data()` calls `libvchan_buffer_space()` for every message dom0 sends and before every `poll()`. With the Xen backend that call always asks the qube's GUI agent to signal after its next read, so the agent wakes dom0's `qubes-guid` once more after reading a message. The PR flushes with a non-blocking `libvchan_write()` instead, so the signal is asked for only when data doesn't fit. Measured on bare metal: 3000 pointer moves gave about 3000 event-channel interrupts before and 0 after; 500 key presses gave 1060 before and 113 after in the second run. The PR body says "No CPU saving is claimed" and "No user-visible difference was seen".

## Why withdraw

- Nobody can notice it: no CPU, latency or power difference was measured or claimed. qubes-code-quality C3.4 and C0.4: no micro-optimisation and no gain users won't notice. marmarek on a shortcut in our qubes-core-admin#999: "This looks like excessive micro-optimization"; marmarta on a start-up gain under 1 s (qubes-desktop-linux-manager#364): "not worth it, thanks".
- Size and risk for that gain: 6 files, 525 insertions, 8 deletions; 423 lines are a new unit-test harness with a model of the vchan library (C4.3 allows at most 3 test lines per code line once tests exceed 60 lines, here about 8 to 1), a new `make check` target, a new backend define in `gui-daemon/Makefile`, and a behaviour change when the agent has closed the vchan (`write_data()` returns instead of `exit(0)`). Each of these is review work and risk in the code every qube's GUI goes through.
- C0.2: found by code analysis, not reported by users. The user's decision of 14 Dec stops non-security submissions; closing a PR is not a submission.
- Precedent: lane RESUBMIT-CODE-core-admin-w2a withdrew our qubes-core-admin#1007 ([perf:low], no user-visible gain) on the same grounds (queue item RESUBMIT-CODE-core-admin-w2a-1007-withdraw).

## Why not shrink

The smallest form (the `txrx-vchan.c` change and the define, no test harness) is still a change of the main send path for a gain nobody can see, and it keeps the behaviour change on a closed vchan. C3.4 rules it out the same way.

## Size

`git diff --shortstat origin/main`: head 6 files, 525 insertions, 8 deletions; withdrawal: no diff.
