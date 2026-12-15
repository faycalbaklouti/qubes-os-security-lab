BLOCKING: none

NON-BLOCKING:
- Smallest fix | Pass the chroot path to `setup_volatile_secret_key_dir` at `template_archlinux/arch-chroot-lite:91`. The other three hunks address consequences of that fix.
- State ownership | `setup_volatile_secret_key_dir` owns the key directory and ramfs at `template_archlinux/arch-chroot-lite:17-69`. `chroot_teardown` releases the mount at lines 117-123. `prepare-chroot-base:31-32` clears the immutable flag only on the cached bootstrap. Removing that cleanup broke both cache refresh and removal on ext4.
- Repeated initialization | `prepare-chroot-base:61-62` initializes the bootstrap keyring. `template_archlinux/01_install_core.sh:19-20` populates the installed keyring. `template_archlinux/04_install_qubes.sh:98-100` creates a fresh signing key for the optional Qubes repository. These calls serve different roots or signing sessions. Keep all three.
- Existing helpers and fixtures | Searched for `pacman-key`, `private-keys-v1.d`, `chattr`, `SKIP_VOLATILE_SECRET_KEY_DIR`, mount helpers and cleanup handlers. The patch reuses `chroot_add_mount`, `chroot_teardown` and `exit_prepare`. Neither `run_pacman` wrapper runs `pacman-key`. The repository has no unit-test fixture.
- Deletions and tests | Delete no hunks or branches. No tests were added or changed. The supplied build, boot, package verification and cache removal results exercise observable behaviour. Reverting the path argument restored the leaked key.
- Behaviour beyond the bug | The build now logs a missing signing key during pacstrap, then populates the installed keyring. The tested image contains three local public master keys instead of one. All 183 other keys matched stock. The new `&&` chains require successful initialization before signing, and `|| true` preserves the original exit status during cleanup. No repository defaults or signature policies changed. Only stage 01 was tested without the Qubes repository.

CHOICE: n/a

VERDICT: ship
