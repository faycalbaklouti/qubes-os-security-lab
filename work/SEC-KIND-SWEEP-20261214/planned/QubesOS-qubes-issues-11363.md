# Planned retitle and security grounds: QubesOS/qubes-issues#11363

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11363
- **Target ref:** `QubesOS/qubes-issues#11363`
- **Old title:** `Qubes Windows Tools: qubes.OpenURL starts local programs in the target Windows qube [bug:mid]`
- **New title:** `Qubes Windows Tools: qubes.OpenURL starts local programs in the target Windows qube [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65c536021bf3a05a4cc87363cf525475de549c21/proofs/QubesOS__qubes-core-agent-windows__20/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the second paragraph, before ### Steps to reproduce)

```markdown
Security grounds: a compromised calling qube permitted to call qubes.OpenURL on a Windows qube (prompted without showing the URL, or allowed to @dispvm) can launch local executables in the target Windows qube. Affects opt-in Qubes Windows Tools installs. Shown: on Qubes OS 4.3.2 with QWT 4.3.0-1 in Windows 11 (QubesOS/qubes-core-agent-windows#20), a Fedora qube started calc.exe and cmd.exe.
```

## Judge notes

SFX ran before #20 landed its live Windows 11 E2E proof; @omeg has since approved #20. 0 comments. Insert paragraph at end of Brief summary.
