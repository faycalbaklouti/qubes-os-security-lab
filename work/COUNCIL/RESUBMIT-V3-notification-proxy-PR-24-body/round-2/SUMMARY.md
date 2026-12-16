# Council RESUBMIT-V3-notification-proxy-PR-24-body, round 2 (prose, QubesOS/qubes-notification-proxy), author Claude Fable 5.1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 35 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut pr-title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 17 s |
| reader pr-title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-notification-proxy-PR-24-body/round-2/cut-body-r2.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "One trigger is the category hint `x-gnome.music`: the server accepts only `[a-z.]` in a category, so it rejects it, and it reports that as `UnknownError`, like any `zbus` error that is not a D-Bus method error." WITH "The server rejects the category hint `x-gnome.music` because it allows only `[a-z.]`. It reports this as `UnknownError`, like any `zbus` error other than a D-Bus method error."
- REPLACE "The client's arm for that reply is `todo!()`, so the agent panics." WITH "The agent panics on `todo!()` when handling that reply."
- REPLACE "The caller gets `NoReply`, and new notifications fail until systemd restarts the agent: in my test, one sent 0.5 s later failed with `NameHasNoOwner` and was not shown." WITH "The caller gets `NoReply`, and new notifications can fail until systemd restarts the agent."
- REPLACE "This change returns a D-Bus error to the caller and keeps the agent running. The `UnknownError` arm in `client_server()` takes the waiting call for that sequence number out of the map and answers it with an error, as the `Id` and `DBusError` arms do." WITH "On `UnknownError`, the agent now removes the matching pending call from the map, returns a D-Bus error to the caller and keeps running."
- REPLACE "The server gives no reason, so the caller gets a generic `org.freedesktop.DBus.Error.Failed: failed`; the server's log has the reason." WITH "The server logs the reason but omits it from the reply, so the caller gets a generic `org.freedesktop.DBus.Error.Failed: failed`."
- REPLACE "Whether vendor categories should be accepted is a separate question; this PR only stops the crash." WITH "Whether to accept vendor categories is a separate question."
- REPLACE "Each agent got a Notify with category `x-gnome.music`, a plain Notify 0.5 s later and a plain Notify a few seconds later." WITH "Each agent got a Notify with category `x-gnome.music`, then two plain notifications, 0.5 s and a few seconds later."
- REPLACE "A source check of `main` (1.2.0) under `dbus-run-session` with a stand-in server that answers `UnknownError` panics the same way, and with the commit the call gets `Failed: failed` and the next one returns an ID." WITH "Under `dbus-run-session`, the client built from `main` (1.2.0) panics when a stand-in server replies `UnknownError`. With the fix, the call gets `Failed: failed` and the next returns an ID."

### Reader

1. The notification agent crashes when the server returns `UnknownError`. The fix makes it report the failed notification to the caller and continue handling other notifications.

2. An application in a qube that sends a notification with a category such as `x-gnome.music` gets `NoReply` because the agent panics. Other applications in the same qube can lose notifications until systemd restarts the agent. Qubes OS 4.3 is affected.

3. The agent removes the matching pending call, replies with `org.freedesktop.DBus.Error.Failed` and keeps running.

4. The server doesn't include the underlying error in its reply, so the agent can only return a generic failure. Handling `UnknownError` also covers causes other than rejected categories without changing which categories the server accepts.

5. I'd check that the agent replies to the correct caller when several notifications are pending, leaves the other calls intact and still processes a valid notification immediately after the error.

6. “The server rejects the category hint `x-gnome.music` because it allows only `[a-z.]`.” I skimmed the character class. I also skimmed “Written with AI assistance: AI found the bug, wrote the patch and description, and ran the tests without manual verification.”

7. Yes. I'd want to see that the caller receives the expected D-Bus error and that the same agent process handles the next notification without a systemd restart.

## pr-title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-notification-proxy-PR-24-body/round-2/cut-pr-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The notification proxy exits when it encounters `UnknownError`. The proposed fix returns an error instead so the proxy can keep running.

2. The proxy exits on `UnknownError`. What triggers it and who is affected are not stated.

3. It returns an error instead of exiting.

4. Not stated.

5. Which operation raises `UnknownError`? Does the caller receive the expected error, and can the proxy handle the next notification successfully?

6. None. Only the title was visible.

7. Yes. I'd look for a test showing that the proxy handles a subsequent notification after the error. No “Testing and verification” section was visible.
