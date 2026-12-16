### Qubes OS release

R4.3 (`qubes-core-agent-4.3.48` in `sys-firewall`), and the same code is on `main`

### Brief summary

Malware in a compromised qube can keep sending on connections it opened before the user revoked network access in dom0. When a new rule blocks a TCP port range or ICMP, `sys-firewall` blocks only new connections. A new TCP connection to port 18080 was refused.

### Steps to reproduce

1. Behind `sys-firewall`, start an AppVM `client`. In it, open a TCP connection to a host on port 18080 and keep sending data. Also run `ping <host>`.
2. In dom0:
   ```
   qvm-firewall client add --before 0 drop proto=tcp dstports=2000-20000
   qvm-firewall client add --before 0 drop proto=icmp
   ```
3. After 5 seconds, run `sudo conntrack -L -s <client IP>` in `sys-firewall` and watch the ping replies and TCP data.

### Expected behavior

The existing TCP connection and ping stop.

### Actual behavior

Both conntrack entries remain in `sys-firewall`. The server still receives data on the old connection and ping still gets replies.

### Additional information

The firewall agent compares the port and range bounds as strings (`'2000' <= '18080'` is false). It skips conntrack entries without a destination port, such as ICMP: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L206-L255

The agent must delete these entries because established connections bypass the per-qube rules. QubesOS/qubes-core-agent-linux#704 compares ports numerically and deletes ICMP and other entries without a port.

Workaround: restart the qube after tightening its rules to end old connections.

[collapsed: Stock firewall qube on bare-metal Qubes OS 4.3.2]

The full log and the run with the fix are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/065f3dd9ab39ff52d46c12d625fd0fb1678f5c4e/proofs/QubesOS__qubes-core-agent-linux__704/README.md).

Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
