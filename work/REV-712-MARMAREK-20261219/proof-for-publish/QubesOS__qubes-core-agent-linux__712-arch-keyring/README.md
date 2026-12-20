# Arch Linux templates trust the published pacman master key (QubesOS/qubes-core-agent-linux#712)

The community Arch Linux templates trust a pacman master key whose secret part is in the public template package.
An attacker who controls one of the template's update mirrors can sign a package with that key, and pacman installs
it as root in the template. Every qube based on the template then runs it. Templates built since qubes-builder-archlinux
f077e5e (January 2021) are affected, and so are their clones and standalone qubes. A qube based on the template can
also read the secret key from the root volume. This was shown on Qubes OS 4.3.2 with the published template: pacman
installed a package from a test repository signed with the key from the template package.

The commit `1fc4c3eb` (tree `04baea47`) repairs an installed template when qubes-vm-core is upgraded. If the key file
is below the ramfs on /etc/pacman.d/gnupg/private-keys-v1.d, it signs the keys of the installed keyrings with another
master key, then deletes the published key and its file. It does this in the keyring that pacman uses, wherever
GPGDir in pacman.conf points. With the default GPGDir, the master key used for signing exists only in the ramfs. Keys
added by hand in a running template stay valid. If signing fails, nothing is deleted and the next upgrade tries again.
The patch is in `patch/`.

This commit answers a review: the posted version passed `--gpgdir /etc/pacman.d/gnupg` to pacman-key, so with GPGDir
moved it repaired a keyring that pacman doesn't read. The runs of 20 Dec below test this commit, the posted version and
the package without either, on the same published template.

## Result

Each arm starts from a fresh clone of the published template archlinux 4.3.0-202608190001. A test repository is
signed with the published key, and pacman reads it with `SigLevel = Required`.

| Arm | GPGDir | Key file on the root volume | Published key in pacman's keyring | Test package |
|---|---|---|---|---|
| published template, before any upgrade | default | present | trusted | installed |
| without the commit (4.3.48-1), after the upgrade and a restart | default | present | trusted | installed |
| this commit (4.3.48-6), after the upgrade | default | gone | gone | refused, key unknown |
| this commit, after a second upgrade, a restart and in an app qube | default | gone | gone | refused |
| posted version (4.3.48-5), after the upgrade and a restart | keyring copied to /var/lib/pacman-gnupg | gone | trusted | installed |
| this commit, after the upgrade and a restart | keyring copied to /var/lib/pacman-gnupg | gone | gone | refused |
| posted version, after the upgrade and a restart | keyring files moved to /var/lib/pacman-gnupg | present | trusted | installed |
| this commit, after the upgrade and a restart | keyring files moved to /var/lib/pacman-gnupg | gone | gone | refused |

In the moved arms, the keyring was copied (or its files moved) to /var/lib/pacman-gnupg in the running template and
`GPGDir = /var/lib/pacman-gnupg/` was added to pacman.conf. The posted version repaired /etc/pacman.d/gnupg, which
pacman no longer read, or, with the files moved, found no key there at all. The logs are in `logs/revision/`, one
file per arm.

## Still working with the commit

- A key the user added by hand before the upgrade keeps its validity, also after a second upgrade and a restart
  (`logs/revision/arm-revision-hand.log`).
- In an app qube based on the repaired template, the test package is refused, and a normal user can run `pacman-key -l`
  (`logs/revision/arm-revision.log`).
- The upgrade of all packages works the same with and without the commit. After a restart, so that the ramfs was empty
  as after any boot, `pacman -Syu` upgraded 311 packages and installed 30 with exit status 0 on both. Every package
  signature was checked by the template's keyring. It held back the X server and its libinput driver, because
  QubesOS/qubes-issues#11425 stops a plain `pacman -Syu` on R4.3 before any download. Then pacman installed one package
  from Arch and one from the Qubes repository, and downloaded and verified two more (`logs/revision/normal-use-*.log`).
- During that upgrade, archlinux-keyring's own step prints "There is no secret key available to sign with" on both
  builds. A published template has no secret key after a restart, so this comes from the template, not from the commit.
  Container case 8 shows the same message before any repair.
- With GPGDir moved to a directory without a ramfs, the repair still works on pacman's keyring. pacman-key then writes
  the new master key to that directory, on disk, as it does for any key made in that layout. `arm-revision-gpgdir-copy.log`
  shows one secret key file in /var/lib/pacman-gnupg/private-keys-v1.d afterwards.
- Eleven container cases run the scriptlet of this commit on the keyring of the published R4.3 template
  (`logs/container/cases-on-this-revision.txt`). They cover a build chroot without the ramfs, a tmpfs in its place, a
  second run, a restart and a clean system. They also cover keys added by hand in the same boot and in an earlier boot,
  and the keyring package's own `--populate`. A failing `--populate` with a retry and a normal user right after the
  upgrade are covered too. Four more container cases compare this commit, the posted version and main with the default GPGDir, a copied
  keyring, moved keyring files and a keyring set up from scratch at the new path (`logs/container/gpgdir-cases.txt`).
  In the last case the published key was never in pacman's keyring, and the repair leaves everything as it was.
- `./run-tests` and CI's shellcheck line pass on main df0029e4, on the base 573c5c05 and on this tree (`logs/ci/`).

## How it ran

- The test system runs Qubes OS 4.3.2 on bare metal with Xen 4.19.6 and `qubes-core-dom0-4.3.53`, with kernel
  samepage merging off. No result here depends on timing or memory. Each log starts with its dom0 boot_id.
- The template is the published `qubes-template-archlinux-4.3.0-202608190001` package from
  qubes-templates-community-testing. Its RPM signature was checked with the Qubes OS 4.3 community templates key
  27219F358EDCBF6681314B0B2A4BA672B8D0B898, and its root image was imported into a throwaway template
  (`logs/revision/template-import.log`). The host's own archlinux template had already been changed by an earlier test
  (`logs/revision/host-template-already-changed.log`), so it wasn't used. The qubes are named by role, for example
  arch-control, arch-revision and arch-posted-gpgdir-copy.
- Packages were built with makepkg from v4.3.48: the control without a change as pkgrel 1, the posted version as
  pkgrel 5 and this commit as pkgrel 6. main is version 4.4.2 and needs qubes-vm-qrexec 4.4, but the R4.3
  repositories carry 4.3.x. `archlinux/PKGBUILD.install` is the same file on v4.3.48 and on main, so the patched file is
  the same in both trees. Every arm prints the sha256 of the installed scriptlet. For this commit it is 93872527, the
  same as that of the commit's file (`logs/build/arch-revision.log`).
- The test system's qubes have no network. For the normal-use runs, the Arch and Qubes R4.3 repositories were copied at
  test time with their signatures (`logs/revision/repository-copy.log`), and pacman read them from a file:// server.
- The test repository holds a small package signed with the key taken from the template package (`scripts/mkrepo.sh`).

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

- The repair finds the published key only by its file below the ramfs. A system where that file was deleted or moved
  by hand, for example with the whole keyring directory moved, is not repaired.
- After a repair with GPGDir moved, the old keyring in /etc/pacman.d/gnupg, which pacman no longer reads, still trusts
  the published key. Pointing GPGDir back at it would trust the key again.
- No R4.2 template ran live. Its keyring ran in the container cases of 15 Dec, with current pacman and gnupg.

## Files

- `patch/` has this commit as a patch, and `patch/earlier/` the posted version.
- `logs/revision/` has the runs of 20 Dec: the arms above, the normal-use runs and the template import.
  The second half of `arm-revision.log` and `normal-use-second-try.log` are the first two tries of the upgrade of all
  packages. The first stopped on a conflict of xf86-input-libinput with the held-back X server. The second upgraded 311
  packages, but the test setup had turned a symlink of the Qubes repository configuration into a plain file
  (`normal-use-second-try-pacman-log.txt`), so the clean runs were done again with that fixed.
- `logs/live/` has the arms of the posted version from 15 Dec, and `logs/earlier/` the arms and checks of versions
  before it.
- The container cases, the builds and the repository's checks have their own folders under `logs/`.
- `scripts/` has everything that ran. The scripts of 20 Dec are in `scripts/revision/`.

Models used: finding by a model that is not recorded, first patch (the posted four-file version, replaced) by Gemini 4 Neon, the patch by Claude Fable 5.2 (design, the block, its comments) and Claude Opus 5.5 (later changes, the commit message and the GPGDir revision of 20 Dec), container cases, package builds and live arms by Claude Fable 5.2 (until 14 Dec, 22:05 UTC) and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (14-15 Dec) and GPT 6.3 Astra (final trees of 16 Dec and 20 Dec, plan and patch rounds of 20 Dec), text of this page by Claude Opus 5.5, the PR text by Claude Opus 5.5 with cuts by GPT 6.3 Astra, the re-import check, the trust-level paragraph and their section by Claude Opus 5.5 (16 Dec), reviewed by GPT 6.3 Astra.

Written with AI assistance: AI models did every step on this page, from the patch to the tests and the text, and no step was done by hand.
