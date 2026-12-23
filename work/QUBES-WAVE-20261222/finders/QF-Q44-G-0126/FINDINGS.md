## LEAD Q44-G-0126-01 | qubes-core-admin/qubes/storage/zfs.py:2419 | ZFSVolume.start skips snap_on_start reset when org.qubes:dirty stays on

- **Trust boundary & call chain:**
  - Boundary: `guest -> dom0` / `guest (prior session) -> guest (post-restart session)` — breaks Qubes OS's `snap_on_start` root-immutability and named-DispVM disposability guarantees for qubes stored on a ZFS pool.
  - Call chain:
    - VM start: `QubesVM.start` (`qubes-core-admin/qubes/vm/qubesvm.py:1622`) -> `Storage.start` (`qubes-core-admin/qubes/storage/__init__.py:855`) -> `ZFSVolume.start` (`qubes-core-admin/qubes/storage/zfs.py:2371`, specifically `elif snap_on_start:` at `2419-2446`) -> `ZFSAccessor.is_volume_dirty_async` (`zfs.py:1515-1533`) / `ZFSAccessor.set_volume_dirty_async` (`zfs.py:1476-1492`).
    - VM stop (when skipped or failing): `QubesVM.on_domain_stopped` (`qubes-core-admin/qubes/vm/qubesvm.py:2010-2015`, which catches and logs `StoragePoolException`) -> `Storage.stop` (`qubes-core-admin/qubes/storage/__init__.py:871`) -> `Volume.stop_encrypted` (`qubes/storage/__init__.py:276`) -> `ZFSVolume.stop` (`zfs.py:2461-2513`).

- **Attacker control, vulnerable code, and failure mode:**
  - A compromised AppVM has read-write access to its `root` volume (`snap_on_start=True, save_on_stop=False, rw=True`, `qubes/vm/appvm.py:131-137`). A compromised named DisposableVM (including default autostarted system disposables such as `sys-net`, `sys-usb`, `sys-firewall` when placed on a ZFS pool) has read-write access to both its `root` and `private` volumes (`snap_on_start=True, save_on_stop=False, rw=True`, `qubes/vm/dispvm.py:330-343`).
  - Vulnerable code (`qubes-core-admin/qubes/storage/zfs.py:2373-2376` and `2419-2446`):
    ```python
        # I have investigated what the other drivers do in this case for
        # snap on start and save on stop.  In both cases, the volume is
        # only acted upon if it is not dirty.  If it is dirty, the logic
        # is completely stopped.
    ...
        elif snap_on_start:
            if not await self.pool.accessor.volume_exists_async(
                self.volume,
                log=self.log,
            ) or not await self.pool.accessor.is_volume_dirty_async(
                self.volume,
                log=self.log,
            ):
                # Root / reset-on-start.  Clone or create from source.
                if self.source:
                    self.log.debug(
                        "Cloning snap on start %s from %s",
                        self.volume,
                        self.source,
                    )
                    await self._wipe_and_clone_from(self.source)
                else:
                    self.log.debug(
                        "Creating snap on start %s empty",
                        self.volume,
                    )
                    await self._wipe_and_create_empty()
                self.log.debug("Dirtying up snap on start %s", self.volume)
                await self.pool.accessor.set_volume_dirty_async(
                    self.volume,
                    True,
                    log=self.log,
                )
    ```
  - What goes wrong: `ZFSVolume.start()` persists the ZFS dataset user property `org.qubes:dirty=on` on `snap_on_start` volumes at line 2442, and then checks `is_volume_dirty_async(self.volume)` at line 2423 before resetting the volume. Whenever `ZFSVolume.stop()` did not run or failed to destroy the volume — such as after a dom0 power loss, battery drain, hard reset, dom0/Xen crash, or `ZFSVolume.stop()` raising `DatasetBusy` (`StoragePoolException`, caught and swallowed by `QubesVM.on_domain_stopped` at `qubes/vm/qubesvm.py:2014`) — the ZFS dataset remains on disk with `org.qubes:dirty=on`.
  - On the next `start()` of that qube (including autostarted named disposables after reboot), both `volume_exists_async(self.volume)` and `is_volume_dirty_async(self.volume)` return `True`. `ZFSVolume.start()` skips `_wipe_and_clone_from(self.source)` and boots the qube directly from the stale, guest-modified dataset.
  - As a result: (1) malware that wrote persistence into an AppVM's `root` (`/bin`, `/usr`, `/etc`, systemd units) or into a named DispVM's `root` and `private` volumes survives reboot/restart; (2) TemplateVM security updates or even switching the qube's `template` property are silently ignored on that start, while `is_outdated()` returns `False` if the template was not updated since the dirty volume's creation.
  - The comment at lines 2373-2376 shows the root misconception: in every other Qubes storage driver — `lvm.py:699,808` (`if not self.save_on_stop or not self.is_dirty():`), `reflink.py:256,267` (`is_dirty()` returns `self.save_on_stop and ...`), and `file.py:474-478` (`# make sure previous snapshot is removed - even if VM shutdown routine wasn't called (power interrupt or so)`) — as well as in `ZFSVolume.is_dirty()` itself (`zfs.py:2688`), `snap_on_start` volumes are never considered dirty and are unconditionally wiped and re-cloned on `start()`. Note also that `QubesVM.start()` (`qubes/vm/qubesvm.py:1555`) already prevents calling `storage.start()` on a non-halted VM.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Opt-in storage driver: the user has configured a ZFS storage pool (`qvm-pool add ... zfs`) and placed an AppVM or named DispVM on it (Qubes OS defaults to LVM thin provisioning, which is not affected).
  - Unclean stop: `ZFSVolume.stop()` must fail to run or fail to remove/clean the dataset (dom0 crash, power loss/hard reboot, or `DatasetBusy` exceeding the 5-second retry window in `remove_volume_retried_async` during shutdown).
  - Unverified assumption: whether a compromised guest can reliably induce `DatasetBusy` (>5s) in dom0 during its own shutdown without host power loss or crash has not been tested live; post-power-loss / post-crash persistence does not require any guest-triggered dom0 error and happens automatically on reboot.
  - Also note that a subsequent clean shutdown after the dirty boot will destroy the volume (when `snap_on_start_forensics=False`), so without another unclean stop the persistence lasts for the post-crash/post-failure session (or until the compromised qube is cleanly shut down).

- **Decisive observation for verification:**
  - On a ZFS pool, create a `snap_on_start=True, save_on_stop=False` volume cloned from a `save_on_stop=True` source (matching an AppVM `root` or named DispVM `root`/`private`). Call `start()`, write a sentinel marker to `/dev/zvol/<vid>`, simulate an unclean shutdown by omitting `stop()` (or simulating `DatasetBusy` during `stop()`), verify `zfs get -H -o value org.qubes:dirty <vid>` is `on`, and call `start()` again. Before fix: the sentinel marker is still present at `/dev/zvol/<vid>` (and updates committed to `source` in the meantime are absent). After fix: `start()` unconditionally wipes and re-clones from `source`, so the sentinel marker is gone and updates from `source` are visible.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **New.** Checked `history.tsv`, `ref/tracker/docs/submissions.md`, `ref/tracker/advisories/`, `ref/tracker/docs/audits/exp-u49-2026-12-14.md`, and `ref/tracker/proofs/`. Prior ZFS findings cover `zpool import -a` (`ADV:76`, `QubesOS/qubes-issues#11424`, `QubesOS/qubes-zfs#5`), zvol udev helper fail-open, LVM devices file with zvols (`#11413`), container property inheritance (`snap_on_start_forensics` in `ZFSPool.init_volume`, `destroy()`), systemd unit ordering cycle, and empty parent dataset cleanup (`#9855`). None report `ZFSVolume.start()` failing to reset dirty `snap_on_start` volumes.

- **`r43` comparison:**
  - **Same vulnerable code present in `r43`.** In `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/storage/zfs.py:2376-2464`, `ZFSVolume.start()` (`elif snap_on_start:` at lines `2425-2452`) is byte-for-byte identical to `r44`.

- **Cross-repo variant check:**
  - `qubesidx.py similar -k 12 r44:qubes-core-admin/qubes/storage/zfs.py:ZFSVolume.start` and `qubesidx.py query --tree r44 -k 12 "snap_on_start volume start dirty reset clone from source"` returned the sibling storage drivers and storage helpers:
    - `qubes-core-admin/qubes/storage/lvm.py:ThinVolume.start` (`803-819`): **clean** — line 808 checks `if not self.save_on_stop or not self.is_dirty():`, so `snap_on_start` always runs `self._snapshot()`.
    - `qubes-core-admin/qubes/storage/reflink.py:ReflinkVolume.start` (`258-281`): **clean** — `ReflinkVolume.is_dirty()` (`255-256`) returns `self.save_on_stop and os.path.exists(self._path_dirty)` (`False` for `snap_on_start`), so `snap_on_start` always removes `_path_clean` and re-copies from `self.source._path_clean`.
    - `qubes-core-admin/qubes/storage/file.py:FileVolume.start` (`461-511`): **clean** — lines 474-477 unconditionally remove `self.path_cow` when `not self.save_on_stop`.
    - `qubes-core-admin/qubes/storage/callback.py:CallbackVolume.start` (`536-541`): **clean** — delegates directly to `self._cb_impl.start()`.
    - `qubes-core-admin/qubes/storage/kernels.py:LinuxModules.start` (`142-143`): **clean** — read-only kernel modules volume, no-op.
    - `qubes-core-admin/qubes/storage/__init__.py:Storage.start` (`837-862`): **clean** — iterates VM volumes and invokes `vol.start()` / `vol.start_encrypted()`.
  - No other storage driver in `r44` shares this defect.

- **Confidence:**
  - **medium** — High certainty on the source defect and on violation of Qubes OS's `snap_on_start` reset guarantee (confirmed by direct comparison against `lvm.py`, `reflink.py`, `file.py`, and `ZFSVolume.is_dirty()`), rated `medium` overall because ZFS pools are opt-in in Qubes OS and triggering the unclean state requires either a host crash/power loss/hard reset or a `stop()` failure (`DatasetBusy` > 5s, guest self-triggering unverified live).
