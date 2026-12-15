# Open connections survive a firewall change on a running qube (Qubes OS 4.3)

This is the run behind [QubesOS/qubes-issues#11321](https://github.com/QubesOS/qubes-issues/issues/11321). The proposed fix is [QubesOS/qubes-core-agent-linux#704](https://github.com/QubesOS/qubes-core-agent-linux/pull/704), which carries its own before and after runs.

The steps of the issue created three test qubes: an upstream qube with a TCP echo server on port 18080, a net qube that enforces the firewall, and a client. With the stock package `qubes-core-agent-4.3.48-1.fc44` in the net qube, rules that drop TCP ports 2000-20000 and ICMP blocked a new connection and a new ping from the client. The TCP connection and the ping it had opened before kept going: in 5 seconds both logs grew by 5 lines, and `conntrack` in the net qube still listed both flows. The last two commands removed the three qubes.

The commands ran on 14 Dec 2026 from a script run as the desktop user in dom0 of Qubes OS 4.3.2 (`qubes-core-dom0-4.3.53-1.fc41`) in a virtual machine. The default template was `fedora-44-xfce`, and no package was changed. KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0) and on in the host below it. Nothing here depends on memory sharing.

[run.txt](run.txt) is the complete output of that run. [run-first-order.txt](run-first-order.txt) is an earlier run of the same commands that read the old logs before it tried the new connection. It shows the same result.

Models used: run by Claude Fable 5.2, text by Claude Opus 5.5.
