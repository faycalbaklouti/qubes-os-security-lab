# FACTS: QubesOS/qubes-issues#11321 (issue body rewrite, kind sec:mid, template Bug report)

- Title (set separately, for context only): Tightened firewall rules don't cut a qube's open port-range or ICMP connections [sec:mid]
- What the user sees: after the user tightens the firewall rules of a running qube with `qvm-firewall`, connections the qube opened before keep working when the new rule is a TCP port range (for example `dstports=2000-20000` and an open connection to port 18080) or blocks ICMP; new connections are blocked as expected.
- Security grounds, attacker: malware in a qube (a compromised qube) that opened a network connection before the user changed the qube's firewall rules.
- Security grounds, boundary: the rules are enforced in the firewall qube (sys-firewall), outside the qube, so they should hold against a hostile qube; here the qube keeps network access the user has just revoked in dom0.
- Security grounds, precondition: the user tightens the rules of a running qube that has an open connection matched by a port-range rule whose bounds have a different number of digits than the port, or by a rule that blocks ICMP; the qube firewall is a standard feature and changing rules on a running qube is normal use.
- Security grounds, shown: on bare-metal Qubes OS 4.3.2 with the stock `qubes-core-agent-4.3.48` in the firewall qube, after `drop proto=tcp dstports=2000-20000` and `drop proto=icmp` the server still received 3300 bytes on the old TCP connection and the client still got 33 ping replies, from 5 s after the change until the rules were reset about 21 s later; a new connection to port 18080 was refused.
- Who hits it and when: any qube whose firewall rules are tightened while it runs; the old flows stay open until they end by themselves.
- Steps (1): Behind `sys-firewall`, start an AppVM `client`, open a TCP connection from it to a host on port 18080 and keep sending data, and start `ping <host>` in it.
- Steps (2): In dom0 run `qvm-firewall client add --before 0 drop proto=tcp dstports=2000-20000` and `qvm-firewall client add --before 0 drop proto=icmp`.
- Steps (3): Wait 5 seconds and run `sudo conntrack -L -s <client IP>` in `sys-firewall`; watch the ping and the data on the TCP connection.
- Expected (observation to state): the existing TCP connection to port 18080 and the running ping stop, as new connections do.
- Actual (observation): both conntrack entries stay in the firewall qube, the server keeps receiving data on the old connection and the ping keeps getting replies.
- Cause pointer (one permalink): the firewall agent compares the port-range bounds with the port as strings (`'2000' <= '18080'` is false) and skips conntrack entries without a destination port, such as ICMP: https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L206-L255
- Why it matters for the fix: the forward chain accepts established connections before the per-qube rules, so the agent must delete the newly blocked conntrack entries itself.
- Workaround: restart the qube after tightening its rules, so its old connections end.
- Affected releases: Qubes OS 4.3 (`qubes-core-agent-4.3.48`); the same code is on `main`.
- Our open PR with the fix: QubesOS/qubes-core-agent-linux#704 (it carries the explanation and the before and after runs).
- Proof page (published): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d47653634b869a7b2feed68804ae33acbd801bfe/proofs/QubesOS__qubes-core-agent-linux__704/README.md
- Fold (one, the observed stock run; decisive lines, copy exactly, summary line "Stock firewall qube on bare-metal Qubes OS 4.3.2"):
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
- Below the fold, one line: the full log and the run with the fix are on the proof page.
- Last line of the body, exactly: Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
