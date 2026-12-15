# Planned retitle and security grounds: QubesOS/qubes-antievilmaid#49

- **Target URL:** https://github.com/QubesOS/qubes-antievilmaid/pull/49
- **Target ref:** `QubesOS/qubes-antievilmaid#49`
- **Old title:** `aem: validate label, refuse symlinks, harden mounts [bug:mid]`
- **New title:** `aem: validate label, refuse symlinks, harden mounts [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/188922135a5ae3c132b8f35b8982ab7b86999a52/proofs/QubesOS__qubes-antievilmaid__49/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("The AEM scripts only check that the AEM device label starts with aem...")

```markdown
Security grounds: an attacker with physical access to the AEM USB stick can set a label with / or symlinks so dom0 mounts the stick over /usr/lib, rewrites dom0 directories or moves /var/lib/qubes. Affects opt-in Anti-Evil-Maid setups. Shown: in a booted Fedora 41 LUKS2 + TPM 2.0 VM with signed anti-evil-maid 4.2.1, stock mounted over /usr/lib and moved /var/lib/qubes; this PR blocks both.
```

## Judge notes

Fixes QubesOS/qubes-issues#11382. 0 comments. Insert paragraph after paragraph 1.
