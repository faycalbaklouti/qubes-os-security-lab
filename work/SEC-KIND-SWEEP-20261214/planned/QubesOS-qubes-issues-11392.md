# Planned retitle and security grounds: QubesOS/qubes-issues#11392

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11392
- **Target ref:** `QubesOS/qubes-issues#11392`
- **Old title:** `qvm-create-windows-qube: install.sh checks signature of 2019 root commit instead of HEAD [bug:mid]`
- **New title:** `qvm-create-windows-qube: install.sh checks signature of 2019 root commit instead of HEAD [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88e9672ac7b988d1306fef172418ff465e69eab3/proofs/QubesOS__qvm-create-windows-qube__102/README.md
- **Root cause category:** `R4-stale-pre-e2e`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the existing paragraph, before ### Steps to reproduce)

```markdown
Security grounds: a compromised networked qube, an on-path mirror attacker or anyone with repository write access can append an unsigned commit above the 2019 root commit and install arbitrary code into dom0 /usr/bin. Affects users installing this opt-in tool via install.sh. Shown: on Qubes OS 4.3.2 dom0 (QubesOS/qvm-create-windows-qube#102), stock install.sh printed Good signature and copied a tampered HEAD into /usr/bin.
```

## Judge notes

SFX predated the live dom0 E2E proof in #102 and narrowed attacker to repo write access only. 0 comments. Insert paragraph at end of Brief summary.
