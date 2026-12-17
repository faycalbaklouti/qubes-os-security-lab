# Responses to round 1 (GPT 6.3 Astra), helper fix in the EXP-U36 test kit

The change under review is a test-kit helper on a shared test host, not a patch for any repository. v1 is what ran in this lane (steps 03.sh and cleanup.sh); no step that uses `locked` ran, so no recorded result depends on it. The answers below lead to v2, which round 2 reviews. v1 stays recorded as what ran.

## BLOCKING

1. The exclusion matches anywhere in the command line. Accepted, fixed in `busy()` itself. v2 anchors the exclusion to the PID field, the watcher's absolute path and an argument boundary: `grep -v -E -e pgrep -e '^[0-9]+ /usr/libexec/qubes/watch-screen-layout-changes( |$)'`. `kit-fix/v2-filter-test.txt` replays the filter on four lines: v1 drops the collision line `999 /usr/bin/python3 /usr/bin/qvm-start watch-screen-layout-changes`, v2 keeps it, and both keep ordinary `qvm-start` and `qvm-remove` lines and drop the watcher.
2. The evidence covers only the original helper. Partly answered before this round: `kit-fix/install.txt` (not in the round-1 context) shows v1 on the host, listing three `qvm-start` commands of other lanes and not the watcher. For v2, `kit-fix/v2-host-check.txt` shows `busy` and `quiet_check` on the host: the watcher is dropped, and another lane's running `qvm-template install` and `qvm-template-postprocess` are still listed. The collision case is the replay above. The device-mapper line of `busy()` is unchanged; no device was suspended during either host check, so that path wasn't exercised live (recorded as not tested).
3. The commit text fails the mechanical check. Rejected: the kit isn't a git repository and nothing is committed. The paragraph above the diff was context for the reviewer; round 2 labels it as context.

## NON-BLOCKING

1. Keep the filter in `busy()`. Agreed; v2 changes only that one `grep`.
2. The PID and "runs from boot" exceed the trace. The PID 2645 line is in `kit-fix/busy-check.txt`. The boot time is now recorded in `kit-fix/v2-host-check.txt` (`uptime -s`: 2026-12-15 04:15:35; the watcher started at 04:15:57), so the claim stays with its evidence.
3. "The change ignores that process only" overstates v1. Accepted: the run notes now say that v1 drops every line that contains the watcher's name, and that v2 matches the watcher's executable path only.
