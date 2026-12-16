# Council RESUBMIT-V3-notification-proxy-PR-24-body, round 1 (prose, QubesOS/qubes-notification-proxy), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 36 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-notification-proxy-PR-24-body/round-1/cut-body-r1.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When dom0's notification-proxy-server can't pass a notification on, it replies with UnknownError. One example is when it rejects the category hint `x-gnome.music`." WITH "The server in dom0 replies with `UnknownError` when it can't forward a notification, for example when it rejects the category hint `x-gnome.music`."
- REPLACE "notification-proxy-client reached todo!() there and exited. That dropped the notification and every other one still waiting for an answer." WITH "The agent hit `todo!()` and exited, dropping all pending notifications."
- REPLACE "Notifications sent right after also failed until systemd restarted the agent." WITH "New notifications also failed until systemd restarted the agent."
- REPLACE "Return a D-Bus error to the application instead, as the client already does for DBusError replies." WITH "Return a D-Bus error to the application as for `DBusError`."
- REPLACE "UnknownError carries no reason, so the application gets `org.freedesktop.DBus.Error.Failed` with the message `failed`. The reason is in the server's log." WITH "`UnknownError` carries no reason, so the application gets `org.freedesktop.DBus.Error.Failed: failed`. The server logs the reason."
- REPLACE "Before, a Notify call with category `x-gnome.music` got `NoReply` and the agent panicked and was restarted." WITH "Before, `x-gnome.music` triggered `NoReply`, an agent panic and a restart."
- REPLACE "After, that call gets `Failed: failed`, the agent keeps running with the same PID, and the next notification is shown in dom0." WITH "After, the call returned `Failed: failed`, the agent kept its PID and dom0 showed the next notification."

### Reader

1. The notification agent crashes when dom0 can't forward a notification. The fix reports the failure to the sending application and keeps the agent running.

2. A rejected notification, such as one with the category `x-gnome.music`, causes the agent to exit. Applications in the affected qube lose pending notifications and can't send new ones until systemd restarts the agent.

3. Handle `UnknownError` like `DBusError`, returning `org.freedesktop.DBus.Error.Failed: failed` to the application instead of exiting.

4. `UnknownError` carries no explanation to pass on to the application. The server logs the reason, and the agent already has a path for returning D-Bus errors.

5. I'd check that only the rejected request fails, that pending notifications still complete, and that a subsequent valid notification succeeds without an agent restart.

6. “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in containers, with nothing checked by hand.”

7. Yes. I'd want to see whether the live test covered pending notifications as well as the rejected request and a subsequent successful notification.
