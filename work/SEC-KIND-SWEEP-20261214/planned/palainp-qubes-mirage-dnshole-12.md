# Planned retitle and security grounds: palainp/qubes-mirage-dnshole#12

- **Target URL:** https://github.com/palainp/qubes-mirage-dnshole/issues/12
- **Target ref:** `palainp/qubes-mirage-dnshole#12`
- **Old title:** `Client ingress lacks source-IP anti-spoofing and NAT-cache hits skip DNS filtering [bug:mid]`
- **New title:** `Client ingress lacks source-IP anti-spoofing and NAT-cache hits skip DNS filtering [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/08047201c706a216017d33145d4b82902788787a/proofs/palainp__qubes-mirage-dnshole__14/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Two issues in qubes-mirage-dnshole (2ea93b74):")

```markdown
Security grounds: a compromised client qube behind qubes-mirage-dnshole can reuse a UDP source port to bypass both the blocklist and --pass=true allowlist, or spoof another client's source IP, breaking DNS filtering and client isolation. Affects every qubes-mirage-dnshole setup. Shown: on Qubes OS 4.3.2 (tested against palainp/qubes-mirage-dnshole#14), stock 2ea93b74 resolved blocked/unlisted names from port 53111 and processed spoofed-source queries.
```

## Judge notes

SFX ran when only shim harness existed; now proven live on bare-metal Qubes OS 4.3.2 against #14. 1 comment (@palainp, no body quotes). Insert paragraph after paragraph 1.
