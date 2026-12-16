1. The PR proposes rejecting unrecognized options in `CheckWithTemplate`. It labels the change as a low-priority security fix.

2. Not stated.

3. It rejects unknown `CheckWithTemplate` options.

4. Not stated.

5. Which options are currently accepted, who controls them, and what security boundary does that affect? Could rejecting them break existing callers?

6. None.

7. Yes. I'd want to see the current behavior, the security impact, and whether valid options still work. No “Testing and verification” section is visible.
