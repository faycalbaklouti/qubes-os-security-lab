# Planned retitle and security grounds: QubesOS/qubes-builderv2#273

- **Target URL:** https://github.com/QubesOS/qubes-builderv2/pull/273
- **Target ref:** `QubesOS/qubes-builderv2#273`
- **Old title:** `installer: verify RPM signatures on downloaded templates [bug:mid]`
- **New title:** `installer: verify RPM signatures on downloaded templates [sec:high]`
- **Tag change:** `[bug:mid]` -> `[sec:high]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/67b0b2e64e144b93ead23a730c735c40f9f2026e/proofs/QubesOS__qubes-builderv2__273/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Verify RPM OpenPGP signatures on template RPMs downloaded in iso-templates-cache...")

```markdown
Security grounds: an on-path attacker on plain HTTP or a compromised mirror can inject an unsigned or wrong-key template RPM into a signed Qubes ISO built with cache.templates, installed later with --nogpgcheck. Affects ISO builds using cache.templates (published R4.3.0 to R4.3.2 ISOs verified signed). Shown: stock make iso-templates-cache cached unsigned and Fedora-signed template RPMs with rc=0.
```

## Judge notes

Fixes QubesOS/qubes-issues#11391; matches its [sec:high] and `P: major` label. Only codecov comment. Insert paragraph after paragraph 1.
