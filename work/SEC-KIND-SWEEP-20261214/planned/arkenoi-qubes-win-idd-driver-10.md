# Planned retitle and security grounds: arkenoi/qubes-win-idd-driver#10

- **Target URL:** https://github.com/arkenoi/qubes-win-idd-driver/issues/10
- **Target ref:** `arkenoi/qubes-win-idd-driver#10`
- **Old title:** `Testbed kit: tag.Set @anyvm policy lets dev qube escalate to vault, and screenshot service falls back to dom0 windows [bug:low]`
- **New title:** `Testbed kit: tag.Set @anyvm policy lets dev qube escalate to vault, and screenshot service falls back to dom0 windows [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9241de62116739453556b717bd8bf7e5cf6e1441/proofs/arkenoi__qubes-win-idd-driver__11/README.md
- **Root cause category:** `R5-optin-or-narrow-demoted`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Two dom0 isolation bugs affect the optional developer testbed scripts (not the user .noarch.rpm):")

```markdown
Security grounds: a compromised win-idd-mgmt qube can tag any unrelated qube (such as vault) win-idd-testbed via admin.vm.tag.Set @anyvm and run qubes.VMShell there, or capture PNGs of dom0 windows matching a halted testbed qube's name. Priority is low because only optional developer testbed scripts are affected. Shown: on Qubes OS 4.3.2, a management qube got shell in an unrelated qube and captured a dom0 window.
```

## Judge notes

SFX kept as bug:low due to narrow developer-testbed audience; narrow audience lowers priority to low, not kind. 0 comments. Insert paragraph after paragraph 1.
