# Planned retitle and security grounds: QubesOS/qubes-issues#11358

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11358
- **Target ref:** `QubesOS/qubes-issues#11358`
- **Old title:** `Paranoid backup restore can leave backup-restore-mgmt on a restored qube [bug:mid]`
- **New title:** `Paranoid backup restore can leave backup-restore-mgmt on a restored qube [sec:low]`
- **Tag change:** `[bug:mid]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd4738b4c79bb6e577852dd62aece31ed8cc2d2c/proofs/QubesOS__qubes-core-admin-client__543/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the existing second paragraph, before ### Steps to reproduce)

```markdown
Security grounds: whoever prepared an untrusted backup restored with --paranoid-mode can leave backup-restore-mgmt on a restored qube, granting it dom0 Admin API rights (admin.vm.List, admin.vm.Create.*) across paranoid mode's isolation boundary. Paranoid restore is a rare CLI-only path, so priority is low. Shown: on Qubes OS 4.3.2 (QubesOS/qubes-core-admin-client#543), a restored qube kept the tag and ran admin.vm.List.
```

## Judge notes

Aligns with companion PR QubesOS/qubes-core-admin#1032 [sec:low] (`Fixes QubesOS/qubes-issues#11358`) and PRIO-PARANOID rarity calibration. 0 comments. Also fixes priority from mid to low.
