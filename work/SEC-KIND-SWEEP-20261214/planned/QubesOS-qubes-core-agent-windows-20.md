# Planned retitle and security grounds: QubesOS/qubes-core-agent-windows#20

- **Target URL:** https://github.com/QubesOS/qubes-core-agent-windows/pull/20
- **Target ref:** `QubesOS/qubes-core-agent-windows#20`
- **Old title:** `open-url: open only http(s)/ftp URLs, bound line length [bug:mid]`
- **New title:** `open-url: open only http(s)/ftp URLs, bound line length [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65c536021bf3a05a4cc87363cf525475de549c21/proofs/QubesOS__qubes-core-agent-windows__20/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("In a Windows qube, open-url.exe passed up to 4096 bytes from the calling qube...")

```markdown
Security grounds: a compromised calling qube permitted to call qubes.OpenURL on a Windows qube (default prompts omit the URL; @dispvm is allowed without prompt) can start local executables in the target Windows qube. Affects opt-in Qubes Windows Tools installs. Shown: on Qubes OS 4.3.2 with QWT 4.3.0-1 in Windows 11, a Fedora qube started Calculator and cmd.exe; this branch refuses both.
```

## Judge notes

Fixes QubesOS/qubes-issues#11363; already approved by @omeg. 0 issue comments (2 reviews, no body quotes). Insert paragraph after paragraph 1.
