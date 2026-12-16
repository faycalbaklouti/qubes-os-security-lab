# qubes-core-admin-linux: the local update repository names a key file that no package ships (tracker note, not submitted)

Noticed while revising QubesOS/qubes-qubes-release#38 (16 Dec 2026). It isn't a security issue, and no user has reported it, so it stays here.

`dom0-updates/qubes-cached.repo` in qubes-core-admin-linux (`main` and `release4.3` alike) sets `gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4-primary` for the repository dom0 installs updates from (`qubes-dom0-cached`, `gpgcheck = 1`). qubes-release deleted that file in b2387d6 ("Remove old keys", Fixes QubesOS/qubes-issues#8632, Nov 2023). Neither `main` nor `release4.3` of qubes-release ships it today; they ship `RPM-GPG-KEY-qubes-4.3-*`, `RPM-GPG-KEY-qubes-devel-*` and `RPM-GPG-KEY-fedora-41-primary`.

Effect: none in normal use. dnf reads `gpgkey` only to import a key that a package needs and rpmdb doesn't have, and qubes-receive-updates has already refused any package signed by a key missing from rpmdb (on `main`: missing from the keys of the enabled repositories) before dnf sees it. If dnf ever did need it, the import would fail on the missing file instead of importing a stale R4.0 key.

A fix would point `gpgkey` at the release's key files (or drop the line). That is the maintainer's call, and it touches every release branch.

How to see it, in a R4.3 dom0 (output from Qubes OS 4.3.2 with qubes-core-dom0-linux 4.3.26, 16 Dec):

```
$ grep gpgkey /etc/yum.real.repos.d/qubes-cached.repo
gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4-primary
$ ls /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4-primary
ls: cannot access '/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4-primary': No such file or directory
```

Sources read: qubes-core-admin-linux `origin/main` and `origin/release4.3` (lab clone, fetched every 6 h), `git show --stat b2387d6` in qubes-qubes-release, and the lab dom0 above.
