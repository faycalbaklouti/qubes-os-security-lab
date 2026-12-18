1. This is an audit of the third-party `qubes-core-wg` WireGuard gateway. It documents a configuration injection flaw that can expose downstream traffic, seven other findings, and the evidence for the fixes merged upstream.

2. Anyone who imports an untrusted WireGuard configuration into a gateway built from `bbcbd6f` or earlier can let the configuration supplier change the gateway's firewall rules. The namespace lab showed cleartext traffic leaving the gateway while the tunnel appeared healthy. Bare-metal tests confirmed rule injection but did not demonstrate that leak.

3. The patch validates configuration fields before changing the firewall, clears stale connections when switching VPNs, and fixes several filtering, packaging and network interface issues. It preserves downstream users' ability to choose their own DNS resolvers through the tunnel.

4. Rejecting malformed input before changing the firewall keeps the previous tunnel working. Forcing all DNS traffic to the VPN resolver broke DNS-over-TLS and local resolvers without preventing any demonstrated leak.

5. I'd check which upstream commit or release contains the fix so users can identify a safe build. I'd also check whether the hardware results table distinguishes v1 from v2 clearly enough, and whether the configuration check covers everything the vulnerable parser accepts. The instructions refer to an injected test configuration above, but I see only an example of the checker's output.

6. I would have skimmed these sentences:

   - “The v2 image also refused the injected `DNS =` line.”
   - “Whoever supplies the `.conf` file you import can inject rules, including your VPN provider.”
   - “These come from [`Trace 60`](../traces/60-baremetal-qubes-core-wg-v2-pvh-dns-conntrack-injection.txt).”
   - “v2 changes three files over v1 (+23/-16 lines).”
   - “Traces 60 and 63 cover the bare-metal v2 checks listed above.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. Yes, if it were collapsed. The distinction between proving rule injection and observing a cleartext leak matters to the security claim. The visible “What was tested and what wasn't” section supplies that distinction, so I wouldn't need another fold repeating it.
