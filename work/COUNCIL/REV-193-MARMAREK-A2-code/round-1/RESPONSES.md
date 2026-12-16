# REV-193-MARMAREK-A2-code round 1 (shape, QubesOS/qubes-gui-daemon): responses

Author of the code: Claude Opus 5.5 (anthropic/claude-opus-5-5), lane REV-193-MARMAREK-A2, session 01a27cc4 on aws2, written again on 2026-12-16 from 02:53Z (DECISION.md). Critic: GPT 6.3 Astra. RESULT: clean, 0 blocking points, verdict `ship`.

Answers written on 2026-12-16 about 07:20Z by Claude Opus 5.5 (session 01a27db7) after the pre-judge noted that this folder had no RESPONSES.md. They record decisions taken when the round ran: no point asked for a change, and the tree stayed as reviewed.

Tree reviewed and shipped: commit c56d250fd9ccd7c2ae46bdba533788c34dcdacdf, tree acc76afad3e954f63625a59c3c0e0649288f4e60, on main 4d8c2519, `git diff --shortstat`: 2 files changed, 26 insertions(+), 4 deletions(-).

## Blocking points

None.

## Non-blocking points

- Smallest fix: agreed, no change. The diff only keeps override-redirect unchanged while the window is mapped, framed, or waiting for a managed map. That is the condition marmarek named in comment 4928925920.
- State ownership: agreed, no change. I checked the cited lines in tree acc76afa. `validate_override_redirect()` holds the one decision (xside.c 2294-2296). `map_vm_window()` sets the flag and the serial (2091-2095) and has two callers, `moveresize_vm_window()` and `handle_map()`. `process_xevent_mapnotify()` clears the flag (2821-2823). The fields are in `struct windowdata` (xside.h 126-129).
- Existing helpers: agreed, no change. The fix reuses `validate_override_redirect()` and the frame tracking in `process_xevent_reparent()`. The repository has no request-tracking helper.
- Deletions: agreed, nothing to delete. Each map call site and the serial comparison is needed, for the reasons the critic gives. No test commit: the repository has no test harness for the C daemon (repository guide), so the branch is the one fix commit (C4.7 holds).
- Scope: agreed, no change. The size limit, the forced disable, docked windows and defaults are unchanged. The live GUI check the critic left out of its review was done on this tree in run 6 on a nested Qubes OS 4.3.2 dom0 (e2e1 lab3): 0/5 minimized and 0/105 race tries bad with xfwm4, 0/105 with i3, must-keep list 13/13 PASS. It is recorded in FACTS.md and on the proof page (tracker 8abb59f5, proofs/QubesOS__qubes-gui-daemon__193-r3).

## Checks on this tree

- `make all BACKEND_VMM=xen` with -Werror, 0 warnings, and black unchanged, on main and on c56d250f (check-rerun-20261216-session4.log).
- style-check commit-msg: 0 FAIL, 0 WARN. style-check shape: 0 FAIL, 0 WARN.

No later round: the round is clean, and the tree hasn't changed since.
