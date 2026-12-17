1. Setting the default net qube to the value it already has disconnects running qubes that use it. This PR moves network changes out of validation, but leaves open how to handle a failed detach once the new setting has taken effect.

2. Users who reapply their current default net qube lose connectivity in running qubes that inherit it. A future handler that rejects a change could also leave earlier qubes disconnected or paused qubes with a pending change. No handler rejects it today.

3. The pre-set handler only validates the new value. The set handler detaches the old interface and attaches the new one, or defers the change for a paused qube. Deferred removal also triggers the set handler. Detachment uses the interface recorded by libvirt.

4. Detaching during validation changes the live network before we know whether the setting will change. Moving it to the set handler avoids that, and libvirt can identify the old interface even after the property changes.

5. How do we prevent a qube from continuing to use its old network when its configuration says it has none? I'd want to see what happens after a failed detach for each of the retry cases listed, and when a paused qube resumes after a deferred removal.

6. I would have skimmed these two sentences:

   > No handler does this today, but ben-grande noted in #1029 that one might.

   > Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests on a bare-metal Qubes OS 4.3.2 host with no check by hand.

7. Yes. I'd look for evidence that reapplying the default preserves connectivity, that a real switch still works, and whether the tests exercised a libvirt detach failure. The last case would inform my answer to the draft's open question.
