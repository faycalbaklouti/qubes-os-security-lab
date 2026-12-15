Remove the devel and community templates keys from stable installs [sec:mid]

Fresh R4.3 installs trust the devel host key (`1cbe626c`) and the R4.3 community templates key (`b8d0b898`), because the installer imported every file in `/etc/pki/rpm-gpg/` (QubesOS/qubes-issues#11404, fixed for new installs by QubesOS/qubes-anaconda#42). dom0 accepts update packages signed by either, so a compromised UpdateVM can get devel builds into a normal dom0 update. This removes them from existing installs. dom0 needs neither key: `qvm-template` uses its own keyring from `/etc/qubes/repo-templates/keys`, and the opt-in `qubes-repo-devel` ships and imports the devel key itself.

- `%install` ships only the key files this release imports. Nothing else reads the others from `/etc/pki/rpm-gpg` (the ISO build reads them from the source tree).
- `%posttrans` also removes `b8d0b898` and the devel community templates key `9f30ddd4`, plus `1cbe626c` unless this is the devel release or `qubes-repo-devel` is installed.
- Keys are removed one at a time. `rpm -e` with several names removes nothing when one of them isn't installed, so the current line is a no-op on a system that lacks any of the old keys:
  ```
  $ rpm -e --test gpg-pubkey-fdb19c98-56fd6333 gpg-pubkey-b8d0b898-663c8aa7 gpg-pubkey-1cbe626c-6942a63f
  error: package gpg-pubkey-fdb19c98-56fd6333 is not installed
  $ echo $?
  1
  ```
- The key names use `%{dist_version}` and `%{fedora_base_version}`. On main that means the devel keys instead of the 4.3 ones, matching the files main now ships.

Tested in a Qubes OS 4.3.2 dom0 (nested in KVM) with `qubes-release-4.3-6.1`, built from `release4.3` plus this commit (it applies there unchanged). The `%posttrans` unit was started right away instead of after 5 minutes. The UpdateVM was the real `sys-firewall`, with its download script replaced by one that sends a chosen RPM, as a compromised UpdateVM could:

| Check | Stock `qubes-release-4.3-6` | This PR |
|---|---|---|
| dom0 keys | `e99d6ad1` `7f3fada4` `9baef944` `b8d0b898` `1cbe626c` | `e99d6ad1` `7f3fada4` `9baef944` |
| UpdateVM sends devel `qubes-rpm-oxide-0.2.9-1.1.fc41` | accepted, exit 0 | `Error canonicalizing ...`, exit 1 |
| UpdateVM sends R4.3 `qubes-rpm-oxide-0.2.9-1.fc41` | | accepted, exit 0 |
| `qubes-repo-devel` installed | | `1cbe626c` kept |

The `qubes-repo-devel` check used a dummy package with that name, which is all the `rpm -q` test looks at. main was built (scriptlet below) but not installed; no devel system was tested.

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/779102089275f4e81626813a7795ce6e1fdd11d5/proofs/QubesOS__qubes-release-anaconda__extra-rpm-keys/README.md

<details><summary>Live run in dom0: before, after, regression, qubes-repo-devel</summary>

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

<details><summary>Built packages: key files and <code>%posttrans</code> for release4.3 and main</summary>

```
== /w/out/release4.3/qubes-release-4.3-6.1.fc41.noarch.rpm
/etc/pki/rpm-gpg
/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary
/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable
posttrans scriptlet (using /bin/sh):
# Remove old keys
remove_keys="gpg-pubkey-fdb19c98-56fd6333 \
             gpg-pubkey-12c944d0-5d5156ab \
             gpg-pubkey-03fa5082-546c9ad2 \
             gpg-pubkey-0c8231bf-546e0afc \
             gpg-pubkey-a3c773ad-546e036b \
             gpg-pubkey-9e2795e9-58bd5efe \
             gpg-pubkey-4022e393-59ba4d79 \
             gpg-pubkey-7bb6de87-593f289b \
             gpg-pubkey-8e34d89f-633c3eb9 \
             gpg-pubkey-5323552a-6112bcdc \
             gpg-pubkey-beb24936-659c9647 \
             gpg-pubkey-b8d0b898-663c8aa7 \
             gpg-pubkey-9f30ddd4-6a884ae5"
rpm -q qubes-repo-devel >/dev/null 2>&1 || remove_keys="$remove_keys gpg-pubkey-1cbe626c-6942a63f"
# Import all keys b/c rpm won't do it automatically (as opposite to yum)
import_keys="/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary \
             /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-primary \
             /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-4.3-unstable"

systemd-run --on-active=5min sh -c 'for k in $1; do rpm -q "$k" >/dev/null 2>&1 && rpm -e "$k"; done; for k in $2; do [ -e "$k" ] && rpm --import "$k"; done' sh "$remove_keys" "$import_keys"
RPM-GPG-KEY-fedora-41-primary e99d6ad1
RPM-GPG-KEY-qubes-4.3-primary 7f3fada4
RPM-GPG-KEY-qubes-4.3-templates-community b8d0b898
RPM-GPG-KEY-qubes-4.3-unstable 9baef944
RPM-GPG-KEY-qubes-devel-primary 1cbe626c
== /w/out/main/qubes-release-4.4-6.1.fc41.noarch.rpm
/etc/pki/rpm-gpg
/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-devel-primary
posttrans scriptlet (using /bin/sh):
# Remove old keys
remove_keys="gpg-pubkey-fdb19c98-56fd6333 \
             gpg-pubkey-12c944d0-5d5156ab \
             gpg-pubkey-03fa5082-546c9ad2 \
             gpg-pubkey-0c8231bf-546e0afc \
             gpg-pubkey-a3c773ad-546e036b \
             gpg-pubkey-9e2795e9-58bd5efe \
             gpg-pubkey-4022e393-59ba4d79 \
             gpg-pubkey-7bb6de87-593f289b \
             gpg-pubkey-8e34d89f-633c3eb9 \
             gpg-pubkey-5323552a-6112bcdc \
             gpg-pubkey-beb24936-659c9647 \
             gpg-pubkey-b8d0b898-663c8aa7 \
             gpg-pubkey-9f30ddd4-6a884ae5"
# Import all keys b/c rpm won't do it automatically (as opposite to yum)
import_keys="/etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary \
             /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-devel-primary \
             /etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-devel-unstable"

systemd-run --on-active=5min sh -c 'for k in $1; do rpm -q "$k" >/dev/null 2>&1 && rpm -e "$k"; done; for k in $2; do [ -e "$k" ] && rpm --import "$k"; done' sh "$remove_keys" "$import_keys"
RPM-GPG-KEY-fedora-41-primary e99d6ad1
RPM-GPG-KEY-qubes-4.3-primary 7f3fada4
RPM-GPG-KEY-qubes-4.3-templates-community b8d0b898
RPM-GPG-KEY-qubes-4.3-unstable 9baef944
RPM-GPG-KEY-qubes-devel-primary 1cbe626c
RPM-GPG-KEY-qubes-devel-templates-community 9f30ddd4
```

</details>

Written with AI assistance.
