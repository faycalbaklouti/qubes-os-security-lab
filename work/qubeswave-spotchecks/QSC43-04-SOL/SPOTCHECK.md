# QSC43-04: release4.3 correctness spot check

I reviewed all 30 functions. I agreed with 14 clean verdicts, kept 9 with notes, and found 7 missed defects. The defects affect storage cleanup, startup, verification, lookup, resize, or import.

| Verdict | Rows | Meaning |
|---|---:|---|
| `agree` | 14 | No correctness issue found in the reviewed function and its relevant callers. |
| `clean-with-note` | 9 | A limited caveat, a backend-dependent behavior, or a problem the first pass already noted. |
| `missed-defect` | 7 | Source inspection shows a previously unreported failure on a supported operation or error path. |

This is an independent GPT 6.2 Sol review of the supplied `r43` tree and the Gemini 4 Neon clean batch. The results are based on source and caller inspection, not live tests. Paths below are relative to `<lanes>/qubeswave/trees/r43`.

## Missed defects

### `Storage.remove`: backend errors break best-effort cleanup

At `qubes-core-admin/qubes/storage/__init__.py:785`, the stop handler does not catch `StoragePoolException`. LVM raises that exception on a failed command (`qubes-core-admin/qubes/storage/lvm.py:981`). If an LVM stop raises it, cleanup exits before trying any volume deletions. The removal handlers at `qubes-core-admin/qubes/storage/__init__.py:793` and `qubes-core-admin/qubes/storage/__init__.py:797` also miss that exception.

### `Storage.set_revisions_to_keep`: snapshot mode can change during startup

The check at `qubes-core-admin/qubes/storage/__init__.py:822` only tests whether the libvirt domain is already active. Startup prepares storage at `qubes-core-admin/qubes/vm/qubesvm.py:1477`, then awaits a pre-spawn event before generating the final XML and starting the domain at `qubes-core-admin/qubes/vm/qubesvm.py:1490`. If revisions change to `-1` in that interval, the storage XML can point at the origin even though LVM prepared a snapshot (`qubes-core-admin/qubes/storage/lvm.py:820` and `qubes-core-admin/qubes/storage/lvm.py:869`).

### `Storage.stop`: one failed stop leaves stale running markers on other volumes

The wait at `qubes-core-admin/qubes/storage/__init__.py:861` raises if any stop coroutine failed, even though the helper waits for all of them (`qubes-core-admin/qubes/utils.py:335`). That skips marker removal at `qubes-core-admin/qubes/storage/__init__.py:869` for volumes whose stop succeeded. A stale marker can then block a dependent qube from starting when its source has snapshots disabled (`qubes-core-admin/qubes/storage/__init__.py:835`).

### `Storage.verify`: a file can pass the VM directory check

At `qubes-core-admin/qubes/storage/__init__.py:766`, `os.path.exists()` accepts a regular file in place of the VM directory. Drivers such as LVM verify their volumes independently of that path (`qubes-core-admin/qubes/storage/lvm.py:846`). If those checks and the verify event pass, the method returns `True` without verifying that the directory exists as a directory.

### `VolumesCollection.__getitem__`: a missing LVM volume can look present

The direct lookup at `qubes-core-admin/qubes/storage/__init__.py:958` relies on the backend to raise `KeyError` for a miss. `ThinPool.get_volume()` instead constructs a `ThinVolume` on a cache miss without checking that the volume exists (`qubes-core-admin/qubes/storage/lvm.py:160` and `qubes-core-admin/qubes/storage/lvm.py:172`). Membership uses the same lookup, so it also treats that object as proof of existence (`qubes-core-admin/qubes/storage/__init__.py:975`).

### `FileVolume._resize_snapshot_dev`: live resize targets a mapper device that does not exist

When a persistent file volume uses a loop device and snapshots are disabled, `resize()` calls the mapper helper because it only checks `save_on_stop` (`qubes-core-admin/qubes/storage/file.py:387`). The path selector returns the backing image in this mode (`qubes-core-admin/qubes/storage/file.py:585`). At `qubes-core-admin/qubes/storage/file.py:328`, `dmsetup table` fails because that image is not a mapper device. The backing file and loop capacity have already grown when this error reaches the caller.

### `ReflinkVolume.import_data`: a second import can replace an active staging file

At `qubes-core-admin/qubes/storage/reflink.py:384`, each import uses the same staging path. The file helper uses a replacement rename and allows an existing destination (`qubes-core-admin/qubes/storage/reflink.py:509` and `qubes-core-admin/qubes/utils.py:253`). The volume lock covers setup, not the caller's writes between `ImportBegin` and `ImportEnd` (`qubes-core-admin/qubes/api/internal.py:192`). Two overlapping imports can therefore leave the first writer on the old file while its completion commits or removes the new staging file (`qubes-core-admin/qubes/storage/reflink.py:389`).

## Clean with notes

| Function | Note |
|---|---|
| `_try_get_block_device_info` | `qubes-core-admin/qubes/ext/block.py:324` calls `.startswith()` on `None` if a present source element lacks `dev`. The local block templates emit `dev`; no occurrence with those templates was established. |
| `PCIDevice.description` | `qubes-core-admin/qubes/ext/pci.py:275` reuses the cached string even if the hardware behind the port changes. The device-get cache is cleared on app close (`qubes-core-admin/qubes/ext/pci.py:573`), and the code explicitly notes the hotplug limitation at `qubes-core-admin/qubes/ext/pci.py:576`. |
| `pcidev_interface` | `qubes-core-admin/qubes/ext/pci.py:99` raises `IndexError` when the XML has no PCI class text. The local PCI fixtures contain the class element; the code has no fallback for its absence. |
| `CallbackVolume.import_data_end` | The configured post-hook at `qubes-core-admin/qubes/storage/callback.py:565` runs after the backend finishes. A failing hook makes the caller report a failed import (`qubes-core-admin/qubes/api/internal.py:255`) even if the backend already installed the data. The documented hook is intentionally post-operation. |
| `CallbackVolume.usage` | The setter at `qubes-core-admin/qubes/storage/callback.py:662` does not make a read-only backend property writable. Assignment raises `AttributeError` with backends such as FileVolume (`qubes-core-admin/qubes/storage/file.py:633`) and ThinVolume (`qubes-core-admin/qubes/storage/lvm.py:888`). No production caller assigning `usage` was found. |
| `FileVolume.start` | The first pass already noted that errors after `qubes-core-admin/qubes/storage/file.py:489` can leave the running export marker set. The VM startup handler does not call `storage.stop()` after this failure (`qubes-core-admin/qubes/vm/qubesvm.py:1477`), so a retry can hit the assertion at `qubes-core-admin/qubes/storage/file.py:484`. |
| `copy_file` | The first pass already noted the missing option terminator at `qubes-core-admin/qubes/storage/file.py:719`. A path beginning with a hyphen can be parsed as an option. Default absolute pool paths avoid that ambiguity, and the caller cleans up the temporary destination on copy failure (`qubes-core-admin/qubes/storage/file.py:441`). |
| `reset_cache` | `qubes-core-admin/qubes/storage/lvm.py:1015` waits for synchronous `lvs`, with no timeout at `qubes-core-admin/qubes/storage/lvm.py:308`. The 30-second value at `qubes-core-admin/qubes/storage/lvm.py:1026` is a refresh threshold, not a runtime limit. |
| `ReflinkPool.setup` | `qubes-core-admin/qubes/storage/reflink.py:94` removes a newly created pool directory only when the reflink probe returns `False`. If the probe raises, for example because it cannot create a temporary file (`qubes-core-admin/qubes/storage/reflink.py:588`), the new directory remains. |
