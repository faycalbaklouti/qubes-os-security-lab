qrexec-agent wakes up every second in every running qube, even when idle. The main loop gives ppoll() a fixed 1 s timeout, but only incomplete trigger requests need a timer.

The 1 s timeout now applies only while a trigger request is incomplete. Otherwise, ppoll() waits for an event. The agent drops incomplete requests within 1 s after the 5 s deadline.

Without a timeout, a SIGTERM that arrives just before ppoll() would wait for the next event. The loop now blocks SIGTERM outside ppoll() and exits on a pending SIGTERM. A ready descriptor leaves the signal pending. The data handling process unblocks SIGTERM for programs it starts, including the logger for a service's stderr. Services clear their own mask before running.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.
