1. Reapplying the default net qube disconnects running qubes that inherit it. The change moves network detachment until after the property change is accepted, but leaves an open question about what to do if libvirt fails to detach the old interface.

2. Running qubes that inherit the default net qube lose connectivity when someone sets the default to its current value. A later refusal could also leave earlier qubes disconnected or paused qubes with a pending change, although the text says no current handler can refuse that late.

3. Pre-set handlers only validate the new value. The set handler detaches the old interface before attaching the new one, or defers the change for paused qubes. Deferred removals also trigger the set handler. Detachment looks up the interface in libvirt.

4. Detaching during validation changes the network before the property change is certain to take effect. Moving detachment lets equal-value resets leave the interface alone and prevents rejected changes from affecting other qubes. Looking up the interface in libvirt makes sense because `netvm` already holds the new value by then.

5. I'd want to settle the detach failure behavior before merging. Can a qube still send traffic through its old net qube after the user removes or changes it? How can the user reliably recover when repeating the operation does nothing? I'd also check deferred removals on resume and the interaction with #1042.

6. I'd have skimmed or skipped these sentences:
   - “ben-grande raised the later case in #1029.”
   - “Once either merges, I'll rebase the other.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests with no check by hand.”

7. Yes. I'd want to see whether the tests check actual connectivity and the attached interface, especially after a failed detach, rather than just the value of `netvm`.
