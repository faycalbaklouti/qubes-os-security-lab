# Planned retitle and security grounds: QubesOS/qubes-issues#11350

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11350
- **Target ref:** `QubesOS/qubes-issues#11350`
- **Old title:** `Arch Linux template: pacman master secret key is in the published template image [bug:high]`
- **New title:** `Arch Linux template: pacman master secret key is in the published template image [sec:high]`
- **Tag change:** `[bug:high]` -> `[sec:high]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c328f77f5bc8573f246f78cc259cf38d57744343/proofs/QubesOS__qubes-issues__11350/README.md
- **Root cause category:** `R1-no-qsb-support`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the existing paragraph, before ### Steps to reproduce)

```markdown
Security grounds: anyone who copies the master secret key from the public Arch template RPM and intercepts mirror traffic, or any AppVM sharing that template, can sign packages pacman accepts under SigLevel = Required. All 8 published R4.2, R4.3 and devel Arch templates since f077e5e are affected. Shown: on Qubes OS 4.3.2 (202608190001), pacman installed a package signed with that key.
```

## Judge notes

Maintainers applied labels `security` and `P: major`. Community template outside QSB support, still demonstrated security impact for every user of the template. Insert paragraph only; keep all existing text and comments untouched (none of the 11 comments quotes Brief summary).
