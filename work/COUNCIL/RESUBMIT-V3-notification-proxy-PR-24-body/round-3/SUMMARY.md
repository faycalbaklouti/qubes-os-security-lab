# Council RESUBMIT-V3-notification-proxy-PR-24-body, round 3 (prose, QubesOS/qubes-notification-proxy), author Claude Fable 5.1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 31 s |
| reader body-r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-notification-proxy-PR-24-body/round-3/cut-body-r3.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The server rejects the category hint `x-gnome.music` because it allows only `[a-z.]`." WITH "The server allows only `[a-z.]` in category hints, so it rejects `x-gnome.music`."
- REPLACE "The agent panics on `todo!()` when handling that reply." WITH "That reply triggers a panic in `todo!()`."
- REPLACE "On `UnknownError`, the agent now removes the matching pending call from the map, returns a D-Bus error to the caller and keeps running." WITH "On `UnknownError`, the agent now removes the matching call from the map, replies with a D-Bus error and keeps running."
- REPLACE "The server logs the reason but omits it from the reply, so the caller gets a generic `org.freedesktop.DBus.Error.Failed: failed`." WITH "The server logs the reason but doesn't send it, so the caller gets a generic `org.freedesktop.DBus.Error.Failed: failed`."
- REPLACE "Whether to accept vendor categories is a separate question." WITH "Vendor category support is a separate question."
- REPLACE "Each agent got a Notify with category `x-gnome.music`, then two plain notifications, 0.5 s and a few seconds later." WITH "Each agent got `x-gnome.music` as the category, then plain notifications 0.5 s and a few seconds later."
- REPLACE "I did not test 1.2.0 as an installed package, several notifications pending at once, or notification actions and replies." WITH "Untested: installed 1.2.0, concurrent pending notifications, and notification actions and replies."

### Reader

1. A rejected notification can crash the notification agent in the sending qube. This change makes the agent return an error to the application and continue handling notifications.

2. An application that sends a category such as `x-gnome.music` gets `NoReply`. Other applications in the same qube can lose notifications until systemd restarts the agent. The agent shipped in Qubes OS 4.3 is affected.

3. The agent removes the pending call corresponding to `UnknownError` and replies with `org.freedesktop.DBus.Error.Failed` instead of panicking.

4. The server logs the underlying error but doesn't pass it to the agent, so the agent can only return a generic failure. The change leaves category validation alone.

5. I'd check that the error goes to the right caller when several calls are pending, that unrelated calls still complete, and that existing D-Bus method errors retain their original replies.

6. “It reports this as `UnknownError`, like any `zbus` error other than a D-Bus method error.”

   “Written with AI assistance: AI found the bug, wrote the patch and description, and ran the tests without manual verification.”

7. Yes. I'd want to see that the rejected notification gets an explicit error and that a subsequent valid notification succeeds without an intervening agent restart.

## pr-title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-notification-proxy-PR-24-body/round-3/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The notification proxy currently exits when it encounters `UnknownError`. The PR changes that behavior so it returns an error instead.

2. The proxy exits on `UnknownError`. Who is affected and under what circumstances are not stated.

3. It returns an error instead of exiting.

4. Not stated.

5. What triggers `UnknownError`? Who receives the returned error? Can the proxy process subsequent notifications correctly?

6. None. I read the entire title.

7. Yes. I'd want to see the original failure reproduced and a subsequent notification delivered successfully after the error. No testing section was visible in the supplied text.
