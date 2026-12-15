### Qubes OS release

R4.3.2, installed from the ISO (`qubes-release-4.3-6.fc41`)

### Brief summary

A compromised UpdateVM can get dom0 to accept development builds as normal updates on a fresh R4.3.2 install. dom0 accepts any update package signed by a key in its RPM database, and the installer imports two keys there that no dom0 repository uses: the devel host key and the R4.3 community templates key. The UpdateVM can't sign anything, so it can only pick among builds signed with those keys. Shown on an R4.3.2 dom0 that has both keys: `qubes-dom0-update --downloadonly` accepted a devel build that the UpdateVM sent and listed it as an upgrade. I didn't install it.

### Steps to reproduce

1. In dom0 of a fresh R4.3.2 install, list the keys: `rpm -qa gpg-pubkey --qf '%{VERSION}  %{INSTALLTIME:date}  %{SUMMARY}\n'`
2. In the UpdateVM, download a devel build to `/tmp`. I used `qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm` from https://yum.qubes-os.org/devel/current-testing/host/fc41/rpm/
3. To stand in for a compromised UpdateVM, bind-mount this script over `/usr/lib/qubes/qubes-download-dom0-updates.sh` there:

```
#!/bin/sh
exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent /tmp/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
```

4. In dom0, run `sudo qubes-dom0-update --clean --downloadonly -y`.

I ran step 1 on a bare-metal install. Steps 2 to 4 ran on a second R4.3.2 dom0 in KVM, where the same five keys had been imported with the command that the installer runs. The paths are simplified here.

### Expected behavior

dom0 has only the keys that its repository files name, and it refuses the devel build.

### Actual behavior

Step 1 lists two keys that no repository file names, `b8d0b898` and `1cbe626c`:

```
e99d6ad1  Thu 10 Dec 2026 09:40:49 AM UTC  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
7f3fada4  Thu 10 Dec 2026 09:40:50 AM UTC  Qubes OS Release 4.3 Signing Key public key
b8d0b898  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Community Templates Signing Key public key
9baef944  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Unstable Signing Key public key
1cbe626c  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Devel Host Packages Signing Key public key
```

In step 4, dom0 accepts the devel build:

```
qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  signed by key: EdDSA/SHA256, Mon 22 Dec 2025 01:24:29 PM UTC, Key ID c7abbe591cbe626c
```

### Additional information

The installer imports every key file in `/etc/pki/rpm-gpg` in a post-script ([50-qubes.ks](https://github.com/QubesOS/qubes-anaconda/blob/e2a5faf52c0457d4d44524614924bf214336a375/50-qubes.ks#L3) in anaconda 41.35-3). The `qubes-release` package ships both key files there. #8632 fixed the same glob in that package, which has imported its keys by name since then. The installer still imports every file.

Fixes: QubesOS/qubes-anaconda#42 for new installs and QubesOS/qubes-qubes-release#38 for existing ones. QubesOS/qubes-core-admin-linux#254 is related: with it dom0 checks updates only against the keys of the enabled repositories.

Until a fix ships you can remove both keys in dom0. Keep `1cbe626c` if you installed `qubes-repo-devel` on purpose. Removing them doesn't affect templates, because `qvm-template` doesn't use the RPM database of dom0.

```
sudo rpm -e gpg-pubkey-1cbe626c-6942a63f
sudo rpm -e gpg-pubkey-b8d0b898-663c8aa7
```

[Test record and logs](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys)

<details><summary>The update run on stock packages, on the dom0 in KVM (host line and download listing cut)</summary>

```
=== environment
Qubes release 4.3.2 (R4.3)
updatevm: sys-firewall
qubes-release-4.3-6.fc41.noarch
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
qubes-rpm-oxide-0.2.9-1.fc41.x86_64
rpm-4.20.1-1.fc41.x86_64
dnf5-5.2.17.0-1.fc41.x86_64
dom0 rpmdb keys before (fresh-install set):
  1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key

=== BEFORE: stock qubes-release-4.3-6, UpdateVM sends the devel build
 Upgrading:          1 package
 Replacing:          1 package

Total size of inbound packages is 276 KiB. Need to download 0 B.
After this operation, 5 KiB extra will be used (install 913 KiB, remove 908 KiB).
The operation will only download packages for the transaction.
[1/1] qubes-rpm-oxide-0:0.2.9-1.1.fc41. 100% |   0.0   B/s |   0.0   B |  00m00s
>>> Already downloaded
--------------------------------------------------------------------------------
[1/1] Total                             100% |   0.0   B/s |   0.0   B |  00m00s
Complete!
qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
/var/lib/qubes/updates/rpm/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm: digests signatures OK
  signed by key: EdDSA/SHA256, Mon 22 Dec 2025 01:24:29 PM UTC, Key ID c7abbe591cbe626c
```

</details>

Models used: finding by Claude Fable 5.2, verification by Claude Opus 5.5 and Gemini 4 Carbon, review by Claude Opus 5.5, GPT 6.3 Astra and Gemini 4 Neon, text by Claude Fable 5.2.

Written with AI assistance.
