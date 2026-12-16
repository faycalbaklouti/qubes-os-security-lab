1. This removes the once-per-second wakeup from idle qrexec agents. It also changes how the agent handles SIGTERM so it can still shut down promptly when it waits indefinitely for events.

2. Every running qube incurs a wakeup every second, even when the agent has nothing to do. The text doesn't quantify the cost to users.

3. The agent uses the one-second timeout only while a trigger request is incomplete. Otherwise, it waits indefinitely for an event. It also changes the SIGTERM mask in the main loop and in processes that start other programs.

4. Only incomplete requests need periodic deadline checks. Removing the timeout also removes the next guaranteed wakeup, so the agent needs to handle SIGTERM without relying on one.

5. I'd check that SIGTERM still causes prompt exit when a descriptor is continuously ready, that incomplete requests still expire on time under load, and that services and their loggers inherit the intended signal mask.

6. I'd have skimmed these sentences:
   - “A ready descriptor leaves the signal pending.”
   - “Services clear their own mask before running.”
   - “Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.”

7. Yes. I'd want to see how the tests established that idle wakeups stopped and how they exercised the SIGTERM race. The latter is the part I'd be most concerned about before merging.
