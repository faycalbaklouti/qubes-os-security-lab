# Planned retitle and security grounds: QubesOS/qubes-issues#11376

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11376
- **Target ref:** `QubesOS/qubes-issues#11376`
- **Old title:** `qubes-setup-dnat-to-ns does not flush active port-53 conntrack flows on DNS change or drop [bug:mid]`
- **New title:** `qubes-setup-dnat-to-ns does not flush active port-53 conntrack flows on DNS change or drop [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/45bb8ffe83c50a19f3171df1a3eb1cefc30ea542/proofs/QubesOS__qubes-core-agent-linux__711/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the existing paragraph, before ### Steps to reproduce)

```markdown
Security grounds: a compromised downstream qube keeping a UDP/53 socket or TCP/53 stream open can keep reaching the old DNS server after DNS changes or dnat-dns switches to drop, bypassing the NetVM's updated policy. Affects default Qubes OS 4.3 NetVMs on DNS changes. Shown: on Qubes OS 4.3.2 (4.3.48), an open UDP socket sent 18 queries to the old resolver in drop mode.
```

## Judge notes

Exact parallel to #11321/#704 [sec:mid]; SFX demoted it solely for "Folder 02". 0 comments. Insert paragraph at end of Brief summary.
