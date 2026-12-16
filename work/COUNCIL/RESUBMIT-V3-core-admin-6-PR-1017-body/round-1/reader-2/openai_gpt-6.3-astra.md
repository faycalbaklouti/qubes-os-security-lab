1. This PR changes how `CheckWithTemplate` handles options it doesn't recognize. The author considers it a low-priority security fix.

2. Not stated.

3. It rejects unknown `CheckWithTemplate` options.

4. Not stated.

5. What happens to unknown options today? Who can supply them, and what security boundary does that affect? Could rejecting them break existing callers?

6. None.

7. Yes. I'd want to see the security impact before the fix and confirm that recognized options still work. The supplied text contains only the title, so there's no testing section to open.
