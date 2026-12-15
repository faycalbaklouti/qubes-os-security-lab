# Steps of qubes-issues#11386, run on 15 Dec 2026

The script of [QubesOS/qubes-issues#11386](https://github.com/QubesOS/qubes-issues/issues/11386) as written, on Ubuntu 24.04 with GnuPG 2.4.4 and `qubes-builder-gentoo` at `c668a71`.

The unmodified `prepare-chroot-base` reported a good signature on the Gentoo-signed stage3 list, accepted the unsigned SHA512 line appended to it, and extracted the dummy tarball: `chroot/MODIFIED` exists after the run. The script then exited 1 at the `touch` after the extraction, because the dummy tarball has no `etc` directory.

`run.log` has the full output. Only the host name and boot ID are cut from its first line. KSM was on in this host, and the result doesn't depend on timing or memory.

Models used: verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
