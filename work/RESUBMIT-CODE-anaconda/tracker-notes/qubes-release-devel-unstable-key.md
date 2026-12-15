# qubes-release on main ships no devel unstable key file

Kind: bug, low. Not a security issue. Found while reworking QubesOS/qubes-anaconda#42 on 14 December 2026. Stays in the tracker: nobody has reported it, and it only affects devel builds.

## What breaks

The devel `qubes-release` package names a key file for the `qubes-dom0-unstable` repository that it does not ship. On a devel system the release value is `devel`. The repository's key path then ends in `RPM-GPG-KEY-qubes-devel-unstable`, and that file does not exist. The repository is disabled by default.

With the revision of QubesOS/qubes-anaconda#42 the installer imports the keys of the dom0 update repositories by these names. A devel install then logs one `Failed to import the GPG key.` for this file and goes on.

## How to see it

Read from the released devel package `qubes-release-4.4-0.1.9.fc41.noarch.rpm`. Its sha256 is `9ac8cd77cc5e1fb3d4e7af70a205cdbaa7d5f417ee4b24651ce15bd1cba4b60b`, and it comes from the devel `current-testing` repository for dom0.

```
$ rpm -qp --provides qubes-release-4.4-0.1.9.fc41.noarch.rpm | grep releasever
system-release(releasever) = devel
$ rpm -qpl qubes-release-4.4-0.1.9.fc41.noarch.rpm | grep rpm-gpg/
/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-templates-community
/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable
/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-devel-primary
/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-devel-templates-community
$ rpm2cpio qubes-release-4.4-0.1.9.fc41.noarch.rpm | cpio -i --quiet --to-stdout ./etc/yum.repos.d/qubes-dom0.repo | grep -n -E '^\[|gpgkey'
1:[qubes-dom0-current]
10:gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary
12:[qubes-dom0-current-testing]
21:gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary
23:[qubes-dom0-security-testing]
32:gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary
34:[qubes-dom0-unstable]
42:gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-unstable
```

The log line of the installer's import task is in the container run of the #42 proof, `keytest/2-branch-pr42.log`.

## What a fix would be

A decision for the maintainers of qubes-release: ship a devel unstable key file, or point the devel `qubes-dom0-unstable` repository at a key that exists. No patch was written, because which key signs a devel unstable repository is theirs to say.

Models used: finding by Claude Fable 5.2, text by Claude Fable 5.2.

Written with AI assistance.
