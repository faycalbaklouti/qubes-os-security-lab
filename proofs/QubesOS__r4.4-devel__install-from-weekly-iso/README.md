# Qubes OS R4.4 development version: install from the signed weekly ISO, its sources and bring-up

The Qubes OS R4.4 development version installs from a signed weekly ISO, and every package on that ISO has a valid signature by one of three expected keys. Two of them are Qubes development keys that the Qubes security pack holds, and the third is the Fedora 41 key. The installed system came up with networking and disposables working and with the USB qube running, its controller attached. Getting there took four lab-only settings, listed below.

The other records of the [R4.4 development audit of 14 December 2026](../../docs/audits/exp-u34-2026-12-14.md) ran on this system. There is no R4.4 release yet. The development version is built from the `main` branches and published as "devel". Upstream describes its repository as "strictly for testing, without any security or stability guarantee" (QubesOS/qubes-issues#10478).

## What was shown

| Check | Result | Log |
|---|---|---|
| ISO signature | Good signatures by the Qubes OS Weekly Builds Signing Key on the ISO and on its digest file. SHA-256 and SHA-512 match. | [verify-iso-v2.log](iso/verify-iso-v2.log) |
| Packages on the ISO | All 1,378 RPMs have a valid signature: 141 by the devel host key, 2 by the devel community-templates key and 1,235 by the Fedora 41 key. None failed. | [iso-rpm-sigs.log](iso/iso-rpm-sigs.log), [key per package](iso/iso-rpm-keyids.txt) |
| Package keys | The security pack holds the four development keys checked for this install. Three came in with a commit whose signature verifies, by a key that the Qubes Master Signing Key certifies. | [secpack-key-chain.log](keys/secpack-key-chain.log), [key-source-checks.log](keys/key-source-checks.log) |
| ISO key | The key that signs the ISO is not in the security pack. See the section below. | [secpack-key-chain.log](keys/secpack-key-chain.log) |
| Update | It changed or added 48 packages in dom0: 41 from the development testing repository and 7 from the Fedora repositories. The log counts 49 with the separate install of `openssh-server`. The Fedora and Debian templates were updated from their repositories. | [update.log](bringup/update.log), [template-update.log](bringup/template-update.log) |
| Bring-up | The bring-up checks passed on the settled system. Details follow. | [bringup.log](bringup/bringup.log) |

The package check took the devel host key from the security pack. It took the Fedora 41 key and the devel community-templates key from `qubes-qubes-release` at `f5da609`, the source of the release package. That community-templates key is the same key the security pack holds ([key-source-checks.log](keys/key-source-checks.log), sections 3 and 4).

The Qubes components under test are the unmodified packages from these repositories.

Bring-up, from the log of the second bring-up run (11:34 to 11:41 UTC):

- The Qubes services in dom0 and the display manager are active.
- The net, firewall and USB qubes run and answer qrexec. The network card and the USB controller are attached to their qubes.
- An app qube made three HTTPS requests through the firewall and net qubes, and all three returned 200.
- A command ran in a disposable and exited 0. The disposable was a preloaded one.
- An update check with the testing repository enabled found no newer package.

## Setup

| Part | Version |
|---|---|
| ISO | `Qubes-devel.202612061907-x86_64.iso`, 8,422,549,504 bytes |
| Release | Qubes release 4.4.1 (Rdevel), `qubes-release-4.4-0.1.9` |
| Xen | 4.22.0, `xen-hypervisor-4.22.0-1.18.fc41` |
| dom0 kernel | `6.18.66-2.qubes.33.fc41` |
| Core | `qubes-core-dom0-4.4.1-1.96`, `qubes-core-dom0-linux-4.4.1-1.30` |
| Templates | `fedora-44-xfce`, `debian-13-xfce`, `whonix-gateway-18`, `whonix-workstation-18` |

The ISO's SHA-256 is in [verify-iso-v2.log](iso/verify-iso-v2.log). The full dom0 package list after the update is [rpm-after-update.txt](bringup/rpm-after-update.txt).

The system ran in a KVM virtual machine with emulated VT-d, 8 virtual CPUs and 16 GiB of memory. Nothing ran on bare metal. KSM was on at the outer host, so these runs do not establish timing or memory figures.

The install was unattended, from the ISO, with a kickstart that preset the choices of the first-boot setup screen. The graphical initial setup then ran on first boot.

## Lab-only settings

These are not Qubes defaults. [labfix.log](bringup/labfix.log) records them.

1. The qrexec timeout is 600 s for the four system qubes and as the global default. The default is 60 s, and on first boot `sys-usb` did not answer within it. Initial setup stopped at that failure, which has its own record: [initial setup stops at the first failure](../QubesOS__qubes-anaconda-addon__initial-setup-stops-at-first-failure/README.md).
2. The default disposable template was set by hand, because setup had stopped before that step.
3. A root console on `hvc1` and an SSH service were enabled, and `console=none` was removed from the Xen command line. The lab drives dom0 through them. For the SSH service the lab installed `openssh-server` in dom0, from the Fedora repository.
4. The screen saver and lock of the dom0 session were turned off for screen captures.

## The ISO signing key is not in the security pack

The weekly ISO is signed by the Qubes OS Weekly Builds Signing Key, fingerprint `9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB`. None of the 58 primary keys in `qubes-secpack` at `808dbca` is that key. The audit fetched it from a public key server.

It is the key the build configuration names: `qubes-release-configs` sets it as the ISO signing key of the weekly development ISO ([key-source-checks.log](keys/key-source-checks.log), section 2). A core team member also posted the fingerprint in a PGP-signed comment on QubesOS/qubes-issues#8106 in March 2023. This audit read that comment and did not verify its signature.

No vulnerability was shown. The audit verified the signature of every RPM on the ISO separately. But it did not establish a trusted chain to the weekly signing key, and it did not authenticate the installer's boot files, such as its Xen and kernel images, in any other way. We rate it `bug:low`, as a gap for testers, and it stays in this tracker.

The chain log names two commits as the source of the development keys. The first, `761ada7`, added the host, Fedora and Debian keys, and its signature verifies. The second, `eded22e`, added the Arch Linux and Ubuntu keys, which this install does not use. The community-templates key came in with a third commit, `50666c7`, whose signature this audit did not check ([key-source-checks.log](keys/key-source-checks.log), section 1).

## Seen during bring-up

The first bring-up run started right after a reboot, while the system qubes were still starting. In it, qrexec calls to two system qubes got no answer, and the first start of an app qube failed with `libxenlight failed to create new domain`. The request that followed started that qube, and its three HTTPS requests returned 200. The listed checks passed in the second run, on the settled system. The cause of the failed start was not investigated, and [bringup-pass1-early-boot.log](bringup/bringup-pass1-early-boot.log) is the record.

A Whonix systemcheck window reported once that the Whonix firewall failed to load. Its cause and the later state of that service were not verified.

A later boot of a copy of this system failed twice, while the host was under heavy load, before it came up with longer systemd timeouts. The first attempt hung, and the second timed out waiting for the encrypted disk. Their cause was not isolated. [overlay-boot-under-load.log](bringup/overlay-boot-under-load.log) has the attempts and the notes written at the time.

## How to reproduce the source checks

The ISO part of [verify-iso-v2.sh](iso/verify-iso-v2.sh) comes down to these commands. They need the ISO, its signature, its digest file and the signature of the digest file, and the weekly builds key in the keyring:

```sh
I=Qubes-devel.202612061907-x86_64.iso
gpg --verify $I.asc $I
gpg --verify $I.DIGESTS.asc $I.DIGESTS
sha256sum $I
sha512sum $I
```

The two sums must equal the SHA-256 and SHA-512 lines in the `.DIGESTS` file. [iso-rpm-sigs.sh](iso/iso-rpm-sigs.sh) checks every RPM on the mounted ISO against a separate RPM database that holds only the keys it imports. The other scripts are [secpack-chain.sh](keys/secpack-chain.sh) and [key-source-checks.sh](keys/key-source-checks.sh), and the bring-up scripts are in [bringup/](bringup/).

## The re-check

Later that day, an AI model booted a fresh copy of this installed system and checked the findings of the audit again. It was a different model from the one that ran most of the audit. But it had also run the last part of the audit, including the two follow-up runs of case 704, so for those runs the re-check is not independent. Its two logs are here, and the other records link into them:

- [r44v_verify_live.log](recheck/r44v_verify_live.log): checks inside the running system.
- [shipped_rpms_srpm_verify.log](recheck/shipped_rpms_srpm_verify.log): the packages as downloaded from the repository.

Section 6 of the first log failed on a shell quoting error in the test itself, so its `0 / 8` line counts nothing. The same check ran cleanly afterwards, and that log is in the [regression record](../QubesOS__r4.4-devel__open-pr-regression-set/README.md).

## What was not tested

- Bare metal, real network cards and real USB controllers.
- Performance comparisons and precise memory accounting.
- Whether the weekly builds key can be authenticated through another chain.

## Names and substitutions in the logs

The logs keep the command output except for these substitutions, and their line counts are unchanged. Lab host names read `lab host` or `<lab-host>`. Test qubes are called `test-` plus their role. The audit's run directory reads `r44-audit`. The test system's own name reads `r44`, and `r44v` for the fresh copy. In three section headings of the live log of the re-check, internal finding labels were replaced with a short description.

Models used: testing by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.
