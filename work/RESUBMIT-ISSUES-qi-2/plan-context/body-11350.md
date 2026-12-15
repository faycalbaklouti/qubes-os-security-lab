### Qubes OS release

R4.3 (community template `qubes-template-archlinux-4.3.0-202608190001`)

### Brief summary

An attacker who controls one of the template's update mirrors could [compromise the Arch Linux template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24). The published template image contains the pacman master secret key, and pacman accepts packages signed with that key. All installations of one build share it, and anyone can copy it from the public template RPM. A system is affected only if it has a community Arch Linux template built since a [build change of January 2021](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd), or a clone or standalone made from one. This template isn't installed by default.

I tested the published R4.3 template on Qubes OS 4.3.2 with a local repository that requires signatures (`SigLevel = Required`). Pacman installed a package signed with the key copied from the RPM and rejected one signed with an unrelated key (trace below). I didn't run an attack from a mirror.

### Steps to reproduce

In a root terminal of the installed Arch Linux template:

1. `mkdir /mnt/r && mount --bind / /mnt/r`
2. `find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls`
3. `umount /mnt/r && rmdir /mnt/r`

The bind mount shows the files hidden beneath the ramfs at `private-keys-v1.d`.

### Expected behavior

Step 2 prints nothing. The [build script](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L38-L41) says "this key must not be stored on the root volume".

### Actual behavior

Step 2 prints the key file:

```text
   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key
```

### Additional information

QubesOS/qubes-builder-archlinux#83 keeps the key out of new template builds and explains the cause, a regression from [f077e5e](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd). QubesOS/qubes-core-agent-linux#712 removes the leaked key from installed templates, their clones and standalones, and rotates the pacman keyring when `qubes-vm-core` is upgraded.

The [manual workaround](https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7547642774) in the first comment rebuilds the pacman keyring, so it also removes keys you added yourself. I ran the workaround without its final `pacman -Syu` and restarted the template. Step 2 then printed nothing. Pacman rejected the test repository because the leaked key was no longer in its keyring, and an official Arch package signature still verified.

I tested only the [R4.3 build on Qubes OS](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c328f77f5bc8573f246f78cc259cf38d57744343/proofs/QubesOS__qubes-issues__11350/README.md).

<details><summary>Log of the test: the published template, the workaround, and the template after a restart</summary>

This is the log linked below. I replaced the run's test name, which is part of its repository, package, file and folder names, with `test`, and dropped an unrelated host setting from the first line. The template had no network, so pacman couldn't reach the Qubes repository.

```text
== 2026-12-12T12:32:34Z host: Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
$ rpm -K /var/tmp/test/qubes-template-archlinux-4.3.0-202608190001.noarch.rpm
/var/tmp/test/qubes-template-archlinux-4.3.0-202608190001.noarch.rpm: digests signatures OK
$ sha256sum (same file)
f3445c1c2dcca6f020e477fe6ce43c74c024368696be1b21109904f0d04ef6aa  /var/tmp/test/qubes-template-archlinux-4.3.0-202608190001.noarch.rpm
$ qvm-template install --keyring=/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community <that rpm>  (exit 0, log: install.log)
$ qvm-template list --installed | grep arch
archlinux       0:4.3.0-202608190001  @commandline
$ qvm-prefs archlinux netvm -> '' (no network)
6.18.64-1.qubes.fc41.x86_64
pacman 7.1.0.r9.g54d9411-2
gnupg 2.4.9-3
archlinux-keyring 20260727-1
qubes-vm-core 4.3.47-1

======== BEFORE: template as published

# [before] the issue's check (disk beneath the ramfs mount)
$ mkdir /mnt/r && mount --bind / /mnt/r
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key
$ lsattr -d /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d; stat -c "%a %U" ...
--------------e------- /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d
700 root

# [before] runtime view
$ findmnt /etc/pacman.d/gnupg/private-keys-v1.d
TARGET                                SOURCE FSTYPE OPTIONS
/etc/pacman.d/gnupg/private-keys-v1.d tmpfs  ramfs  rw,nosuid,nodev,noexec,relatime,mode=600
$ pacman-key --finger pacman@localhost
pub   rsa4096 2026-08-19 [SC]
      3FF9 24EE A035 1AFC 5418  560C 1EFE B636 D533 71BA
uid           [ultimate] Pacman Keyring Master Key <pacman@localhost>


# [before] install from a local repo with SigLevel = Required
[options]
SigLevel    = Required DatabaseOptional
[test]
SigLevel = Required
Server = file:///var/tmp/test/repo
$ pacman --config /etc/pacman-test.conf -Sy
:: Synchronizing package databases...
 qubes-r4.3-current downloading...
 test downloading...
error: failed retrieving file 'qubes-r4.3-current.db' from archlinux.qubes-os.org : Recv failure: Connection reset by peer
error: failed to synchronize all databases (failed to retrieve some files)
rc=1
$ pacman --config /etc/pacman-test.conf -S --noconfirm test-leaked-key-test
resolving dependencies...
looking for conflicting packages...
Packages (1) test-leaked-key-test-1-1
Total Download Size:   0.00 MiB
:: Retrieving packages...
 test-leaked-key-test-1-1-any downloading...
checking keyring...
checking package integrity...
loading package files...
checking for file conflicts...
checking available disk space...
:: Processing package changes...
installing test-leaked-key-test...
:: Running post-transaction hooks...
(1/2) Arming ConditionNeedsUpdate...
(2/2) Refreshing PackageKit...
rc=0
$ cat /usr/share/test/leaked
installed test-leaked-key-test
$ pacman --config /etc/pacman-test.conf -S --noconfirm test-unrelated-key-test
resolving dependencies...
looking for conflicting packages...
Packages (1) test-unrelated-key-test-1-1
Total Download Size:   0.00 MiB
:: Retrieving packages...
 test-unrelated-key-test-1-1-any downloading...
checking keyring...
downloading required keys...
:: Import PGP key 6393E535859086ED, "Unknown Packager"? [Y/n] error: key "6393E535859086ED" could not be looked up remotely
error: required key missing from keyring
error: failed to commit transaction (unexpected error)
Errors occurred, no packages were upgraded.
rc=1

# [before] regression: an official Arch package signature still verifies
$ pacman-key --verify /var/tmp/test/official/which-2.25-1-x86_64.pkg.tar.zst.sig
==> Checking /var/tmp/test/official/which-2.25-1-x86_64.pkg.tar.zst.sig... (detached)
gpg: Good signature from "Tobias Powalowski <tobias.powalowski@googlemail.com>" [unknown]
rc=0
$ pacman-key --list-keys | grep -c "^pub"
183
$ pacman-key --list-keys qubes
      F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0
uid           [  full  ] Qubes OS 4.3 Archlinux Packages Signing Key


======== RE-KEY: commands from the first comment (without pacman -Syu)
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
+ pacman-key --add /usr/share/pacman/keyrings/qubesos-vm.gpg
==> Updating trust database...
gpg: no need for a trustdb check
+ pacman-key --populate archlinux qubesos-vm
==> Appending keys from archlinux.gpg...
==> Appending keys from qubesos-vm.gpg...
gpg: error reading key: No public key
gpg: error reading key: No public key
==> Locally signing trusted keys in keyring...
  -> Locally signed 6 keys.
==> Importing owner trust values...
gpg: setting ownertrust to 4
gpg: setting ownertrust to 4
gpg: setting ownertrust to 4
gpg: inserting ownertrust of 4
gpg: setting ownertrust to 4
gpg: setting ownertrust to 4
==> Disabling revoked keys in keyring...
  -> Disabled 40 keys.
==> Updating trust database...
gpg: Note: third-party key signatures using the SHA1 algorithm are rejected
gpg: (use option "--allow-weak-key-signatures" to override)
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   6  trust: 0-, 0q, 0n, 0m, 0f, 1u
gpg: depth: 1  valid:   6  signed:  86  trust: 0-, 0q, 0n, 6m, 0f, 0u
gpg: depth: 2  valid:  76  signed:  18  trust: 76-, 0q, 0n, 0m, 0f, 0u
gpg: next trustdb check due at 2026-12-31
+ gpgconf --homedir /etc/pacman.d/gnupg --kill all
$ qvm-shutdown --wait archlinux; qvm-start archlinux

======== AFTER: re-keyed template, after a restart

# [after] the issue's check (disk beneath the ramfs mount)
$ mkdir /mnt/r && mount --bind / /mnt/r
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
$ lsattr -d /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d; stat -c "%a %U" ...
----i---------e------- /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d
0 root

# [after] runtime view
$ findmnt /etc/pacman.d/gnupg/private-keys-v1.d
TARGET                                SOURCE FSTYPE OPTIONS
/etc/pacman.d/gnupg/private-keys-v1.d tmpfs  ramfs  rw,nosuid,nodev,noexec,relatime,mode=600
$ pacman-key --finger pacman@localhost
pub   rsa4096 2026-12-12 [SC]
      3EC7 822B C407 D56D 9DCE  3697 0D01 4FEE 283A 6BF2
uid           [ultimate] Pacman Keyring Master Key <pacman@localhost>


# [after] install from a local repo with SigLevel = Required
[options]
SigLevel    = Required DatabaseOptional
[test]
SigLevel = Required
Server = file:///var/tmp/test/repo
$ pacman --config /etc/pacman-test.conf -Sy
error: test: key "3FF924EEA0351AFC5418560C1EFEB636D53371BA" is unknown
:: Import PGP key 3FF924EEA0351AFC5418560C1EFEB636D53371BA? [Y/n] :: Synchronizing package databases...
 qubes-r4.3-current downloading...
 test downloading...
error: failed retrieving file 'qubes-r4.3-current.db' from archlinux.qubes-os.org : Recv failure: Connection reset by peer
error: failed to synchronize all databases (failed to retrieve some files)
rc=1
$ pacman --config /etc/pacman-test.conf -S --noconfirm test-leaked-key-test
error: test: key "3FF924EEA0351AFC5418560C1EFEB636D53371BA" is unknown
:: Import PGP key 3FF924EEA0351AFC5418560C1EFEB636D53371BA? [Y/n] error: key "3FF924EEA0351AFC5418560C1EFEB636D53371BA" could not be looked up remotely
error: database 'test' is not valid (invalid or corrupted database (PGP signature))
rc=1
$ cat /usr/share/test/leaked
cat: /usr/share/test/leaked: No such file or directory
$ pacman --config /etc/pacman-test.conf -S --noconfirm test-unrelated-key-test
error: test: key "3FF924EEA0351AFC5418560C1EFEB636D53371BA" is unknown
:: Import PGP key 3FF924EEA0351AFC5418560C1EFEB636D53371BA? [Y/n] error: key "3FF924EEA0351AFC5418560C1EFEB636D53371BA" could not be looked up remotely
error: database 'test' is not valid (invalid or corrupted database (PGP signature))
rc=1

# [after] regression: an official Arch package signature still verifies
$ pacman-key --verify /var/tmp/test/official/which-2.25-1-x86_64.pkg.tar.zst.sig
==> Checking /var/tmp/test/official/which-2.25-1-x86_64.pkg.tar.zst.sig... (detached)
gpg: Good signature from "Tobias Powalowski <tobias.powalowski@googlemail.com>" [unknown]
rc=0
$ pacman-key --list-keys | grep -c "^pub"
183
$ pacman-key --list-keys qubes
      F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0
uid           [  full  ] Qubes OS 4.3 Archlinux Packages Signing Key

== 2026-12-12T12:33:17Z done
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c328f77f5bc8573f246f78cc259cf38d57744343/proofs/QubesOS__qubes-issues__11350/run11350.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon, Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
