# Steps of qubes-issues#11386, run on 16 Dec 2026

A Gentoo template build trusts unsigned hash lines appended to a signed `.DIGESTS` file ([QubesOS/qubes-issues#11386](https://github.com/QubesOS/qubes-issues/issues/11386)). So an attacker who controls a Gentoo mirror or the network path can make the build extract a stage3 tarball of their choice, without any signing key. Only Gentoo template builds are affected. I reproduced it with the build script alone: it accepted such a file and extracted a dummy tarball.

I ran the issue's script as written on Ubuntu 24.04 with GnuPG 2.4.4 and Git 2.43, then the same script with the head of the fix PR [QubesOS/qubes-builder-gentoo#15](https://github.com/QubesOS/qubes-builder-gentoo/pull/15).

| `prepare-chroot-base` | Signature of the stage3 list | Appended hash | Dummy tarball extracted |
|---|---|---|---|
| `main` at `c668a71` | good | accepted (`OK`) | yes, `chroot/MODIFIED` exists |
| PR #15 head `5c2610a` | good | refused (`Wrong checksum`) | no |

On the stock script the run exits 1 after the extraction, because the dummy tarball has no `etc` directory. The script serves the files from a local web server, so it needs no network attacker.

Files: [repro.sh](repro.sh) and [run-stock.log](run-stock.log) for `c668a71`, [repro-pr15.sh](repro-pr15.sh) and [run-pr15.log](run-pr15.log) for PR #15. The logs show the working directory as `~/repro`. KSM was on in the host, and the result doesn't depend on timing or memory.

Models used: verification run and this page by Claude Opus 5.5.

Written with AI assistance: an AI agent ran the steps and wrote this page, and no step was checked by hand.
