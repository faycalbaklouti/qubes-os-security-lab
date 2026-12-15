# Planned retitle and security grounds: QubesOS/qubes-issues#11387

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11387
- **Target ref:** `QubesOS/qubes-issues#11387`
- **Old title:** `qubes-gentoo: qubes.eclass verifies any tag on the target commit instead of the requested tag [bug:low]`
- **New title:** `qubes-gentoo: qubes.eclass verifies any tag on the target commit instead of the requested tag [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e2d9d55a8dfbec26bb12632a44cfbf3d60ab50ba/proofs/QubesOS__qubes-gentoo__41/README.md
- **Root cause category:** `R3-low-prio-default`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the existing paragraph, before ### Steps to reproduce)

```markdown
Security grounds: a malicious Git mirror serving Qubes sources to the Gentoo overlay can point an unsigned newer tag at an older Qubes-signed commit and force a silent rollback to an older release. Priority is low because this hits opt-in Gentoo overlay builds only and cannot inject unsigned code. Shown: stock qubes.eclass (b166e173) accepted unsigned tag v4.2.99 on signed v4.2.37.
```

## Judge notes

0 comments. Insert paragraph at end of Brief summary.
