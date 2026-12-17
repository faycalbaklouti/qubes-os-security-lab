1. This moves network detachment out of the `netvm` pre-set handler so that setting the default net qube to its current value no longer disconnects running qubes. The draft leaves open what to do if libvirt fails to detach the old interface after the property changes.

2. Users who set the default net qube to its current value lose connectivity in running qubes that inherit that default. A rejected change could also leave some qubes disconnected or queue an unwanted change for paused qubes, but no handler currently rejects it.

3. The pre-set handler only validates the new value. The set handler detaches the old interface before attaching the new one, or defers the change for a paused qube. Deferred removals also trigger the set handler. Detachment looks up the actual interface in libvirt.

4. Detaching during validation changes the running network before we know whether the property change will take effect. Moving detachment later avoids that, and looking up the interface in libvirt works even after `netvm` has changed.

5. I'd want the detach failure resolved before merging. Can a qube retain traffic through its old net qube after the user removes or resets `netvm`? How does the user recover when repeating the operation doesn't retry the detach? I'd also check that resuming a paused qube applies only the last requested network change.

6. I skimmed these sentences:
   - “No handler does this today, but ben-grande raised the possibility in #1029.”
   - “Once either merges, I'll rebase the other.”
   - “Written with AI assistance: Claude Opus 5.5 wrote the change, its tests and this text, GPT 6.3 Astra reviewed the change and trimmed the text, and scripts ran the tests with no check by hand.”

7. Yes. I'd look for evidence that the original reproducer preserves connectivity, that switching and removing net qubes still work for running and paused qubes, and whether the failed-detach behavior was exercised on a live system.
