# QSC-06 storage code-correctness spot check

Reviewed all 33 matching manifest rows against the `r44` source. Eight functions had defects, six had notes, and 19 agreed with the first-pass `clean` verdict.

| Scope | agree | clean-with-note | missed-defect | Rows |
|---|---:|---:|---:|---:|
| `SPOTCHECK.tsv` and `STATUS` | 19 | 5 | 8 | 32 |
| Extra manifest row, below | 0 | 1 | 0 | 1 |
| Full `QSC-06` batch | 19 | 6 | 8 | 33 |

The manifest has 33 distinct `QSC-06` entries. To preserve the requested 32-row TSV, it contains the first 32 matches in manifest order. The last match, on manifest line 196, is recorded below with its verdict. This is a source review, not a live Qubes or storage-backend test. The file, reflink, and ZFS notes distinguish real defects from API limitations and cases already mentioned in the manifest.

## Missed defects

1. `CallbackVolume.import_data_end` (`qubes-core-admin/qubes/storage/callback.py:556-557`). A failing post-hook can turn a committed import into an apparent failure. The file backend has already renamed the imported image into place (`qubes-core-admin/qubes/storage/file.py:439-446`). The volume-clear caller then emits `success=False` on the hook exception, even though the volume was cleared (`qubes-core-admin/qubes/api/admin.py:703-717`).
2. `FileVolume.resize` (`qubes-core-admin/qubes/storage/file.py:354-371`). The code changes the image before looking up its loop device. It never checks the lookup exit status. If the lookup fails and produces no matching stdout, the function reports success without updating the active loop or device-mapper capacity. The smaller-size check mentioned in the manifest is a separate documentation mismatch: the file backend says it rejects shrinking, but the documented CLI allows it with `--force`.
3. `ThinPool.size` (`qubes-core-admin/qubes/storage/lvm.py:194-201`). Capacity is read from the existing cache, without a refresh. Both `usage_details` and the pool-info API read capacity before usage triggers a refresh (`qubes-core-admin/qubes/storage/lvm.py:203-217`; `qubes-core-admin/qubes/api/admin.py:927-935`). If pool capacity changes after the last refresh, those calls can pair the old capacity with new usage.
4. `ThinVolume._activate` (`qubes-core-admin/qubes/storage/lvm.py:467-471`). Dirty startup reaches this helper because the snapshot LV exists in the cache (`qubes-core-admin/qubes/storage/lvm.py:704-707,807-814`). The helper checks or activates the current LV, but the block device being attached is the snapshot LV (`qubes-core-admin/qubes/storage/lvm.py:856-867`). An inactive snapshot remains inactive. The manifest already noted the mismatch, but treated it as clean in its original scope.
5. `ThinVolume.start` (`qubes-core-admin/qubes/storage/lvm.py:817-818`). If startup and the `finally` refresh both fail, callers receive the refresh exception rather than the original failure. The refresh can raise on a failed `lvs` call (`qubes-core-admin/qubes/storage/lvm.py:318-335,1002-1004`). This is separate from the choice of LV in `_activate`.
6. `ReflinkVolume._remove_incomplete_images` (`qubes-core-admin/qubes/storage/reflink.py:240-243`). The glob for `private` can also match a sibling's `private-changes-dirty.img~…` temporary file. The temp file is named from the destination plus `~` (`qubes-core-admin/qubes/utils.py:225-247`). The two volumes can share a reflink pool and VM directory, and storage starts volumes concurrently (`qubes-core-admin/qubes/storage/reflink.py:110-118`; `qubes-core-admin/qubes/storage/__init__.py:848-858`; `qubes-core-admin/qubes/utils.py:346-358`). Removing the sibling's temporary name can make its final rename fail. The manifest already noted this race.
7. `_async_thread.wrapper` (`qubes-core-admin/qubes/storage/reflink.py:58-60`). Cancelling the coroutine does not stop a worker that is already running. Mutating methods such as `start` hold the volume lock around the coroutine, not the worker's lifetime (`qubes-core-admin/qubes/storage/reflink.py:258-261`; `qubes-core-admin/qubes/storage/__init__.py:277-286`). Cancellation can release that lock while the worker still changes files.
8. `ZFSPool.init_volume` (`qubes-core-admin/qubes/storage/zfs.py:608`). The documented pool-wide `snap_on_start_forensics=True` option is saved, but the factory uses `False` whenever the individual volume has no override (`qubes-core-admin/qubes/storage/zfs.py:496-509,557-567`). A normal snap-on-start volume is then deleted at shutdown instead of kept (`qubes-core-admin/qubes/storage/zfs.py:2497-2511`). The existing test supplies a volume-level override (`qubes-core-admin/qubes/tests/storage_zfs.py:784-804`). The manifest already noted the missing inheritance.

## Clean with notes

1. `driver_parameters` (`qubes-core-admin/qubes/storage/__init__.py:1148-1152`). The filter recognizes `**kwargs` by name, not by its signature kind. A third-party constructor using `**options` is advertised as requiring an `options` key, which the pool-add API then demands (`qubes-core-admin/qubes/api/admin.py:1030-1047`). No bundled constructor was identified with that shape.
2. `FileVolume._destroy_blockdev` (`qubes-core-admin/qubes/storage/file.py:277-281`). The driver passes through nonzero helper exits, but the helper deliberately exits zero when a mapper is still busy (`qubes-core-admin/linux/system-config/destroy-snapshot:20-27`). Success therefore means the helper accepted teardown, not that the mapper disappeared.
3. `ReflinkPool.__init__` (`qubes-core-admin/qubes/storage/reflink.py:75,83`). The constructor honors `setup_check=False`, but the saved pool config omits it (`qubes-core-admin/qubes/storage/reflink.py:130-138`). Reloading a serialized pool restores the default. This changes a later setup check, not the behavior of the initial constructor.
4. `ReflinkVolume._path_revision` (`qubes-core-admin/qubes/storage/reflink.py:407-413`). The default lookup indexes an empty list if there are no revisions, so a direct `revert()` gets `IndexError`. The admin RPC validates an explicit revision first (`qubes-core-admin/qubes/api/admin.py:566-574`).
5. `ReflinkVolume.export` (`qubes-core-admin/qubes/storage/reflink.py:364-369`). On a running volume with snapshots disabled, the clean image has been renamed away (`qubes-core-admin/qubes/storage/reflink.py:262-266`). A direct export returns the missing path. Backup and volume import reject that configuration before exporting (`qubes-core-admin/qubes/backup.py:832-839`; `qubes-core-admin/qubes/storage/__init__.py:928-934`).

### Extra manifest row

| chunk_id | files | function | lines | verdict |
|---|---|---|---|---|
| Q44-G-0124 | `qubes-core-admin/qubes/storage/zfs.py` | `_enoent_is_spe` | 253-261 | clean-with-note |

`qubes-core-admin/qubes/storage/zfs.py:257-261` translates any launch-time `FileNotFoundError` into “ZFS is not available.” On the non-root path, the program launched is `sudo` (`qubes-core-admin/qubes/storage/zfs.py:327-337`). If `sudo` is missing, the message incorrectly points to ZFS, although the chained exception still identifies the original failure.
