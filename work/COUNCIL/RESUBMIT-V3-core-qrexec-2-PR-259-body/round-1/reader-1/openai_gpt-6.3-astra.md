1. This removes the once-per-second wakeup of an idle `qrexec-agent`. It keeps the timer for incomplete trigger requests and makes sure the agent can still shut down promptly when it waits indefinitely.

2. Every running qube incurs an unnecessary wakeup every second, even when the agent has no work to do.

3. The agent uses a one-second timeout only while a trigger request is incomplete. It also changes how it handles SIGTERM around `ppoll()` and restores signal delivery for programs started by the data handling process.

4. Only incomplete requests need periodic checks. Waiting indefinitely otherwise avoids idle wakeups, but requires handling SIGTERM without relying on the next timeout. The existing SIGCHLD handling provides a precedent.

5. I'd check that SIGTERM still stops the agent when idle and when a descriptor stays ready, that incomplete requests still expire on time, and that child processes inherit the intended signal mask.

6. “Services were unaffected: they clear their mask before running.”

   “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.”

7. Yes. I'd want to see the before-and-after wakeup measurements and whether the tests cover the SIGTERM race and trigger timeout behavior.
