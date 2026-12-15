# Titles and bodies after the edit (insertion only), verbatim


===== 11350: QubesOS/qubes-issues#11350 =====
Title: Arch Linux template: pacman master secret key is in the published template image [sec:high]
----- body -----
### Qubes OS release

Community Arch Linux template: `qubes-template-archlinux-4.3.0-202608190001` (R4.3 `templates-community-testing`) and `qubes-template-archlinux-4.2.0-202309141139` (R4.2 `templates-community`). Other published builds were not checked. `qubes-builder-archlinux` `main` (`02f6d3b`).

### Brief summary

The template's root image contains the pacman master secret key. Every installation of the same template build shares that key, anyone can extract it from the public template RPM, and pacman trusts packages signed with it, leaving only HTTPS to protect package integrity. Since `f077e5e`, `template_archlinux/arch-chroot-lite` calls `setup_volatile_secret_key_dir` without the chroot path (`shellcheck` SC2120), mounting the ramfs on the build host so `pacman-key --init` writes the key into the image.

Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. A system is affected only if it has a community Arch Linux template built since [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or standalone made from one. Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key.

### Steps to reproduce

As root in an Arch Linux template (the bind mount inspects the disk beneath the ramfs):

    mkdir /mnt/r && mount --bind / /mnt/r
    find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
    umount /mnt/r && rmdir /mnt/r

### Expected behavior

No output; as `README` in that directory states, the master secret key must exist only in RAM.

### Actual behavior

One 3789-byte `.key` file (R4.3 build: `3FF9 24EE A035 1AFC 5418 560C 1EFE B636 D533 71BA`, `pacman-key --finger pacman@localhost`). Tested in a container on the unpacked R4.3 template files (`SigLevel = Required`): pacman installed a test package signed with this key and refused one signed with an unrelated key. Existing installed templates keep their key until re-keyed (tested commands in first comment).

Re-checked on 12 Dec in the real template: `qubes-template-archlinux-4.3.0-202608190001` installed with `qvm-template` on Qubes OS 4.3.2. The issue's check finds the key on disk, and pacman installs a package from a test repository (`SigLevel = Required`) signed with the key copied out of the public RPM. After the first comment's re-key commands (without the final `pacman -Syu`, the template had no network) and a template restart, the key file is gone and the same repository is refused. An official Arch package signature still verifies.

```text
# template as published
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key
$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test
installing tr2a-leaked-key-test...
rc=0
# after the re-key commands and a restart
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test
error: database 'tr2a' is not valid (invalid or corrupted database (PGP signature))
rc=1
```

Full run, versions and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c328f77f5bc8573f246f78cc259cf38d57744343/proofs/QubesOS__qubes-issues__11350/README.md

### Additional information

PR: QubesOS/qubes-builder-archlinux#83

Written with AI assistance.


===== 83: QubesOS/qubes-builder-archlinux#83 =====
Title: arch-chroot-lite: keep pacman master key out of the image [sec:high]
----- body -----
Fixes the Arch Linux template build writing the pacman master secret key into the published template image.

Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. A system is affected only if it has a community Arch Linux template built since [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or standalone made from one. Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key (QubesOS/qubes-issues#11350).

Since `f077e5e`, `arch-chroot-lite` called `setup_volatile_secret_key_dir` without passing the chroot path, so the ramfs mounted on the build host instead of inside the chroot and `pacman-key --init` saved the master key onto the image disk.

On-disk keyring state after `09_cleanup.sh`, from the end-to-end run below:

```text
[stock] private-keys-v1.d mode=700 lsattr=--------------e------- leaked_secret_keys=1 leaked_rev_certs=1
[patched] private-keys-v1.d mode=0 lsattr=----i---------e------- leaked_secret_keys=0 leaked_rev_certs=0
```

### Change

- Pass `"$1"` to `setup_volatile_secret_key_dir` in `arch-chroot-lite`, fail closed if `$1` is empty, and enforce `chmod 0000` on pre-existing `private-keys-v1.d` directories before `chattr -R +i`.
- Initialize and sign the Qubes repository key within a single `arch-chroot-lite` call in `04_install_qubes.sh`, and set `mode=000` on the fallback `/etc/fstab` `ramfs` entry to match `arch-chroot-lite`.
- Clear `chattr +i` on `BOOTSTRAP_DIR`'s key directory in `prepare-chroot-base`'s exit trap and before `rm -rf` in `template_archlinux/00_prepare.sh`.
- Scrub ephemeral `openpgp-revocs.d/*.rev`, backup rings, `random_seed`, and stale sockets in `template_archlinux/09_cleanup.sh`, and fail closed if `README` is missing, mode is not `0000`, `+i` is missing, or any secret key, `.rev` file, or non-empty `secring.gpg` remains on disk.

### Verification

The end-to-end run uses the real build scripts in a `--privileged` `qubesos-ci:latest` container (Fedora 45, `gnupg2-2.4.9-18.fc45`, `e2fsprogs-1.47.4-2.fc45`), on a freshly downloaded and PGP-verified `archlinux-bootstrap-x86_64.tar.zst` and the Qubes R4.3 Arch repository key (`E5001C1D49BE9129DEEC06284C6270146C463D90`). Stock `02f6d3b` leaves the master `.key` and a `.rev` revocation certificate on persistent disk, as shown above. With PR head `6205363`, `arch-chroot-lite` mounts `ramfs` over the chroot's `private-keys-v1.d`, and `pacman-key --init`, `--add` and `--lsign-key` trust the Qubes key in one ephemeral call. A second `00_prepare.sh` run on the `+i` bootstrap still succeeds.

The change was also verified with full R4.3 template builds, cached rebuilds, bootstrap refreshes, cache cleanup on ext4, `shellcheck`, and `09_cleanup.sh` pass/fail checks: 0 secret keys and 0 `.rev` files on disk, `private-keys-v1.d` mode `0000` with `+i`, Qubes key at `[ full ]` trust, and both Arch and Qubes packages verify.

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6f8cdece3143b2e908cd4374197cf65053374d99/proofs/QubesOS__qubes-builder-archlinux__83/README.md

Companion PR for existing installed templates: QubesOS/qubes-core-agent-linux#712.

Related to QubesOS/qubes-issues#11350

Full traces of the runs above (verbatim; lab host names removed):

<details><summary>Before: stock 02f6d3b leaks pacman master secret .key and .rev onto template disk</summary>

```text
=== QubesOS/qubes-builder-archlinux#83 End-to-End Arch Chroot & Pacman Volatile Keyring Proof ===
Date (UTC): 2026-12-12T11:50:56Z
Container OS: Fedora release 45 (Forty Five)
gnupg2-2.4.9-18.fc45.x86_64
e2fsprogs-1.47.4-2.fc45.x86_64
util-linux-2.42.4-1.fc45.x86_64
curl-8.21.0-8.fc45.x86_64
tar-1.35-10.fc45.x86_64
zstd-1.5.7-6.fc45.x86_64
Stock base SHA:  02f6d3b47785f9bb79a0ccab7f2cb507cc016f39
PR #83 head SHA: 620536335c04cfd69aab21931c25321031aadbee
Fetching real archlinux-bootstrap-x86_64.tar.zst + .sig from https://geo.mirror.pkgbuild.com/iso/latest...
-rw-r--r-- 1 root root 122M Dec 12 11:50 /tmp/shared-dl/archlinux-bootstrap-x86_64.tar.zst
-rw-r--r-- 1 root root  141 Dec 12 11:50 /tmp/shared-dl/archlinux-bootstrap-x86_64.tar.zst.sig

============================================================
TESTING VARIANT: stock(SHA 02f6d3b47785f9bb79a0ccab7f2cb507cc016f39)
============================================================
[stock] Step 1: 00_prepare.sh (first bootstrap extraction)
gpg:                using EDDSA key 3E80CA1A8B89F69CBA57D98A76A5EF9054449A5C
gpg:                issuer "pierre@archlinux.org"
gpg: Good signature from "Pierre Schmitz <pierre@archlinux.org>" [unknown]
gpg:                 aka "Pierre Schmitz <pierre@archlinux.de>" [unknown]
gpg: WARNING: The key's User ID is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 3E80 CA1A 8B89 F69C BA57  D98A 76A5 EF90 5444 9A5C
  --> Extracting bootstrap tarball (nuking previous directory)...
tar: Ignoring unknown extended header keyword 'LIBARCHIVE.xattr.security.capability'
tar: Ignoring unknown extended header keyword 'LIBARCHIVE.xattr.security.capability'
[stock] Step 2: Signing Qubes Arch repo key (E5001C1D49BE9129DEEC06284C6270146C463D90) inside real arch-chroot-lite ramfs
[stock] Qubes repo key lsign exit code: 0
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
==> Updating trust database...
gpg: no need for a trustdb check
  -> Locally signed 1 key.
==> Updating trust database...
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   1  trust: 0-, 0q, 0n, 0m, 0f, 1u
gpg: depth: 1  valid:   1  signed:   0  trust: 1-, 0q, 0n, 0m, 0f, 0u
[stock] Step 3: Running 09_cleanup.sh and inspecting on-disk /etc/pacman.d/gnupg
--> Archlinux 09_cleanup.sh
warning: database file for 'core' does not exist (use '-Sy' to download)
warning: database file for 'extra' does not exist (use '-Sy' to download)
  --> NB: No packages to clean up
  --> Cleaning up pacman state...
umount: /tmp/inst-stock/var/cache/pacman: not mounted.
warning: database file for 'core' does not exist (use '-Sy' to download)
warning: database file for 'extra' does not exist (use '-Sy' to download)

Cache directory: /var/cache/pacman/pkg/
:: Do you want to remove ALL files from cache? [y/N] 

Database directory: /var/lib/pacman/
:: Do you want to remove unused repositories? [Y/n] 
removing unused sync repositories...
 --> Cleaning /etc/resolv.conf
[stock] private-keys-v1.d mode=700 lsattr=--------------e------- leaked_secret_keys=1 leaked_rev_certs=1
[stock] fstab ramfs template line: tmpfs                   /etc/pacman.d/gnupg/private-keys-v1.d       ramfs   defaults,noexec,nosuid,nodev,mode=600    0 0
[stock] Step 4: Second 00_prepare.sh rebuild after +i on bootstrap -> rc=0
gpg: WARNING: The key's User ID is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 3E80 CA1A 8B89 F69C BA57  D98A 76A5 EF90 5444 9A5C
  --> NB: Bootstrap tarball not newer than bootstrap directory, will use existing!
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6f8cdece3143b2e908cd4374197cf65053374d99/proofs/QubesOS__qubes-builder-archlinux__83/trace-before-stock.log

</details>

<details><summary>After + regression: PR #83 (6205363) keeps 0 secret keys on disk with mode 0000 +i</summary>

```text
=== QubesOS/qubes-builder-archlinux#83 End-to-End Arch Chroot & Pacman Volatile Keyring Proof ===
Date (UTC): 2026-12-12T11:50:56Z
Container OS: Fedora release 45 (Forty Five)
gnupg2-2.4.9-18.fc45.x86_64
e2fsprogs-1.47.4-2.fc45.x86_64
util-linux-2.42.4-1.fc45.x86_64
curl-8.21.0-8.fc45.x86_64
tar-1.35-10.fc45.x86_64
zstd-1.5.7-6.fc45.x86_64
Stock base SHA:  02f6d3b47785f9bb79a0ccab7f2cb507cc016f39
PR #83 head SHA: 620536335c04cfd69aab21931c25321031aadbee
Fetching real archlinux-bootstrap-x86_64.tar.zst + .sig from https://geo.mirror.pkgbuild.com/iso/latest...
-rw-r--r-- 1 root root 122M Dec 12 11:50 /tmp/shared-dl/archlinux-bootstrap-x86_64.tar.zst
-rw-r--r-- 1 root root  141 Dec 12 11:50 /tmp/shared-dl/archlinux-bootstrap-x86_64.tar.zst.sig

============================================================
TESTING VARIANT: patched(SHA 620536335c04cfd69aab21931c25321031aadbee)
============================================================
[patched] Step 1: 00_prepare.sh (first bootstrap extraction)
gpg:                using EDDSA key 3E80CA1A8B89F69CBA57D98A76A5EF9054449A5C
gpg:                issuer "pierre@archlinux.org"
gpg: Good signature from "Pierre Schmitz <pierre@archlinux.org>" [unknown]
gpg:                 aka "Pierre Schmitz <pierre@archlinux.de>" [unknown]
gpg: WARNING: The key's User ID is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 3E80 CA1A 8B89 F69C BA57  D98A 76A5 EF90 5444 9A5C
  --> Extracting bootstrap tarball (nuking previous directory)...
tar: Ignoring unknown extended header keyword 'LIBARCHIVE.xattr.security.capability'
tar: Ignoring unknown extended header keyword 'LIBARCHIVE.xattr.security.capability'
[patched] Step 2: Signing Qubes Arch repo key (E5001C1D49BE9129DEEC06284C6270146C463D90) inside real arch-chroot-lite ramfs
[patched] Qubes repo key lsign exit code: 0
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
==> Updating trust database...
gpg: no need for a trustdb check
  -> Locally signed 1 key.
==> Updating trust database...
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   1  signed:   1  trust: 0-, 0q, 0n, 0m, 0f, 1u
gpg: depth: 1  valid:   1  signed:   0  trust: 1-, 0q, 0n, 0m, 0f, 0u
[patched] Step 3: Running 09_cleanup.sh and inspecting on-disk /etc/pacman.d/gnupg
--> Archlinux 09_cleanup.sh
warning: database file for 'core' does not exist (use '-Sy' to download)
warning: database file for 'extra' does not exist (use '-Sy' to download)
  --> NB: No packages to clean up
  --> Cleaning up pacman state...
umount: /tmp/inst-patched/var/cache/pacman: not mounted.

Cache directory: /var/cache/pacman/pkg/
:: Do you want to remove ALL files from cache? [y/N] 

Database directory: /var/lib/pacman/
:: Do you want to remove unused repositories? [Y/n] 
removing unused sync repositories...
warning: database file for 'core' does not exist (use '-Sy' to download)
warning: database file for 'extra' does not exist (use '-Sy' to download)
 --> Cleaning /etc/resolv.conf
 --> Cleaning and verifying pacman keyring state on disk...
[patched] private-keys-v1.d mode=0 lsattr=----i---------e------- leaked_secret_keys=0 leaked_rev_certs=0
[patched] fstab ramfs template line: tmpfs                   /etc/pacman.d/gnupg/private-keys-v1.d       ramfs   defaults,noexec,nosuid,nodev,mode=000    0 0
[patched] Step 4: Second 00_prepare.sh rebuild after +i on bootstrap -> rc=0
gpg: WARNING: The key's User ID is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 3E80 CA1A 8B89 F69C BA57  D98A 76A5 EF90 5444 9A5C
  --> NB: Bootstrap tarball not newer than bootstrap directory, will use existing!
=== ARCHLINUX #83 END-TO-END PROOF COMPLETE ===
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6f8cdece3143b2e908cd4374197cf65053374d99/proofs/QubesOS__qubes-builder-archlinux__83/trace-after-pr83.log

</details>

Written with AI assistance.



===== 712: QubesOS/qubes-core-agent-linux#712 =====
Title: archlinux: remediate leaked pacman master key on upgrade [sec:high]
----- body -----
Published Arch templates ship the pacman master secret key on disk, so any AppVM based on such a template can read it and sign packages that its sibling AppVMs trust. With this PR, upgrading `qubes-vm-core` on an existing template removes the leaked key and rotates the pacman keyring (QubesOS/qubes-issues#6242).

Security grounds: an attacker who controls one of the template's update mirrors can [compromise the template and every qube based on it](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/template_archlinux/arch-chroot-lite#L22-L24), because pacman accepts packages signed with the key copied from the public template RPM. A system is affected only if it has a community Arch template built since `qubes-builder-archlinux` [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021), or a clone or StandaloneVM made from one. Shown: from a test repository with `SigLevel = Required`, pacman in the published R4.3 template on Qubes OS 4.3.2 installed a package signed with the copied key (QubesOS/qubes-issues#11350).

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

