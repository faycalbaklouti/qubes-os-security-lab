# Planned retitle and security grounds: QubesOS/qubes-core-agent-linux#714

- **Target URL:** https://github.com/QubesOS/qubes-core-agent-linux/pull/714
- **Target ref:** `QubesOS/qubes-core-agent-linux#714`
- **Old title:** `firewall: match IPv6 protocol with meta l4proto [bug:low]`
- **New title:** `firewall: match IPv6 protocol with meta l4proto [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md
- **Root cause category:** `R5-optin-or-narrow-demoted`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("With IPv6 enabled, firewall rules with proto=tcp, proto=udp or proto=icmp...")

```markdown
Security grounds: a compromised AppVM (via passwordless sudo CAP_NET_RAW) can add an IPv6 Destination Options header to bypass drop proto=udp/tcp/icmp rules in its firewall qube. Priority is low because IPv6 is off by default and allow-list rules are unaffected. Shown: on Qubes OS 4.3.2 (4.3.48), 4/4 PadN UDP and TCP port 80 packets passed drop rules; this commit drops them.
```

## Judge notes

Post-SFX PR (JQ5-B2B) tagged bug:low despite live bare-metal firewall bypass. Only codecov comment. Insert paragraph after paragraph 1.
