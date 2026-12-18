# Heads boot-config parser, BusyBox cpio and ISO boot tests behind linuxboot/heads#2280

These are the first, host-side tests behind [linuxboot/heads#2280](https://github.com/linuxboot/heads/issues/2280). The real Heads initrd scripts and a compiled Heads BusyBox 1.36.1 ran on a Linux host, together with Heads' own `tests/iso-test` against `Qubes-R4.3.2-x86_64.iso`. Nothing was booted on hardware. Unpatched upstream failed 11 of the injection tests under `bash-gnu`. The fixed patch failed none, and its parser output stayed byte-identical to upstream.

Later QEMU boots of the stock and patched Heads ROMs: [linuxboot__heads__2280](../linuxboot__heads__2280/README.md).

## Logs

- [`adversarial-prefix.log`](adversarial-prefix.log) (2558 bytes): the injection suite on unpatched upstream `b03f4459`, with 11 failures under `bash-gnu` and 9 under `ash-bb`.
- [`adversarial-fixed-v2.log`](adversarial-fixed-v2.log) (4609 bytes): the same suite on the fixed patch v2 (`5b5d13d2`), with 0 failures in every shell.
- [`regression-all-shells.log`](regression-all-shells.log) (3163 bytes): parser output and `kexec` arguments for 13 boot entries (Qubes R4.3.2 ISO, installed Qubes R4.3, Ubuntu ISO, isolinux, Fedora BLS), byte-identical to upstream under `bash` and BusyBox `ash`.
- [`upstream-iso-boot-test-qubes432.log`](upstream-iso-boot-test-qubes432.log) (6549 bytes): Heads' `tests/iso-test` run against `Qubes-R4.3.2-x86_64.iso`, with 49 PASS lines and no FAIL.
- [`gpg-renamed-iso-signature.log`](gpg-renamed-iso-signature.log) (507 bytes): a detached signature still verifies (`gpg --verify exit=0`) after the ISO is renamed to `Qubes$(touch${IFS}PWNED).iso`.

The logs are copied unchanged from the working directory of the test run, except that lab host names, addresses and instance IDs would be replaced. Paths under `/srv/` in them are the lab's scratch directories.

Models used: test runs by a model that no record names, publication of the logs by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.
