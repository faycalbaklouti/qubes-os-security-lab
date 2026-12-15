# Planned retitle and security grounds: mirage/qubes-mirage-firewall#239

- **Target URL:** https://github.com/mirage/qubes-mirage-firewall/issues/239
- **Target ref:** `mirage/qubes-mirage-firewall#239`
- **Old title:** `OpenBSD-like NetVM (--ipv4-gw): dsthost= rules fail to resolve and unresolved drop rules fail open [bug:mid]`
- **New title:** `OpenBSD-like NetVM (--ipv4-gw): dsthost= rules fail to resolve and unresolved drop rules fail open [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/66c4a7f104d8cc1579e2a4574a5757b3fe668044/proofs/mirage__qubes-mirage-firewall__243-244/244.md
- **Root cause category:** `R5-optin-or-narrow-demoted`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("In the documented OpenBSD-like NetVM topology...")

```markdown
Security grounds: a compromised client qube behind qubes-mirage-firewall can bypass action=drop dsthost=<domain> rules whenever DNS resolution fails (always in the --ipv4-gw OpenBSD-like topology, and on DNS timeouts in normal setups), letting blocked traffic out. Affects setups with drop dsthost= ahead of accept. Shown: on Qubes OS 4.3.2 (mirage/qubes-mirage-firewall#244 test), stock 80bdb884 forwarded TCP SYNs and UDP packets past unresolved drop rules.
```

## Judge notes

Matches sibling mirage/qubes-mirage-firewall#238 [sec:mid]. 1 comment (our own follow-up, no human quotes). Insert paragraph after paragraph 1.
