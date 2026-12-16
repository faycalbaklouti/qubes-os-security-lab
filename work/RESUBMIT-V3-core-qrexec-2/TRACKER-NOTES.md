# Tracker notes from RESUBMIT-V3-core-qrexec-2 (16 Dec 2026)

Things found while reworking QubesOS/qubes-core-qrexec#263, #259, #262, #257 and #261 that are outside those PRs. None is a security issue, and none is queued as a public post.

## 1. qrexec-daemon and qrexec-agent can wait on each other with long control messages (QubesOS/qubes-core-qrexec#261)

With #261, the daemon writes a command line longer than the free space of the 4096-byte control ring in parts, and the agent (since dbc3ac84) writes a long trigger request in parts. Each write loop waits for the other side to read. If a long command line from dom0 and a long request from the same qube cross at the same moment, both loops wait and the qube's qrexec stops. Today the first long message makes the daemon exit instead, so the qube loses qrexec either way. Avoiding the wait needs non-blocking output queues in both main loops. The PR body states this as its limit and asks the maintainers.

## 2. The mode half of QubesOS/qubes-issues#11378

The revision of #262 checks the generated policy line and leaves the file mode alone. The issue says the file is root-only; the 12 Dec run on Qubes OS 4.3.2 showed `0600 user:user`, because dom0 services run as the dom0 user. Root (the policy daemon) and the dom0 user (the policy tools) both read it, so nothing visible breaks. The issue text could be corrected; that is an issue edit, not queued here. The one-line fix, if wanted, is `os.fchmod(file.fileno(), 0o664)` after opening the file, as `policy.Replace` does.

## 3. A socket test that fails about once in twenty runs

`qrexec/tests/socket/agent.py::TestAgentExecQubesRpc::test_service_close_stdout_stderr_early` failed with `BrokenPipeError` in 1 of 20 runs on unmodified `662cbf08` in a Fedora 41 container (the #257 proof page has the log). The 14 Dec #263 record saw a similar `BrokenPipeError` in `test_connect_socket_tcp_unexpected_host`. Not caused by any of these PRs.

## 4. Tests for long control messages block on unfixed code

The new tests of #261, like the merged `test_max_size_trigger_service` of dbc3ac84, block when the fix is missing: libvchan-socket's `libvchan_wait()` retries `poll()` on `EINTR`, so a daemon or agent stuck in an oversized read ignores the fixtures' SIGTERM. Bounding these tests needs a kill fallback in `stop_daemon()` and `stop_agent()` (a separate test-infrastructure change).

## 5. For the orchestrator: aws2 ran out of inotify instances

At about 04:15 UTC every new `omo` session on aws2 failed with `EMFILE` on an inotify watch. Root held about 128 inotify instances (the per-user limit): 56 leftover `gpg-agent` daemons of other lanes' temporary GnuPG homes (RESUBMIT-V3-ISSUES-qi-4, RESUBMIT-V3-builder-gentoo, EXP-U64, EXP-U34, EXP-U66-ver, /srv/openbsd-drop2-check, many defunct) and 39 `omo` sessions. Council critics died within seconds. This lane ran `sysctl -w fs.inotify.max_user_instances=1024` (not persisted). The leaking lanes should stop their agents with `gpgconf --homedir <dir> --kill gpg-agent`.

## 6. For the orchestrator: #257 withdrawal recommendation

See PR-257/DECISION.md: the plan critic and the 15 Dec rework lane both recommend withdrawing QubesOS/qubes-core-qrexec#257. The revision is queued as the brief asks; the body asks the maintainer whether `--buffer-size` should stay strict.

## 7. The refusal message of policy.RegisterArgument says "None" (QubesOS/qubes-core-qrexec#262)

With #262, a refused registration is logged as `<service>: <frontend> → <backend> <argument> argument failed: /etc/qubes/policy.d/60-registered-arguments.policy:None: <parser reason>`. `PolicySyntaxError` always formats `file:line`, and the rule has no line number yet. If a maintainer asks, passing the line number the rule would get, or catching the error before the file name is added, removes the `None`. Not changed in this revision because the shape round passed the tree and a fourth round needs the orchestrator.

## 8. A new qrexec-daemon makes a qube with an older agent lose qrexec on a long call (QubesOS/qubes-core-qrexec#261)

Live, 16 December, bare-metal Qubes OS 4.3.2 (proof-for-publish/QubesOS__qubes-core-qrexec__261-v3): with the #261 revision in dom0 and the official 4.3.15 agent in the target, a 4,500-byte call from another qube times out and the target's daemon exits ("Error while vchan send buf, exiting"). With the official dom0 only the caller loses qrexec. The posted head 2e2737bf probably behaves the same, since it also sends the command line in parts; not tested. This holds the #261 revision; the options are in PR-261/FACTS.md. Not a security issue (denial of service, and it needs a policy that allows a call with an arbitrary argument).

## 9. The posted body of QubesOS/qubes-core-qrexec#261 has a wrong claim

It says long dom0 command lines (5 to 60 KB) already worked with the official packages, so the command-line part of the change isn't needed on Xen. The 12 December run behind it used `qvm-run`, which sends the command to `qubes.VMShell` on standard input, so no long command line was sent. On 16 December `qrexec-client -d <qube> "user:<5013 bytes>"` made the official daemon exit ("Error while vchan send buf, exiting"). If the PR stays open as it is, its body needs this corrected (a pr-body-edit for the orchestrator; not queued here).
