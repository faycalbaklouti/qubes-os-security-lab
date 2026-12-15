# EXP-U1-sub: judge, maintainer-view review and submission of EXP-U1-01 and EXP-U1-02

## Submitted

| Item | URL | Signed commit | Proof |
|---|---|---|---|
| Issue (Bug report template, P: default, type Bug) | https://github.com/QubesOS/qubes-issues/issues/11404 | | proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys @ 7791020 |
| PR installer `50-qubes.ks` [sec:mid] | https://github.com/QubesOS/qubes-anaconda/pull/42 | a068a9af146b22dd6815ceebff8e99fdad32eab4 | same |
| PR `qubes-release.spec.in` [sec:mid] | https://github.com/QubesOS/qubes-qubes-release/pull/38 | b15804d8c85a8284884bb9496abf098b635af454 | same |
| PR `qubes-receive-updates` lock [bug:low] | https://github.com/QubesOS/qubes-core-admin-linux/pull/254 | fd8c3383d481e929df22a7cad468f0b66472938a | proofs/QubesOS__qubes-core-admin-linux__receive-updates-lock @ 7791020 |
| Edit in place | qubes-issues#11391 comment 7653161834 (parenthetical -> #11404; nobody had replied to it) | | |

Proof permalinks (tracker 779102089275f4e81626813a7795ce6e1fdd11d5):
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md
- https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-core-admin-linux__receive-updates-lock/README.md

## What the review changed (judgements)

EXP-U1-01:
- Evidence gap: the lab dom0's "stock" 5-key state came from an earlier cleanup (`rpm --import /etc/pki/rpm-gpg/*`),
  not from its own install (its install had 3 keys). Added read-only evidence from a real bare-metal ISO install
  (perf3bm: 3 extra keys imported at 10:06:20 during the installer %post; lab kickstart imports no keys) and say so
  in the proof README.
- Evidence gap: EXP-U1-ver ran a copy of the %posttrans command, not the RPM's own scheduled unit. Rebuilt
  qubes-release (release4.3 and main) in a Fedora 41 container and re-ran live with the real transient unit
  started immediately; added an opt-in check (dummy `qubes-repo-devel`) that keeps 1cbe626c.
- Patch tweak (qubes-release): `sh -c '...' "$a" "$b"` used `$0` as data; now `sh -c '...' sh "$a" "$b"` with $1/$2.
- Patch tweak (50-qubes.ks): `[ -e ] && rpm --import` left the %post with exit 1 on devel (no devel-unstable key);
  now `if [ -e ]; then ...; fi` (exit 0). Ran the exact %post bodies (stock and patched) in a container root for 4.3
  and devel.
- Maintainer-view checks done: qubes-repo-devel ships and imports the devel key itself (meta-packages spec), so not
  shipping it from qubes-release breaks nothing; ISO build reads keys from the source tree (iso-online.ks);
  qubes-templates.repo is a stub; qvm-template uses /etc/qubes/repo-templates/keys; 9f30ddd4 is main's devel
  community templates key; both patches apply to main and release4.3; no open PRs touch these files.
- Scope note: KSM claim corrected (nested lab, KSM on at L0); full ISO install and devel ISO stated as untested.

EXP-U1-02:
- Maintainer-view rework: replaced the new lock file under /run/qubes (and the umask move it needed) with a
  non-blocking flock on the existing `/var/lib/qubes/updates` directory (0770 root:qubes). No new path, no
  permission edge case when run as root; `except BlockingIOError` instead of `OSError` so real errors still show.
  Re-ran live: before 4 unpackers / 100% / ENOSPC, after 1 unpacker / 25% / 3 refused, two normal
  qubes-dom0-update runs exit 0. Installed file sha256 90272ee3... equals the committed file.
- Honest scope in PR: /var/tmp was a 64 MiB tmpfs; real root not filled; ext4 5% root reserve vs Btrfs/XFS.
- No conflicts with open core-admin-linux PRs (#236 touches qfile-dom0-unpacker.c only; #250/#251/#253 elsewhere).

## Not done / caveats
- No full Anaconda ISO install with the patched 50-qubes.ks; no devel system tested.
- Live tests in nested aws4 lab dom0 (boot_id 67a87fa9-...), stock restored, rpm -V clean, SWAP.log entries written.
