<details>
<summary>Before (official published archlinux 4.3.0-202608190001 template + cross-AppVM signature forgery)</summary>

```text
=== QubesOS/qubes-core-agent-linux#712 Live Bare-Metal Qubes OS 4.3.2 Arch Linux Keyring Remediation Proof ===
Date (UTC): 2026-12-12T15:55:54Z
Host: bare-metal Qubes OS 4.3.2 dom0 (Xen 4.19.6, kernel 6.18.66-2.qubes.fc41.x86_64, KSM off)
boot_id: ef0697c8-6fe4-404b-a5cb-a2e10a927de9 hostname: dom0
Stock base SHA:  573c5c057134b6966c2d507e671d7f55dfbd5e1b
PR #712 head SHA: ba4c3a6ed88c3fb2728e885ad72536b93f34971c
archlinux       0:4.3.0-202608190001  @commandline

============================================================
1. BEFORE (Stock published archlinux 4.3.0-202608190001 template + untrusted AppVM)
============================================================
Template OS: Linux archlinux 6.18.66-2.qubes.fc41.x86_64 #1 SMP PREEMPT_DYNAMIC Thu Dec 10 18:25:39 UTC 2026 x86_64 GNU/Linux
qubes-vm-core 4.3.47-1
pacman 7.1.0.r9.g54d9411-2
gnupg 2.4.9-3
TARGET                                SOURCE FSTYPE OPTIONS
/etc/pacman.d/gnupg/private-keys-v1.d tmpfs  ramfs  rw,nosuid,nodev,noexec,relatime,mode=600
underlying_disk_mode=700 owner=root:root
--------------e------- /tmp/bind-gnupg/private-keys-v1.d
Underlying on-disk secret key files in private-keys-v1.d:
   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /tmp/bind-gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key
Revocation certs in openpgp-revocs.d:
total 12
drwx------ 2 root root 4096 Aug 19 00:07 .
drwxr-xr-x 4 root root 4096 Dec 12 15:56 ..
-rw------- 1 root root 1797 Aug 19 00:07 3FF924EEA0351AFC5418560C1EFEB636D53371BA.rev
Compromised master key 3FF924EEA0351AFC5418560C1EFEB636D53371BA in pubring & ownertrust:
tru::1:1797090645:1798709647:3:1:5
pub:u:4096:1:1EFEB636D53371BA:1787098019:::u:::scSC::::::23::0:
fpr:::::::::3FF924EEA0351AFC5418560C1EFEB636D53371BA:
uid:u::::1787098019::79311EDEA01302E0DBBB2F33AE799F8BB677652F::Pacman Keyring Master Key <pacman@localhost>::::::::::0:
3FF924EEA0351AFC5418560C1EFEB636D53371BA:6:
[AppVM BEFORE] Leaked template master secret .key readable inside untrusted AppVM:
   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /tmp/bind-gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key
[AppVM BEFORE] Forged signature created using extracted template secret key:
-rw-r--r-- 1 root root  24 Dec 12 15:56 /tmp/forged-pkg.tar.zst
-rw-r--r-- 1 root root 566 Dec 12 15:56 /tmp/forged-pkg.tar.zst.sig
[Sibling Victim AppVM BEFORE] Verifying forged signature with pacman-key -v:
==> Checking /tmp/forged-pkg.tar.zst.sig... (detached)
pacman_key_verify_forged_before_rc=0
```

GPG stderr during signature forgery and sibling AppVM verification:

```text
gpg: using "3FF924EEA0351AFC5418560C1EFEB636D53371BA" as default secret key for signing
gpg: Signature made Sat 12 Dec 2026 03:56:15 PM UTC
gpg:                using RSA key 3FF924EEA0351AFC5418560C1EFEB636D53371BA
gpg: Good signature from "Pacman Keyring Master Key <pacman@localhost>" [ultimate]
```

Raw log: __RAW_BASE__/e2e-live-arch-keyring.log
</details>

<details>
<summary>After (template upgrade to PR #712 qubes-vm-core 4.4.2-99.2 + ALPM secret-key wipe hook)</summary>

```text
# pacman -U -d --noconfirm /tmp/qubes-vm-core-pr712.pkg.tar.zst
============================================================
2. AFTER (Upgrade archlinux template to PR #712 qubes-vm-core 4.4.2-99.2)
============================================================
loading packages...
resolving dependencies...
looking for conflicting packages...

Packages (1) qubes-vm-core-4.4.2-99.2

Total Installed Size:  0.61 MiB
Net Upgrade Size:      0.05 MiB

:: Proceed with installation? [Y/n] 
checking keyring...
checking package integrity...
loading package files...
checking for file conflicts...
checking available disk space...
:: Processing package changes...
upgrading qubes-vm-core...
Pre upgrade...
Rotating compromised pacman master key(s) in /etc/pacman.d/gnupg: 3FF924EEA0351AFC5418560C1EFEB636D53371BA
gpg: checking the trustdb
gpg: Note: third-party key signatures using the SHA1 algorithm are rejected
gpg: (use option "--allow-weak-key-signatures" to override)
gpg: no ultimately trusted keys found
==> Generating pacman master key. This may take some time.
gpg: Generating pacman keyring master key...
gpg: revocation certificate stored as '/etc/pacman.d/gnupg/openpgp-revocs.d/9950CBA1D06A93525FB587C6F7E8F89EF3205F67.rev'
gpg: Done
==> Updating trust database...
gpg: Note: third-party key signatures using the SHA1 algorithm are rejected
gpg: (use option "--allow-weak-key-signatures" to override)
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
==> Appending keys from archlinux.gpg...
==> Appending keys from qubesos-vm.gpg...
gpg: error reading key: No public key
gpg: error reading key: No public key
==> Locally signing trusted keys in keyring...
  -> Locally signed 6 keys.
==> Importing owner trust values...
gpg: setting ownertrust to 4
==> Disabling revoked keys in keyring...
  -> Disabled 2 keys.
==> Updating trust database...
gpg: Note: third-party key signatures using the SHA1 algorithm are rejected
gpg: (use option "--allow-weak-key-signatures" to override)
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   6  trust: 0-, 0q, 0n, 0m, 0f, 1u
gpg: depth: 1  valid:   6  signed:  86  trust: 0-, 0q, 0n, 6m, 0f, 0u
gpg: depth: 2  valid:  76  signed:  18  trust: 76-, 0q, 0n, 0m, 0f, 0u
gpg: next trustdb check due at 2026-12-31
Removing leaked pacman secret key file(s) from disk under /etc/pacman.d/gnupg...
Pacman keyring remediation complete for /etc/pacman.d/gnupg.
SELINUX not enabled on archlinux. skipped.
Created symlink '/etc/systemd/system/getty.target.wants/getty@tty1.service' → '/usr/lib/systemd/system/getty@.service'.
New optional dependencies for qubes-vm-core
    qubes-vm-bookmark
:: Running post-transaction hooks...
( 1/11) Applying kernel sysctl settings...
( 2/11) Reloading system manager configuration...
( 3/11) Reloading user manager configuration...
( 4/11) Enqueuing marked services...
( 5/11) Reloading device manager configuration...
( 6/11) Arming ConditionNeedsUpdate...
( 7/11) Refreshing PackageKit...
( 8/11) Wiping ephemeral pacman keyring secret key from RAM...
( 9/11) Notifying dom0 about successful upgrade...
(10/11) Updating the Qubes desktop file App Icons and features...
Trimming qube storage. This may take some time...
/rw: 1.9 GiB (2039746560 bytes) trimmed on /dev/xvdb
/: 16.2 GiB (17407758336 bytes) trimmed on /dev/mapper/dmroot
(11/11) Updating the desktop file MIME type cache...
qubes-vm-core 4.4.2-99.2
secret_keys_in_ramfs_post_transaction=0
underlying_disk_mode=0 owner=root:root
----i---------e------- /tmp/bind-gnupg/private-keys-v1.d
underlying_non_readme_files=0
remaining_rev_files=0
compromised_key_pubring=REMOVED
compromised_key_ownertrust=REMOVED
idempotent_rerun_rc=0
trusted_pubkeys=83
/etc/fstab:tmpfs                   /etc/pacman.d/gnupg/private-keys-v1.d       ramfs   defaults,noexec,nosuid,nodev,mode=600    0 0
/etc/fstab.qubes:tmpfs                   /etc/pacman.d/gnupg/private-keys-v1.d       ramfs   defaults,noexec,nosuid,nodev,mode=000    0 0
```

Raw log: __RAW_BASE__/e2e-live-arch-keyring.log
</details>

<details>
<summary>Regression & post-fix verification (fresh AppVMs off remediated template: forged signature rejected, 83 trusted keys preserved)</summary>

```text
============================================================
3. AFTER & REGRESSION: Fresh AppVMs off remediated archlinux template
============================================================
TARGET                                SOURCE FSTYPE OPTIONS
/etc/pacman.d/gnupg/private-keys-v1.d tmpfs  ramfs  rw,nosuid,nodev,noexec,relatime,mode=600
appvm_underlying_disk_mode=0
----i---------e------- /tmp/bind-gnupg/private-keys-v1.d
appvm_non_readme_files=0
appvm_compromised_key_present=NO
appvm_trusted_pubkeys=83
[Sibling Victim AppVM AFTER] Verifying forged signature with pacman-key -v (must FAIL!):
==> Checking /tmp/forged-pkg.tar.zst.sig... (detached)
pacman_key_verify_forged_after_rc=1
[Regression] pacman-key --list-keys Qubes & Arch master keys remain valid and trusted:
qubes-vm-core 4.4.2-99.2
=== ARCH #712 LIVE QUBES END-TO-END PROOF COMPLETE ===
```

GPG stderr during post-fix sibling AppVM verification:

```text
gpg: Signature made Sat 12 Dec 2026 03:56:15 PM UTC
gpg:                using RSA key 3FF924EEA0351AFC5418560C1EFEB636D53371BA
gpg: Can't check signature: No public key
==> ERROR: The signature verification for /tmp/forged-pkg.tar.zst.sig failed.
```

Raw log: __RAW_BASE__/e2e-live-arch-keyring.log and __RAW_BASE__/e2e-live-arch-keyring-gpg-stderr.log
</details>
