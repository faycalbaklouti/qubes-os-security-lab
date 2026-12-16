### Qubes OS release

R4.3, community template `qubes-template-archlinux-4.3.0-202608190001`

### Brief summary

An attacker controlling an Arch Linux template update mirror can get pacman to accept packages they signed. Anyone can copy pacman's master secret key from the public template RPM. A package signed with it can compromise the template and every qube based on it. I tested this on Qubes OS 4.3.2: pacman in the published R4.3 template installed a package signed with the copied key from a test repository with `SigLevel = Required`. A package signed with an unrelated key was refused.

This needs the community Arch Linux template, or a clone or standalone made from it. HTTPS on the default mirror is the remaining protection.

### Steps to reproduce

As root in an Arch Linux template. The bind mount shows the disk beneath the ramfs.

```
mkdir /mnt/r && mount --bind / /mnt/r
find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
umount /mnt/r && rmdir /mnt/r
```

### Expected behavior

No output. The directory's README says the master secret key must exist only in RAM.

### Actual behavior

One 3789-byte key file matches the public RPM key's fingerprint (`3FF9 24EE A035 1AFC 5418 560C 1EFE B636 D533 71BA`).

### Additional information

The build omits the chroot path when calling the keyring ramfs helper ([arch-chroot-lite#L82](https://github.com/QubesOS/qubes-builder-archlinux/blob/f077e5ea333915223cfb546d13b72785774976bd/scripts/arch-chroot-lite#L82)). This mounts the ramfs on the build host, so `pacman-key --init` writes the key into the image. In a running template the ramfs hides the file. An Arch Linux maintainer [confirmed](https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7584528188) that f077e5e (January 2021) introduced this, so templates built since then can have such a key. I installed and booted only the R4.3 template.

Workaround: run the re-key commands in the [first comment](https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7547642774), then restart the template. The key file disappears, pacman refuses the test package, and an official Arch package still verifies.

Fixes: QubesOS/qubes-builder-archlinux#83 keeps the key out of newly built templates. QubesOS/qubes-core-agent-linux#712 removes it from installed templates on upgrade.

The [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-issues__11350-v3/README.md) shows each claim's evidence and links the full logs.

<details><summary>Test results</summary>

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

Written with AI assistance: the AI ran the tests and wrote this text, an Arch Linux maintainer confirmed the regression in this thread, and no person re-ran the steps by hand.
