### Qubes OS release

Qubes OS 4.3.2, fresh install from the ISO (`qubes-release-4.3-6`, `anaconda-41.35-3`)

### Brief summary

A fresh R4.3 install trusts two RPM signing keys that no dom0 repository uses: the "Qubes OS Devel Host Packages Signing Key" (`1cbe626c`) and the "Qubes OS Release 4.3 Community Templates Signing Key" (`b8d0b898`). dom0 accepts update packages signed by any key in its RPM database, so a compromised UpdateVM can get development builds from `yum.qubes-os.org/devel/` into a normal dom0 update.

This is #8632 again. `qubes-release` now imports keys by name, but the installer's `50-qubes.ks` still runs `rpm --import /etc/pki/rpm-gpg/*`. Since the devel key file was added to `qubes-release` for the devel ISOs (#10973), that glob imports it on stable installs too.

### Steps to reproduce

1. In dom0 of a fresh R4.3.2 install: `rpm -qa gpg-pubkey --qf '%{VERSION}  %{INSTALLTIME:date}  %{SUMMARY}\n'`
2. To stand in for a compromised UpdateVM, make the UpdateVM send a devel build instead of running dnf: bind-mount this script over `/usr/lib/qubes/qubes-download-dom0-updates.sh` in the UpdateVM, with `qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm` from `https://yum.qubes-os.org/devel/current-testing/host/fc41/rpm/` next to it:
   ```
   #!/bin/sh
   exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent /tmp/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
   ```
3. In dom0: `sudo qubes-dom0-update --clean --downloadonly -y`

### Expected behavior

dom0 has only the keys its repository files name (Fedora 41, Qubes 4.3, Qubes 4.3 unstable) and refuses the devel build.

### Actual behavior

The two extra keys are imported during installation, at the time the installer's `%post` scripts run:

```
e99d6ad1  Thu 10 Dec 2026 09:40:49 AM UTC  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
7f3fada4  Thu 10 Dec 2026 09:40:50 AM UTC  Qubes OS Release 4.3 Signing Key public key
b8d0b898  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Community Templates Signing Key public key
9baef944  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Release 4.3 Unstable Signing Key public key
1cbe626c  Thu 10 Dec 2026 10:06:20 AM UTC  Qubes OS Devel Host Packages Signing Key public key
```

dom0 accepts the devel build and offers it as an upgrade:

```
qubes-rpm-oxide.x86_64 0.2.9-1.1.fc41 qubes-dom0-cached
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
  signed by key: EdDSA/SHA256, Mon 22 Dec 2025 01:24:29 PM UTC, Key ID c7abbe591cbe626c
```

### Additional information

The UpdateVM can't sign anything. It can only pick among builds signed with the devel key, which are newer than R4.3's for many dom0 packages. No full devel upgrade of dom0 was tried.

dom0 doesn't need either key. `qvm-template` checks templates with the keys in `/etc/qubes/repo-templates/keys` in a temporary keyring, and the opt-in `qubes-repo-devel` package ships and imports the devel key itself.

Until a fix lands, both keys can be removed in dom0 (keep `1cbe626c` if you installed `qubes-repo-devel` on purpose):

```
sudo rpm -e gpg-pubkey-1cbe626c-6942a63f
sudo rpm -e gpg-pubkey-b8d0b898-663c8aa7
```

Tested on a bare-metal R4.3.2 install (keyring, read-only) and in a nested R4.3.2 lab with the real `sys-firewall` UpdateVM. With the two keys removed, the same devel build is refused (`Error canonicalizing ...`) and the normal R4.3 build still goes through. Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md

<details><summary>Live run: stock, then with the patched qubes-release (nested R4.3.2 dom0)</summary>

```
=== environment
hostname: dom0  boot_id: 67a87fa9-1d40-4abe-a6a0-7488be1aa60a  date: 2026-12-12T16:25:21Z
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
=== UpdateVM (sys-firewall): fetch one devel build and its R4.3 counterpart from yum.qubes-os.org
total 636
-rw-r--r--. 1 user user  69569 Dec 12 16:25 qubes-release-4.3-6.fc41.noarch.rpm
-rw-r--r--. 1 user user  11145 Dec 12 16:25 qubes-release-notes-4.3-6.fc41.noarch.rpm
-rw-r--r--. 1 user user 286654 Dec 12 16:25 qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
-rw-r--r--. 1 user user 280666 Dec 12 16:25 qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
/root/e2e/exp-u1-sub/stock/qubes-release-4.3-6.fc41.noarch.rpm: digests signatures OK
/root/e2e/exp-u1-sub/stock/qubes-release-notes-4.3-6.fc41.noarch.rpm: digests signatures OK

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

=== AFTER: install patched qubes-release-4.3-6.1 (built from release4.3 + patch)
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-release-notes-4.3-6.1.fc41      ########################################
qubes-release-4.3-6.1.fc41            ########################################
Cleaning up / removing...
qubes-release-notes-4.3-6.fc41        ########################################
qubes-release-4.3-6.fc41              ########################################
Running timer as unit: run-rff09ab59565944d6901a57c39094080c.timer
Will run service as unit: run-rff09ab59565944d6901a57c39094080c.service
posttrans unit: run-rff09ab59565944d6901a57c39094080c
  ExecStart: { path=/bin/sh ; argv[]=/bin/sh -c for k in $1; do rpm -q "$k" >/dev/null 2>&1 && rpm -e "$k"; done; for k in $2; do [ -e "$k" ] && rpm --import "$k"; done sh gpg-pubkey-fdb19c98-56fd6333              gpg-pubkey-12c944d0-5d5156ab              gpg-pubkey-03fa5082-546c9ad2              gpg-pubkey-0c8231bf-546e0afc              gpg-pubkey-a3c773ad-546e036b              gpg-pubkey-9e2795e
unit exit: 0
/etc/pki/rpm-gpg:
  RPM-GPG-KEY-fedora-41-primary
  RPM-GPG-KEY-qubes-4.3-primary
  RPM-GPG-KEY-qubes-4.3-unstable
dom0 rpmdb keys after:
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
--- UpdateVM sends the devel build again
Using sys-firewall as UpdateVM for Dom0
Downloading updates. This may take a while...
qubes-dom0-update exit: 1
  errors: Error canonicalizing /var/tmp/qubes-updates-tmplfozmrcv.UNTRUSTED/qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm
--- regression: UpdateVM sends the normal R4.3 build
Using sys-firewall as UpdateVM for Dom0
Downloading updates. This may take a while...
Updating and loading repositories:
 Qubes OS Repository for Dom0           100% |   0.0   B/s |   1.5 KiB |  00m00s
Repositories loaded.
qubes-dom0-update exit: 0
  received: qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm

=== OPT-IN: qubes-repo-devel installed (dummy package of that name), patched qubes-release reinstalled from the fresh-install key set
Running timer as unit: run-rff0d97dbf1c445b1bdf4947b391e2d21.timer
Will run service as unit: run-rff0d97dbf1c445b1bdf4947b391e2d21.service
stopped run-rff0d97dbf1c445b1bdf4947b391e2d21.timer
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-repo-devel-0-0.test             ########################################
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-release-notes-4.3-6.1.fc41      ########################################
qubes-release-4.3-6.1.fc41            ########################################
Cleaning up / removing...
qubes-release-notes-4.3-6.fc41        ########################################
qubes-release-4.3-6.fc41              ########################################
Running timer as unit: run-ree67aa3b60d14597a0dc027b97388f11.timer
Will run service as unit: run-ree67aa3b60d14597a0dc027b97388f11.service
posttrans unit: run-ree67aa3b60d14597a0dc027b97388f11
  ExecStart: { path=/bin/sh ; argv[]=/bin/sh -c for k in $1; do rpm -q "$k" >/dev/null 2>&1 && rpm -e "$k"; done; for k in $2; do [ -e "$k" ] && rpm --import "$k"; done sh gpg-pubkey-fdb19c98-56fd6333              gpg-pubkey-12c944d0-5d5156ab              gpg-pubkey-03fa5082-546c9ad2              gpg-pubkey-0c8231bf-546e0afc              gpg-pubkey-a3c773ad-546e036b              gpg-pubkey-9e2795e
unit exit: 0
dom0 rpmdb keys with qubes-repo-devel installed:
  1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
=== restore stock
Running timer as unit: run-r658ff773aead4d589e4971956d7b0181.timer
Will run service as unit: run-r658ff773aead4d589e4971956d7b0181.service
stopped run-r658ff773aead4d589e4971956d7b0181.timer
rpm -V qubes-release: clean
qubes-release-4.3-6.fc41.noarch
qubes-release-notes-4.3-6.fc41.noarch
  1cbe626c  Qubes OS Devel Host Packages Signing Key public key
  7f3fada4  Qubes OS Release 4.3 Signing Key public key
  9baef944  Qubes OS Release 4.3 Unstable Signing Key public key
  b8d0b898  Qubes OS Release 4.3 Community Templates Signing Key public key
  e99d6ad1  Fedora (41) <fedora-41-primary@fedoraproject.org> public key
```

</details>

Written with AI assistance.
