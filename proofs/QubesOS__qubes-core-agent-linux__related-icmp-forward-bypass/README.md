# Qubes firewall accepts forged related ICMP from a qube with a drop-all policy

A qube with a single drop rule in its Qubes firewall policy can send an ICMP Destination Unreachable packet through its NetVM to a sibling qube. The packet is addressed to the uplink address of the firewall qube and embeds the active NATted UDP flow tuple of the sibling. Conntrack marks it related, the firewall accepts it, and DNAT delivers it inside the sibling qube.

The IPv4 and IPv6 forward chains evaluate the established and related conntrack accept rule before the output-group 2 drop. The per-qube firewall tables come from `qubesagent/firewall.py`. The IPv4 table is `table ip qubes-firewall` and the IPv6 table is `table ip6 qubes-firewall`. Each table evaluates `ct state established,related accept` before `jump qubes-forward`. That accept rule is at line 661 on release4.3 at `e1cf5585c03149ec9e331983515b0431779f2da0` and line 685 on main at `b7b82087aaf33042bae818978a7606c12079c11d`. Upstream main has the same rule order in `network/qubes-ipv4.nft` and `network/qubes-ipv6.nft`. This order explains why the forged packet also passed the qube's `qvm-firewall` drop rule.

## Environment

On Qubes OS 4.3.2, dom0 ran `qubes-core-dom0-4.3.51-1.fc41.noarch` on Xen 4.19.5. The fedora-44-xfce guests ran `qubes-core-agent-4.3.47-1.fc44.x86_64` and `qubes-core-agent-networking-4.3.47-1.fc44.noarch`. The firewall qube is `test-fw`. The client qubes are `test-vma` and `test-vmb`. Memory deduplication (KSM) was off, with `/sys/kernel/mm/ksm/run` at 0.

## Scope

The ordering is present in R4.3 and R4.4. The live runs used R4.3, and R4.4 (main) was verified by code inspection only.

## Live result

`qvm-firewall test-vma` contained one rule: `0 drop - - - - - - -`.

For IPv4, the drop-all qube sent ICMP type 3 code 1 to the uplink address of the firewall qube, 198.51.100.1. The packet carried the active NATted UDP flow tuple of the sibling qube. The IPv4 packet arrived inside `test-vmb`:

```
RECV_ICMP4 from=10.137.0.19 type=3 code=1 marker=True
IPV4_RESULT got_forged=1
```

For IPv6, it sent ICMPv6 type 1 code 3 to 2001:db8:99::1 with an active NATted UDP flow of the sibling qube. The IPv6 packet arrived inside `test-vmb`:

```
RECV_ICMP6 from=fd09:24ef:4179::a89:13 type=1 code=3 marker=True
IPV6_RESULT got_forged=1
```

The recorded post-fix test re-tested IPv4 only. It added `iifgroup 2 oifgroup 2 counter drop` at the top of the IPv4 forward chain on the firewall qube. The counter recorded 3 packets and 246 bytes dropped, and nothing arrived in `test-vmb`. IPv6 was not re-tested after the rule change in this log. The sender script sent 3 test packets per invocation before printing `VMA_SENT_IPV4`. The echo banner in the log at that step says `oifgroup 2 drop`. The chain listing shows the applied rule as `iifgroup 2 oifgroup 2 counter drop`.

After the rule change, a ping from `test-vmb` to 198.51.100.1, the firewall qube's own uplink address, still passed with 1 packet transmitted, 1 received, and 0% packet loss. This ping reaches the firewall qube's input chain, not its forward chain. Forwarded outbound traffic through the forward chain was not checked in this trace.

## Files

`live-qubes432-before-after.log` contains the complete output from the two live runs on Qubes OS 4.3.2. The file includes the before-fix traces, the NAT-translated ICMP test, the rule change, the drop counters, and the ping check.

Written with AI assistance: this proof README was written by Claude Sonnet 5.6 from the recorded live output and reviewed by `ai-gateway/gemini/gemini-4-neon`.
