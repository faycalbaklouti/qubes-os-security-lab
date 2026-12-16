# Arch Linux templates trust the published pacman master key (QubesOS/qubes-core-agent-linux#712)

The community Arch Linux templates trust a pacman master key whose secret part is in the public template package.
An attacker who controls one of the template's update mirrors can sign a package with that key, and pacman installs
it as root in the template. Every qube based on the template then runs it. Templates built since qubes-builder-archlinux
f077e5e (January 2021) are affected, and so are their clones and standalone qubes. A qube based on the template can
also read the secret key from the root volume. This was shown on Qubes OS 4.3.2 with the published template: pacman
installed a package from a test repository signed with the key from the template package.

The revised commit `b073a3fa` (tree `a65edfa3`) repairs an installed template when qubes-vm-core is upgraded. It signs
the keys of the installed keyrings with a master key that exists only in the ramfs. Then it deletes the published key
from the keyring and its file from the root volume. Keys added by hand in a running template stay valid. If signing
fails, nothing is deleted and the next upgrade tries again. The patch is in `patch/`. The runs below used commit
`d2ff8498`, which has the same tree. Only the commit message changed since.

## Result

Each arm starts from a fresh clone of the published template archlinux 4.3.0-202608190001. A test repository is
signed with the published key, and pacman reads it with `SigLevel = Required`.

| Arm | Key file on the root volume | Published key trusted | Test package from that repository |
|---|---|---|---|
| published template, before any upgrade | present | yes | installed |
| control package 4.3.48-1, after the upgrade and a restart | present | yes | installed |
| this commit 4.3.48-5, after the upgrade | gone | no | refused, key unknown |
| this commit, after a second upgrade, a restart and in an app qube | gone | no | refused |
| control package again, on another fresh clone, after the upgrade | present | yes | installed |

The logs of these arms are in `logs/live/`. In the second control arm a pacman lock was left behind, so the package
checks after its restart stopped with "unable to lock database". The forged signature still verified there.

## Still working with the commit

- Arch and Qubes packages from the real repositories download and verify, before and after the repair.
- A key the user added by hand before the upgrade keeps its validity. A package signed with it still verifies after a
  second upgrade, a restart and in an app qube (`logs/live/arm-patched-hand.log`).
- Right after the upgrade a normal user can run `pacman-key -l`, in the template and in an app qube
  (`logs/live/arm-patched-nonroot.log`).
- One pacman transaction can upgrade archlinux-keyring together with qubes-vm-core. archlinux-keyring's own
  `--populate` fails first, as on every published template, because no secret key is there. The repair then signs
  the new keyring's keys too. Afterwards 85 keys are valid instead of 83 (`logs/live/arm-together.log`).
- A full `pacman -Syu` of that repaired template upgraded 308 packages and installed 30, exit status 0, every package verified by the repaired keyring. After it and after a restart the published key is still gone, the test package is still refused, and Arch and Qubes packages verify (`logs/live/arm-full-upgrade.log`). Two earlier tries stopped before any package changed, because the package databases timed out on connect through the test system's update proxy (`logs/earlier/`).
- Eleven container cases run the scriptlet of this commit on the keyring of the published R4.3 build, and again on
  the keyring of the R4.2 build 202309141139 with the R4.2 Qubes repository (`logs/container/`). They cover a build
  chroot without the ramfs, a tmpfs in its place, a second run, a restart and a clean system. They also cover keys
  added by hand in the same boot and in an earlier boot, the keyring package's own `--populate`, a failing
  `--populate`, and a normal user right after the upgrade. In the failing case nothing is deleted, updates keep
  working, and the next run repairs it.

## How it ran

- The test system runs Qubes OS 4.3.2 with Xen 4.19.6 and `qubes-core-dom0-4.3.53`, inside a KVM virtual machine whose
  host has kernel samepage merging on. No result here depends on timing or memory. Each log starts with its dom0
  boot_id.
- The template is the published archlinux 4.3.0-202608190001 from qubes-templates-community-testing. Each arm uses a
  fresh clone. The qubes are named by role: arch-control, arch-patched5, arch-hand5, arch-app and so on.
- Packages were built with makepkg from v4.3.48 as the control, and from v4.3.48 plus the commit. The control has
  pkgrel 1 and the patched build pkgrel 5. main is version 4.4.2 and needs qubes-vm-qrexec 4.4, but the R4.3
  repositories carry 4.3.15 at most. `archlinux/PKGBUILD.install` is the same on v4.3.48 and on main, so the patched
  file is the same in both trees. The upgrade, hand-added-key and transaction arms print the sha256 of the installed
  scriptlet, 28ab56af, which is that of the commit's file. The build logs are in `logs/build/`.
- The test repository holds a small package signed with the key taken from the template package (`scripts/mkrepo.sh`).
- `./run-tests` and CI's shellcheck line pass on main and on the commit (`logs/ci/`).

## If the published key comes back

After the repair the published key is deleted, and gpg clears its ownertrust with it. The run in
`logs/container/reimport-after-repair.txt` imports the key's public part again, as a keyserver, WKD or a user would.
Then it runs `pacman-key --populate` and `pacman-key --init`. The key stays untrusted, and pacman refuses a package
signed with it after each step. Its message is "invalid or corrupted package (PGP signature)". Once the key is gone,
gpg also refuses its revocation certificate: "no public key - can't apply revocation certificate". The keyring of
this run is made the way the template builder makes it, with `pacman-key --init` on disk and then the ramfs. It ran
in an Arch container with pacman 7.1.0 and gnupg 2.4.9, from `scripts/reimport.sh`.

This holds for pacman's default trust level, TrustedOnly, which every repository of the template uses. The Qubes
repository files set no SigLevel, and the builder adds `SigLevel = PackageRequired` for multilib. Under TrustAll,
which accepts any key in the keyring without a trust level, a re-imported copy would pass and a revoked one would
be refused. TrustAll doesn't stop a mirror operator either way: any key in the keyring passes, and pacman offers to
import an unknown signing key from WKD or a keyserver, which `--noconfirm` accepts. This paragraph comes from reading
the pacman 7.1.0 and qubes-builder-archlinux sources, not from a test.

## Not covered

- No R4.2 template ran live. Its keyring ran in the container cases, with current pacman and gnupg.
- A system where only the key file was deleted by hand is not detected. A custom GPGDir is not handled.

## Files

- `patch/` has the commit as a patch.
- `logs/live/` has the arms on the final package and the two control arms.
- `logs/earlier/` has the arms and checks of earlier versions of the commit. They include the first version, which
  deleted the key first, the round-3 and round-4 packages, two tries of the transaction arm, and a full upgrade that
  stalled on slow mirror downloads. They also hold the two timed-out full-upgrade tries of the final package. In the
  first of them the checks after the restart ran while the second try held the pacman lock.
- The container cases, the builds and the repository's checks have their own folders under `logs/`.
- `scripts/` has everything that ran.

Models used: finding by a model that is not recorded, first patch (the posted four-file version, replaced) by Gemini 4 Neon, this patch by Claude Fable 5.2 (design, the block, its comments) and Claude Opus 5.5 (later changes and the commit message), container cases, package builds and live arms by Claude Fable 5.2 (until 14 Dec, 22:05 UTC) and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (14-15 Dec) and GPT 6.3 Astra (final tree, 16 Dec), text of this page and of the PR by Claude Opus 5.5, the re-import check, the trust-level paragraph and their section by Claude Opus 5.5 (16 Dec), reviewed by GPT 6.3 Astra.

Written with AI assistance: AI models did every step on this page, from the patch to the tests and the text, and no step was done by hand.

<!-- models: QubesOS/qubes-core-agent-linux#712 -->
## Models used for each step of QubesOS/qubes-core-agent-linux#712

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | not recorded (attribution.json) |
| first patch replaced | Gemini 4 Neon |
| patch | Claude Fable 5.2 (ca6cb7d9: design, block, comments); Claude Opus 5.5 (rounds 3-4 of lane w2b and the 16 Dec message change) |
| verification | Claude Fable 5.2 (until 14 Dec 22:05 UTC) and Claude Opus 5.5 (container cases, builds, live arms, lane w2b); Claude Opus 5.5 (repository checks, this lane) |
| review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 (RCALW2B-712 rounds 1-6); GPT 6.3 Astra (RV3CAL-712) |
| text | Claude Opus 5.5 (prose_writer and this lane); cut and reader rounds by GPT 6.3 Astra |
<!-- /models: QubesOS/qubes-core-agent-linux#712 -->
