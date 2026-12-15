# Planned retitle and security grounds: QubesOS/qubes-core-agent-windows#21

- **Target URL:** https://github.com/QubesOS/qubes-core-agent-windows/pull/21
- **Target ref:** `QubesOS/qubes-core-agent-windows#21`
- **Old title:** `vm-file-editor: fix temp path separator and use an explicit editor [bug:mid]`
- **New title:** `vm-file-editor: fix temp path separator and use an explicit editor [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("In a Windows qube, qubes.OpenInVM (vm-file-editor.exe) saved the received file...")

```markdown
Security grounds: a compromised calling qube can send a .bat or .exe when a user approves a qubes.OpenInVM prompt (which omits the filename) for a persistent Windows qube, running commands in the target qube. Affects opt-in Qubes Windows Tools installs. Shown: on Qubes OS 4.3.2 with QWT 4.3.0-1 in Windows 11, qvm-open-in-vm payload.bat launched Calculator; this branch opens it in Notepad.
```

## Judge notes

Fixes QubesOS/qubes-issues#11364; implements @omeg's requested explicit-editor approach. 2 comments (no body quotes). Insert paragraph after paragraph 1.
