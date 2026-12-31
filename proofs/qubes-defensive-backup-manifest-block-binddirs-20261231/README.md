# Backup restore, block device and bind-dirs fixes

Four small fixes in three repositories. A backup that lost its firewall rules or a volume restores without an error. A whole disk and one of its partitions can go to two different qubes. A partition of an unrelated disk can match an auto-attach assignment. A qube can plant a symlink that bind-dirs follows onto the root file system. Tests are in their own commits. The harnesses run the real code of the patched files. They fail on the base commits and pass with the patches.

## What the patches change

| Repository | What breaks | Fix |
|---|---|---|
| `qubes-core-admin-client` | Each file of a v4 backup is authenticated alone. Anyone who can change the backup medium can delete the archive of a `firewall.xml` or of a volume. The qube restores with the default rules, which allow all traffic, and no passphrase is needed. | `qubes.xml` lists the files of each qube. A restore of such a backup fails when a listed archive that it uses is missing. |
| `qubes-core-admin` | The backup does not list the files, so the restore cannot tell what is missing. | `qubes.xml` of a new backup gets a `backup-files` feature for each qube. |
| `qubes-core-admin-client` | A failed import of a volume or of `firewall.xml` is logged and swallowed. The restore ends without an error. | Raise the error again. The extraction worker reports the archive and the restore fails. |
| `qubes-core-admin` | The block extension only compares the exact port of a device. A disk and one of its partitions have different ports, so both can be attached read-write to two qubes at once. | Also check the disk of a partition and the partitions of a disk. The same qube may still get both. |
| `qubes-core-admin` | A block device that has no known parent, such as a SATA disk or a partition whose disk is hidden, gets an identity that starts with the placeholder for unknown values, or with an empty parent such as `:1` for an NVMe, loop or device-mapper device. An assignment for any port with that identity matches every other such disk. | `DeviceAssignment.devices` refuses every identity that starts with the placeholder or with `:`, not only the bare placeholder. |
| `qubes-core-agent-linux` | With custom-persist, a path below a persisted directory can be a symlink planted by the qube. `bind-dirs.sh` resolves it and bind mounts a directory of `/rw/bind-dirs` over the target. A file the qube wrote comes back after a reboot on the root file system. | When it mounts a custom-persist entry, skip it if the path or one of its parent directories is a symlink. The check runs again before an entry with options pre-creates its files. |

The backup list needs both repositories. A new core-admin writes it and a new client requires it. A client that is newer than the backup restores as before. An older client ignores the list and keeps a `backup-files` feature on the restored qube.

## Checks

| Check | Code it runs | Before | After |
|---|---|---|---|
| `backup_restore_integrity.py` | the real `BackupRestore` and `ExtractWorker3` on real scrypt encrypted v4 archives | both restores end without an error and the qube has the rule `accept` | both restores fail |
| `block_overlap.py` | the real block extension and libvirt template, with stand-in qubes | `sda` goes to one qube and `sda1` to another | the second attachment is refused |
| `block_device_id.py` | the real `BlockDevice` and `DeviceAssignment` | the assignment matches `sdc2` and `sdd2` | nothing matches |
| `bind_dirs_symlink.py` | the real `bind-dirs.sh`, with stand-ins for `mount` and `qubesdb-multiread`. The stand-in `mount` copies a directory over its target, so a nested persisted directory shows its planted symlink only after the parent is mounted | the planted symlinks, direct, nested below a persisted directory and below a symlinked parent, are bind mounted over files of `/etc/cron.d` | only the regular file and the persisted directory are bind mounted |

Ten unit tests fail on the base commits and pass with the fixes. After the fixes, 127 block, device and backup tests of the core repository pass. So do 34 backup tests of the client, and 20 slow ones are skipped. I also ran the six slow restore tests of the r4 backup format by hand on the fixed client, and they pass. The shell syntax check of `bind-dirs.sh` passes.

## Limits of the evidence

I ran unit tests and the harnesses on a Linux build host. I did not test on a live Qubes OS system or with a real `qvm-backup` run. The harnesses use stand-ins for qubes, libvirt, `mount` and `qubesdb-multiread`.

The backup fix protects only backups that carry the list. Old backups restore as before. A backup that lost the list itself still restores, because `qubes.xml` is the part that stays authenticated. Fixing that needs the backup format to authenticate the list of archives, which is a larger change for the maintainers to decide.

The block fix does not change the helper in `qubes-linux-utils` that attaches the device. It only closes the check in qubesd. The `O_EXCL` flag in the loop device teardown and the missing udev trigger are not part of this change.

The identity of a block device still has no serial number or model. The fix only stops the placeholder from matching. It does not give every disk a unique identity.

`qvm-backup-restore --verify-only` does not extract data, so it does not check the file list. The scripts still ignore the 5-field custom-persist entries of the home and local directories, as before.

## Files

- `patches/<repository>/` has the commits as `git format-patch` output, fixes and tests in separate commits.
- `harnesses/` has the four harnesses above.
- `trees.json` has the base commit, the final commit and tree, and every commit of each repository.
- `verify.sh` applies the patches with `git am` and runs every check. `verification.log` is its output.
- `style-check.log` lists the checks of every commit message and of every patch series, and of this page.

Run it with `REPOS_SEARCH_PATH=/path/one:/path/two ./verify.sh`. `VERIFY_TMP` names the directory for scratch files. It needs git, bash, scrypt, tar, and Python with pytest, lxml, jinja2 and setuptools. The checkouts are the three patched repositories and `qubes-core-qrexec`.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the four problems | Gemini 4 Neon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review of the patches | Gemini 4 Neon |

</details>

Written with AI assistance: models found problems, wrote and reviewed patches, tests and page, and I ran the harnesses.
