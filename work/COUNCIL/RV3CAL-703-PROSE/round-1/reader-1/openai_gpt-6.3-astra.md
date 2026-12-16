1. This adds UDP connection support to the Linux agent. It introduces a qrexec service and a command-line tool.

2. not stated

3. Adds `qubes.ConnectUDP` and `qvm-connect-udp`.

4. Not stated.

5. How does it handle datagram boundaries, replies and idle timeouts? How does its policy compare with `qubes.ConnectTCP`? Is UDP access denied by default?

6. None.

7. Yes. I'd want to see bidirectional UDP traffic between qubes, a denied connection and cleanup after inactivity. The title alone gives no test results.
