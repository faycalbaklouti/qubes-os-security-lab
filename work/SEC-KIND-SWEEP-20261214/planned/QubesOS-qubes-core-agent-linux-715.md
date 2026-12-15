# Planned retitle and security grounds: QubesOS/qubes-core-agent-linux#715

- **Target URL:** https://github.com/QubesOS/qubes-core-agent-linux/pull/715
- **Target ref:** `QubesOS/qubes-core-agent-linux#715`
- **Old title:** `qubes-open: refuse to open desktop entries [bug:mid]`
- **New title:** `qubes-open: refuse to open desktop entries [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd09e801f9a4bca6ba639a3c441d1afec12084c0/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md
- **Root cause category:** `R5-optin-or-narrow-demoted`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("On Xfce templates, a qube that may call qubes.OpenInVM on another qube...")

```markdown
Security grounds: a compromised calling qube can send a *.desktop file when a user approves a qubes.OpenInVM prompt (which hides the filename) for a persistent Xfce qube, executing commands there even with --view-only. Affects default Fedora and Debian Xfce templates. Shown: on Qubes OS 4.3.2, qvm-open-in-vm --view-only report.desktop ran Exec= commands in fedora-44-xfce and debian-13-xfce targets.
```

## Judge notes

Post-SFX PR (JQ16-U12) that missed `sec` tag despite live cross-qube code execution proof. Only codecov comment. Insert paragraph after paragraph 1.
