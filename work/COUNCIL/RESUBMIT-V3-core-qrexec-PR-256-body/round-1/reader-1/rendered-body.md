If a signal kills the policy handler before it answers, the calling qube waits until it gives up and its policy_pending slot stays in use. reap_children() skips a child that didn't exit normally. Treating a killed child as exit status 128 + signal, as libqrexec/process_io.c does, frees the slot and either refuses the call or logs the "exited with code N, but the response (...) was already sent" line if the answer went out already.

For an unmatched MSG_SERVICE_CONNECT, the daemon logs the usually empty ident from the slot after the last one in use. With all 256 slots in use that slot is one past the end of policy_pending. The daemon now logs the client's ident, already checked for a trailing NUL. 

 Both bugs require a dom0 process to kill the handler or connect to the daemon's socket.

Fixes QubesOS/qubes-issues#11399
Fixes QubesOS/qubes-issues#11331

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found both bugs, wrote the patch, the tests and this text, and ran the tests in a container and on a Qubes OS 4.3.2 machine, with nothing checked by hand.
