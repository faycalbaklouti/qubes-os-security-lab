BLOCKING: none

NON-BLOCKING:
- Commit message, sentence 2: "In dom0, zpool import lists that pool, and the kernel already reads its metadata to do so." (S6 two propositions; T7 "already" is vague) | "In dom0, zpool import lists that pool. Even the listing makes the kernel load the pool's metadata." (`spa_tryimport`, CONTEXT.md §1)
- Commit message, sentence 3: "zpool import -a imports the pool and mounts it where the qube chooses." It opens with a lowercase command and leaves the effect implicit (T7) | "With -a it also imports the pool and mounts it where the qube chooses, for example over /usr/local/bin." This was shown in arm 1.
- "Carry a patch that makes zpool import skip block devices that have DM_UDEV_DISABLE_DISK_RULES_FLAG set in udev." (W3 light verb "makes") | "Patch zpool import to skip block devices whose udev entry has DM_UDEV_DISABLE_DISK_RULES_FLAG=1."
- "Qubes OS rules set this flag on every qube volume." (W1: "rules" could be read as policy rules) | "The udev rules of Qubes OS set this flag on every qube volume."
- "This has two costs." (W8/T7: the count claims to be complete, but it isn't. The flag also hides pools on xvd devices attached to dom0 and on LVs named `vm-*` in any VG, per `00-`/`12-qubes-ignore-*.rules` in CONTEXT.md §3) | "Pools on other devices these rules mark are no longer found either, every loop device among them." Then keep the `-d <dir>` and no-udev-database sentences.
- "In the default search libblkid still probes every device, as the blkid command does." (T7: the comparison understates the gap. Qubes' rules exist precisely so that udev's blkid never probes qube volumes, and QSB-078 treated "exposes the LVM metadata parser in dom0 to untrusted data" as the bug itself) | "In the default search libblkid still probes every device for its type before this check runs."
- PR text, libblkid question: "That would change the device names that pools are found under." That is true only for switching to the directory scan. Probing each allowed device with `blkid_get_dev()` instead of `blkid_probe_all_new()` keeps blkid's names, except possibly `/dev/mapper` against `dm-N`. It is unverified | Name the concrete option so the maintainer can answer yes or no: "Should the default search also probe only devices that pass this check?" Drop the naming claim or qualify it with "probably".
- PR text: the "why not upstream" sentence promised in PLAN.md is missing. Every future version bump has to rebase the patch, because master moved this code into `zpool_dev_probe_ok()`. Community version-bump PRs (qubes-zfs.md §4, #2-#4) will hit the conflict | Add one clause: "Upstream master moved this check into `zpool_dev_probe_ok()`. I'll propose the same filter there so the patch can be dropped later."
- PR text: "The user's pools on a disk, a LUKS mapping, an LV, a zvol and a file were still found" (T7: the file pool is found only with `-d`, and not at all as a loop device) | "...a zvol, and a file with `-d`, were still found and imported."
- Commit body length: 4 paragraphs, where the repository median is a 2-line body and marmarek's own precedent, qubes-lvm2 2a17e61 (https://github.com/QubesOS/qubes-lvm2/commit/2a17e61), is one line. This is information only (qubes-zfs.md §5) | After the rewrites above, cut anything that repeats the PR text. Keep the cause, the change and the cost lines.

CHOICE: Option A as built. The patch is one bare-diff file plus `Patch0:` and `%patch -P 0 -p1` in the packaging repository, with `version` and `rel` untouched. That is the shape marmarek used for the same class of bug in qubes-lvm2 2a17e61, and it respects qubes-zfs.md §2/§4 (minimal spec delta, no version bump).

The check reads the existing Qubes record of qube volumes instead of copying it:
- QubesOS/qubes-core-admin-linux#118 and #120 (https://github.com/QubesOS/qubes-core-admin-linux/pull/118, /120), both merged by marmarek, including the "assume it is a Qubes volume" fail-closed default.
- A' would duplicate that list, and qubes-lvm2 needed 8fd2d2a and 436f434 to repair it.
- B leaks into `zfs_resolve_shortname()` and can be bypassed through the environment.

I checked the code against zfs-2.4.5 `zutil_import_os.c`:
- The call sits after the `stat64()` type check and before `open()`, the same place master runs `zpool_dev_probe_ok()`.
- Every candidate passes through it, including label-path re-entry.
- The lookup is by `st_rdev`, so an alias path in `-d` can't bypass it.
- The direct `udev_device_get_is_initialized()` call avoids 2.4.5's misnamed `HAVE_LIBUDEV_UDEV_DEVICE_GET_IS_INITIALIZED` macro.
- A udev context per call is safe in the thread pool, `udev_device_unref(NULL)` is safe, and omitting the stub fails closed at build time.

The traces in pr-body.md show all three arms: stock and reverted import `evil` and run the qube's `qvm-ls`, the patched build offers no qube pool, and the user's pools still import. Both trade-offs fall the way the maintainers would choose:
- A downstream patch now, with an upstream follow-up, rather than waiting for a release, as with lvm2.
- Fail-closed, so loop devices and devices without a udev entry are dropped, rather than fail-open, as in core-admin-linux#120 ("If in doubt, do not scan zvols").

On the PR's open option, the maintainers would merge this narrow patch now and take the libblkid probe as a separate answer to the question. The patch removes the demonstrated kernel load and mount, and it doesn't touch blkid's device naming.

VERDICT: ready after the non-blocking changes
