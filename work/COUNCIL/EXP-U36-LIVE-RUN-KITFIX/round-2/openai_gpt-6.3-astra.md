BLOCKING: none

NON-BLOCKING:
- `bin/lib.sh:102` is the right place for the exclusion. | Keep it in `busy()`, which supplies both `quiet_check()` and `quiet_wait()`. Reusing the existing filter avoids duplicating the decision in either caller (C1.2, C3.7; [openqa-tests-qubesos#3](https://github.com/QubesOS/openqa-tests-qubesos/pull/3)).
- The anchored expression resolves the argument collision from round 1. | Keep the PID anchor, absolute path and argument boundary. The longer expression is preferable to silently ignoring a real qube start. Leave the existing command selection, device check, timeout and locking unchanged (C3.1–C3.3; [core-admin-linux#178](https://github.com/QubesOS/qubes-core-admin-linux/pull/178)).
- The live evidence establishes the busy case, but not the idle case. | Record a watcher-only `quiet_wait()` result when the host is idle. My local replay with simulated process and device output returned 1 on the original, 0 on v2 and 1 after reverting. V2 returned 1 with concurrent management commands or a simulated suspended device. `bash -n` passed. These checks support the filter change but do not establish a live restart result (C4.2, C4.4; [desktop-linux-manager#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366)).
- “The original check always listed it and quiet_wait() could never return 0” (S4, T7) omits the condition. | Write: “While the watcher runs, the original idle check mistakes it for a qube start.” Keep the evidence separate from the reviewer context ([DOCS.md §7](../inputs/prose/DOCS.md)).
- The introductory paragraph is explicitly reviewer context. | Withdraw the round-1 commit-message objection. This kit has no Git history, proposed commit message or PR body. C5.1 and D2.6 therefore do not apply ([PRS.md §3](../inputs/prose/PRS.md)).

CHOICE: Keep v2. Matching the executable at the start of the command line addresses the observed false positive without discarding commands that merely name the watcher. The recorded host check and independent replay support that narrow change.

VERDICT: ready after the non-blocking changes
