1. Reapplying the default net qube can disconnect running qubes that inherit it. This PR moves network changes out of validation and lets a default change proceed for other qubes when libvirt fails on one. It leaves open what to do when the old interface can't be detached.

2. Users who reapply the same default net qube lose connectivity in running qubes that inherit it. A later refusal could also leave earlier qubes disconnected or paused qubes with pending changes, though the text says current handlers can't refuse that late.

3. Pre-set handlers only validate. The set handler detaches the existing interface and attaches the new one, or defers the change for a paused qube. It finds the interface through libvirt. Default changes log errors per qube and continue; direct changes still report errors to the caller.

4. Detaching during validation leaves no guarantee that anything will reattach the interface. Handling errors per qube lets the remaining qubes switch networks and the new default be saved, following the existing behavior when a net qube starts.

5. I'd want the failed-detach behavior settled before merging. If I set `netvm` to `None`, can the qube still send traffic through its old net qube while the Admin API reports success? How can I detect and recover from that mismatch? I'd also check that paused qubes apply only the final accepted change on resume.

6. I would have skimmed these sentences:

   > ben-grande raised the later case in #1029.

   > #1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`).

   > Once either merges, I'll rebase the other.

   > Written with AI assistance: Claude Opus 5.5 wrote the changes, their tests and this text, GPT 6.3 Astra reviewed the changes and trimmed the text, and scripts ran the tests with no check by hand.

7. Yes. The trace headings tell me the loop continues and the default is saved. I'd open the testing section to see whether the tests also checked actual connectivity, especially through the old interface after a failed detach, and whether the refusal case required a synthetic handler.
