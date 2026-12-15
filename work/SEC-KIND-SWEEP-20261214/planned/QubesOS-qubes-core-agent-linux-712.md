# Planned retitle and security grounds: QubesOS/qubes-core-agent-linux#712

- **Target URL:** https://github.com/QubesOS/qubes-core-agent-linux/pull/712
- **Target ref:** `QubesOS/qubes-core-agent-linux#712`
- **Old title:** `archlinux: remediate leaked pacman master key on upgrade [bug:high]`
- **New title:** `archlinux: remediate leaked pacman master key on upgrade [sec:high]`
- **Tag change:** `[bug:high]` -> `[sec:high]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2fae82546b84e4658b259ca82d71b945f1c06777/proofs/QubesOS__qubes-core-agent-linux__712/README.md
- **Root cause category:** `R1-no-qsb-support`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Published Arch templates ship the pacman master secret key on disk...")

```markdown
Security grounds: any AppVM sharing a published Arch template, or anyone who copies the key from the public RPM and intercepts mirror traffic, can forge pacman signatures trusted by sibling AppVMs and the template. All 8 published R4.2, R4.3 and devel Arch templates are affected. Shown: on Qubes OS 4.3.2 (202608190001), a signature forged in one AppVM verified in a sibling AppVM before upgrade.
```

## Judge notes

Remediation PR for QubesOS/qubes-issues#11350. Only codecov bot comment. Insert paragraph after paragraph 1.
