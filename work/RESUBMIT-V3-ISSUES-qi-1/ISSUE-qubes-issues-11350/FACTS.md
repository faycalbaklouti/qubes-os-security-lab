Issue: QubesOS/qubes-issues#11350, open, tag [sec:high]. Maintainers labelled it security and P: major. Bug report template. Two open PRs of ours carry the fixes: QubesOS/qubes-builder-archlinux#83 (keeps the key out of newly built templates) and QubesOS/qubes-core-agent-linux#712 (removes the key from installed templates on upgrade). So the issue stays short and points to them.
Context in the thread (do not repeat, do not answer): marmarek: "FYI community templates are not covered by security support, so there will be no QSB for this one. But (if correct) this definitely want fixing." An Arch Linux maintainer (Antiz96) confirmed the regression in f077e5e and said the earlier AI prose was hard to understand, so keep this text plain. Nobody quoted the issue body.

Title (new): The published Arch Linux template contains the pacman master secret key [sec:high]

Qubes OS release: R4.3, community template qubes-template-archlinux-4.3.0-202608190001 (installed and booted); R4.2 build 4.2.0-202309141139 checked from its unpacked image.

Security grounds (must open the Brief summary):
- Attacker: someone who controls one of the template's update mirrors.
- Boundary: package signature checking in the template. pacman accepts packages signed with the template's master key, and anyone can copy that key out of the public template RPM. Such a package can compromise the template and every qube based on it.
- Precondition: a community Arch Linux template built since f077e5e (January 2021), or a clone or standalone made from one. The default mirror uses HTTPS, which is the remaining protection.
- Shown: on Qubes OS 4.3.2 (physical hardware), pacman in the published R4.3 template installed a package signed with the copied key from a test repository with SigLevel = Required; a package signed with an unrelated key was refused.

What the user sees: nothing; the key file sits on the template's disk under the ramfs that is meant to keep it in RAM only.
Cause: since f077e5e the build calls the helper that mounts that ramfs without the chroot path, so it mounts on the build host and "pacman-key --init" writes the key into the image. Permalink (confirmed by the Arch maintainer in the thread): https://github.com/QubesOS/qubes-builder-archlinux/blob/f077e5ea333915223cfb546d13b72785774976bd/scripts/arch-chroot-lite#L82

Steps to reproduce (as root in an Arch Linux template; the bind mount shows the disk beneath the ramfs; tested):
mkdir /mnt/r && mount --bind / /mnt/r
find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
umount /mnt/r && rmdir /mnt/r

Expected (observation, the source is the README file in that directory): no output; the master secret key must exist only in RAM.
Actual (observation): one 3789-byte .key file; "pacman-key --finger pacman@localhost" gives 3FF9 24EE A035 1AFC 5418 560C 1EFE B636 D533 71BA, the same key as in the public RPM.

Workaround: the re-key commands in the first comment of this issue (https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7547642774). After them and a template restart the key file is gone and the test package is refused; an official Arch package still verifies.
Affected releases: all 8 published Arch template RPMs for R4.2, R4.3 and devel ship a key on disk (checked from the images); only the R4.3 build was installed and booted.
Fix: QubesOS/qubes-builder-archlinux#83 and QubesOS/qubes-core-agent-linux#712.
Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-issues__11350/README.md
Decisive trace lines for one fold (from the proof page):
# template as published
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key
$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test
installing tr2a-leaked-key-test...
rc=0
# after the re-key commands and a restart
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test
error: database 'tr2a' is not valid (invalid or corrupted database (PGP signature))
rc=1
Not tested: app qubes based on the template; pacman -Syu after re-keying (no network in the test).
Disclosure sentence facts: the AI ran the live tests and wrote this text; the regression was confirmed by an Arch Linux maintainer in this thread; a person did not re-run the steps by hand.
