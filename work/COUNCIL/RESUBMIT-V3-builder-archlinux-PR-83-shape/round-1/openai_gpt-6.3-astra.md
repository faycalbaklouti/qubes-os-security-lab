BLOCKING: none

NON-BLOCKING:
- Smallest fix | Pass the chroot path to the existing ramfs helper, initialize each keyring where it needs a signing key and restore bootstrap removability. The diff does only that.
- State ownership | `template_archlinux/arch-chroot-lite:17-69` owns the secret key directory. `chroot_setup()` passes the root at line 91, and `chroot_teardown()` unmounts it at lines 117-123. `prepare-chroot-base:33` clears the immutable flag only on the cached bootstrap.
- Repeated initialization | `prepare-chroot-base:62-63` and `:75-76` populate different roots. `template_archlinux/04_install_qubes.sh:99-101` needs another initialization because the previous ramfs is gone. Keep all three.
- Existing helpers | I searched all three scripts for `pacman-key`, `chattr`, mount handling and cleanup. The patch reuses `setup_volatile_secret_key_dir()`, `chroot_add_mount()` and `exit_prepare()`. Neither `run_pacman()` nor `run_pacman_single()` runs `pacman-key`. The repository has no unit test fixtures.
- Deletions and tests | No hunk, branch or test to delete. The supplied builds check image contents, key validity, package installation and cache removal. None merely exercises a guard.
- Behaviour beyond the bug | No defaults, repository selection, public options or existing tests change. The new `&&` chain stops signing if initialization or import fails. Cleanup preserves the original exit status. Reusing a stock bootstrap leaves its old secret key in the cache but excludes it from the image (`build-evidence-r3.txt:47-59`).

CHOICE: n/a

VERDICT: ship
