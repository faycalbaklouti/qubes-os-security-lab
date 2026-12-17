1. This fixes a disconnect when users reapply the default net qube. It also moves network changes out of validation and makes a libvirt failure on one qube stop affecting the rest.

2. Running qubes that inherit `default_netvm` lose their network connection when the same default is reapplied. A refusal after the first detach would also leave earlier qubes disconnected and paused qubes with a pending change, though current handlers only refuse before the first detach.

3. Pre-set handlers only validate the new value. The set handler detaches the existing interface, identified through libvirt, and attaches the new one or defers the change for a paused qube. Changing the default logs libvirt errors per qube and continues. Direct `netvm` changes still report errors to the caller.

4. Validation should finish before any qube loses its connection. Handling errors per qube lets the remaining qubes switch networks and the Admin API save the new default, following the existing startup behavior.

5. Can a qube still send traffic through its old net qube after setting `netvm` to none? I'd want that resolved before merging, along with a way to retry a failed detach and a clear indication to the caller that the requested change didn't fully take effect.

6. I skimmed these sentences:
   - “ben-grande raised the later case in #1029.”
   - “Deferred removals also fire `property-set:netvm`.”
   - “Once either merges, I'll rebase the other.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the changes, their tests and this text, GPT 6.3 Astra reviewed the changes and trimmed the text, and scripts ran the tests with no check by hand.”

7. Yes. I'd look for the result of reapplying an unchanged default, how the tests triggered a refusal after the first detach, and whether they checked actual traffic after a failed detach. The visible trace summaries don't answer those questions.
