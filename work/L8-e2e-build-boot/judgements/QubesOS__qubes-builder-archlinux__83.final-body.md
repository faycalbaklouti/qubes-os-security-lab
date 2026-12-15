Fixes the Arch Linux template build writing the pacman master secret key into the published template image.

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
