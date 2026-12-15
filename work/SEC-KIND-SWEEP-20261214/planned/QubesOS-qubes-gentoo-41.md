# Planned retitle and security grounds: QubesOS/qubes-gentoo#41

- **Target URL:** https://github.com/QubesOS/qubes-gentoo/pull/41
- **Target ref:** `QubesOS/qubes-gentoo#41`
- **Old title:** `qubes.eclass: verify requested tag directly and fix netvm [bug:low]`
- **New title:** `qubes.eclass: verify requested tag directly and fix netvm [sec:low]`
- **Tag change:** `[bug:low]` -> `[sec:low]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e2d9d55a8dfbec26bb12632a44cfbf3d60ab50ba/proofs/QubesOS__qubes-gentoo__41/README.md
- **Root cause category:** `R3-low-prio-default`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("This fixes two problems in the Gentoo overlay...")

```markdown
Security grounds: a malicious Git mirror serving Qubes sources to the Gentoo overlay can point an unsigned newer tag at an older Qubes-signed commit, silently rolling package builds back to an older release. Affects opt-in Gentoo builds only without unsigned code injection, so priority is low. Shown: stock release4.2 accepted unsigned tag v4.2.99 on signed v4.2.37; this PR rejects it.
```

## Judge notes

Fixes QubesOS/qubes-issues#11387. 0 comments. Insert paragraph after paragraph 1.
