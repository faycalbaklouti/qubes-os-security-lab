Published Arch templates ship the pacman master secret key on disk, so any AppVM based on such a template can read it and sign packages that its sibling AppVMs trust. With this PR, upgrading `qubes-vm-core` on an existing template removes the leaked key and rotates the pacman keyring (QubesOS/qubes-issues#6242).

The R4.2, R4.3 and devel Arch templates built since `qubes-builder-archlinux` `f077e5e` have the key in `/etc/pacman.d/gnupg/private-keys-v1.d`, underneath the `ramfs` mount. QubesOS/qubes-builder-archlinux#83 fixes new builds only. It doesn't clean up templates, clones or StandaloneVMs that are already installed.

### Change

- Ship `/usr/lib/qubes/fix-pacman-keyring` in `qubes-vm-core` and run it from `update_qubesconfig()`. An ALPM `PostTransaction` hook (`99-qubes-pacman-keyring-wipe.hook`) wipes the new ephemeral secret key from `ramfs` after the transaction.
- `fstab.qubes` now mounts `private-keys-v1.d` with `mode=000`. The script adds a `ramfs` line to `/etc/fstab` when there is none (StandaloneVMs without `dmroot`) and changes legacy `tmpfs` lines to `ramfs`. It leaves other existing lines alone.
- Find leaked keys from the keygrips on the underlying disk (seen through a private bind mount) and from the 8 published R4.2/R4.3/devel fingerprints. Custom `GPGDir` and `use-keyboxd` setups are covered. The script refuses to rotate unless `ramfs` is mounted, so it doesn't destroy the on-disk evidence in an unprivileged chroot.
- Delete only the leaked keys, rotate the master key in `ramfs` and repopulate the keyrings (falling back per keyring). Preserved non-revoked release and custom keys get re-lsigned. The script also removes the `.rev` files and locks the underlying directory (`0000` plus `chattr +i`). Templates without a leaked key take a fast no-op path.

### Verification

| Bare-metal Qubes OS 4.3.2, `qubes-template-archlinux-4.3.0-202608190001` | Stock (`qubes-vm-core 4.3.47-1`) | This PR (`qubes-vm-core 4.4.2-99.2`) |
|---|---|---|
| Underlying `private-keys-v1.d` (seen via `mount --bind`) | `0700`, mutable, `88F86644...6331.key` (`3789` B) readable in an untrusted AppVM | `0000`, `chattr +i`, `0` key files, `0` `.rev` files |
| Leaked master key `3FF924EEA0351AFC5418560C1EFEB636D53371BA` | In pubring with ultimate ownertrust (`:6:`) | Removed from pubring and ownertrust; `0` secret keys left in `ramfs` after the transaction |
| Signature forged in an untrusted AppVM, checked in a sibling AppVM with `pacman-key -v` | Accepted (`rc=0`, `Good signature ... [ultimate]`) | Rejected (`rc=1`, `Can't check signature: No public key`) |
| Trusted Arch and Qubes signing keys | Not counted in this run | `83` in the template and in fresh AppVMs; rerunning `fix-pacman-keyring` returns `rc=0` |

Tested end to end on bare-metal Qubes OS 4.3.2 (Xen `4.19.6`, kernel `6.18.66-2.qubes.fc41.x86_64`, KSM off). The template had `pacman 7.1.0` and `gnupg 2.4.9`. `qubes-vm-core-4.4.2-99.2` was built from this PR's head `ba4c3a6ed88c`. I also ran 14 container scenarios covering all 8 published template RPMs, plus `shellcheck`.

Not tested: the package was installed with `pacman -U -d`, because `main` depends on `qubes-vm-qrexec>=4.4.0` while R4.3 ships `4.3.x`. A real `pacman -Syu` from remote mirrors over `UpdatesProxy` was not run. R4.2 and devel templates were covered only by the container tests, not by a live run.

Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2fae82546b84e4658b259ca82d71b945f1c06777/proofs/QubesOS__qubes-core-agent-linux__712/README.md

The change applies cleanly to `release4.3` and `release4.2`. It touches `archlinux/PKGBUILD.*` files that #681, #689, #703 and #708 also change.

<details>
<summary>Before: stock template, key read and signature forged in an AppVM, accepted in a sibling AppVM</summary>

```text
=== QubesOS/qubes-core-agent-linux#712 Live Bare-Metal Qubes OS 4.3.2 Arch Linux Keyring Remediation Proof ===
Date (UTC): 2026-12-12T15:55:54Z
Host: bare-metal Qubes OS 4.3.2 dom0 (Xen 4.19.6, kernel 6.18.66-2.qubes.fc41.x86_64, KSM off)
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

GPG stderr while forging the signature and checking it in the sibling AppVM:

```text
gpg: using "3FF924EEA0351AFC5418560C1EFEB636D53371BA" as default secret key for signing
gpg: Signature made Sat 12 Dec 2026 03:56:15 PM UTC
gpg:                using RSA key 3FF924EEA0351AFC5418560C1EFEB636D53371BA
gpg: Good signature from "Pacman Keyring Master Key <pacman@localhost>" [ultimate]
```
</details>

<details>
<summary>After: template upgraded to this PR's qubes-vm-core 4.4.2-99.2</summary>

Unrelated pacman output (transaction prompts, SELinux note, getty symlink, other hooks, fstrim) is cut and marked `[...]`. The existing `ramfs` line in this template's `/etc/fstab` (`mode=600`) is left as is, as described above.

```text
# pacman -U -d --noconfirm /tmp/qubes-vm-core-pr712.pkg.tar.zst
============================================================
2. AFTER (Upgrade archlinux template to PR #712 qubes-vm-core 4.4.2-99.2)
============================================================
[...]
Packages (1) qubes-vm-core-4.4.2-99.2
[...]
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
[...]
:: Running post-transaction hooks...
[...]
( 8/11) Wiping ephemeral pacman keyring secret key from RAM...
[...]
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
</details>

<details>
<summary>After, fresh AppVMs: forged signature rejected in the sibling AppVM, 83 trusted keys</summary>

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
[...]
=== ARCH #712 LIVE QUBES END-TO-END PROOF COMPLETE ===
```

GPG stderr from the sibling AppVM check:

```text
gpg: Signature made Sat 12 Dec 2026 03:56:15 PM UTC
gpg:                using RSA key 3FF924EEA0351AFC5418560C1EFEB636D53371BA
gpg: Can't check signature: No public key
==> ERROR: The signature verification for /tmp/forged-pkg.tar.zst.sig failed.
```
</details>

Full logs: [e2e-live-arch-keyring.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2fae82546b84e4658b259ca82d71b945f1c06777/proofs/QubesOS__qubes-core-agent-linux__712/e2e-live-arch-keyring.log), [e2e-live-arch-keyring-gpg-stderr.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2fae82546b84e4658b259ca82d71b945f1c06777/proofs/QubesOS__qubes-core-agent-linux__712/e2e-live-arch-keyring-gpg-stderr.log)

Related to QubesOS/qubes-issues#11350

Written with AI assistance.
