# Planned retitle and security grounds: QubesOS/qubes-issues#11386

- **Target URL:** https://github.com/QubesOS/qubes-issues/issues/11386
- **Target ref:** `QubesOS/qubes-issues#11386`
- **Old title:** `qubes-builder-gentoo: raw awk on .DIGESTS after gpg --verify accepts unsigned appended hashes [bug:mid]`
- **New title:** `qubes-builder-gentoo: raw awk on .DIGESTS after gpg --verify accepts unsigned appended hashes [sec:mid]`
- **Tag change:** `[bug:mid]` -> `[sec:mid]`
- **Proof permalink:** https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e1343c18943b0476b7109d33bb52690b2bb4d73d/proofs/QubesOS__qubes-builder-gentoo__15/README.md
- **Root cause category:** `R2-folder02-proxy`

## Body insertion (insert only; do not modify any existing or human-quoted sentence)

**Insert as a new paragraph right after:** ### Brief summary (after the existing paragraph, before ### Steps to reproduce)

```markdown
Security grounds: an on-path attacker on plain HTTP can append an unsigned SHA512 hash to any genuine Gentoo-clearsigned file so prepare-chroot-base extracts an arbitrary stage3 tarball as root into the build. Affects opt-in community Gentoo template builds. Shown: stock c668a71 passed gpg --verify and sha512sum on a real Gentoo-signed file plus an appended hash and extracted a modified tarball (QubesOS/qubes-builder-gentoo#15).
```

## Judge notes

0 comments. Community template builder outside QSB support, still a demonstrated OpenPGP bypass. Insert paragraph at end of Brief summary.
