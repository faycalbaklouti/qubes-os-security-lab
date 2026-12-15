# Planned retitle and security grounds: QubesOS/qubes-builder-archlinux#83

- **Target URL:** https://github.com/QubesOS/qubes-builder-archlinux/pull/83
- **Target ref:** `QubesOS/qubes-builder-archlinux#83`
- **Old title:** `arch-chroot-lite: keep pacman master key out of the image [bug:high]`
- **New title:** `arch-chroot-lite: keep pacman master key out of the image [sec:high]`
- **Tag change:** `[bug:high]` -> `[sec:high]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6f8cdece3143b2e908cd4374197cf65053374d99/proofs/QubesOS__qubes-builder-archlinux__83/README.md
- **Root cause category:** `R1-no-qsb-support`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Fixes the Arch Linux template build writing the pacman master secret key into the published template image.")

```markdown
Security grounds: anyone who extracts the master secret key from a published Arch template RPM and intercepts mirror traffic, or any AppVM sharing that template, can sign packages pacman trusts under SigLevel = Required. All 8 published R4.2, R4.3 and devel Arch templates are affected. Shown: stock 02f6d3b left the key on disk, and QubesOS/qubes-issues#11350 installed a package signed with it.
```

## Judge notes

Fixes QubesOS/qubes-issues#11350. 0 comments. Insert paragraph after paragraph 1 without modifying existing sentences.
