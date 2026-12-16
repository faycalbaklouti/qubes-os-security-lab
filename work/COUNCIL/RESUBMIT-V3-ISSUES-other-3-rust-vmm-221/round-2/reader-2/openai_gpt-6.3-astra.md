1. This reports a process crash in vm-memory. Accessing a lazily mapped Xen grant can trigger it.

2. The process accessing the mapping can crash. Which applications or configurations are affected is not stated.

3. Not stated.

4. Not stated.

5. Under what conditions does access crash the process? Can the reporter reproduce it reliably, and what behavior should callers expect instead?

6. None. I read the entire title.

7. Yes, if available. I'd look for a reproducer and evidence that the affected process survives the same access after the fix.
