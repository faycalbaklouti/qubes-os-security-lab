1. This concerns restoring a backup in paranoid mode. The change would let the restore process read the default templates.

2. Reading default templates appears to be blocked during paranoid mode restore. Who is affected and how the restore fails are not stated.

3. It allows reading default templates during paranoid mode restore. The mechanism is not stated.

4. Not stated.

5. Which template information does the restore process need? What fails without it? Does the change preserve the isolation that paranoid mode is meant to provide? What warrants high priority?

6. None. Only the title was visible.

7. Yes. I’d want to see the original failure, a successful restore after the fix, and a check that access remains limited to what the restore needs. No such section was visible.
