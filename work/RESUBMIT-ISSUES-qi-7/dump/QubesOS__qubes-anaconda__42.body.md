50-qubes.ks: import only this release's RPM keys [sec:mid]

`50-qubes.ks` imports every file in `/etc/pki/rpm-gpg/`. `qubes-release` now ships the devel host key (for the devel ISOs) and the R4.3 community templates key there, so a fresh R4.3 dom0 trusts both, and a compromised UpdateVM can get devel builds into a normal dom0 update (QubesOS/qubes-issues#11404, the installer half of #8632).

This imports the Fedora key and the `primary` and `unstable` Qubes keys of the release in `/etc/os-release`, the same keys `qubes-release`'s `%posttrans` imports. With `VERSION_ID=devel`, a devel install gets the devel key. Files that don't exist (there is no devel `unstable` key yet) are skipped. QubesOS/qubes-qubes-release#38 removes the two keys from existing installs.

| `%post` body run against | Stock `50-qubes.ks` imports | This PR imports |
|---|---|---|
| `qubes-release-4.3-6` (as on the R4.3.2 ISO) | `e99d6ad1` `7f3fada4` `9baef944` `b8d0b898` `1cbe626c` | `e99d6ad1` `7f3fada4` `9baef944` |
| main (`VERSION_ID=devel`, every key file in main's tree) | all six, including `9f30ddd4` | `e99d6ad1` `1cbe626c` |

Tested by running the `%post` body of both versions in a Fedora 41 container with `qubes-release` installed (exit 0 in all four cases). With the resulting 4.3 key set, a live R4.3.2 dom0 refuses a devel build sent by its UpdateVM and still accepts the R4.3 build (see the qubes-release PR). Not tested: a full ISO install with this file, or a devel ISO. The file is identical on `release4.3`, so the commit cherry-picks cleanly.

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md

<details><summary>Container run: stock and patched <code>%post</code> body (ks-test.log)</summary>

```
######## qubes-release: release4.3 (stock qubes-release-4.3-6, as on the R4.3.2 ISO)
VERSION_ID=4.3
  file: RPM-GPG-KEY-fedora-41-primary
  file: RPM-GPG-KEY-qubes-4.3-primary
  file: RPM-GPG-KEY-qubes-4.3-templates-community
  file: RPM-GPG-KEY-qubes-4.3-unstable
  file: RPM-GPG-KEY-qubes-devel-primary
--- stock 50-qubes.ks:
  | 
  | rpm --import /etc/pki/rpm-gpg/*
  | 
  exit: 0
  imported: 1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  imported: 7f3fada4  Qubes OS Release 4.3 Signing Key public key
  imported: 9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  imported: b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
  imported: e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
--- patched 50-qubes.ks:
  | 
  | . /etc/os-release
  | for key in /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-*-primary \
  |            "/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-${VERSION_ID}-primary" \
  |            "/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-${VERSION_ID}-unstable"; do
  |     if [ -e "$key" ]; then
  |         rpm --import "$key"
  |     fi
  | done
  | 
  exit: 0
  imported: 7f3fada4  Qubes OS Release 4.3 Signing Key public key
  imported: 9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  imported: e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
######## qubes-release: main (devel: os-release from main, plus every RPM-GPG-KEY file in main)
VERSION_ID=devel
  file: RPM-GPG-KEY-fedora-41-primary
  file: RPM-GPG-KEY-qubes-4.3-primary
  file: RPM-GPG-KEY-qubes-4.3-templates-community
  file: RPM-GPG-KEY-qubes-4.3-unstable
  file: RPM-GPG-KEY-qubes-devel-primary
  file: RPM-GPG-KEY-qubes-devel-templates-community
--- stock 50-qubes.ks:
  | 
  | rpm --import /etc/pki/rpm-gpg/*
  | 
  exit: 0
  imported: 1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  imported: 7f3fada4  Qubes OS Release 4.3 Signing Key public key
  imported: 9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  imported: 9f30ddd4  Qubes OS Release Devel Community Templates Signing Key public key
  imported: b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
  imported: e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
--- patched 50-qubes.ks:
  | 
  | . /etc/os-release
  | for key in /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-*-primary \
  |            "/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-${VERSION_ID}-primary" \
  |            "/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-${VERSION_ID}-unstable"; do
  |     if [ -e "$key" ]; then
  |         rpm --import "$key"
  |     fi
  | done
  | 
  exit: 0
  imported: 1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  imported: e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
```

</details>

<details><summary>Keyring of a bare-metal R4.3.2 install (read-only)</summary>

```
# Bare-metal Qubes OS 4.3.2 dom0 installed from the R4.3.2 ISO with Anaconda (read-only checks, 2026-12-12T16:23:38Z)
$ cat /etc/qubes-release
Qubes release 4.3.2 (R4.3)
$ rpm -q qubes-release anaconda-core qubes-repo-devel
qubes-release-4.3-6.fc41.noarch
anaconda-core-41.35-3.fc41.x86_64
package qubes-repo-devel is not installed
$ rpm -qi qubes-release | grep Install
Install Date: Thu 10 Dec 2026 09:29:37 AM UTC
$ rpm -qa gpg-pubkey --qf "%{VERSION}  %{INSTALLTIME:date}  %{SUMMARY}\n"
e99d6ad1  Thu 10 Dec 2026 09:40:49 AM UTC  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
7f3fada4  Thu 10 Dec 2026 09:40:50 AM UTC  Qubes OS Release 4.3 Signing Key public key
b8d0b898  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Community Templates Signing Key public key
9baef944  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Unstable Signing Key public key
1cbe626c  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Devel Host Packages Signing Key public key
$ ls /etc/pki/rpm-gpg
RPM-GPG-KEY-fedora-41-primary
RPM-GPG-KEY-qubes-4.3-primary
RPM-GPG-KEY-qubes-4.3-templates-community
RPM-GPG-KEY-qubes-4.3-unstable
RPM-GPG-KEY-qubes-devel-primary
$ grep -h gpgkey /etc/yum.repos.d/*.repo | sort | uniq -c
      6 gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
      3 gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-primary
      1 gpgkey = file:///etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-$releasever-unstable
$ cat /usr/share/anaconda/post-scripts/50-qubes.ks  (installer copy is not in dom0; the anaconda package ships it)
/usr/share/anaconda/post-scripts
/usr/share/anaconda/post-scripts/30-qubes-templates.ks
/usr/share/anaconda/post-scripts/40-set-hostname.ks
/usr/share/anaconda/post-scripts/50-qubes.ks
/usr/share/anaconda/post-scripts/60-systemd-preset.ks
%post

rpm --import /etc/pki/rpm-gpg/*

%end
$ grep "Importing GPG key" /var/log/anaconda/packaging.log
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
INFO:anaconda.modules.payloads.payload.dnf.installation:Importing GPG key to RPM database: /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
$ ls -l --time-style=+%T /var/log/anaconda/ks-script-*.log   (installer %post scripts)
-rw------- 1 root root    0 10:06:22 /var/log/anaconda/ks-script-evvp0d_q.log
-rw------- 1 root root  483 10:06:22 /var/log/anaconda/ks-script-ptwcqn_g.log
-rw------- 1 root root 3628 10:06:22 /var/log/anaconda/ks-script-rp4s86_b.log
-rw------- 1 root root    0 10:06:22 /var/log/anaconda/ks-script-smquarew.log
$ grep -c "rpm --import" /root/anaconda-ks.cfg   (the automated install kickstart only adds lab SSH access; it imports no keys)
0
```

</details>

Written with AI assistance.
