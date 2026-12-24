# Forged RELATED ICMP errors bypass sys-firewall inter-qube isolation

In \`qubes-core-agent-linux\`, \`network/qubes-ipv4.nft:22-28\` (and \`qubes-ipv6.nft:32\`) places \`ct state established,related accept\` before \`oifgroup 2 counter drop\`. Because Linux netfilter marks ICMP error packets as \`RELATED\` by matching their quoted inner 5-tuple without requiring the outer source IP to match the remote peer, one AppVM behind \`sys-firewall\` can send a forged ICMP error quoting a sibling AppVM's active masqueraded flow straight through \`sys-firewall\` to that sibling AppVM, bypassing \`oifgroup 2 drop\`.

Reference: [https://github.com/QubesOS/qubes-core-agent-linux/blob/b7b82087aaf33042bae818978a7606c12079c11d/network/qubes-ipv4.nft#L22-L28](https://github.com/QubesOS/qubes-core-agent-linux/blob/b7b82087aaf33042bae818978a7606c12079c11d/network/qubes-ipv4.nft#L22-L28)

## Isolated 4-netns BEFORE / AFTER proof

Environment: Linux \`6.8.0-155-generic\`, \`nftables v1.0.9 (Old Doc Yak #3)\`, exact unmodified \`r43\` \`network/qubes-ipv4.nft\`.

Topology: \`ns_a\` (\`10.137.0.10\`, AppVM A, \`vif_a\` group 2), \`ns_b\` (\`10.137.1.20\`, AppVM B, \`vif_b\` group 2), \`ns_fw\` (\`sys-firewall\`, uplink \`198.51.100.1\`), \`ns_up\` (\`198.51.100.5\`, remote UDP server).

- Ordinary ICMP echo control from \`ns_a\` to \`ns_b\` is dropped (\`oifgroup 2 counter packets 1 bytes 32 drop\`).
- Forged ICMP type 3 code 3 from \`ns_a\` (\`outer_src=10.137.0.10\`) to \`198.51.100.1\` quoting \`198.51.100.1:44444 -> 198.51.100.5:9999\` is delivered to \`ns_b\` BEFORE the fix and dropped AFTER inserting \`iifgroup 2 oifgroup 2 ct state related counter drop\` before \`ct state established,related accept\`.
- Legitimate uplink ICMP type 3 code 13 from \`ns_up\` (\`198.51.100.5\`) continues to reach \`ns_b\` in both runs.

\`\`\`text
=== BEFORE_STOCK_R43 ===
RECV outer_src=10.137.0.10 icmp_type=3 icmp_code=3 len=56
RECV outer_src=198.51.100.5 icmp_type=3 icmp_code=13 len=56
		oifgroup 2 counter packets 1 bytes 32 drop
=== FIXED ===
RECV outer_src=198.51.100.5 icmp_type=3 icmp_code=13 len=56
		iifgroup 2 oifgroup 2 ct state related counter packets 1 bytes 56 drop
		oifgroup 2 counter packets 1 bytes 32 drop
\`\`\`

## Untested scope

- Reproduced in isolated Linux network namespaces with the exact shipped \`r43\` \`qubes-ipv4.nft\`, not yet across two booted AppVMs and a live Qubes OS 4.3.2 \`sys-firewall\` qube.
- \`qubes-ipv6.nft\` and \`qubesagent/firewall.py\` (\`qubes-firewall\` table) were source-checked only.
- Note that the attacker must know or guess the victim's active masqueraded 5-tuple (for example, a co-hosted server or NAT port).

Written with AI assistance: Gemini 4 Neon discovered and ranked the lead, Gemini Helium ran the isolated 4-netns BEFORE/AFTER test and wrote this proof note, and no human checked it by hand.

