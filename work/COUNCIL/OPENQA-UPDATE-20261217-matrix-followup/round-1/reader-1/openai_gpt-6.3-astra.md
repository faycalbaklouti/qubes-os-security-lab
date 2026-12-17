1. This reports a race when dropping a preloaded disposable while its net qube is starting. The author reproduced it on bare metal and verified that the cleanup fix worked in both runs.

2. Users of preloaded disposables can end up with a qube still running and its volumes still present after qubesd removes it.

3. The fix kills and removes the disposable after startup completes.

4. Not stated.

5. Does the fix also remove the volumes? What happens if startup fails instead of completing? Were there existing failures in the three test groups?

6. “Written with AI assistance (tests and text by Claude Opus 5.5).”

7. Yes, if available. I'd check the before-and-after evidence for volume removal and the results of the three test groups. There's no “Testing and verification” section in this message.
