# How Qubes OS R4.4 (development) can be installed today

Checked 14 December 2026. There is no R4.4 release, release candidate or `r4.4` repository yet. The development
version is published as "devel" (`rdevel` in repository URLs) and is built from the `main` branches. The project says
it is for testing only: QubesOS/qubes-issues#10478 describes the devel repository as "strictly for testing, without
any security or stability guarantee", and the item "document how to use" on that issue is still open.

## What exists

| What | Where | Notes |
|---|---|---|
| dom0 packages | `https://yum.qubes-os.org/rdevel/current-testing/host/fc41/` | 4471 RPMs. `rdevel/current/host` and `rdevel/security-testing/host` are empty, so `current-testing` is the only usable dom0 repository. |
| VM packages | `https://yum.qubes-os.org/rdevel/current-testing/vm/fc41` ... `fc45` | `rdevel/current/vm/*` empty. |
| Templates | `https://yum.qubes-os.org/rdevel/templates-itl-testing/` | `qubes-template-*-99.0.0-<date>` builds; `templates-itl` is empty. |
| `devel/` | `https://yum.qubes-os.org/devel/` | same layout as `rdevel/` (directory dated 20 Sep 2026). |
| No `r4.4/` | `https://yum.qubes-os.org/` | lists `devel/`, `r4.1/`, `r4.2/`, `r4.3/`, `rdevel/` only. |
| Release ISOs | `https://ftp.qubes-os.org/iso/` (and `mirrors.kernel.org/qubes/iso/`) | newest is `Qubes-R4.3.2`; no development ISO. |
| Weekly development ISOs | `https://qubes.notset.fr/iso-testing/Qubes-devel.<YYYYMMDDHHMM>-x86_64.iso` with `.asc`, `.DIGESTS`, `.DIGESTS.asc` | built by `qubes-release-configs` `Rdevel/qubes-os-devel-iso-online-testing.yml` (commit `2502acd`, 1 Sep 2026), which names the ISO signing key `9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB` and the upload target `qubes.notset.fr:/data/qubes/iso-testing/`. Newest on 14 Dec: `Qubes-devel.202612061907`. |
| openQA | `https://openqa.qubes-os.org/` | runs the install tests on each weekly ISO (all `install-iso` jobs for `devel.202612061907` passed on 6-7 Dec). The ISO is also an openQA asset (`/assets/iso/Qubes-devel.202612061907-x86_64.iso`, no signature next to it) and `Qubes-devel-stable.iso`. |
| Repository definitions | `QubesOS/qubes-qubes-release` `main` (`f5da609`, version `4.4-0.1`) | `%define dist_version devel`, so `$releasever` = `devel` and the dom0 repo URLs become `.../rdevel/...`. Keys: `RPM-GPG-KEY-qubes-devel-primary` (the devel host key) and `RPM-GPG-KEY-qubes-devel-templates-community`. `conf/iso-online-testing.ks` pulls from `current-testing`. |
| Build configuration | `QubesOS/qubes-builderv2` `main` (`12fc331`) `example-configs/qubes-os-main.yml` | builds every component from its `main` branch. |

## Signing keys, checked against QubesOS/qubes-secpack (`origin/main` `808dbca`, 11 Dec 2026)

| Key | Signs | In qubes-secpack? |
|---|---|---|
| `02B0F900BE18482CC01FA754C7ABBE591CBE626C` Qubes OS Devel Host Packages Signing Key | dom0 packages (141 RPMs on the ISO) | yes, `keys/release-keys/qubes-release-devel.asc` |
| `E885D9295FB5E4BC272250498F47FD359B49524F` / `BA9DEE012C07CF872F3CA5D40AB1373A9542E635` devel Fedora / Debian packages | VM packages | yes, `keys/template-keys/qubes-devel-{fedora,debian}.asc` |
| `DFD63CA4C32878A9790820C3848BBDA99F30DDD4` Release Devel Community Templates | Whonix templates (2 RPMs on the ISO) | yes, `keys/template-keys/qubes-release-devel-templates-community.asc` |
| `9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB` Qubes OS Weekly Builds Signing Key | the ISO image and its digests | **no** (none of the 58 primary keys in the secpack); fetched from `keyserver.ubuntu.com` |

The devel keys are not certified by the Qubes Master Signing Key (the secpack commit that added them says so). They
are authenticated through the secpack itself: commits `761ada7` and `eded22e`, which add them, carry good signatures
from `2D1771FE4D767EDC76B089FAD655A4F21830E06A` "Marek Marczykowski-Górecki (Qubes security pack)", and that key is
certified by the Qubes Master Signing Key (2021-11-29). See `secpack-key-chain.log`.

The ISO image itself is only signed by the weekly builds key, which the secpack doesn't contain. Its packages are
covered by the devel keys (every RPM on the ISO verified, below), but the installer's own boot files
(`images/pxeboot/xen.gz`, `vmlinuz`, `initrd.img`, the stage2 image) are covered only by the weekly key.

## What was checked for the ISO used here

`Qubes-devel.202612061907-x86_64.iso` (8,422,549,504 bytes, sha256 `e74fdfb9a4e212b49aa7906cdc2968974dd244bf8d8b580da1121a2e354d7b2a`):

- `.asc` and `.DIGESTS.asc`: good signatures from the weekly builds key; SHA-256 and SHA-512 match (`aws4/logs/verify-iso-v2.log`).
- All 1378 RPMs on the ISO: signature OK; 141 signed by the devel host key, 1235 by Fedora 41 (`e99d6ad1`),
  2 by the devel community templates key (`aws4/logs/iso-rpm-sigs.log`, per-RPM key IDs in `iso-rpm-keyids.txt`).

## Path used for the lab

First choice from the brief: an unattended install from this signed development ISO (kickstart in
`aws4/vm/install.info`, script `aws4/inst-u34.sh`), then first boot through the graphical initial setup, then an
update of dom0 and the templates from `rdevel/current-testing`. No package was built by us.
