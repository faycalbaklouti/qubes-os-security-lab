# qubes-builder-gentoo#15: the PR's earlier version refuses an unsigned checksum that the build accepted

The Gentoo template build checked the stage3 tarball against a checksum file that Gentoo signs, but it also accepted a checksum line appended after the signature. In this run the stock build script took such a line, reported the tarball as OK and extracted a changed stage3 into the template's root. An earlier version of the pull request refused it, and it also built a Gentoo base system from the live Gentoo mirror. The runs were in the Qubes CI container, and the logs are [`trace-before-stock.log`](trace-before-stock.log) and [`trace-after-pr15.log`](trace-after-pr15.log).

An attacker who can change the files that the build downloads can use this to get a tarball that Gentoo never signed into the template. The pull request is [QubesOS/qubes-builder-gentoo#15](https://github.com/QubesOS/qubes-builder-gentoo/pull/15).

The tested PR head was `5c2610a7`. The pull request now checks the stage3 tarball and the Portage snapshot with `sqv` against current Gentoo release keys. It needs [QubesOS/qubes-builderv2#277](https://github.com/QubesOS/qubes-builderv2/pull/277), which adds `sequoia-sqv` to the build images. The [record of the current version](../QubesOS__qubes-builder-gentoo__15-sqv/README.md) tests it.

## Result

The script under test is `prepare-chroot-base`. Stock is `c668a71`, and the PR is `5c2610a`.

### A signed checksum file with an unsigned line appended

The file is a real Gentoo-clearsigned file, plus an unsigned `# SHA512 HASH` line after `-----END PGP SIGNATURE-----`.

| Build | Result |
|---|---|
| Stock | `rc=0`, `stage3-...tar.xz: OK`, and the changed stage3 rootfs was extracted |
| PR | `rc=1`, `Wrong checksum`, and nothing was extracted |

### A mirror without a verification key

The setting was `GENTOO_MIRROR="https://unverified-mirror.example/gentoo"`, with no `+<GPG_KEY_FPR>`.

| Build | Result |
|---|---|
| Stock | `rc=0`, and it wrote the unverified `PORTAGE_BINHOST` to `make.conf` |
| PR | `rc=1`: `Refusing GENTOO_MIRROR without +<GPG_KEY_FINGERPRINT> verification key.` |

### The live Gentoo mirror

This run used `https://distfiles.gentoo.org` for `stage3` and `portage`, then `emerge-webrsync` and `emerge --oneshot freetype harfbuzz`.

| Build | Result |
|---|---|
| Stock | The Portage URL scrape failed with `HTTP 400`, because of the greedy `portage.*.tar.bz2">` match. |
| PR | `rc=0`, and it verified and bootstrapped `Gentoo Base System release 2.18`. |

The live test against `https://distfiles.gentoo.org/snapshots/` found that greedy match. The match `grep -o 'portage.*.tar.bz2">'` runs across `<a href="portage-20261211.tar.bz2" title="portage-20261211.tar.bz2">`, which gave HTTP 400 on the Portage download. Line 77 was tightened to `'portage-[^"]*\.tar\.bz2">'` in the signed commit `5c2610a7e874`.

## What was tested

- PR head `5c2610a7e874e20bcc5ab2759721cc1f8283ed2c`, on the base `c668a7141f33dcf48314ce69541f9b95260cad68`.
- The container is `registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest`, with `Fedora release 45`.
- Its GnuPG is `gnupg2-2.4.9-18.fc45.x86_64`.
- Its download tools are `curl-8.21.0-8.fc45.x86_64` and `wget2-wget-2.3.0-3.fc45.x86_64`.
- KSM was enabled on the host of the container's virtual machine. This functional test measures no timing or memory.
- The live mirror was `https://distfiles.gentoo.org`.
- The live run fetched `stage3-amd64-systemd-20261206T170153Z.tar.xz` and `portage-20261211.tar.bz2`.

## Not covered

The full `qubes-template-gentoo` image was not built. The full build also runs `02_install_groups.sh` and `04_install_qubes.sh`. `prepare-chroot-base` and `Makefile.gentoo` are the only files that this version of the PR touches.

## Files

- [`trace-before-stock.log`](trace-before-stock.log) and [`trace-after-pr15.log`](trace-after-pr15.log): the first two cases with each build.
- [`e2e-ab-tampered-digests.log`](e2e-ab-tampered-digests.log): the same two cases in one log.
- [`trace-regression-live-gentoo.log`](trace-regression-live-gentoo.log): the live mirror run with the PR head.
- [`e2e-prepare-chroot-base.log`](e2e-prepare-chroot-base.log): the full session log of the live runs.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and the test summary written for the PR description.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
