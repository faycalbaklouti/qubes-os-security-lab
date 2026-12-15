# Planned retitle and security grounds: QubesOS/qubes-core-admin#1021

- **Target URL:** https://github.com/QubesOS/qubes-core-admin/pull/1021
- **Target ref:** `QubesOS/qubes-core-admin#1021`
- **Old title:** `block: attach a read-only device read-only when it is required [bug:low]`
- **New title:** `block: attach a read-only device read-only when it is required [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a11cde0bd004b06e66046526b533b04fc46a7807/proofs/QubesOS__qubes-core-admin__required-block-ro-and-busy/README.md
- **Root cause category:** `R5-optin-or-narrow-demoted`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("A block device that its backend reports read-only (mode=r) is attached writable...")

```markdown
Security grounds: a compromised frontend qube with a --required assignment of a backend read-only (mode=r) block device can overwrite that device across the frontend-to-backend integrity boundary. Priority is low because this needs --required without --ro and a blockdev --setro backend. Shown: on Qubes OS 4.3.2 (4.3.53), the guest overwrote the backend file; with this change writes fail with EPERM.
```

## Judge notes

Post-SFX PR (EXP-U2-sub) tagged bug:low despite live bare-metal storage integrity break. Only codecov comment. Insert paragraph after paragraph 1.
