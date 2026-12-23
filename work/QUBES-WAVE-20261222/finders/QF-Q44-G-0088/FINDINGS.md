# Findings: Q44-G-0088

## LEAD Q44-G-0088-01 | qubes-core-admin/linux/system-config/destroy-snapshot:38 | Stopping an untrusted AppVM/DispVM removes the running TemplateVM/DVMTemplate's live COW snapshot device, breaking snapshot isolation and corrupting subsequent qubes

- **Trust boundary and call chain:**
  - Trust boundary: `untrusted AppVM -> TemplateVM / peer AppVM` (and `untrusted DispVM -> DVMTemplate / peer DispVM`), mediated through `dom0` (`qubesd` running as `root`).
  - Call chain:
    1. Untrusted AppVM `A` (whose `root` volume is a `FileVolume` with `snap_on_start=True` backed by TemplateVM `T`'s `root` volume) — or untrusted DispVM `D` (whose `private` volume is a `FileVolume` with `snap_on_start=True` backed by DVMTemplate `dvm-t`'s `private` volume) — halts, powers off, or crashes itself.
    2. Libvirt delivers the stop event to `qubesd`, triggering `QubesVM.on_domain_stopped` (`qubes-core-admin/qubes/vm/qubesvm.py:2010-2015`) -> `await self.storage.stop()` (`qubes-core-admin/qubes/storage/__init__.py:862-870`) -> `Volume.stop_encrypted` (`qubes-core-admin/qubes/storage/__init__.py:263-276`) -> `FileVolume.stop` (`qubes-core-admin/qubes/storage/file.py:513-532`) -> `FileVolume._destroy_blockdev` (`qubes-core-admin/qubes/storage/file.py:277-281`).
    3. `FileVolume._block_device_path` (`qubes-core-admin/qubes/storage/file.py:563-582`) computes the 3-component leaf snapshot path `/dev/mapper/snapshot-<D:I1>-<D:I2>-<D:I3>` (where `D:I1` is `T/root.img`, `D:I2` is `T/root-cow.img`, and `D:I3` is `A/root-cow.img`). Because `T` is still running and has not rotated `T/root-cow.img`, that device exists and `file.py:281` runs `/usr/lib/qubes/destroy-snapshot /dev/mapper/snapshot-<D:I1>-<D:I2>-<D:I3>` as `root` in `dom0`.
    4. `destroy-snapshot:<script-main>` (`qubes-core-admin/linux/system-config/destroy-snapshot:32-73`) collects direct dependencies of the leaf snapshot (which include `/dev/dm-<K>`, the shared intermediate `/dev/mapper/snapshot-<D:I1>-<D:I2>`), skips the broken origin guard at line 38, removes the leaf snapshot at line 58, and then removes `/dev/dm-<K>` (`/dev/mapper/snapshot-<D:I1>-<D:I2>`) at line 69 while `T` is still running on `/dev/mapper/origin-<D:I1>`.

- **Attacker control, vulnerable code, and failure mechanics:**
  - The untrusted guest controls its own shutdown/halt timing (e.g., running `poweroff` or halting its kernel whenever its TemplateVM or DVMTemplate is running).
  - Vulnerable code in `qubes-core-admin/linux/system-config/destroy-snapshot:31-39` and `57-73`:
    ```bash
    # get list of used (loop) devices
    deps=$(deps "$node")

    has_snapshot=false
    case $node in
      (/dev/mapper/snapshot-*)
        # do not remove snapshot if snapshot origin is still present
        if [[ -e "${node/snapshot/origin}" ]]; then exit 0; fi
        ;;
    ```
    ```bash
    if [[ "$has_snapshot" = 'false' ]] && [[ -e "$node" ]]; then
      dmsetup remove --retry -- "$node"
    fi

    # try to free unused devices
    for dev in $deps; do
      if [[ -b "$dev" ]]; then
        case $dev in
          /dev/loop*)
            losetup -d "$dev" 2> /dev/null || true
            ;;
          /dev/dm-*)
            dmsetup remove --retry -- "$dev" 2> /dev/null || true
            ;;
        esac
      fi
    done
    ```
  - What goes wrong:
    1. **Broken origin-presence check (line 38):** `create-snapshot:56,69` and `file.py:567-582` name the running source VM's origin device `/dev/mapper/origin-<D:I1>` (1 `dev:ino` pair), the shared intermediate COW snapshot `/dev/mapper/snapshot-<D:I1>-<D:I2>` (2 pairs), and the AppVM/DispVM leaf snapshot `/dev/mapper/snapshot-<D:I1>-<D:I2>-<D:I3>` (3 pairs). Consequently, `"${node/snapshot/origin}"` expands to `/dev/mapper/origin-<D:I1>-<D:I2>-<D:I3>` (or `/dev/mapper/origin-<D:I1>-<D:I2>` if called on the 2-pair device), which never matches `/dev/mapper/origin-<D:I1>`.
    2. **Unconditional teardown of `/dev/dm-*` dependency while `origin-*` is live (lines 68-70):** For the leaf snapshot `node`, `deps "$node"` (`destroy-snapshot:12,32`) returns `/dev/dm-<K>` (the shared `/dev/mapper/snapshot-<D:I1>-<D:I2>`) and `/dev/loop<M>` (`A/root-cow.img`). After line 58 removes the leaf snapshot, if no other AppVM/DispVM based on `T` is currently running, `/dev/dm-<K>` drops to `Open count: 0` because Linux `dm-snap`'s `snapshot-origin` target (`/dev/mapper/origin-<D:I1>`) opens only the underlying `loop(T/root.img)` block device and links to `snapshot-<D:I1>-<D:I2>` via the kernel `_origins` table without holding an open reference on `/dev/dm-<K>`. Line 69 then runs `dmsetup remove --retry -- /dev/dm-<K>` (resolved by `libdevmapper` via `/sys/dev/block/<maj>:<min>/dm/name`), destroying `/dev/mapper/snapshot-<D:I1>-<D:I2>` while `T` is still actively writing to `/dev/mapper/origin-<D:I1>`.
    3. **Cross-boundary security and integrity impacts:**
       - **Snapshot isolation break and silent filesystem corruption / DoS of peer AppVMs/DispVMs:** After `A` stops, further writes by running TemplateVM `T` go straight into `T/root.img` without copy-on-write into `T/root-cow.img`, leaving `T/root-cow.img` with a valid persistent `SnAp` header and stale pre-shutdown chunk exceptions. When any peer AppVM `B` (e.g., `work`, `vault`, or a DispVM) starts while `T` is still running, `create-snapshot:42-46` sees `/dev/mapper/snapshot-<D:I1>-<D:I2>` missing and recreates it from the live-mutated `T/root.img` paired with the stale `T/root-cow.img`. Peer qube `B` then sees a mixed-epoch, torn filesystem combining pre-shutdown COW chunks with post-shutdown live dirty writes from `T`, leaking `T`'s uncommitted writes across the template snapshot boundary and causing ext4 corruption or boot failure in `B`. (The exact same occurs for `DVMTemplate/private` when a `DispVM` shuts down while its `DVMTemplate` is running.)
       - **TemplateVM/DVMTemplate revision corruption and `is_dirty()` bypass:** `T/root-cow.img` (saved as `T/root-cow.img.old` on `T` stop by `file.py:374-385`) misses all blocks written after `A` stopped; if `A` stops before `T`'s first write, `T/root-cow.img` remains empty and `FileVolume.is_dirty()` (`file.py:293-311`) falsely returns `False` even after `T` modifies `T/root.img`.
       - **Dom0 loop-device leak:** Because line 69 removes `/dev/dm-<K>` without collecting its own loop dependencies, `loop(T/root-cow.img)` is never detached by `A`'s `destroy-snapshot` nor by `T`'s later `destroy-snapshot /dev/mapper/origin-<D:I1>` (since `snapshot-<D:I1>-<D:I2>` is already gone). When `T` later stops and rotates `T/root-cow.img` -> `T/root-cow.img.old` -> unlinked on the next commit, the leaked loop device pins the rotated/deleted COW inode in dom0 until reboot.
       - **Related cleanup bug in `destroy-snapshot:42-50,57-59`:** In the `origin-*` branch, bash expands `"${node/origin/snapshot}-"*` in lexicographic order, checking the 2-pair `snapshot-<D:I1>-<D:I2>` before any orphaned 3-pair `snapshot-<D:I1>-<D:I2>-<D:I3>`. The orphaned 3-pair snapshot keeps `Open count: 1` on the 2-pair snapshot, causing `has_snapshot=true`, skipping removal of `origin-<D:I1>` at line 57, and then removing the 2-pair snapshot at line 69 anyway, leaving `origin-<D:I1>` orphaned with zero snapshots.

- **Preconditions under Qubes OS defaults and unverified assumptions:**
  - **Storage pool precondition:** The affected TemplateVM/AppVM (or DVMTemplate/DispVM) must be stored in a `FilePool` (`driver="file"`). Under Qubes OS defaults (`qubes/config.py:82`, `qubes/app.py:1679-1689`), the built-in `varlibqubes` pool uses `driver="file"` whenever `/var/lib/qubes` does not support reflinks (e.g., ext4 rootfs, which is default on LVM installs and non-LVM ext4 installs). However, on default LVM-thin installations, `default_pool` is `vm-pool` (`lvm_thin`), so this affects VMs placed in `varlibqubes` on ext4, non-LVM ext4 installs where `varlibqubes` is `default_pool`, or user-configured `file` pools on secondary ext4 storage.
  - **Concurrency precondition:** Source TemplateVM `T` (or DVMTemplate `dvm-t`) is running while untrusted AppVM `A` (or DispVM `D`) shuts down, and no other AppVM/DispVM is holding `/dev/mapper/snapshot-<D:I1>-<D:I2>` open at the moment `A` stops. (Note: `A` may already have been running before `T` started; `T` does not need to start first.)
  - **Unverified runtime assumptions:** The analysis relies on source inspection of `create-snapshot`, `destroy-snapshot`, `file.py`, `qubesvm.py`, `libdevmapper` symbol/string inspection confirming `/dev/dm-*` resolution via `/sys/dev/block/%u:%u/dm/name`, and Linux `dm-snap` semantics (`snapshot-origin` not taking a bdev open count on `snapshot` targets). End-to-end verification on a live Qubes dom0 kernel with `FilePool` has not been run in this source-only session.

- **Decisive observation for a verification test (description only):**
  - In a `FilePool` in dom0, start TemplateVM `T` (creating `/dev/mapper/origin-<D:I1>` and `/dev/mapper/snapshot-<D:I1>-<D:I2>`), write a marker block `M1` inside `T` (populating `T/root-cow.img`), start AppVM `A` based on `T` (creating `/dev/mapper/snapshot-<D:I1>-<D:I2>-<D:I3>`), and shut down `A` from inside `A` while `T` remains running.
  - Observe immediately after `A` stops:
    1. `/dev/mapper/origin-<D:I1>` still exists and is open by `T`, while `/dev/mapper/snapshot-<D:I1>-<D:I2>` has disappeared (removed by `destroy-snapshot:69`).
    2. Write a second marker block `M2` inside running `T`, then start peer AppVM `B` based on `T` while `T` is still running: `B` sees the pre-boot content for `M1` (served from stale `T/root-cow.img`) alongside the live post-`A`-stop write `M2` (read straight from `T/root.img`), demonstrating torn mixed-epoch storage and leaked uncommitted writes from `T`.
    3. Verify via `losetup -j` that the loop device backing `T/root-cow.img` remains attached even after `T` stops and commits.

- **Duplicate check:**
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/{advisories,docs/submissions.md}` for `destroy-snapshot`, `create-snapshot`, `FilePool`, `FileVolume`, `file.py`, `snapshot-origin`, `dm-snap`, `dmsetup`, and `losetup`: zero matching prior advisories, QSBs, or submissions. **New finding.**

- **Comparison with `r43`:**
  - `diff -u` confirms `qubes-core-admin/linux/system-config/create-snapshot` and `qubes-core-admin/linux/system-config/destroy-snapshot` are byte-for-byte identical between `r43` and `r44`, and `FileVolume.start` / `stop` / `_destroy_blockdev` / `_block_device_path` in `qubes/storage/file.py` are unchanged. **`r43` has the exact same vulnerable code.**

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/linux/system-config/destroy-snapshot:<script-main>` and `qubesidx.py query "snapshot-origin device-mapper snapshot removed while origin active dependency teardown"` returned:
    - `qubes-core-agent-linux/init/functions:setup_private_snapshot` (lines 101-118): inspected; guest-internal non-persistent `snapshot-private` on `/dev/xvdb`/`/dev/xvde` with no `snapshot-origin` or teardown script -> not a variant.
    - `qubes-linux-utils/not-script/not-script.c:remove_device` (lines 252-367): inspected; detaches Xen backend loop devices verified by `BLKGETDISKSEQ`, does not remove device-mapper targets -> not a variant.
    - `qubes-linux-utils/udev/udev-block-remove` (lines 1-17): inspected; only updates QubesDB and triggers udev for DM slaves -> not a variant.
    - `qubes-core-admin/qubes/storage/lvm.py`, `zfs.py`, `reflink.py`: use LVM thin snapshots, ZFS snapshots/clones, and filesystem reflinks respectively rather than `dmsetup` `snapshot-origin`/`snapshot` -> not variants.

- **Confidence:** `high` — every link in the trigger path (`qubesvm.py:2013` -> `file.py:281` -> `destroy-snapshot:32,38,58,69`), the naming mismatch (`origin-<D:I1>` vs `${node/snapshot/origin}` = `origin-<D:I1>-<D:I2>-<D:I3>`), `libdevmapper`'s `/dev/dm-*` sysfs name resolution, and Linux `dm-snap`'s zero open-count semantics between `snapshot-origin` and `snapshot` are directly verified from source and system tooling; only the `FilePool` non-default-on-LVM deployment precondition bounds real-world exposure.
