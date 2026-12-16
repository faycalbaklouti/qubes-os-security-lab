1. A failed symlink copy names the link target in the error, so the user can end up investigating a file that copied successfully. This change makes the error identify the rejected symlink instead.

2. Users copying files between qubes see the wrong path when the receiver refuses a symlink. The sender identifies the target as the offending link.

3. The receiver returns the symlink's own path instead of its target.

4. That’s the path the sender expects to display, and it matches how the receiver reports other errors in the same function.

5. I’d check that the error names the rejected link for both relative and absolute targets, that valid symlinks still copy, and that the criteria for refusing a link haven’t changed.

6. “Written with AI assistance: a person reported the bug, and an AI agent wrote the patch and this text and ran the tests on bare-metal Qubes OS, with nothing checked by hand.”

7. Yes. I’d want to see the same copy fail with the correct path after the fix and confirm that ordinary copies still work.
