The `google-chrome` repo that `template_rpm/add_3rd_party_software.sh` adds to Fedora templates can't install current Chrome: `google-chrome-stable` 159 fails RPM signature verification with the bundled key. The repo also uses plain `http://` and doesn't check the metadata signature.

This PR switches the repo URL to `https://`, adds `repo_gpgcheck=1`, and updates `google-linux_signing_key.pub` to Google's current published key. The old file holds the retired 2007 DSA/ElGamal key (`A040830F7FAC5991`) and Google's RSA-4096 key without its two newest signing subkeys (`FD533C07C264648F`, `1D09C015006FEAB8`). The new file drops the 2007 key and adds those subkeys.

| On Fedora 44, live `dl.google.com` | Stock `0839bbf` | This PR `5c45ce3` |
|---|---|---|
| Generated `google-chrome.repo` | `http://`, no `repo_gpgcheck` | `https://`, `repo_gpgcheck=1` |
| `dnf --repo=google-chrome makecache` | metadata not signature-checked | `repomd.xml` signature verified, `rc=0` |
| `rpmkeys --checksig google-chrome-stable-159.0.8154.58-1.x86_64.rpm` | `digests SIGNATURES NOT OK`, `rc=1` | `digests signatures OK`, `rc=0` |

Tested on Fedora 44 (`dnf5-5.4.9.0-1.fc44`, `rpm-6.0.2-1.fc44`, `gnupg2-2.4.9-16.fc44`) by running `template_rpm/add_3rd_party_software.sh` from the stock base and from this PR against Google's live repository, then importing the key, refreshing metadata, downloading Chrome and checking its signature. Also checked with `bash -n`.

Not tested: a full Fedora template build (`qb template all`). The script ran on its own, outside the builder, so the `yumInstall: command not found` lines in the traces come from the RPM Fusion steps, which this PR doesn't touch. Proof record and raw logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be7ffedf3b08e96b9813ec944bec0307eeaa6c64/proofs/QubesOS__qubes-builder-rpm__161/README.md

Fixes QubesOS/qubes-issues#11385

<details><summary>Before: stock 0839bbf fails rpmkeys --checksig on live google-chrome-stable 159.0.8154.58</summary>

```text
=== QubesOS/qubes-builder-rpm#161 End-to-End Fedora 44 google-chrome Repo & Signing Key Proof ===
Date (UTC): 2026-12-12T11:55:44Z
OS: Fedora release 44 (Forty Four)
dnf5-5.4.9.0-1.fc44.x86_64
rpm-6.0.2-1.fc44.x86_64
gnupg2-2.4.9-16.fc44.x86_64
Stock base SHA:   0839bbf74a8ac766fe1b0309f51b6cd43876b103
PR #161 head SHA: 5c45ce33b283b5ef3911347a61134eb0aaed1bbd

============================================================
TESTING VARIANT: stock(SHA 0839bbf74a8ac766fe1b0309f51b6cd43876b103)
============================================================
[add_3rd_party_software]  Trap ERR and EXIT signals and cleanup (umount)
[add_3rd_party_software]  Copying 3rd party software to "tmp" directory to prepare for installation
[add_3rd_party_software]  Installing google-chrome repos
[add_3rd_party_software]  Installing rpmfusion-free repos
bash: line 62: yumInstall: command not found
bash: line 62: cleanup: command not found
[add_3rd_party_software]  Installing rpmfusion-nonfree repos
bash: line 83: yumInstall: command not found
bash: line 83: cleanup: command not found
[add_3rd_party_software]  Cleanup
--- Generated /etc/yum.repos.d/google-chrome.repo ---
[google-chrome]
name=google-chrome - $basearch
baseurl=http://dl.google.com/linux/chrome/rpm/stable/$basearch
enabled=1
gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/google-linux_signing_key.pub
--- Keys in /etc/pki/rpm-gpg/google-linux_signing_key.pub ---
gpg: directory '/root/.gnupg' created
gpg: /root/.gnupg/trustdb.gpg: trustdb created
  pub algo=17 bits=1024 keyid=A040830F7FAC5991 created=1173385030 expires=
  sub algo=16 bits=2048 keyid=4F30B6B4C07CB649 created=1173385035 expires=
  pub algo=1 bits=4096 keyid=7721F63BD38B4796 created=1460440275 expires=
  sub algo=1 bits=4096 keyid=1397BC53640DB551 created=1460440520 expires=1555048520
  sub algo=1 bits=4096 keyid=6494C6D6997C215E created=1485225932 expires=1579833932
  sub algo=1 bits=4096 keyid=78BD65473CB3BD13 created=1563819182 expires=1658427182
  sub algo=1 bits=4096 keyid=4EB27DB2A3B88B8B created=1635257503 expires=1729865503
  sub algo=1 bits=4096 keyid=E88979FB9B30ACF2 created=1676474712 expires=1771082712
  sub algo=1 bits=4096 keyid=32EE5355A6BC6E42 created=1706646134 expires=1801254134
--- rpm --import /etc/pki/rpm-gpg/google-linux_signing_key.pub ---
rpm --import rc=0: warning: Certificate A040830F7FAC5991:
  Policy rejects subkey 4F30B6B4C07CB649: Policy rejected asymmetric algorithm, because ElGamal2048 is not considered secure
warning: Certificate 7721F63BD38B4796:
  Subkey 4EB27DB2A3B88B8B is expired: The subkey is not live, because Expired on 2024-10-25T14:11:43Z
  Subkey 1397BC53640DB551 is expired: The subkey is not live, because Expired on 2019-04-12T05:55:20Z
  Subkey 78BD65473CB3BD13 is expired: The subkey is not live, because Expired on 2022-07-21T18:13:02Z
  Subkey 6494C6D6997C215E is expired: The subkey is not live, because Expired on 2020-01-24T02:45:32Z
  Subkey E88979FB9B30ACF2 is expired: The subkey is not live, because Expired on 2026-02-14T15:25:12Z
--- Live dnf makecache + download + rpmkeys --checksig from dl.google.com ---
dnf makecache rc=0:
Updating and loading repositories:
 google-chrome - x86_64                 100% |  61.4 KiB/s |   3.3 KiB |  00m00s
Repositories loaded.
Metadata cache created.
dnf download rc=0:
Updating and loading repositories:
Last metadata expiration check: 0:00:00 ago on 2026-12-12 11:55:45.
Repositories loaded.
Downloading Packages:
 google-chrome-stable-0:159.0.8154.58-1 100% | 200.9 MiB/s | 147.9 MiB |  00m01s
rpmkeys --checksig rc=1: /tmp/dl-stock/google-chrome-stable-159.0.8154.58-1.x86_64.rpm: digests SIGNATURES NOT OK
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be7ffedf3b08e96b9813ec944bec0307eeaa6c64/proofs/QubesOS__qubes-builder-rpm__161/trace-before-stock.log

</details>

<details><summary>After: PR 5c45ce3 verifies HTTPS repomd.xml and the google-chrome-stable RPM signature</summary>

```text
=== QubesOS/qubes-builder-rpm#161 End-to-End Fedora 44 google-chrome Repo & Signing Key Proof ===
Date (UTC): 2026-12-12T11:55:44Z
OS: Fedora release 44 (Forty Four)
dnf5-5.4.9.0-1.fc44.x86_64
rpm-6.0.2-1.fc44.x86_64
gnupg2-2.4.9-16.fc44.x86_64
Stock base SHA:   0839bbf74a8ac766fe1b0309f51b6cd43876b103
PR #161 head SHA: 5c45ce33b283b5ef3911347a61134eb0aaed1bbd

============================================================
TESTING VARIANT: patched(SHA 5c45ce33b283b5ef3911347a61134eb0aaed1bbd)
============================================================
[add_3rd_party_software]  Trap ERR and EXIT signals and cleanup (umount)
[add_3rd_party_software]  Copying 3rd party software to "tmp" directory to prepare for installation
[add_3rd_party_software]  Installing google-chrome repos
[add_3rd_party_software]  Installing rpmfusion-free repos
bash: line 63: yumInstall: command not found
bash: line 63: cleanup: command not found
[add_3rd_party_software]  Installing rpmfusion-nonfree repos
bash: line 84: yumInstall: command not found
bash: line 84: cleanup: command not found
[add_3rd_party_software]  Cleanup
--- Generated /etc/yum.repos.d/google-chrome.repo ---
[google-chrome]
name=google-chrome - $basearch
baseurl=https://dl.google.com/linux/chrome/rpm/stable/$basearch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/google-linux_signing_key.pub
--- Keys in /etc/pki/rpm-gpg/google-linux_signing_key.pub ---
  pub algo=1 bits=4096 keyid=7721F63BD38B4796 created=1460440275 expires=
  sub algo=1 bits=4096 keyid=1397BC53640DB551 created=1460440520 expires=1555048520
  sub algo=1 bits=4096 keyid=6494C6D6997C215E created=1485225932 expires=1579833932
  sub algo=1 bits=4096 keyid=78BD65473CB3BD13 created=1563819182 expires=1658427182
  sub algo=1 bits=4096 keyid=4EB27DB2A3B88B8B created=1635257503 expires=1729865503
  sub algo=1 bits=4096 keyid=E88979FB9B30ACF2 created=1676474712 expires=1771082712
  sub algo=1 bits=4096 keyid=32EE5355A6BC6E42 created=1706646134 expires=1801254134
  sub algo=1 bits=4096 keyid=FD533C07C264648F created=1736268781 expires=1830876781
  sub algo=1 bits=4096 keyid=1D09C015006FEAB8 created=1773172903 expires=1867780903
--- rpm --import /etc/pki/rpm-gpg/google-linux_signing_key.pub ---
rpm --import rc=0: warning: Certificate 7721F63BD38B4796:
  Subkey 4EB27DB2A3B88B8B is expired: The subkey is not live, because Expired on 2024-10-25T14:11:43Z
  Subkey 1397BC53640DB551 is expired: The subkey is not live, because Expired on 2019-04-12T05:55:20Z
  Subkey 78BD65473CB3BD13 is expired: The subkey is not live, because Expired on 2022-07-21T18:13:02Z
  Subkey 6494C6D6997C215E is expired: The subkey is not live, because Expired on 2020-01-24T02:45:32Z
  Subkey E88979FB9B30ACF2 is expired: The subkey is not live, because Expired on 2026-02-14T15:25:12Z
--- Live dnf makecache + download + rpmkeys --checksig from dl.google.com ---
dnf makecache rc=0:
Updating and loading repositories:
 google-chrome - x86_64                 100% |  23.0 KiB/s |   2.1 KiB |  00m00s
Importing OpenPGP key 0xD38B4796:
 UserID     : "Google Inc. (Linux Packages Signing Authority) <linux-packages-keymaster@google.com>"
 Fingerprint: EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796
 From       : file:///etc/pki/rpm-gpg/google-linux_signing_key.pub
The key was successfully imported.
 google-chrome - x86_64                 100% |  31.3 KiB/s |   4.1 KiB |  00m00s
Repositories loaded.
Metadata cache created.
dnf download rc=0:
Updating and loading repositories:
Last metadata expiration check: 0:00:01 ago on 2026-12-12 11:55:46.
Repositories loaded.
Downloading Packages:
 google-chrome-stable-0:159.0.8154.58-1 100% | 167.1 MiB/s | 147.9 MiB |  00m01s
rpmkeys --checksig rc=0: /tmp/dl-patched/google-chrome-stable-159.0.8154.58-1.x86_64.rpm: digests signatures OK
=== BUILDER-RPM #161 PROOF COMPLETE ===
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/be7ffedf3b08e96b9813ec944bec0307eeaa6c64/proofs/QubesOS__qubes-builder-rpm__161/trace-after-pr161.log

</details>

Written with AI assistance.
