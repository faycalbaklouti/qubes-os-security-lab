1. Reapplying the default net qube can disconnect running qubes even though their network configuration hasn't changed. This PR moves network changes out of the pre-set handler, but leaves open how to handle a failed detach.

2. Running qubes that inherit the default net qube lose connectivity when someone sets it to its current value. A rejected change could also leave running qubes disconnected and paused qubes with a pending change, although no handler currently rejects it.

3. The pre-set handler only validates the new value. The set handler detaches the old interface and attaches the new one, or defers the change for paused qubes. Deferred removals go through the same handler. Detachment uses the interface recorded in libvirt.

4. A pre-set handler can detach an interface before Qubes knows whether the change will take effect. Waiting until the set event avoids that premature detach. Looking up the interface in libvirt lets the handler find the old connection after `netvm` has changed.

5. I'd want to resolve the failed-detach behavior before merging. Can a qube keep using its old network after the user removes network access? How does the user discover and recover from that state if repeating the operation does nothing? I'd also check paused qubes on resume and review the overlap with #1042.

6. I would have skimmed these sentences:

   > ben-grande raised it in #1029.

   > Once either merges, I'll rebase the other.

   > Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests with no check by hand.

7. Yes. I'd look for evidence that reapplying the default preserves connectivity, that actual switches and removals still work, and that the failed-detach cases were tested against libvirt.
