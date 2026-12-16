# qubes-builder-gentoo: in a new builderv2 container the stage3 check fails for every stage3

Tracker note, not submitted, because this bug is not a security issue and fails closed (user decision of 14 Dec 2026). Found while re-proving QubesOS/qubes-builder-gentoo#15 on 16 Dec 2026.

## What breaks

A Gentoo template build with qubes-builderv2 at `12fc331` and its Fedora executor image stops at the stage3 check on `main`. It fails for the real stage3 from distfiles.gentoo.org:

```text
gpg: Note: Specified keyrings are ignored due to option "use-keyboxd"
gpg: Signature made Sun Dec 13 18:21:05 2026 UTC
gpg:                using RSA key 534E4209AB49EEE1C19D96162C44695DB9F6043D
gpg: Can't check signature: No public key
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
```

The image is Fedora 42 with GnuPG 2.4.9. The build ran with `qb -t gentoo-minimal template prep`. The tested `main` is `c668a71`.

## Cause

The build script runs every gpg call on its own keyring file with root's default home. In a new executor container root has no GnuPG home yet. The first call, the key import, writes the keys into the keyring file. It also creates root's home with `use-keyboxd`, which is the default of GnuPG 2.4 for new homes and which Fedora keeps. From then on gpg ignores the keyring file and looks in the empty keybox daemon.

A probe with gpg alone in the same image shows it (`gpg-home-probe.log` in the proof folder):

| Root's GnuPG home before the import | Keys visible to the next gpg call |
|---|---|
| none, as in a new container | 0 |
| created by an earlier gpg call | 4, imported into the keybox daemon |
| an empty directory | 4, from the keyring file |

Debian and Ubuntu don't turn the keybox daemon on by default. So builds there work: the reproduction of QubesOS/qubes-issues#11386 on 16 Dec ran on Ubuntu 24.04 with GnuPG 2.4.4.

## Side effect when the home exists

With the keybox daemon in use, the keys go into the keybox of root. gpg then accepts a signature from any key there, not only from Gentoo's keys. Nothing in a build adds other keys there, so no problem was shown.

## Possible fix (not written or tested)

Give the script its own GnuPG home, created before the first call, for example a directory under the build cache set as `GNUPGHOME`. The keyring option can then go. The Portage and binary-host checks use the same options and would follow.

Written with AI assistance: an AI agent found this while testing, ran the probes and wrote this note, and no step was checked by hand.
