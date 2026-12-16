If a signal kills the policy handler before it answers, the calling qube waits for a reply until it gives up. `reap_children()` skips the killed child, so its slot stays in use. The daemon now uses exit status 128 + signal, as libqrexec/process_io.c does, and frees the slot. It refuses unanswered calls. If the handler already replied, it logs the exit status instead.

For an unmatched `MSG_SERVICE_CONNECT`, the daemon logs the usually empty ident from the slot after the last one in use. When all 256 slots are full, that slot is past the end of `policy_pending`. The daemon now logs the client's ident, already checked for a trailing NUL.

Both bugs require a dom0 process to kill the handler or connect to the daemon's socket.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#11399
Fixes QubesOS/qubes-issues#11331

Written with AI assistance: AI models found both bugs, wrote the patch, the tests and this text, and ran the tests in a container and on a Qubes OS 4.3.2 machine, with nothing checked by hand.
