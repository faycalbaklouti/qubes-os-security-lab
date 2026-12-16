REPLACE "Yes, the order is set by" WITH "Yes, systemd follows" because the directive already identifies what sets the order.
REPLACE "and systemd reverses that order at shutdown." WITH "and reverses the order at shutdown." because systemd is already the subject.
REPLACE "its stop script turns it off again." WITH "its stop script turns it off." because "again" adds nothing.
REPLACE "If `qubes-firewall` fails to start, `qubes-network` still turns forwarding on" WITH "If `qubes-firewall` fails to start, `qubes-network` still enables forwarding" because one verb says the same thing.
REPLACE "`qubes-network` waits for the daemon to report ready, which it does only after it has" WITH "`qubes-network` waits for the daemon's ready signal, sent only after the daemon has" because the shorter construction preserves the readiness condition.
REPLACE "which sent only IPv4 traffic" WITH "with IPv4 traffic only" because this keeps the test limitation in fewer words.
REPLACE "a SIGKILL or a crash of the running daemon" WITH "a SIGKILL or crash after startup" because the preceding sentence already identifies the daemon.
REPLACE "Blocked packets can get through in one case even when nothing fails. A firewall qube can hold older, less strict rules for a qube's address, and it applies them until it has loaded the current ones" WITH "Even when nothing fails, blocked packets can get through if a firewall qube still applies older, less strict rules for a qube's address until the current ones load" because the condition and its consequence fit in one sentence.
