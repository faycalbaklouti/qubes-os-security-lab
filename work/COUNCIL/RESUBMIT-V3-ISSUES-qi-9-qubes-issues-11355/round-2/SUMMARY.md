# Council RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11355, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11355/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When dom0 refuses to show a notification from a qube, the notification agent in that qube panics and exits." WITH "The notification agent in any qube panics and exits when dom0 rejects a notification from that qube."
- REPLACE "The application gets a D-Bus `NoReply` error instead of an error answer." WITH "The application gets D-Bus `NoReply` instead of an error reply."
- REPLACE "A notification sent right after that fails too, because the agent is gone until systemd restarts it." WITH "Further notifications fail until systemd restarts the agent."
- DELETE "Any qube with the notification agent hits this when dom0 rejects a notification."
- REPLACE "One trigger is a vendor category hint such as `x-gnome.music`, which is the `x-vendor.` form from the Desktop Notifications Specification. Dom0 rejects it." WITH "Dom0 rejects `x-gnome.music`, a vendor category hint in the Desktop Notifications Specification's `x-vendor.` form."
- REPLACE "Workaround: later notifications don't need one. The agent's unit restarts it after one second." WITH "Later notifications need no workaround. Systemd restarts the agent after one second."
- REPLACE "In my test, a call 0.5 s after the panic failed and a call a few seconds later worked." WITH "In my test, a call failed 0.5 s after the panic and succeeded a few seconds later."
- REPLACE "With it, the client returns a D-Bus error to the caller for this reply, as it already does for other error replies." WITH "The client returns a D-Bus error for this reply as it does for other error replies."

### Reader

1. A rejected notification crashes the notification agent in the sending qube. The linked fix makes the agent report the rejection to the application and keep handling notifications.

2. Applications in the affected qube get `NoReply` for the rejected notification. Other applications in that qube can lose notifications until systemd restarts the agent, about a second later.

3. The client handles the rejection by returning a D-Bus error instead of panicking at `todo!()`.

4. The client already handles other error replies this way. A rejected notification shouldn't interrupt service for other applications.

5. I'd check that the patched agent returns the intended D-Bus error, stays running and displays the next valid notification without a restart. I'd also ask whether rejecting `x-gnome.music` is intentional, since the report says it follows the specification.

6. “Later notifications need no workaround.”

   “Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text; no person re-ran the steps by hand.”

7. There's no “Testing and verification” section. I'd open “Notification errors and agent restart” to see whether it shows the patched agent handling both calls without restarting.
