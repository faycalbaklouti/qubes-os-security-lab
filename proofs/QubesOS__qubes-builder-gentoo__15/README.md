# End-to-End Proof: QubesOS/qubes-builder-gentoo#15

PR head tested: `5c2610a7e874e20bcc5ab2759721cc1f8283ed2c` (base: `c668a7141f33dcf48314ce69541f9b95260cad68`)

Note: live end-to-end testing against `https://distfiles.gentoo.org/snapshots/` exposed a greedy `grep -o 'portage.*.tar.bz2">'` match across `<a href="portage-20261211.tar.bz2" title="portage-20261211.tar.bz2">` (causing HTTP 400 on Portage download); line 77 was tightened to `'portage-[^"]*\.tar\.bz2">'` in signed commit `5c2610a7e874`.

## Environment

- Container: `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest` (`Fedora release 45`, `gnupg2-2.4.9-18.fc45.x86_64`, `curl-8.21.0-8.fc45.x86_64`, `wget2-wget-2.3.0-3.fc45.x86_64`, KSM enabled on L0 host)
- Live upstream Gentoo mirror tested: `https://distfiles.gentoo.org` (`stage3-amd64-systemd-20261206T170153Z.tar.xz`, `portage-20261211.tar.bz2`)

## Results

| `prepare-chroot-base` scenario | Stock (`c668a71`) | PR #15 (`5c2610a`) |
|---|---|---|
| Real Gentoo-clearsigned file + unsigned `# SHA512 HASH` appended after `-----END PGP SIGNATURE-----` | `rc=0`; `stage3-...tar.xz: OK`; extracted trojaned stage3 rootfs | `rc=1`; `Wrong checksum`; nothing extracted |
| `GENTOO_MIRROR="https://unverified-mirror.example/gentoo"` (no `+<GPG_KEY_FPR>`) | `rc=0`; wrote unverified `PORTAGE_BINHOST` to `make.conf` | `rc=1`; `Refusing GENTOO_MIRROR without +<GPG_KEY_FINGERPRINT> verification key.` |
| Live `https://distfiles.gentoo.org` `stage3` + `portage` + `emerge-webrsync` + `emerge --oneshot freetype harfbuzz` | Failed Portage URL scrape (`HTTP 400` due to greedy `portage.*.tar.bz2">`) | `rc=0`; verified & bootstrapped `Gentoo Base System release 2.18` |

## Scope Not Covered

Building the full `qubes-template-gentoo` image (`02_install_groups.sh` / `04_install_qubes.sh`) was not run; `prepare-chroot-base` and `Makefile.gentoo` are the only files touched by this PR.
