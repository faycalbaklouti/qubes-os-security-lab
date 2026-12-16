BLOCKING: none

NON-BLOCKING:
- The smallest fix is to restore trust in the installed keyrings before removing the exposed master key and its secret file. The diff does only that for the supported layout. | Keep the migration in `archlinux/PKGBUILD.install:404-430`.
- `post_upgrade()` owns the repair. Lines 409-413 locate the files, 414-416 resolve each fingerprint, 419-420 restore trust and remove the key, and 421 removes its file. Lines 414 and 419 repeat the full key listing and keyring setup for each matching file. | Keep the single loop. There is no second implementation or scheduler in the diff.
- I searched for `pacman-key`, `populate_keyring`, `private-keys-v1`, `--with-keygrip`, `--output=fstype` and `/etc/pacman.d/gnupg`. `archlinux/PKGBUILD-keyring.install:1-4` populates only `qubesos-vm`; `archlinux/PKGBUILD.in:115-119` defines the ramfs mount. Neither performs this repair. | No existing helper or test fixture replaces the hunk.
- The ramfs, file-existence and fingerprint checks each prevent an inappropriate deletion. The patch adds or changes no tests. | Delete no branch or test. No guard-only test was added.
- The commit message at line 15 says all hand-added keys stay valid. Lines 412-420 select every matching secret file beneath the ramfs, regardless of origin. The recorded cases 6 and 11 establish preservation for keys signed by a different master key. | Drop the unconditional sentence about hand-added keys. No existing operator, default, installation path or test changes.

CHOICE: n/a
VERDICT: ship
