# Planned retitle and security grounds: QubesOS/qubes-issues#11382

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11382
- **Target ref:** `QubesOS/qubes-issues#11382`
- **Old title:** `qubes-antievilmaid: ext4 label prefix check allows path traversal (aem/../../../...) during seal and unseal [bug:mid]`
- **New title:** `qubes-antievilmaid: ext4 label prefix check allows path traversal (aem/../../../...) during seal and unseal [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/188922135a5ae3c132b8f35b8982ab7b86999a52/proofs/QubesOS__qubes-antievilmaid__49/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the existing paragraph, before ### Steps to reproduce)

```markdown
Security grounds: an attacker with physical access to the AEM USB stick can set an ext4 label like aem/../../../lib or plant symlinks so dom0 mounts the stick over /usr/lib or rewrites dom0 directories, breaking AEM's trust boundary. Affects opt-in Anti-Evil-Maid setups. Shown: in a booted Fedora 41 LUKS2 + TPM 2.0 VM running signed anti-evil-maid 4.2.1 (QubesOS/qubes-antievilmaid#49), stock mounted the stick over /usr/lib.
```

## Judge notes

SFX ran before #49's booted VM + TPM 2.0 E2E proof landed. 0 comments. Insert paragraph at end of Brief summary.
