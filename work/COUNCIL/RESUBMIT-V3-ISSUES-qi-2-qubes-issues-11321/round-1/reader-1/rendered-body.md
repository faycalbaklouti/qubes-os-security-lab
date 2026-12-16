### Qubes OS release

4.3.2 (`qubes-core-agent-4.3.48` in `sys-firewall`)

### Brief summary

Malware in a compromised qube can keep network access that the user has just revoked in dom0. When a new rule blocks a TCP port range or ICMP, `sys-firewall` blocks only new connections. On bare-metal Qubes OS 4.3.2, the existing TCP connection to port 18080 still carried data and ping still got replies. A new connection to the same port was refused.

### Steps to reproduce

1. Behind `sys-firewall`, start an AppVM `client`. In it, open a TCP connection to a host on port 18080 and keep sending data. Also run `ping <host>`.
2. In dom0:
   ```
   qvm-firewall client add --before 0 drop proto=tcp dstports=2000-20000
   qvm-firewall client add --before 0 drop proto=icmp
   ```
3. After 5 seconds, run `sudo conntrack -L -s <client IP>` in `sys-firewall` and watch the ping replies and TCP data.

### Expected behavior

The existing TCP connection to port 18080 and the running ping stop, as new connections do.

### Actual behavior

Both conntrack entries remain in `sys-firewall`. The server still receives data on the old connection and ping still gets replies.

### Additional information

The firewall agent compares the port-range bounds with the port as strings (`'2000' <= '18080'` is false). It skips conntrack entries without a destination port, such as ICMP: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L206-L255

The forward chain accepts established connections before the per-qube rules, so the agent must delete those entries. The same code is on `main`. The fix is in QubesOS/qubes-core-agent-linux#704.

Workaround: restart the qube after tightening its rules to end old connections.

[collapsed: Stock firewall qube on bare-metal Qubes OS 4.3.2]

The full log and the run with the fix are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d47653634b869a7b2feed68804ae33acbd801bfe/proofs/QubesOS__qubes-core-agent-linux__704/README.md).

Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
