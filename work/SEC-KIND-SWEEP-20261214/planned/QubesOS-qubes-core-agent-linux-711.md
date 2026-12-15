# Planned retitle and security grounds: QubesOS/qubes-core-agent-linux#711

- **Target URL:** https://github.com/QubesOS/qubes-core-agent-linux/pull/711
- **Target ref:** `QubesOS/qubes-core-agent-linux#711`
- **Old title:** `network: flush port-53 conntrack flows on DNS DNAT change [bug:mid]`
- **New title:** `network: flush port-53 conntrack flows on DNS DNAT change [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45bb8ffe83c50a19f3171df1a3eb1cefc30ea542/proofs/QubesOS__qubes-core-agent-linux__711/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("When a NetVM's DNS servers change or dnat-dns switches to drop...")

```markdown
Security grounds: a compromised downstream qube keeping a UDP/53 socket or TCP/53 stream open can keep reaching the old DNS server after DNS changes or dnat-dns switches to drop, bypassing the NetVM's updated policy. Affects default Qubes OS 4.3 NetVMs. Shown: on Qubes OS 4.3.2 (4.3.48), 20 drop-mode UDP queries and 24 TCP/53 messages reached the old resolver; this PR stops them.
```

## Judge notes

Fixes QubesOS/qubes-issues#11376. Only codecov comment. Insert paragraph after paragraph 1.
