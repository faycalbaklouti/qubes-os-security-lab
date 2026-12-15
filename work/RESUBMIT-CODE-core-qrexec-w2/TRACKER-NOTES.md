# Tracker notes from RESUBMIT-CODE-core-qrexec-w2 (15 Dec 2026)

Things found or left out while revising QubesOS/qubes-core-qrexec#256, #257, #259, #261 and #262. None is a security issue and none is queued as a public post (non-security submissions are stopped, 14 Dec).

## 1. qrexec-daemon logs the wrong ident for an unexpected service connection (QubesOS/qubes-issues#11331)

The revision of #256 no longer carries this fix, because it is a separate problem from #11399 (one problem per PR).

When no pending call matches a `MSG_SERVICE_CONNECT`, `handle_cmdline_body_from_client()` logs `policy_pending[i].params.ident` with `i` one past the last slot in use, instead of the ident it received. With all 256 slots in use, building that line reads one past the array. The fix is to log `buf`, which is already checked to be NUL-terminated. The patch, with a test that extends `test_client_service_connect_unexpected`, is `PR-256/tracker-11331/0001-daemon-log-the-ident-of-an-unexpected-service-connec.patch`.

The text of #11331 ("Fix: QubesOS/qubes-core-qrexec#256 (it also fixes #11399)") and of #11399 ("It also covers #11331") is wrong once the revision of #256 is pushed; the judge edits both lines when it pushes the revision (PR-256/FACTS.md).

## 2. policy.RegisterArgument creates its policy file 0600 (second half of QubesOS/qubes-issues#11378)

The revision of #262 checks the generated line and leaves the file mode alone. The script runs under qrexec-daemon's `umask(0077)`, so `/etc/qubes/policy.d/60-registered-arguments.policy` is created `0600 user:user`, while the packages and `policy.Replace` give policy files `0664` (`qrexec/policy/admin.py:244`). In a default install the files are read by root and the dom0 user, so nothing visible breaks. The one-line fix would be `os.fchmod(file.fileno(), 0o664)` after opening the file.

## 3. A test in main's suite blocks forever when the host is loaded

`qrexec/tests/socket/daemon.py::TestDaemon::test_client_service_connect_double` makes the stub policy program sleep 1 s and answer allow, then sends `MSG_SERVICE_CONNECT` and waits for it without a timeout. When the test needs more than that second to connect (seen on a build host at load 58), the daemon has already handled the call, logs it as not requested, and the test waits forever. It blocked on the unmodified daemon (`logs/256-arm1.log`) and in every suite run here at that load; the revisions' suite runs deselect it. Not caused by any of these PRs.

## 4. Both sides can block on long control messages at once (QubesOS/qubes-core-qrexec#261)

With the revision of #261, the daemon writes a command line over 4 KiB to the agent in parts, and the agent (since `dbc3ac84`) writes a request over 4 KiB to the daemon in parts. If both happen at the same moment, both write loops wait for the other side to read. Stated as a limit in PR-261/FACTS.md; a fix would need non-blocking output queues in both loops.
