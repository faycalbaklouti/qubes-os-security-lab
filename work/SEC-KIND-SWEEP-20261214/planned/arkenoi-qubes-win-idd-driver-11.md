# Planned retitle and security grounds: arkenoi/qubes-win-idd-driver#11

- **Target URL:** https://github.com/arkenoi/qubes-win-idd-driver/pull/11
- **Target ref:** `arkenoi/qubes-win-idd-driver#11`
- **Old title:** `testbed: scope tag.Set policy and drop dom0 window fallback [bug:low]`
- **New title:** `testbed: scope tag.Set policy and drop dom0 window fallback [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9241de62116739453556b717bd8bf7e5cf6e1441/proofs/arkenoi__qubes-win-idd-driver__11/README.md
- **Root cause category:** `R5-optin-or-narrow-demoted`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Fixes the two optional testbed-kit bugs reported in #10:")

```markdown
Security grounds: a compromised win-idd-mgmt qube can tag an unrelated qube win-idd-testbed via admin.vm.tag.Set @anyvm to get qubes.VMShell there, or capture PNGs of dom0 windows matching a halted testbed qube's name, crossing dom0 isolation boundaries. Priority is low because only optional developer testbed scripts (not the user RPM) are affected. Shown: on Qubes OS 4.3.2, main allowed both; this branch refuses both.
```

## Judge notes

Fixes arkenoi/qubes-win-idd-driver#10. 0 comments. Insert paragraph after paragraph 1.
