1. Changing the default net qube should still update the other qubes if one fails to detach. The PR remains a draft because the author wants a decision on whether to block traffic through the old net qube when that happens.

2. A failed detach leaves later qubes using the old net qube. The qube that failed can also retain its old interface even when the user sets the default to none. Reapplying the same default doesn't retry the detach.

3. The handler catches and logs errors per qube, continues updating the remaining qubes, and lets the Admin API call return and save the new default.

4. It follows the existing error handling for attachment failures when a net qube starts. Whether logging alone is sufficient for a failed detach remains open.

5. Can the affected qube still send traffic through the old net qube after the default changes to none? How would the user notice and recover from that state? I'd want those answers before deciding whether a warning is enough.

6. “Written with AI assistance (change, tests and live runs by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).”

7. There's no “Testing and verification” section in this reply. I'd open it on the PR to check whether the live tests measured actual traffic after a failed detach, rather than just confirming that the old interface remained.
