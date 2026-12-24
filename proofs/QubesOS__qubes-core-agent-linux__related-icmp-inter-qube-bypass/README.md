# Forged RELATED ICMP error crosses group 2 interfaces with r43 `qubes-ipv4.nft` in a network namespace test

In `qubes-core-agent-linux`, `network/qubes-ipv4.nft:22-28` places `ct state established,related accept` before `oifgroup 2 counter drop`. In an isolated network namespace test, a forged ICMP error from one simulated AppVM quoted another's masqueraded UDP flow and was delivered to that second namespace despite the `oifgroup 2` drop rule.

This is consistent with Linux netfilter classifying an ICMP error as `RELATED` based on its quoted inner 5-tuple, without requiring the outer source IP to match the remote peer.

Reference: [https://github.com/QubesOS/qubes-core-agent-linux/blob/b7b82087aaf33042bae818978a7606c12079c11d/network/qubes-ipv4.nft#L22-L28](https://github.com/QubesOS/qubes-core-agent-linux/blob/b7b82087aaf33042bae818978a7606c12079c11d/network/qubes-ipv4.nft#L22-L28)

## Isolated 4-netns BEFORE / AFTER test

Environment: Linux `6.8.0-155-generic`, `nftables v1.0.9 (Old Doc Yak #3)`, exact unmodified `r43` `network/qubes-ipv4.nft` for the BEFORE run.

Topology:

| Namespace | Role | Address | Interface |
|---|---|---|---|
| `ns_a` | simulated AppVM A | `10.137.0.10` | `vif_a`, group 2 |
| `ns_b` | simulated AppVM B | `10.137.1.20` | `vif_b`, group 2 |
| `ns_fw` | simulated `sys-firewall` | uplink `198.51.100.1` | |
| `ns_up` | remote UDP server | `198.51.100.5` | |

As a control, an ordinary ICMP echo from `ns_a` to `ns_b` was dropped (`oifgroup 2 counter packets 1 bytes 32 drop`).

`ns_a` then sent a forged ICMP type 3 code 3 (`outer_src=10.137.0.10`) to `198.51.100.1`, quoting `198.51.100.1:44444 -> 198.51.100.5:9999`. It was delivered to `ns_b` before the change. It was dropped after inserting this rule before `ct state established,related accept`:

```text
iifgroup 2 oifgroup 2 ct state related counter drop
```

A legitimate uplink ICMP type 3 code 13 from `ns_up` (`198.51.100.5`) reached `ns_b` in both runs.

```text
=== BEFORE_STOCK_R43 ===
RECV outer_src=10.137.0.10 icmp_type=3 icmp_code=3 len=56
RECV outer_src=198.51.100.5 icmp_type=3 icmp_code=13 len=56
		oifgroup 2 counter packets 1 bytes 32 drop
=== FIXED ===
RECV outer_src=198.51.100.5 icmp_type=3 icmp_code=13 len=56
		iifgroup 2 oifgroup 2 ct state related counter packets 1 bytes 56 drop
		oifgroup 2 counter packets 1 bytes 32 drop
```

## Scope and limits

No end-to-end security impact on a deployed Qubes OS system was demonstrated. The test used Linux network namespaces, not two booted AppVMs and a live Qubes OS 4.3.2 `sys-firewall` qube.

The observed result is packet delivery to `ns_b`. The test did not show any effect on the receiving socket or application.

`qubes-ipv6.nft` (see line 32) and `qubesagent/firewall.py` (`qubes-firewall` table) were source-checked only.

An attacker would need to know or guess the victim's active masqueraded 5-tuple (for example, with a co-hosted server or a known NAT port). Obtaining that information was not tested.

Written with AI assistance: Gemini 4 Neon discovered and ranked the lead, Gemini Helium ran the isolated 4-netns BEFORE/AFTER test and wrote the original proof note, Claude Sonnet 5.6 rewrote this proof note, and no human checked it by hand.
