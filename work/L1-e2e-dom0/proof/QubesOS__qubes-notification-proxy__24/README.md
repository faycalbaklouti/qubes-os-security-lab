# QubesOS/qubes-notification-proxy#24: end-to-end test

PR: https://github.com/QubesOS/qubes-notification-proxy/pull/24 ("client: return an error instead of exiting on
UnknownError"), head `ba5b801d01a25a20a3f5370d48ffc30c6a1931dd`, base `main`. Tested 2026-12-12 11:26-11:27 UTC.

Evidence tier: live, bare metal. The agent built from the PR commit (cherry-picked onto release 1.1.2, which is
what Qubes OS 4.3 ships in templates) was installed in a throwaway clone of fedora-44-xfce; the dom0 side is the
unchanged `qubes-notification-daemon-1.1.2-1.fc41` with `xfce4-notifyd-0.9.6`. KSM: off in dom0.

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.

## What was run (in a qube, as the user)

```
N='gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify'
$N e2e 0 '' 'L1 test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
$N e2e 0 '' 'L1 test 2' 'plain notification right after' '[]' '{}' 8000      # 0.5 s later
$N e2e 0 '' 'L1 test 3' 'normal notification' '[]' '{}' 8000                 # ~8 s later (regression)
```

| | official agent 1.1.2 | agent with this PR |
|---|---|---|
| 1st call (dom0 rejects the vendor category) | `NoReply: Remote peer disconnected`; agent log: `panicked at src/bin/notification-proxy-client.rs:356:63: not yet implemented`, systemd restarts it (NRestarts 0 -> 1) | `org.freedesktop.DBus.Error.Failed: Notification rejected by dom0`; agent keeps running (same PID, NRestarts 0) |
| 2nd call 0.5 s later | `NameHasNoOwner ... activation request failed: unit is invalid`; nothing shown in dom0 | returns ID 2; shown in dom0 |
| 3rd call later (regression) | returns ID 2; shown | returns ID 3; shown |

Screenshots (full-screen captures of the dom0 display): `screenshots/before-fullscreen.png` (2 s after call 2: no
"L1 test 2" notification), `screenshots/after-fullscreen.png` ("e2e-l1-npr: L1 test 2 (after)" shown),
`screenshots/*-regression-fullscreen.png` (call 3 shown in both). Other lanes' qube status pop-ups and windows of the
shared test machine are visible too.

## Not covered

The exact `main` head (1.2.0) was not installed: Qubes OS 4.3 ships 1.1.2 in templates and dom0, and the PR commit
applies unchanged to 1.1.2. Notification actions and replies were not exercised.

Files: `raw/run-n24.log`, `traces.md`, `screenshots/`.
