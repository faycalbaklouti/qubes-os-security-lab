# Planned retitle and security grounds: QubesOS/qvm-create-windows-qube#102

- **Target URL:** https://github.com/QubesOS/qvm-create-windows-qube/pull/102
- **Target ref:** `QubesOS/qvm-create-windows-qube#102`
- **Old title:** `install.sh: verify HEAD signature and clean up on exit/Ctrl-C [bug:mid]`
- **New title:** `install.sh: verify HEAD signature and clean up on exit/Ctrl-C [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88e9672ac7b988d1306fef172418ff465e69eab3/proofs/QubesOS__qvm-create-windows-qube__102/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("install.sh checks the GPG signature of the 2019 root commit only...")

```markdown
Security grounds: a compromised networked qube, an on-path mirror attacker or anyone with repository write access can put an unsigned commit on HEAD so install.sh installs arbitrary code into dom0 /usr/bin despite printing Good signature. Affects users installing this opt-in tool. Shown: on Qubes OS 4.3.2 dom0, stock install.sh copied a tampered HEAD into /usr/bin; this branch stops at git verify-commit HEAD.
```

## Judge notes

Fixes QubesOS/qubes-issues#11392. 0 comments. Insert paragraph after paragraph 1.
