# Findings: Q44-G-0124 (`qubes-core-admin/qubes/storage/zfs.py:1-891`)

## LEAD Q44-G-0124-01 | qubes-core-admin/qubes/storage/zfs.py:613 | ZFSPool.__init_container skips volmode=dev enforcement when adopting an already-flagged ZFS dataset

- **Trust boundary & call chain:** `guest -> dom0` (compromised qube writing crafted partition table / filesystem metadata to its own ZFS volume, parsed by dom0 kernel and udev).
  - Pool creation / startup path:
    1. `qubes/api/admin.py:1055` (`admin.pool.Add` -> `self.app.add_pool(...)`) or `qubes/app.py:1789` (`Qubes.setup_pools()` on startup)
    2. `qubes/app.py:1802` -> `qubes/storage/zfs.py:655` (`ZFSPool.setup`)
    3. `qubes/storage/zfs.py:658` -> `qubes/storage/zfs.py:613` (`ZFSPool.__init_container`)
  - Volume creation / cloning path relying strictly on container inheritance:
    1. `qubes/storage/zfs.py:1394-1401` (`ZFSAccessor.create_volume_async`) and `zfs.py:1320-1324` (`ZFSAccessor.clone_snapshot_to_volume_async`) create qube zvols without setting `volmode=dev`, `snapdev=hidden`, or `org.qubes-os:part-of-qvm-pool=true` per-volume, relying exclusively on inheritance from `self.container`.

- **Attacker-controlled input & vulnerable code:**
  An untrusted qube controls all raw sectors (MBR/GPT partition tables, filesystem headers, LVM/RAID labels) inside its own ZFS volumes (`root`/`private`/`volatile`). Qubes OS relies on `volmode=dev` on the ZFS pool container so OpenZFS never exposes zvol partition devices (`/dev/zdXp1..9`) to dom0's kernel or udev.

  Verbatim code at `qubes-core-admin/qubes/storage/zfs.py:613-653`:
  ```python
    async def __init_container(self) -> None:
        try:
            ret = await zfs_async(
                "list",
                "-H",
                "-o",
                f"name,{QUBES_POOL_FLAG}",
                self.container,
                log=self.log,
            )
            val = ret.splitlines()[0].split("\t")[1]
            if val != "true":
                # Probably a root pool!  It already exists, but doesn't
                # have the flag.  So we flag it here.  Mere existence
                # is not enough to determine if the pool has already been
                # flagged as a ZFS pool (needed because of udev rules).
                await zfs_async(
                    "set",
                    f"{QUBES_POOL_FLAG}=true",
                    "volmode=dev",
                    self.container,
                    log=self.log,
                )
        except qubes.exc.StoragePoolException:
            self.log.info("Creating container dataset %s", self.container)
            await zfs_async(
                "create",
                # Nothing below here shall be mounted by default.
                "-o",
                "mountpoint=none",
                # No volumes shall have their partitions exposed in dom0.
                "-o",
                "volmode=dev",
                # Ensure Qubes OS knows this is a Qubes pool, as well
                # as all descendant datasets, for udev purposes.
                "-o",
                f"{QUBES_POOL_FLAG}=true",
                "-p",
                self.container,
                log=self.log,
            )
  ```
  When `self.container` already exists and `org.qubes-os:part-of-qvm-pool` already evaluates to `"true"` (for example, inherited from an ancestor dataset when adding a child container, left over from a prior pool, or on subsequent `setup_pools()` invocations after `volmode` was altered), `if val != "true":` at line 623 is skipped completely. As a result, `volmode=dev` is never checked or enforced on `self.container`. In addition, adopting an existing dataset (both when `val == "true"` and when `val != "true"`) never sets `snapdev=hidden` or `mountpoint=none`. If `volmode` resolves to `full` (or `default`, which maps to `full` on Linux OpenZFS), dom0's kernel parses guest-written partition tables on qube zvols and creates `/dev/zdXp1..9` device nodes; per the prior ZFS audit (`exp-u49`), Qubes' ZFS udev helper does not ignore partition nodes `1..9`, causing dom0 udev/blkid/LVM to probe guest-controlled partitions.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Opt-in ZFS storage driver installed and configured in dom0 (default Qubes OS uses LVM thin, not ZFS).
  - Non-default dataset preparation by a dom0 administrator: the container dataset must already exist with `org.qubes-os:part-of-qvm-pool=true` (local or inherited) and `volmode=full`/`default` before `qvm-pool add` (or `volmode` must be changed on the dataset manually afterwards). On a newly created container (`zfs.py:638-653`) or an existing unflagged container (`zfs.py:623-635`), `__init_container` does set `volmode=dev` and `org.qubes-os:part-of-qvm-pool=true`.
  - This session performed source review only; live dom0 partition-exposure behavior for `volmode=full` relies on the existing verification record in `tracker/proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/README.md`.

- **Decisive observation for verification:**
  On a dom0 system with ZFS enabled, pre-create a dataset carrying `org.qubes-os:part-of-qvm-pool=true` and `volmode=full`, add it as a Qubes ZFS storage pool (`qvm-pool add ... zfs -o container=<dataset>`), and verify `zfs get -H -o value volmode <dataset>` before and after a fix (expected pre-fix: `volmode` remains `full` and guest-created zvol partition nodes `/dev/zd*p1` appear in dom0; expected post-fix: `__init_container` enforces `volmode=dev` and `snapdev=hidden` unconditionally on existing containers regardless of `QUBES_POOL_FLAG`, and no `/dev/zd*p*` partition devices appear for qube zvols).

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  **Already documented in tracker (not yet fixed upstream):** `AUDIT:exp-u49-2026-12-14` (`tracker/docs/audits/exp-u49-2026-12-14.md`, Finding 04) and `tracker/proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/README.md` already confirmed this exact defect (`volmode=full` kept on an already-flagged dataset, `mountpoint` kept on an adopted dataset, `snapdev` never set, plus the unreachable `ZFSPool.destroy` root-pool `zfs inherit` hazard and `ZFSPool.init_volume:608` `snap_on_start_forensics` bug), rated it `bug:low`, and kept it in the tracker without an upstream submission. Not fixed in `r44` or `r43`.

- **Other tree (`r43`) status:**
  **Present (identical):** `r43` and `r44` have zero diff across lines 1-891 of `qubes-core-admin/qubes/storage/zfs.py`; `ZFSPool.__init_container` at lines 613-653 is byte-for-byte identical in `r43`.

- **Cross-repo variant check (`qubesidx.py similar` and `qubesidx.py query`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/storage/zfs.py:ZFSPool.__init_container` top hits checked:
    - `qubes-core-admin/qubes/storage/zfs.py:ZFSPool.destroy` (660-731): related latent variant — on a root pool container (`"/" not in self.container`) with default `DESTROY_ROOT_POOLS = False`, leaves child volumes intact while unconditionally stripping `volmode` and `org.qubes-os:part-of-qvm-pool` via `zfs inherit` (`zfs.py:719-731`). Currently unreachable in `r44` runtime (`app.py:remove_pool` does not call `pool.destroy()`).
    - `qubes-core-admin/qubes/storage/zfs.py:ZFSAccessor.create_volume_async` (1371-1406): confirmed it creates zvols with `zfs create -p -s -V` and only `dataset_options` (`NO_AUTO_SNAPSHOT` or `{}`), setting neither `volmode=dev` nor `QUBES_POOL_FLAG` per-volume, so zvol isolation depends wholly on container inheritance.
    - `qubes-core-admin/qubes/storage/zfs.py:ZFSPool.setup` (655-658), `ZFSPool.__init__` (514-550), `ZFSPool.init_volume` (570-611), `ZFSVolume.create` (2323-2368), `ZFSVolume.start` (2370-2458): checked; no separate property-stripping or dataset-adoption paths.
  - `qubesidx.py query 'storage pool setup existing dataset volume partition exposure volmode mountpoint udev ignore'` top hits checked:
    - `qubes-core-admin/qubes/storage/file.py:FilePool.init_volume` (127-153) / `FileVolume.start` (461-511), `qubes-core-admin/qubes/storage/lvm.py:ThinVolume.import_data` (643-662) / `ThinVolume.export` (570-575), `qubes-core-admin/qubes/storage/__init__.py:Pool.init_volume` (1047-1051) / `Storage.attach` (625-652): checked; non-ZFS pools do not use ZFS `volmode`/dataset inheritance (LVM isolation is handled separately via `system.devices`, tracked under `QubesOS/qubes-issues#11413`).

- **Confidence:** `low` — the missing `volmode=dev`/`snapdev=hidden` enforcement in `ZFSPool.__init_container` is a verified code defect that removes dom0 partition-parsing isolation if triggered, but it requires opt-in ZFS in dom0 plus non-default pre-existing dataset configuration by a dom0 administrator (consistent with `exp-u49` Finding 04 classifying it as `bug:low` rather than an independently exploitable security vulnerability under defaults).
