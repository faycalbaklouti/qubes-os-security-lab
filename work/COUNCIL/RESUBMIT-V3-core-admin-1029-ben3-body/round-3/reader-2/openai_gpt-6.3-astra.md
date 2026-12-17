1. This fixes a network disconnect when the default net qube is reapplied. It also changes when qubes switch networks and how failures affect the other qubes that inherit the default. The draft leaves open whether a qube can safely keep using its old network after a failed detach.

2. Running qubes that inherit the default lose connectivity when someone reapplies the same default. The text also describes a later refusal leaving earlier qubes disconnected or with pending changes, but says that refusal can't happen with today's handlers.

3. Pre-set handlers only validate the change. The set handler detaches the old interface and attaches the new one, or defers the change for a paused qube. Detachment uses libvirt's actual interface. A default change logs individual libvirt errors and continues, while a direct `netvm` change still reports the error to its caller.

4. Moving detachment after validation avoids disconnecting qubes when the value hasn't changed or a handler refuses the change. Looking up the actual interface lets the handler detach it after `netvm` has changed. Continuing after individual errors lets the remaining qubes switch and the new default be saved.

5. I'd want the failed-detach behavior settled before merging. Can a qube still send traffic through its old net qube after the Admin API successfully sets the default to none? How can the administrator detect and recover from that mismatch? I'd also ask what caused the refusal in the stock 4.3.53 trace, given the statement that today's handlers can refuse only before the first detach.

6. I'd have skimmed these sentences:
   - “ben-grande raised the later case in #1029.”
   - “Once either merges, I'll rebase the other.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the changes, their tests and this text, GPT 6.3 Astra reviewed the changes and trimmed the text, and scripts ran the tests with no check by hand.”

7. Yes. I'd look for a test of actual connectivity after a failed detach, especially when switching to none. The trace summaries tell me the loop finishes and the default is saved, but neither establishes which network the qube can still use.
