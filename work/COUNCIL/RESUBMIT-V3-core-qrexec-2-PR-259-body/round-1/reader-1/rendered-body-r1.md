qrexec-agent wakes up every second in every running qube, even when idle. The main loop passes a fixed 1 s timeout to ppoll(). Only trigger requests that remain incomplete for 5 s need a timer.

The 1 s timeout now applies only while a trigger request is incomplete. Otherwise, ppoll() waits for an event. An incomplete request is still dropped within a second of the 5 s deadline.

Without a timeout, a SIGTERM that arrives just before ppoll() would wait for the next event. The loop now blocks SIGTERM outside ppoll(), as it already does for SIGCHLD, and exits on a pending SIGTERM. The check is needed because ppoll() leaves SIGTERM pending when a descriptor is ready. The data handling process unblocks SIGTERM for programs it starts, including the logger for a service's stderr. Services were unaffected: they clear their mask before running.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the problem, wrote the patch, the tests and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and in a container, with nothing checked by hand.
