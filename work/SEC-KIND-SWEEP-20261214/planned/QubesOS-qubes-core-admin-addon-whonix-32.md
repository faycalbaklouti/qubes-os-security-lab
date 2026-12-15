# Planned retitle and security grounds: QubesOS/qubes-core-admin-addon-whonix#32

- **Target URL:** https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32
- **Target ref:** `QubesOS/qubes-core-admin-addon-whonix#32`
- **Old title:** `Enable anon-timezone for Whonix qubes by default [bug:mid]`
- **New title:** `Enable anon-timezone for Whonix qubes by default [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/866c754bd8d5493279f533d9abaa2864783118da/proofs/QubesOS__qubes-core-admin-addon-whonix__32/README.md
- **Root cause category:** `R1-no-qsb-support`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Whonix qubes still get dom0's timezone in QubesDB...")

```markdown
Security grounds: unprivileged software inside a Whonix Workstation or Gateway qube can read /qubes-timezone from QubesDB and learn dom0's local timezone, breaking Whonix's UTC-only anonymity boundary (timezone only, not IP or other dom0 data). Affects every default Qubes-Whonix 4.3 install whose dom0 is not UTC. Shown: on Qubes OS 4.3.2, qubesdb-read /qubes-timezone returned America/New_York on stock 4.3.7 and failed (rc=2) here.
```

## Judge notes

Parent issue QubesOS/qubes-issues#11308 carries `privacy`, `C: Whonix`, `P: default`, `community template`. 0 comments. Insert paragraph after paragraph 1.
