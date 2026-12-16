Form of the text (an edit of our own open issue on QubesOS/qubes-issues, filed with the Minor bug report (Markdown template); kind and priority bug:low):
- Exactly these six headings, in this order, and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information.
- Expected and Actual are one line each (Actual may add the decisive lines in a code block).
- Additional information points (workaround, cause permalink, fix PR, proof link, the one limitation); it doesn't narrate. One <details><summary>...</summary> fold at its end with the decisive observed lines given below, verbatim. Full logs stay on the proof page.
- No model names in the body. No @mentions. No lab or host names.
- This is a bug, not a security claim: write no security-grounds paragraph.
- Our fix PR QubesOS/qubes-notification-proxy#24 is open and carries the explanation, so the issue stays short and points to it.
- The last line of the body is exactly: Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.

Facts:
- Release line: R4.3.2, qubes-notification-agent-1.1.2-1.fc44 in the qube, qubes-notification-daemon-1.1.2-1.fc41 in dom0.
- Lead with what the application sees. What the user sees: when dom0 refuses to show a notification from a qube, the notification agent in that qube panics and exits. The application gets a D-Bus `NoReply` error instead of an error answer, and a notification sent right after (0.5 s later in the test) fails too, because the agent is gone until systemd restarts it.
- Who hits it and when: any qube with the notification agent, whenever dom0 rejects a notification. One trigger is a vendor category hint such as `x-gnome.music` (the `x-vendor.` form of the Desktop Notifications Specification), which dom0 rejects.
- Steps (in a qube based on fedora-44-xfce, as the user):
  1. gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify test 0 '' 'test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
  2. gdbus call --session --dest org.freedesktop.Notifications --object-path /org/freedesktop/Notifications --method org.freedesktop.Notifications.Notify test 0 '' 'test 2' 'plain notification right after' '[]' '{}' 8000
  3. journalctl --user -u qubes-notification-agent
- Expected (observation to expect): the first call gets a D-Bus error, the agent keeps running and the second notification is shown.
- Actual (observed): the first call gets `NoReply: Remote peer disconnected`, the agent panics with `not yet implemented` and systemd restarts it; the second call gets `NameHasNoOwner` and is not shown. A notification a few seconds later works again.
- Cause permalink (the reply for a rejected notification reaches a todo!() in the client): https://github.com/QubesOS/qubes-notification-proxy/blob/3000dbc0f3dfdf1b0540cc5b70c50d2f74538853/src/bin/notification-proxy-client.rs#L356
- Workaround: none needed for later notifications; the agent's systemd unit is configured to restart it after one second (RestartSec=1s, Restart=always). In the test, a call 0.5 s after the panic failed and one a few seconds later worked.
- Affected releases: R4.3, observed with qubes-notification-agent-1.1.2-1.fc44 in the qube and stock qubes-notification-daemon-1.1.2-1.fc41 in dom0.
- Fix: QubesOS/qubes-notification-proxy#24 (open): the client returns a D-Bus error to the caller for this reply, as it already does for other error replies.
- Proof page (bare-metal Qubes OS 4.3.2, 16 Dec 2026, stock, patched and reverted agents): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/aaf9a9ed5c59e68d9af139408155b97bbd3bdddb/proofs/QubesOS__qubes-notification-proxy__24/README.md
- Fold summary: Notification errors and agent restart
- Decisive lines for the fold (verbatim from the stock arm of the run log; the application name e2e is shown as test, "(stock)" removed from the summaries):
```
$ gdbus call ... Notify test 0 '' 'test 1' 'category x-gnome.music' '[]' "{'category': <'x-gnome.music'>}" 8000
Error: GDBus.Error:org.freedesktop.DBus.Error.NoReply: Remote peer disconnected
$ gdbus call ... Notify test 0 '' 'test 2' 'plain notification right after' '[]' '{}' 8000
Error: GDBus.Error:org.freedesktop.DBus.Error.NameHasNoOwner: Could not activate remote peer 'org.freedesktop.Notifications': activation request failed: unit is invalid
$ journalctl --user -u qubes-notification-agent
thread 'main' (683) panicked at src/bin/notification-proxy-client.rs:356:63:
not yet implemented
qubes-notification-agent.service: Scheduled restart job, restart counter is at 1.
```
