# qubes-core-agent-linux#712, earlier head `ba4c3a6e`: the pacman master key of Arch templates, removed on upgrade

An attacker can compromise the Arch Linux template and every qube based on it if they control an update mirror that the template uses. pacman accepts packages signed with the template's master key, and the secret half of that key ships in the public template RPM. [The pull request](https://github.com/QubesOS/qubes-core-agent-linux/pull/712) names the affected systems: those with a community Arch template built since `qubes-builder-archlinux` commit [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or standalone made from one. A test on bare-metal Qubes OS 4.3.2 confirmed that the key was on disk and trusted in the published community template, and that head `ba4c3a6e` of the pull request removed it on upgrade.

[QubesOS/qubes-core-agent-linux#712](https://github.com/QubesOS/qubes-core-agent-linux/pull/712) is open on 18 December 2026. It was revised on 16 December 2026 to head `4545eea0`, with a reworked change. The [record of that revision](../QubesOS__qubes-core-agent-linux__712-arch-keyring/README.md), which the PR description links, has its own runs on Qubes OS 4.3.2.

## Result

The test used one template build, `qubes-template-archlinux-4.3.0-202608190001`. With the stock template, an untrusted app qube read the key file through a bind mount and forged a detached package signature. `pacman-key -v` in a sibling app qube accepted it. After the template upgrade to the PR build, the key file was gone, the old master key was no longer trusted and the forged signature was rejected.

| Check | Stock `4.3.47-1` | PR build `4.4.2-99.2` |
|---|---|---|
| Secret key directory beneath the `ramfs` mount | `0700`, mutable; the key file is **readable** from an untrusted app qube | `0000`, immutable; no key files on disk |
| Template master key in pubring and ownertrust | present, ultimate ownertrust (`:6:`) | removed from both |
| Forged detached signature, checked with `pacman-key -v` in a sibling app qube | **accepted** (`rc=0`) | rejected (`rc=1`) |
| Regression: trusted Arch and Qubes package signing keys, and a second run of the keyring fix script | `83` trusted keys | `83` trusted keys kept in the template and in fresh app qubes; re-run `rc=0` |

Details behind the table:

- The secret key directory is `/etc/pacman.d/gnupg/private-keys-v1.d`. On stock, an untrusted app qube read the key file in it, `88F86644...6331.key` (`3789` B), via `mount --bind`. With the PR it is immutable (`chattr +i`), with `0` key files and `0` `.rev` files in `openpgp-revocs.d`.
- The template master key is `3FF924EEA0351AFC5418560C1EFEB636D53371BA`. With the PR, a new ephemeral key is wiped from `ramfs` by an ALPM post-transaction hook, and after the upgrade transaction the log reports `secret_keys_in_ramfs_post_transaction=0`.
- Before the upgrade the forged signature verified as `Good signature from "Pacman Keyring Master Key <pacman@localhost>" [ultimate]`. After it, verification failed with `Can't check signature: No public key`.
- The keyring fix script is `/usr/lib/qubes/fix-pacman-keyring`.

Raw logs: the two `.log` files in [this folder](./), one with the whole run and one with what gpg wrote to stderr during it. [`traces.md`](traces.md) groups the same traces by run in folded blocks.

The offline test checked signatures, not installation from a mirror. Installation from a test repository is shown in [QubesOS/qubes-issues#11350](https://github.com/QubesOS/qubes-issues/issues/11350). Community templates are not covered by Qubes security support, as a maintainer [noted there](https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7585578905).

## What was tested

Tested PR head: `ba4c3a6ed88c3fb2728e885ad72536b93f34971c`, on base `573c5c057134b6966c2d507e671d7f55dfbd5e1b`.

- Stock: the published community Arch Linux template RPM, `qubes-template-archlinux-4.3.0-202608190001.noarch.rpm`. It ships `qubes-vm-core 4.3.47-1`, `pacman 7.1.0.r9.g54d9411-2` and `gnupg 2.4.9-3`.
- Patched: `qubes-vm-core-4.4.2-99.2-x86_64.pkg.tar.zst`, built from PR #712 head `ba4c3a6ed88c`. It was installed in the R4.3 template with `pacman -U -d --noconfirm`, because `main` declares `qubes-vm-qrexec>=4.4.0` while R4.3 ships `4.3.x`.

## Environment

dom0 is bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and kernel `6.18.66-2.qubes.fc41.x86_64`. KSM was off, and the test measures pass or fail, not a timing or memory figure.

## Not covered

- A live `pacman -Syu` against remote Arch mirrors over `qubes.UpdatesProxy`.
- An install with dependency checks. `qubes-vm-core` went in with `-d`, that is `--nodeps`, on the R4.3 template. The PR targets `main`.

Models used: tests by Gemini 4 Carbon and Claude Opus 5.5 (the run's records name both), page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
