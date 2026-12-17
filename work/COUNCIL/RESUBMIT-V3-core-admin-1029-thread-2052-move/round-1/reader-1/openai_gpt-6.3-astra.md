1. The draft moves network detachment from the pre-set handler to the set handler. It fixes an unintended disconnection but leaves an unresolved question about what to do when libvirt fails to detach the old interface.

2. Setting `default_netvm` to its current value disconnects every running qube that uses the default. The pre-set handler detaches their interfaces, but the reset handler sees no change and never reattaches them.

3. The pre-set handler only validates the new net qube. The set handler detaches the old interface immediately before attaching the new one and records the deferred change for paused qubes.

4. Moving detachment prevents a no-op reset from disconnecting qubes. The trade-off is that detachment can now fail after the new `netvm` value has been stored.

5. I'd check whether a failed detach can leave traffic flowing through a net qube the user believes they've removed. How would we reliably disconnect the qube if libvirt refuses the detach? I'd also want a recovery path that works when the user repeats the operation. `MOVE_PR_URL` still needs the actual draft link.

6. “Done in draft PR MOVE_PR_URL.”

   “Written with AI assistance (change and tests by Claude Opus 5.5, reviewed by GPT 6.3 Astra, reply drafted by Claude Fable 5.1 and trimmed by GPT 6.3 Astra).”

7. Yes, but there's no such section in this reply. I'd look for it in the draft PR to check the no-op reset, paused qubes, and the behavior after a failed detach.
