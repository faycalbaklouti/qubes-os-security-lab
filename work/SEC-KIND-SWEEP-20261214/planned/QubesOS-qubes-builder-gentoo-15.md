# Planned retitle and security grounds: QubesOS/qubes-builder-gentoo#15

- **Target URL:** https://github.com/QubesOS/qubes-builder-gentoo/pull/15
- **Target ref:** `QubesOS/qubes-builder-gentoo#15`
- **Old title:** `prepare-chroot-base: use HTTPS and parse gpg --decrypt [bug:mid]`
- **New title:** `prepare-chroot-base: use HTTPS and parse gpg --decrypt [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e1343c18943b0476b7109d33bb52690b2bb4d73d/proofs/QubesOS__qubes-builder-gentoo__15/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** Paragraph 1 ("Someone on the network path can make prepare-chroot-base accept and extract (as root)...")

```markdown
Security grounds: an on-path attacker on plain HTTP can append an unsigned SHA512 hash to a genuine Gentoo-clearsigned file so prepare-chroot-base extracts an arbitrary stage3 tarball as root into the template build. Affects opt-in community Gentoo builds. Shown: stock c668a71 accepted the appended hash and extracted a modified stage3 with rc=0; this PR rejects it with rc=1.
```

## Judge notes

Fixes QubesOS/qubes-issues#11386. 0 comments. Insert paragraph after paragraph 1.
