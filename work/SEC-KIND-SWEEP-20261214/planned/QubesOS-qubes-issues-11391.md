# Planned retitle and security grounds: QubesOS/qubes-issues#11391

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11391
- **Target ref:** `QubesOS/qubes-issues#11391`
- **Old title:** `qubes-builderv2: ISO builder does not verify RPM signatures on downloaded templates [bug:mid]`
- **New title:** `qubes-builderv2: ISO builder does not verify RPM signatures on downloaded templates [sec:high]`
- **Tag change:** `[bug:mid]` -> `[sec:high]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/67b0b2e64e144b93ead23a730c735c40f9f2026e/proofs/QubesOS__qubes-builderv2__273/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the existing paragraph, before ### Steps to reproduce)

```markdown
Security grounds: an on-path attacker on plain HTTP or a compromised mirror can slip an unsigned or wrong-key template RPM into a signed Qubes ISO built with cache.templates, where first-boot runs --nogpgcheck. Affects ISO builds only (published R4.3.0 to R4.3.2 ISOs checked valid). Shown: stock 12fc331b make iso-templates-cache accepted unsigned, tampered and Fedora-signed template RPMs.
```

## Judge notes

Maintainers applied labels `security` and `P: major`; [sec:high] matches `P: major`. 8 comments (ryrona2, marmarek); none quotes Brief summary. Insert paragraph only.
