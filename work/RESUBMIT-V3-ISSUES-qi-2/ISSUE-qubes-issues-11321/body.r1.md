### Qubes OS release

4.3.2 (`qubes-core-agent-4.3.48` in `sys-firewall`)

### Brief summary

Malware in a compromised qube can keep network access that the user has just revoked in dom0. When the new firewall rule is a TCP port range or blocks ICMP, `sys-firewall` leaves the qube's existing connections open and blocks only new ones. I tested this on bare-metal Qubes OS 4.3.2 and added `drop proto=tcp dstports=2000-20000` and `drop proto=icmp`. An old TCP connection to port 18080 kept carrying data and a running ping kept getting replies. A new connection to port 18080 was refused.

### Steps to reproduce

1. Behind `sys-firewall`, start an AppVM `client`. In it, open a TCP connection to a host on port 18080 and keep sending data. Also run `ping <host>`.
2. In dom0:
   ```
   qvm-firewall client add --before 0 drop proto=tcp dstports=2000-20000
   qvm-firewall client add --before 0 drop proto=icmp
   ```
3. Wait 5 seconds. Then run `sudo conntrack -L -s <client IP>` in `sys-firewall`, and watch the ping and the data on the TCP connection.

### Expected behavior

The existing TCP connection to port 18080 and the running ping stop, as new connections do.

### Actual behavior

Both conntrack entries stay in `sys-firewall`, the server keeps receiving data on the old connection, and the ping keeps getting replies.

### Additional information

The firewall agent compares the port-range bounds with the port as strings (`'2000' <= '18080'` is false). It also skips conntrack entries that have no destination port, such as ICMP: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L206-L255

The forward chain accepts established connections before the per-qube rules, so the agent has to delete those entries itself. The same code is on `main`. The fix is in QubesOS/qubes-core-agent-linux#704.

Workaround: restart the qube after you tighten its rules, so its old connections end.

<details><summary>Stock firewall qube on bare-metal Qubes OS 4.3.2</summary>

```
qubes-core-agent-4.3.48-1.fc44.x86_64
### tighten: drop tcp 2000-20000 and drop icmp, at the top of the list
### phase 2: 15 s window starting 4 s after tightening
server bytes received in window: 3100
[conntrack in fw for the old flows]
tcp      6 src=10.137.0.13 dst=10.137.0.8 sport=37206 dport=18080 src=10.137.0.8 dst=10.137.0.10 sport=18080 dport=37206 [OFFLOAD] mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=2
icmp     1 29 src=10.137.0.13 dst=10.137.0.8 type=8 code=0 id=48937 src=10.137.0.8 dst=10.137.0.10 type=0 code=0 id=48937 mark=0 secctx=system_u:object_r:unlabeled_t:s0 use=1
### new connection after tightening (expect refused/timeout on both stock and patched)
OSError: [Errno 113] No route to host
server: receives between tighten+5s and reset: 33 bytes: 3300
client: ping replies between tighten+5s and reset: 33
```

</details>

The full log and the run with the fix are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d47653634b869a7b2feed68804ae33acbd801bfe/proofs/QubesOS__qubes-core-agent-linux__704/README.md).

Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
