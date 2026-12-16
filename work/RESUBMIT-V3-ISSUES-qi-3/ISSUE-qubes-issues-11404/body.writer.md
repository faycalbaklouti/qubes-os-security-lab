Title: Fresh R4.3 installs trust the devel and community templates RPM keys in dom0 [sec:mid]

### Qubes OS release

Qubes OS 4.3.2, fresh install from the ISO (`qubes-release-4.3-6`, `anaconda-41.35-3`)

### Brief summary

A compromised UpdateVM can get dom0 to accept dom0 packages signed with the Qubes devel key. The UpdateVM can't sign anything. It does decide which files dom0 receives as updates, so it can pick devel builds that Qubes already signed and that are newer than the R4.3 builds of many dom0 packages. On a default R4.3.2 install, dom0 accepted a devel build of `qubes-rpm-oxide` sent this way and offered it as an upgrade. I did not install it.

This works because a fresh R4.3 dom0 trusts two keys that no dom0 repository uses: "Qubes OS Devel Host Packages Signing Key" (`1cbe626c`) and "Qubes OS Release 4.3 Community Templates Signing Key" (`b8d0b898`). On R4.3, dom0 accepts an update package signed by any key in its RPM database.

### Steps to reproduce

1. In dom0 of a fresh R4.3.2 install: `rpm -qa gpg-pubkey --qf '%{VERSION}  %{INSTALLTIME:date}  %{SUMMARY}\n'`
2. In the UpdateVM, set up a stand-in for a compromised UpdateVM. Put `qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm` from https://yum.qubes-os.org/devel/current-testing/host/fc41/rpm/ in `/tmp`, then save this script as `/tmp/fake-updates.sh`:
   ```
   #!/bin/sh
   exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent /tmp/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
   ```
   Then bind-mount it over the real script:
   ```
   chmod +x /tmp/fake-updates.sh
   sudo mount --bind /tmp/fake-updates.sh /usr/lib/qubes/qubes-download-dom0-updates.sh
   ```
3. In dom0: `sudo qubes-dom0-update --clean --downloadonly -y`

### Expected behavior

Dom0 has only the keys that its repository files name (Fedora 41, Qubes 4.3 and Qubes 4.3 unstable), and it refuses the devel build.

### Actual behavior

Dom0 has five keys, and it accepts the devel build and offers it as an upgrade.

Step 1 shows that the installer's `%post` scripts imported the last three keys:
```
e99d6ad1  Thu 10 Dec 2026 09:40:49 AM UTC  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
7f3fada4  Thu 10 Dec 2026 09:40:50 AM UTC  Qubes OS Release 4.3 Signing Key public key
b8d0b898  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Community Templates Signing Key public key
9baef944  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Unstable Signing Key public key
1cbe626c  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Devel Host Packages Signing Key public key
```

Step 3:
```
qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  signed by key: EdDSA/SHA256, Mon 22 Dec 2025 01:24:29 PM UTC, Key ID c7abbe591cbe626c
```

### Additional information

The installer's `50-qubes.ks` runs `rpm --import /etc/pki/rpm-gpg/*`: https://github.com/QubesOS/qubes-anaconda/blob/e2a5faf52c0457d4d44524614924bf214336a375/50-qubes.ks#L3. `qubes-release` started shipping the devel key file for the devel ISOs in #10973, so that glob now imports the key on stable installs too. This is #8632 again: `qubes-release` now imports keys by name, but the installer still uses the glob.

Dom0 needs neither key. `qvm-template` checks templates against the keys in `/etc/qubes/repo-templates/keys`, and the opt-in `qubes-repo-devel` package imports the devel key itself.

Fixes: QubesOS/qubes-anaconda#42 makes the installer import only this release's keys. QubesOS/qubes-qubes-release#38 removes the two keys from existing installs. QubesOS/qubes-core-admin-linux#254 was merged into main on 15 Dec 2026, and it makes dom0 check update packages only against the keys of the repositories the update uses. R4.3.2 as released still accepts the devel build.

**Workaround:** remove the two keys in dom0. Keep `1cbe626c` if you installed `qubes-repo-devel` on purpose.
```
sudo rpm -e gpg-pubkey-1cbe626c-6942a63f
sudo rpm -e gpg-pubkey-b8d0b898-663c8aa7
```
With the two keys removed, dom0 refused the same devel build and still accepted the normal R4.3 build.

Proof and full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md

Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
