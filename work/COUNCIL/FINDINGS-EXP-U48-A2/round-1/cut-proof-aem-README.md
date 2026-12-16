# Anti Evil Maid on Qubes OS 4.3.2 with an emulated TPM 2.0

TPM 2.0 setup and installation succeeded despite the documented TPM 1.2 requirement. Without Intel TXT, tboot skipped the measured launch. `anti-evil-maid-seal` refused to seal because PCRs 17 to 19 were never extended. At boot the journal records the seal failure without a reason. The README's kernel support check fails on TPM 2.0.

See the [14 December 2026 audit findings][audit].

## Setup

| Part | Version |
|---|---|
| Virtual machine | QEMU with SeaBIOS and swtpm 0.8.2 as a TPM 2.0, no Intel TXT |
| Qubes OS | a fresh overlay of an installed 4.3.2 image, Xen 4.19.6, dom0 kernel 6.18.64-1 |
| Packages | signed 4.3.2 packages from a local disk image: `anti-evil-maid-4.2.1-1.fc41`, `tboot-1.11.2-7.fc41`, `tpm-extra-4.2.1-1.fc41`, `trousers-changer-4.2.2-1.fc41`; `tpm2-tools-5.7-2.fc41` was already installed |
| Sources | [`qubes-antievilmaid`][aem] at `c085d776`, [`anti-evil-maid.rst`][doc] in `qubes-doc` at `43dfee9c` |

KSM was on in the KVM host. The results are independent of timing and memory.

## Steps and results

| Step | Result | Record |
|---|---|---|
| check the packages with `rpm -K` | signatures OK | [`logs/aem-01-install.txt`](logs/aem-01-install.txt) |
| README step 2b, `cat /sys/class/tpm/tpm0/pcrs` | `No such file or directory` | [`logs/aem-02-setup.txt`](logs/aem-02-setup.txt), line 2 |
| `anti-evil-maid-tpm-setup -z` | took ownership, created the TPM ID and the freshness token area, exit 0 | the same file, lines 20 to 26 |
| `anti-evil-maid-install /dev/sda2` | labelled the media, wrote the tboot menu entries, exit 0 | the same file, lines 280 to 309 |
| first boot through tboot | `ERR: CPU does not support SMX` and `SINIT ACM not provided`, then Xen without a measured launch | [`logs/aem-serial.log`](logs/aem-serial.log), lines 3962 to 3993 |
| `anti-evil-maid-unseal` in the initramfs | extended PCR 13 with the LUKS header hash; unsealing the freshness token failed, as expected on a first boot | [`logs/aem-03-boot1.txt`](logs/aem-03-boot1.txt), lines 25 to 33; [screenshot](shots/aem-001-tboot-and-unseal.png) |
| `anti-evil-maid-seal.service` at boot | failed with exit status 1; the journal gives no reason | the same file, lines 37 to 46 |
| `anti-evil-maid-seal` run by hand | `PCR sanity check failed!`, bad PCRs 17, 18 and 19, all `0xFF...FF`, exit 1 | [`logs/aem-04-seal.txt`](logs/aem-04-seal.txt) |

Refusing to seal is correct: without a measured launch, PCRs 17 to 19 say nothing about what booted. While plymouth runs, [`message`][lib] sends the seal failure reason to plymouth instead of the boot journal.

The documentation page says the package "requires a TPM 1.2 interface", and the README says "Only TPM version 1.2 is currently supported". Open PR [QubesOS/qubes-doc#1774][d1774] updates the documentation page.

## Not tested

- A real Intel TXT launch with an SINIT ACM on TXT hardware.
- Unsealing after a successful seal, which requires a measured launch.
- TPM 1.2 and UEFI boot.

[aem]: https://github.com/QubesOS/qubes-antievilmaid/tree/c085d776c499618cffbb4de062a43c39dd85920d
[audit]: ../../docs/audits/exp-u48-2026-12-14.md
[d1774]: https://github.com/QubesOS/qubes-doc/pull/1774
[doc]: https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/user/security-in-qubes/anti-evil-maid.rst
[lib]: https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/sbin/anti-evil-maid-lib#L16-L25

Models used: runs by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
