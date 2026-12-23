# Security Audit Findings — Q43-D-0071

Chunk: `qubes-core-admin/qubes/storage/zfs.py:1-891` (`tree r43`, `class R43D`, 43 functions).

## LEAD Q43-D-0071-01 | qubes-core-admin/qubes/storage/zfs.py:613 | ZFSPool.__init_container preserves unsafe volmode/mountpoint/snapdev on adopted or inherited ZFS containers

### Trust boundary and call chain
- **Trust boundary:** `guest -> dom0` (compromised AppVM, DispVM, or TemplateVM writing a partition table and crafted filesystem onto its own ZVOL `/dev/xvd*`, causing dom0 kernel partition scanning and dom0 udev/blkid probing of guest-controlled blocks).
- **Call chain:**
  1. `qubes-core-admin/qubes/api/admin.py:748` (`QubesAdminAPI.pool_add`) -> `qubes-core-admin/qubes/app.py:1468` (`Qubes.add_pool`) -> `qubes-core-admin/qubes/app.py:1478` (`pool.setup()`), OR `qubes-core-admin/qubes/tools/qubes_create.py:46` -> `qubes-core-admin/qubes/app.py:1462` (`Qubes.setup_pools`) -> `qubes-core-admin/qubes/app.py:1465` (`pool.setup()`).
  2. `qubes-core-admin/qubes/storage/zfs.py:655` (`ZFSPool.setup`) -> `qubes-core-admin/qubes/storage/zfs.py:658` (`await self.__init_container()`).
  3. `qubes-core-admin/qubes/storage/zfs.py:613-653` (`ZFSPool.__init_container`) queries `org.qubes-os:part-of-qvm-pool` on `self.container` and conditionally sets ZFS properties.
  4. Subsequent guest volume creation via `ZFSAccessor.create_volume_async` (`qubes-core-admin/qubes/storage/zfs.py:1371-1406`) and `clone_snapshot_to_volume_async` (`qubes-core-admin/qubes/storage/zfs.py:1301-1327`) inherits `volmode`, `mountpoint`, and `snapdev` from `self.container`.

### Attacker control, vulnerable code, and failure mode
- **What the attacker controls:** Root (or raw block access) inside any compromised qube backed by the ZFS pool controls all raw bytes written to its ZVOL (`/dev/xvdb`, `/dev/xvdc`, etc.), including an MBR/GPT partition table and filesystem headers/labels inside partitions 1–9. (During paranoid backup restore onto a ZFS default pool, a compromised `backup-restore-mgmt` DispVM also controls raw bytes imported via `admin.vm.volume.Import*`.)
- **Vulnerable code (`qubes-core-admin/qubes/storage/zfs.py:613-653`):**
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
- **What goes wrong:**
  1. When `self.container` already exists and already carries `org.qubes-os:part-of-qvm-pool=true` (`val == "true"` at line 624), `__init_container` returns immediately without checking or enforcing `volmode=dev`, `mountpoint=none`, or `snapdev=hidden`. If `volmode=full` is set or inherited on that dataset (e.g. a pre-tagged or re-imported dataset), every qube ZVOL under `self.container` inherits `volmode=full`, causing the dom0 kernel to parse guest-controlled partition tables and create `/dev/zdXp1..p9`. Because dom0's Qubes zvol udev helper fails to identify partitions 1–9 as qube volumes, dom0 udev/blkid probes the guest-controlled partition filesystems, creates `/dev/disk/by-label/*`, and exposes them in `qvm-block` (QSB-078 attack surface in dom0).
  2. When `self.container` already exists without the flag (`val != "true"`, lines 624-636, explicitly anticipated by the comment `# Probably a root pool!`), `__init_container` sets `org.qubes-os:part-of-qvm-pool=true` and `volmode=dev`, but omits `mountpoint=none` (leaving the container and child per-VM datasets mounted read-write in dom0) and omits `snapdev=hidden`.
  3. Even on fresh dataset creation (lines 640-652), `snapdev=hidden` is never set; if the parent ZFS pool has `snapdev=visible`, every snapshot of every qube ZVOL creates a block device node in dom0.
  4. Additionally, line 638 catches `qubes.exc.StoragePoolException` broadly around both `zfs list` and `zfs set` instead of catching only `DatasetDoesNotExist` around `zfs list`, so a failure in `zfs set` falls through to `zfs create`.

### Preconditions under Qubes OS defaults and unverified assumptions
- **Preconditions:**
  1. ZFS storage pool driver enabled in dom0 (opt-in; Qubes OS defaults to `lvm_thin`).
  2. For the `volmode=full` partition-probing impact: the dom0 administrator must add an existing ZFS dataset that already has `org.qubes-os:part-of-qvm-pool=true` while `volmode` is `full` (set locally or inherited). For snapshot device exposure: the parent ZFS pool must have `snapdev=visible` set by the administrator.
- **Unverified assumptions:** Whether `qubes-core-admin-linux`'s zvol udev helper has been updated outside this `r43` snapshot to handle partitions 1–9; note `qubes-core-admin-linux` in `r43` was checked via tracker `exp-u49` (live-tested on Qubes OS 4.3.2).

### Decisive verification observation
- On a Qubes OS 4.3 dom0 with OpenZFS installed, pre-create a ZFS dataset with `org.qubes-os:part-of-qvm-pool=true` and `volmode=full`, register it via `qvm-pool add <pool> zfs -o container=<dataset>`, create a test qube on that pool, write a partition table containing a labeled filesystem to the qube's private volume from inside the qube, and observe in dom0 whether `zfs get -H -o value volmode <dataset>` remains `full`, whether `/dev/zd*p1` appears, whether udev creates `/dev/disk/by-label/<qube-label>`, and whether `qvm-block` lists the partition. Repeat with a parent pool set to `snapdev=visible` to confirm snapshot devices appear for a newly created container. After enforcing `volmode=dev`, `mountpoint=none`, and `snapdev=hidden` unconditionally on container adoption/creation, `volmode` must be `dev`, `snapdev` must be `hidden`, and no `/dev/zd*p1` or `/dev/disk/by-label/<qube-label>` should appear in dom0.

### Duplicate check
- **Already known in internal tracker (unfixed upstream in `r43` and `r44`):**
  - Documented in `/srv/lanes/qubeswave/ref/tracker/docs/audits/exp-u49-2026-12-14.md` (Finding 04) and `/srv/lanes/qubeswave/ref/tracker/proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties/README.md`, where it was rated `bug:low` ("None of this lets a qube reach dom0 by itself, because an administrator has to prepare the dataset that way first") and kept in the tracker without an upstream submission.
  - Not present in `history.tsv` as a QSB or upstream issue/PR (distinct from `ADV:76` / `QubesOS/qubes-issues#11424` / `QubesOS/qubes-zfs#5`, which covers `zpool import -a`).

### Status in comparison tree (`r44`)
- **Present and identical:** `qubes-core-admin/qubes/storage/zfs.py:1-891` is byte-identical in `r43` and `r44`, so `r44` has the exact same code at lines 613-653.

### Cross-repo variant check
- **`qubesidx.py similar r43:qubes-core-admin/qubes/storage/zfs.py:ZFSPool.__init_container -k 8`** checked hits:
  - `ZFSPool.destroy` (`qubes-core-admin/qubes/storage/zfs.py:660-731`): related latent hazard — on a root ZFS pool container with `DESTROY_ROOT_POOLS = False`, lines 718-731 run `zfs inherit volmode` and `zfs inherit org.qubes-os:part-of-qvm-pool` while leaving child qube ZVOLs intact. Verified **unreachable** in production because `Qubes.remove_pool()` (`qubes/app.py:1483-1510`) never calls `pool.destroy()`.
  - `ZFSPool.setup` (`655-658`), `ZFSPool.__init__` (`514-550`), `ZFSPool.init_volume` (`570-611`), `ZFSAccessor.__init__` (`900-911`), `ZFSAccessor.create_volume_async` (`1371-1406`): none set or enforce `volmode`/`snapdev`/`mountpoint` on individual volumes (all rely on inheritance from `self.container`).
- **`qubesidx.py query --tree r43 -k 8 "storage pool setup container properties udev ignore partition volmode"`** and direct inspection of sibling storage drivers checked hits:
  - `qubes-core-admin/qubes/storage/lvm.py:147-159` (`ThinPool.setup`): verifies thin-pool existence and `'t'` attribute; LVM dom0 isolation is enforced separately via `/etc/lvm/devices/system.devices` and udev rules (no equivalent container property inheritance).
  - `qubes-core-admin/qubes/storage/file.py:183-189` (`FilePool.setup`) and `qubes-core-admin/qubes/storage/reflink.py:92-104` (`ReflinkPool.setup`): create image directories on dom0 filesystem; no block device partition scanning.
  - `qubes-core-admin/qubes/storage/callback.py:406-411` (`CallbackPool.setup`): delegates to wrapped pool implementation.
  - `qubes-core-admin/qubes/ext/block.py:124-142` (`BlockDevice.mode`) and `qubes-core-admin/qubes/api/admin.py:845-863` (`pool_set_ephemeral`): unrelated.

### Confidence
- **Confidence: `low`** — The code defect in `ZFSPool.__init_container` is unambiguous and unfixed in both `r43` and `r44`, and when `volmode=full` persists on an adopted dataset it genuinely exposes guest-controlled ZVOL partitions to dom0 udev probing. However, confidence as a standalone default-configuration security vulnerability is `low` because: (1) ZFS pools are opt-in in Qubes OS 4.3, (2) triggering `volmode=full` requires the dom0 administrator to adopt an existing dataset pre-configured with `org.qubes-os:part-of-qvm-pool=true` and `volmode=full`, and (3) this exact issue was already evaluated as `bug:low` in tracker audit `exp-u49` Finding 04.
