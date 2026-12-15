# Planned retitle and security grounds: QubesOS/qubes-issues#11364

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11364
- **Target ref:** `QubesOS/qubes-issues#11364`
- **Old title:** `Qubes Windows Tools: qubes.OpenInVM executes .exe and .bat files sent by the calling qube [bug:mid]`
- **New title:** `Qubes Windows Tools: qubes.OpenInVM executes .exe and .bat files sent by the calling qube [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the third paragraph, before ### Steps to reproduce)

```markdown
Security grounds: a compromised calling qube can send a .bat or .exe when a user approves a qubes.OpenInVM prompt (which hides the filename) for a persistent Windows qube, running code in the target qube. Affects opt-in Qubes Windows Tools installs. Shown: on Qubes OS 4.3.2 with QWT 4.3.0-1 in Windows 11 (QubesOS/qubes-core-agent-windows#21), qvm-open-in-vm payload.bat launched Calculator and wrote a file.
```

## Judge notes

SFX ran before #21 landed its live Windows 11 E2E proof. 4 comments (@Atrate quoted "Executable and script types are refused rather than executed" from Expected behavior); do NOT edit Expected behavior or any existing sentence, insert paragraph only at end of Brief summary.
