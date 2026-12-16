### Qubes OS release

R4.3, community template `qubes-template-archlinux-4.3.0-202608190001`. I checked the R4.2 build 4.2.0-202309141139 from its image, and it has the same file.

### Brief summary

An attacker who controls one of the Arch Linux template's update mirrors can get pacman to accept packages they signed. The template ships pacman's master secret key, and anyone can copy that key out of the public template RPM. A package signed with it can compromise the template and every qube based on it. I tested this on Qubes OS 4.3.2: pacman in the published R4.3 template installed a package signed with the copied key. It came from a test repository with `SigLevel = Required`. A package signed with an unrelated key was refused.

This affects community Arch Linux templates built since f077e5e (January 2021), and clones or standalones made from them. The default mirror uses HTTPS, which is the remaining protection.

Since f077e5e, the build calls the helper that mounts the keyring ramfs without the chroot path ([arch-chroot-lite#L82](https://github.com/QubesOS/qubes-builder-archlinux/blob/f077e5ea333915223cfb546d13b72785774976bd/scripts/arch-chroot-lite#L82)). So the ramfs is mounted on the build host, and `pacman-key --init` writes the key into the image. In a running template the ramfs hides the file, so the user sees nothing.

### Steps to reproduce

As root in an Arch Linux template. The bind mount shows the disk beneath the ramfs.

```
mkdir /mnt/r && mount --bind / /mnt/r
find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
umount /mnt/r && rmdir /mnt/r
```

### Expected behavior

No output, because the README in that directory says the master secret key must exist only in RAM.

### Actual behavior

There is one 3789-byte key file, with the same fingerprint as the key in the public RPM (`3FF9 24EE A035 1AFC 5418 560C 1EFE B636 D533 71BA`).

### Additional information

All 8 published Arch template RPMs for R4.2, R4.3 and devel have a key on disk. I checked them all from their images, but I only installed and booted the R4.3 one.

Workaround: run the re-key commands in the [first comment](https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7547642774), then restart the template. After that, the key file is gone and the test package is refused, while an official Arch package still verifies.

Fixes: QubesOS/qubes-builder-archlinux#83 keeps the key out of newly built templates. QubesOS/qubes-core-agent-linux#712 removes it from installed templates on upgrade.

Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-issues__11350/README.md).

<details><summary>Decisive lines of the test run</summary>

```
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
```

</details>

Written with AI assistance: the AI ran the tests and wrote this text. An Arch Linux maintainer confirmed the regression in this thread, and no person re-ran the steps by hand.
