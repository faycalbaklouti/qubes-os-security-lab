# Whonix-Workstation time sync can wait for the first Tor connection after a large gateway clock correction [bug:low]

Whonix-Workstation's sdwdate can wait without end when Whonix-Gateway boots with its clock more than about 30 to 60 minutes slow. The gateway's sdwdate corrects the clock in one step. Tor then drops its circuits, and its predicted ports have expired, so it builds no new circuit until something asks for one. Until a workstation application opens a Tor connection, the workstation keeps waiting and keeps its unsynchronized clock.

The workstation can't end that state itself. Through onion-grater it may only read the gateway's "circuit established" flag and ask for a new identity, and neither builds a circuit. The gateway's own sdwdate builds a test circuit on its next run, 60 to 180 minutes later. Whether the flag stays down at all depends on timing: a circuit that is still being built when the clock moves sets it back up.

It isn't a security issue. A compromised clock qube can cause the slow start, but in the default firewall mode the workstation already sends Tor traffic before time sync at every boot, and its first connection ends the wait. With the opt-in fail-closed firewall mode the workstation has no network until the gateway's next sdwdate run, which is a denial of service only. A gateway-side fix would have sdwdate build a fresh circuit after it steps the clock. Sending `SIGNAL ACTIVE` doesn't help, because it adds no predicted port.

The checks ran on bare-metal Qubes OS 4.3.2 with Whonix 18 qubes and with a Tor client on the live Tor network. The proof folder `whonix18-time-sync-checks` has the logs.

Written with AI assistance: Gemini 4 Neon found it, Claude Opus 5.5 reproduced the decisive steps and wrote this note, and nothing was checked by hand.
