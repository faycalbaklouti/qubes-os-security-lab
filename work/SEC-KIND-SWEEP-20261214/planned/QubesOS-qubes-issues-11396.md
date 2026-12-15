# Planned retitle and security grounds: QubesOS/qubes-issues#11396

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11396
- **Target ref:** `QubesOS/qubes-issues#11396`
- **Old title:** `split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions [bug:mid]`
- **New title:** `split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b40a2fe1af5542cf8d406b1f098b27d43bb0c4d/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the existing paragraph, before ### Steps to reproduce)

```markdown
Security grounds: a compromised client qube allowed to call qubes.SshAgent on a Fedora vault can get SSH signatures without confirmation (-c), after expiry (-t) or for disallowed hosts (-h), bypassing the vault's key restrictions. Affects opt-in qubes-split-ssh on SELinux-enforcing Fedora vaults at boot. Shown: on Qubes OS 4.3.2 (1.1.0), a client signed freely with -c, expired -t and -h keys.
```

## Judge notes

SFX explicitly rejected `sec` only because it was "Not in a tracker advisory". 0 comments. Insert paragraph at end of Brief summary.
