1. A qrexec call can go unanswered if a signal kills the process handling its policy decision. The title classifies this as a low-priority bug.

2. The caller gets no answer. Whether the call hangs indefinitely or eventually times out is not stated.

3. Not stated.

4. Not stated.

5. Which signals trigger this? What should the caller receive when the handler dies? Does the fix preserve normal allow and deny decisions?

6. None.

7. No. The supplied text contains only the issue title. There is no “Testing and verification” section to open.
