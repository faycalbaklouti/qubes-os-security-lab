# Audit update 31 December 2026: Wave 28, storage, backup, update pipeline and Salt

Wave 28 found no Qubes security bulletin. It adds 31 defensive commits in 6 `QubesOS/*` repositories, split into three tracker-only bundles: 19 minimal fixes and 12 separate unit-test commits. We opened no upstream pull request or ticket, and no patch ran on a Qubes OS system. The [model list](#models-used) names every model.

The worst bug is in the backup restore. Each file of a v4 backup is authenticated alone, so anyone who can change the backup medium can delete the archive of a `firewall.xml`. The restored qube then gets the default rules, which allow all traffic, and no passphrase is needed.

| Bundle | Repositories | Commits | Fixes | Tests | Commit |
|---|---:|---:|---:|---:|---|
| [qubes-defensive-storage-snapshot-tar-udev-20261231](../../proofs/qubes-defensive-storage-snapshot-tar-udev-20261231) | 4 | 10 | 7 | 3 | `88cdf93e3431` |
| [qubes-defensive-dom0update-vmupdate-qubesctl-20261231](../../proofs/qubes-defensive-dom0update-vmupdate-qubesctl-20261231) | 3 | 8 | 6 | 2 | `812d2cf9774f` |
| [qubes-defensive-backup-manifest-block-binddirs-20261231](../../proofs/qubes-defensive-backup-manifest-block-binddirs-20261231) | 3 | 13 | 6 | 7 | `561f310beffc` |

Three repositories appear in more than one bundle, so the 31 commits touch 6 unique repositories.

## Why nothing went to qubes-issues

New upstream submissions are paused, so every commit stays in our tracker. None of the bugs has a demonstrated security impact on a default Qubes OS install, so none meets the bar for `QubesOS/qubes-issues`.

- **Backup file manifest** protects an administrator who restores a backup from a medium that someone else could change. The fix only covers backups that carry the new list, and a backup that lost the list itself still restores.
- **Block device checks** harden persistent and manual block attachment. A disk and its partition in two qubes, or a disk with an unknown parent that matches an auto-attach assignment, needs an administrator who already assigned block devices.
- **`resize-rootfs` and `bind-dirs.sh`** harden a boundary inside one qube. A member of the `qubes` group, or code that already runs in the qube, can influence a path that root then uses.
- **Update tools and the Salt runner** report a success after a failure. The result is a wrong status in the Qubes Update tool or in `qubesctl`, not access across qubes.
- **Udev scripts and storage cleanup** leave state behind or trust a directory that the `qubes` group can write. The damage stays in dom0 storage or in the qube.

## Bundle 1: Storage, snapshots, tar and udev

Four repositories with 10 commits: 7 fixes and 3 tests.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/qubes-core-admin` | Stopping an AppVM on a file pool removes the snapshot of the running template, while its origin device is still active. | Skip a snapshot dependency while the origin device of its base image exists. | 1 |
| `QubesOS/qubes-core-admin` | When the caller of `admin.vm.volume.Import` disappears after `ImportBegin`, the volume stays in the importing state and blocks later imports. | Report a failed import from the `EXIT` trap while one is pending. | 1 |
| `QubesOS/qubes-core-admin` | After a failed clone, nothing awaits `volume.remove()`. The data stays on disk and `rmdir()` hides the original error with `ENOTEMPTY`. | Make `VmCreationManager` an asynchronous context manager and await the removal. A test commit covers it. | 2 |
| `QubesOS/qubes-core-admin` | `tarwriter` writes the end-of-archive blocks right after data whose size is not a multiple of 512 bytes, and GNU tar warns. | Pad the data to a whole block first. A test commit covers it. | 2 |
| `QubesOS/qubes-core-admin-client` | Restore reads the size of an extracted file from the verbose output of `tar`. An owner name with a space does not match, so the import of that file fails. | Pass `--numeric-owner` to `tar`. A test commit covers it. | 2 |
| `QubesOS/qubes-core-agent-linux` | `resize-rootfs` writes its `udevadm` wrapper to a fixed path in `/run/qubes`, which the `qubes` group can write, and puts that directory first in `PATH`. | Create the wrapper in a new `mktemp` directory directly under `/run`, which only root can write, and remove it from an `EXIT` trap. | 1 |
| `QubesOS/qubes-linux-utils` | The slave cache of a device mapper device is in `/run/qubes`. `udev-block-add-change` follows a planted symlink as root, and `udev-block-remove` hangs on a planted FIFO. | Keep the cache in `/run/qubes-block-slaves`, which only root can write. Accept only plain device names and read only a regular file that is not a symlink. | 1 |

| Check | Without the commits | With the commits |
|---|---|---|
| `destroy_snapshot.py` | the template snapshot is removed while the origin runs | the snapshot is kept |
| `import_trap.py` | qubesd is never told and the volume stays importing | qubesd gets `fail` once |
| `resize_rootfs.py` | the planted files are used | the planted files are ignored |
| `udev_block_remove.py` | the symlink is followed and the FIFO hangs the script | only plain device names are used, in the root directory |

Three unit tests fail on the base commits and pass with the fixes. They cover the failed clone, the odd file size and the owner name with a space.

## Bundle 2: Dom0 update, vmupdate and Salt

Three repositories with 8 commits: 6 fixes and 2 tests.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/qubes-core-admin-linux` | `qubes-dom0-update --just-print-progress` with an old UpdateVM template stores the exit status of `sed`, so a failed download counts as a success. | Read the status of `qvm-run` from `PIPESTATUS`. | 1 |
| `QubesOS/qubes-core-admin-linux` | When the transfer of the update agent fails, `vmupdate` runs the entrypoint anyway, and an older agent can report `done success`. | Return the result of the transfer. A test commit covers it. | 2 |
| `QubesOS/qubes-core-admin-linux` | A command killed by signal N has the return code -N, which `ProcessResult` drops because it keeps the highest code starting at 0. | Convert the code to 128 + N, as a shell does. A test commit covers it. | 2 |
| `QubesOS/qubes-core-agent-linux` | `upgrades-installed-check` simulates `upgrade`, while `qubes-vm-update` installs with `dist-upgrade`. A kernel with a new ABI is held back, so dom0 clears `updates-available`. | Simulate `dist-upgrade`. | 1 |
| `QubesOS/qubes-mgmt-salt` | When `qrexec-client` for `qubes.SaltLinuxVM` is killed by a signal, `qubesctl` prints `ERROR` and exits with 0. | Convert the return code to 128 + N, like `exit_on_signal()` in the same file. | 1 |
| `QubesOS/qubes-mgmt-salt` | `qubes.SaltLinuxVM` reads the command with `read` and no `-r`. A backslash is removed and an argument with a newline is cut off. | Read the qube name with `read -r` and the rest of the input with `cat`. | 1 |

| Check | Without the commits | With the commits |
|---|---|---|
| `h01_dom0_update_progress.py` | the script goes on to receive the updates | it prints `done error` and exits with 1 |
| `h02_vmupdate_transfer.py` | the old agent runs and the final status is `success` | nothing else runs and the final status is `error` |
| `h03_upgrades_check_dist_upgrade.py` | prints `true` | prints `false` |
| `h04_salt_runner_and_rpc.py` | exit status 0 after a kill, and the arguments are changed | exit status 137, and the arguments arrive as sent |

Three unit tests in `qubes-core-admin-linux` fail on the base commit and pass with the fixes. With a check-only run and progress output on an old UpdateVM template, dom0 update now prints an error when updates exist. No tool in these repositories uses both options together.

## Bundle 3: Backup manifest, block devices and bind-dirs

Three repositories with 13 commits: 6 fixes and 7 tests.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/qubes-core-admin` | A new backup does not list the files of each qube, so a restore cannot tell what is missing. | `qubes.xml` gets a `backup-files` feature for each qube. A test commit covers it. | 2 |
| `QubesOS/qubes-core-admin-client` | A restore does not notice a missing `firewall.xml` or volume archive. | Fail when a listed archive that the restore uses is missing. A test commit covers it. | 2 |
| `QubesOS/qubes-core-admin-client` | A failed import of a volume or of `firewall.xml` is logged and swallowed. | Raise the error again, so the restore fails. A test commit covers it. | 2 |
| `QubesOS/qubes-core-admin` | The block extension compares only the exact port, so a disk and one of its partitions can go read-write to two qubes. | Also check the disk of a partition and the partitions of a disk. The same qube may still get both. Two test commits cover it. | 3 |
| `QubesOS/qubes-core-admin` | A block device with no known parent gets an identity that starts with the placeholder or with `:`, and an assignment for it matches every other such disk. | `DeviceAssignment.devices` refuses every identity that starts with the placeholder or with `:`. Two test commits cover it. | 3 |
| `QubesOS/qubes-core-agent-linux` | With custom-persist, `bind-dirs.sh` resolves a symlink planted by the qube and bind mounts a directory of `/rw/bind-dirs` over its target. | Skip an entry when the path or one of its parent directories is a symlink. | 1 |

The backup list needs two repositories. A new `qubes-core-admin` writes it and a new `qubes-core-admin-client` requires it. A new client still restores an old backup as before, and an older client ignores the list.

| Check | Without the commits | With the commits |
|---|---|---|
| `backup_restore_integrity.py` | both restores end without an error and the qube has the rule `accept` | both restores fail |
| `block_overlap.py` | `sda` goes to one qube and `sda1` to another | the second attachment is refused |
| `block_device_id.py` | the assignment matches `sdc2` and `sdd2` | nothing matches |
| `bind_dirs_symlink.py` | the planted symlinks are bind mounted over files of `/etc/cron.d` | only the regular file and the persisted directory are bind mounted |

Ten unit tests fail on the base commits and pass with the fixes.

## Defensive commits

| Repository | Bundle | Base commit | Final tree | Fixes | Tests |
|---|---|---|---|---:|---:|
| `qubes-core-admin` | 1 | `8e45f31d198d` | `5609aea1ba1b` | 4 | 2 |
| `qubes-core-admin-client` | 1 | `e25f8150ed96` | `df39799b8161` | 1 | 1 |
| `qubes-core-agent-linux` | 1 | `b7b82087aaf3` | `679b6d5b2927` | 1 | 0 |
| `qubes-linux-utils` | 1 | `fc2391371f38` | `0e24009b2afe` | 1 | 0 |
| `qubes-core-admin-linux` | 2 | `3cddca7df6b8` | `e967b224c53f` | 3 | 2 |
| `qubes-core-agent-linux` | 2 | `b7b82087aaf3` | `54792f7ca585` | 1 | 0 |
| `qubes-mgmt-salt` | 2 | `f3619c8a669c` | `5827a1cf3f9f` | 2 | 0 |
| `qubes-core-admin` | 3 | `8e45f31d198d` | `3e1b146b2f8c` | 3 | 5 |
| `qubes-core-admin-client` | 3 | `e25f8150ed96` | `0dabc5cd353f` | 2 | 2 |
| `qubes-core-agent-linux` | 3 | `b7b82087aaf3` | `4e82fd0a84e9` | 1 | 0 |

The totals are 19 fixes and 12 tests. The series of one repository start from the same base commit in every bundle, but they touch different files, so they apply together.

## Left out on purpose

| Topic | Why it has no commit here |
|---|---|
| Progress values outside 0 to 100 in `vmupdate` | `QubesOS/qubes-core-admin-linux#250` and `QubesOS/qubes-desktop-linux-manager#363` cover it. |
| Which keys verify the packages of `qubes-dom0-update` | `QubesOS/qubes-core-admin-linux#254` covers it. |
| Reused management disposables in Salt | `QubesOS/qubes-mgmt-salt#50` covers it. |
| Authenticating the list of backup archives in the backup format | It is a larger format change for the maintainers to decide. |
| Serial number or model in the identity of a block device | The fix only stops the placeholder from matching. |
| `retcode_passthrough` for management disposables | It changes the exit status of every qubesctl run and needs a live check with salt-ssh. |
| Update proxy page in Global Config and the Whonix Salt state | They sit in code that an earlier set of patches already changes. |

## Not checked

All checks ran on one Linux host, not on Qubes OS, and no real `qvm-backup` run was made. The harnesses replace the qubes, libvirt, the mount and device tools, and the Salt libraries with stand-ins, and they run the real changed scripts or the relevant lines of them. The agent, utils and Salt repositories have no test commit, because they have no unit test fixtures, so their harnesses carry the evidence. We showed no root access for a group member on a real qube, so the `resize-rootfs` and `bind-dirs.sh` fixes are hardening.

<details id="models-used">
<summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery, storage, backup and udev bundle | Gemini 4 Neon |
| Discovery, Salt and vmupdate bundle | Gemini 4 Carbon |
| Discovery, backup manifest, block and bind-dirs bundle | Gemini 4 Neon |
| Cross-family review, storage and snapshot bundle | Gemini 4 Carbon |
| Cross-family review, Salt bundle, backup bundle and this report | Gemini 4 Neon |
| Patches, tests, harnesses and this report | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found bugs, Claude Sonnet 5.5 wrote patches and report, Carbon and Neon reviewed it.
