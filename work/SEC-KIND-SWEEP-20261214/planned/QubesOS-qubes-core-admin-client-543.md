# Planned retitle and security grounds: QubesOS/qubes-core-admin-client#543

- **Target URL:** https://github.com/QubesOS/qubes-core-admin-client/pull/543
- **Target ref:** `QubesOS/qubes-core-admin-client#543`
- **Old title:** `backup: drop restore-only tags from restored qubes [bug:mid]`
- **New title:** `backup: drop restore-only tags from restored qubes [sec:low]`
- **Tag change:** `[bug:mid]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fd4738b4c79bb6e577852dd62aece31ed8cc2d2c/proofs/QubesOS__qubes-core-admin-client__543/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("During a paranoid-mode restore, the DisposableVM may set tags on the qubes it restores...")

```markdown
Security grounds: whoever prepared an untrusted backup restored with --paranoid-mode can leave backup-restore-mgmt on a restored qube, granting dom0 Admin API rights (admin.vm.List, admin.vm.Create.*) across paranoid mode's isolation boundary. Paranoid restore is a rare CLI-only path, so priority is low. Shown: on Qubes OS 4.3.2 (4.3.36), a restored qube kept the tag and ran admin.vm.List; this change removes it.
```

## Judge notes

Companion to QubesOS/qubes-issues#11358 and QubesOS/qubes-core-admin#1032 [sec:low]. 0 comments. Insert paragraph after paragraph 1.
