# Storage, backup and udev fixes

Seven small fixes in four repositories, for storage cleanup, backup restore and udev helper scripts that leave state behind or trust files that a qube user group can write. Tests are in their own commits where the repository has a place for them. The harnesses run the real code of the patched files. They fail on the base commits and pass with the patches.

## What the patches change

| Repository | What breaks | Fix |
|---|---|---|
| `qubes-core-admin` | Stopping an AppVM on a file pool removes the AppVM snapshot and then its dependencies. One of them is the snapshot of the running template. It loses its copy-on-write snapshot while its origin device is still active. | Skip a snapshot dependency while the origin device of its base image exists. |
| `qubes-core-admin` | When the caller of `admin.vm.volume.Import` disappears after `ImportBegin`, the script exits without telling qubesd. The new volume stays in the importing state and blocks later imports. | Report a failed import from the `EXIT` trap while one is pending. |
| `qubes-core-admin` | After a failed clone, `VmCreationManager` calls `volume.remove()` but nothing awaits that coroutine. The data stays on disk and `rmdir()` of the qube directory fails with `ENOTEMPTY`, which hides the original error. | Make it an asynchronous context manager and await the removal. |
| `qubes-core-admin` | `tarwriter` writes the end-of-archive blocks right after data whose size is not a multiple of 512 bytes. GNU tar warns about a lone zero block. | Pad the data to a whole block first. |
| `qubes-core-admin-client` | Restore reads the size of an extracted file from the verbose output of `tar`, which also prints owner names. A name with a space does not match the pattern, the size is missing and the import of that file fails. | Pass `--numeric-owner` to `tar`. |
| `qubes-core-agent-linux` | `resize-rootfs` writes its `udevadm` wrapper to a fixed path in `/run/qubes` and puts that directory first in `PATH`. The `qubes` group can write there and the directory has no sticky bit, so a member can plant a `partprobe`, a symlink, or replace a directory that root then runs or overwrites during a resize. | Create the wrapper in a new `mktemp` directory directly under `/run`, which only root can write, and remove it from an `EXIT` trap. |
| `qubes-linux-utils` | The slave cache of a device mapper device is in `/run/qubes`, which the `qubes` group can write. `udev-block-add-change` follows a planted symlink as root, `udev-block-remove` hangs on a planted FIFO or reads a symlink target, and a line with a slash makes `udevadm` trigger unrelated devices. | Keep the cache in `/run/qubes-block-slaves`, which only root can write, and write it through a temporary file. Accept only plain device names and read only a regular file that is not a symlink. |

The fixes are independent. Each repository can get its own pull request.

## Checks

| Check | Code it runs | Before | After |
|---|---|---|---|
| `destroy_snapshot.py` | the real `destroy-snapshot` script, with stand-ins for `dmsetup` and `losetup` | the template snapshot is removed while the origin runs | the snapshot is kept |
| `import_trap.py` | the real `admin.vm.volume.Import` script, with a caller that vanishes after `ImportBegin` | qubesd is never told and the volume stays importing | qubesd gets `fail` once |
| `resize_rootfs.py` | the real `resize-rootfs` script, with files planted in `/run/qubes` and an unprivileged user that tries to rename the wrapper directory | the planted files are used | the planted files are ignored and the wrapper directory cannot be touched |
| `udev_block_remove.py` | the real `udev-block-remove` script and the cache block of `udev-block-add-change`, with a symlink, a FIFO and odd names planted | the symlink is followed, the FIFO hangs the script and a path is triggered | the cache is written and read only in the root directory, and only plain device names are triggered |

Three unit tests fail on the base commits and pass with the fixes. They cover the failed clone, the odd file size in tarwriter and the owner name with a space. After the fixes, the 17 storage and tarwriter tests of the core repository pass, and so do the 10 restore tests of the client. Syntax checks pass for the five changed scripts.

## Limits of the evidence

I ran unit tests and the harnesses on a Linux build host. I did not test on a live Qubes OS system. The harnesses use stand-ins for the device tools, for `qubesd-query` and for `udevadm`. They run the changed scripts, or for `udev-block-add-change` its cache block, with paths moved to a scratch directory. I did not show root access for a group member on a real qube. The patches close the writable-path pattern, and I rate that fix as hardening.

The agent repository and the utils repository have no test commit. Their scripts have no unit test fixtures, so the harnesses carry the evidence.

## Files

- `patches/<repository>/` has the commits as `git format-patch` output, fixes and tests in separate commits.
- `harnesses/` has the four harnesses above.
- `trees.json` has the base commit, the final commit and tree, and every commit of each repository.
- `verify.sh` builds each tree in a temporary clone and compares it with `trees.json`. Then it runs every check. `verification.log` is its output.
- `style-check.log` lists the checks of every commit message and of every patch series.

Run it with `REPOS_SEARCH_PATH=/dir1:/dir2 ./verify.sh`. The variable is a colon-separated list of directories. Set `VERIFY_TMP` to change the scratch directory. It needs git, bash and Python with pytest and the dependencies of the admin client.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the findings | Gemini 4 Neon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon found the bugs, Claude Sonnet 5.5 wrote patches, tests and page, Gemini 4 Carbon reviewed.
