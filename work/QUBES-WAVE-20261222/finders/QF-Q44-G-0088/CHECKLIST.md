# Bug-Class Audit Checklist: Q44-G-0088

Chunk: `Q44-G-0088` (`r44`, identical in `r43`)
Files:
- `qubes-core-admin/linux/system-config/create-snapshot` (lines 1-81)
- `qubes-core-admin/linux/system-config/destroy-snapshot` (lines 1-75)

## a. C memory & integer safety
- Not applicable directly: both files in this chunk are Bash scripts (`#!/bin/bash`), with no C code or manual memory management.
- Checked integer/size handling in shell commands: `create-snapshot:44,68` read sector counts via `blockdev --getsz` and pass them into `dmsetup create --table "0 $base_sz ..."`, where `SNAPSHOT_CHUNKSIZE=256` (`create-snapshot:3`) matches `EMPTY_SNAPSHOT` in `qubes/storage/file.py:45`. No integer truncation or shell arithmetic overflow occurs.

## b. Shared memory & double-fetch / TOCTOU
- No vchan, Xen grant ring, or X11 SHM is touched in this chunk.
- Checked filesystem/device-mapper TOCTOU windows:
  - `create-snapshot:42-48` (`if [[ ! -e "/dev/mapper/$dm_devname" ]]; then ... dmsetup create`) and `create-snapshot:66-72` (`elif ! [[ -b "/dev/mapper/$final" ]]`) are serialized within `qubesd` by the module-level `asyncio.Lock` `_lock` in `qubes/storage/file.py:58,278,495`.
  - `destroy-snapshot:24` and `destroy-snapshot:43` check `is_unused` before calling `dmsetup remove --retry --` at `destroy-snapshot:58,46`; the kernel's `dm_destroy()` re-checks `dm_open_count` atomically and returns `EBUSY` if a holder opened the device in between.
  - **Lifecycle TOCTOU / reliability race noted (non-cross-boundary or reliability):** `file.py:495` releases `_lock` right after `create-snapshot` returns, before `libvirt_domain.createWithFlags()` (`qubes/vm/qubesvm.py:1643`) opens the new leaf snapshot `/dev/mapper/snapshot-<base>-<src_cow>-<vm_cow>`. If the source TemplateVM stops in that window, `destroy-snapshot:42-46` (`origin-*` branch) sees `Open count: 0` on the starting AppVM's leaf snapshot and deletes it before Xen blkback opens it, failing AppVM startup. Because the TemplateVM already sits above the AppVM in trust, this is a reliability race rather than a cross-boundary escalation.
  - **Core state-sync defect found (LEAD Q44-G-0088-01):** `destroy-snapshot:36-38,68-70` destroys `/dev/mapper/snapshot-<base>-<src_cow>` while `/dev/mapper/origin-<base>` is actively in use by a running TemplateVM/DVMTemplate because `snapshot-origin` does not hold a block-device open count on the `snapshot` target and the origin-presence guard at line 38 checks the wrong path.

## c. Path, filename & filesystem safety
- `create-snapshot:16-18` (`get_dev`): resolves symlinks via `readlink -f "$dev"`. Dom0 `FilePool` image paths live under `FilePool.dir_path` (default `/var/lib/qubes`) and validated `vm.name` (`[a-zA-Z][a-zA-Z0-9_.-]*`, max 31 chars in `qubes/vm/__init__.py:44-86`); untrusted qubes cannot create symlinks or files in dom0 pool directories.
- **Minor dom0-only consistency defect noted:** `create-snapshot:56` calls `stat '--printf=-%D:%i' -- "$base" "$cow"` without `-L` (`--dereference`), whereas `file.py:53` (`os.stat`) and `create-snapshot:17` (`readlink -f`) follow symlinks. If a dom0 admin placed a symlink as a volume image, `create-snapshot` would create a DM snapshot named after the symlink's `dev:ino` rather than the target's `dev:ino`, causing name mismatch with `file.py` and `destroy-snapshot`. Not guest-reachable.
- `destroy-snapshot:35-55`: `case $node` restricts accepted paths to `/dev/mapper/snapshot-*` and `/dev/mapper/origin-*`, and `destroy-snapshot:22` verifies `[[ -b "$1" ]]`. `file.py:563-582` generates `$1` solely from `"/dev/mapper/{origin,snapshot}-"` and `"%x:%d"` `st_dev:st_ino` pairs (no `..`, spaces, or glob metacharacters).
- `destroy-snapshot:42`: `"${node/origin/snapshot}-"*` quotes the substituted prefix and appends `-` before `*`, preventing prefix collisions between numeric inodes (e.g., inode `123` cannot match `1234-...`).

## d. Protocol framing & escaping
- `create-snapshot:45-46,69-70`: avoids device-mapper `--table` whitespace/field injection by opening `$base_dev` and `$cow_dev` via bash FD redirections (`3< "$base_dev" 4< "$cow_dev"`) and passing fixed `/dev/fd/3` and `/dev/fd/4` paths into `--table`.
- `create-snapshot:9` and `destroy-snapshot:16` (`fatal`): use literal `printf %s\\n "$@" >&2`, preventing format-string issues.
- `destroy-snapshot:12` (`deps`): `dmsetup -o blkdevname -- deps "$1" | cut -d: -f2 | sed -e 's#(\([a-z0-9-]\+\))#/dev/\1#g'`. Verified against `/usr/sbin/dmsetup` strings that single-device `deps` prints `%d dependencies\t:` with no device-name prefix, so colons inside `origin-<hex>:<dec>` do not confuse `cut -d: -f2`.

## e. Command & option injection (Shell/C/Python)
- Checked every external invocation and variable expansion across both scripts:
  - `create-snapshot:17`: `readlink -f "$dev"` lacks `--` (minor hardening gap; `$dev` comes from dom0 `FilePool.dir_path` + `vm.name`, and `admin.pool.Add` is denied to non-dom0 qubes by default in `90-admin-default.policy` / `admin-global-rwx`).
  - `create-snapshot:24`: `losetup --find --nooverlap --show -- "$file"` uses `--` and double-quotes `"$file"`; output is validated against `^/dev/loop[0-9]+$` (`create-snapshot:25`).
  - `create-snapshot:44,68`: `blockdev --getsz "$base_dev"` / `"$base"` lack `--`, but inputs are validated `/dev/loop[0-9]+` or `/dev/mapper/snapshot-...`.
  - `create-snapshot:45,69`: `dmsetup create "$dm_devname"` / `"$final"` lack `--`, but `$dm_devname` always starts with `snapshot-` (`create-snapshot:56`) and `$final` from `file.py` always starts with `origin-` or `snapshot-`.
  - `create-snapshot:56`: `stat '--printf=-%D:%i' -- "$base" "$cow"` uses `--` and quotes both paths.
  - `destroy-snapshot:5`: unsets `is_origin origin snapshot deps node` before use.
  - `destroy-snapshot:8,12`: `dmsetup -- info "$1"` and `dmsetup -o blkdevname -- deps "$1"` both use `--` before the subcommand and quote `"$1"`.
  - `destroy-snapshot:46,58,69`: `dmsetup remove --retry -- "$snap"` / `"$node"` / `"$dev"` all use `--` and quotes.
  - `destroy-snapshot:62`: `for dev in $deps` intentionally word-splits `$deps`; entries come only from kernel block device names filtered through `sed` (`[a-z0-9-]+`), `[[ -b "$dev" ]]`, and `case $dev in /dev/loop* | /dev/dm-*)`. `losetup -d "$dev"` (`destroy-snapshot:66`) is always prefixed with `/dev/loop`.
- Environment variables: both scripts are executed via `qubes.utils.run_program` (`qubes/utils.py:335`) directly from `qubesd` (root systemd unit with `LC_ALL=C.UTF-8`); no guest-controlled environment variables reach them. No sudoers rule exposes either script to non-root users.

## f. Policy, authorization & state machine
- **LEAD Q44-G-0088-01 (`destroy-snapshot:36-38, 62-73`):** Broken snapshot/origin lifetime state machine.
  - `destroy-snapshot:38` tries to prevent removing a snapshot when its origin is present via `if [[ -e "${node/snapshot/origin}" ]]; then exit 0; fi`. However, `create-snapshot:56` and `file.py:567-582` name the origin `/dev/mapper/origin-<base>` (1 `dev:ino` pair), the shared intermediate snapshot `/dev/mapper/snapshot-<base>-<src_cow>` (2 pairs), and an AppVM/DispVM leaf snapshot `/dev/mapper/snapshot-<base>-<src_cow>-<vm_cow>` (3 pairs). Thus `${node/snapshot/origin}` expands to `/dev/mapper/origin-<base>-<src_cow>-<vm_cow>` (or 2-pair), which never exists.
  - Worse, after `destroy-snapshot:58` removes the leaf snapshot `/dev/mapper/snapshot-<base>-<src_cow>-<vm_cow>`, `destroy-snapshot:68-70` unconditionally executes `dmsetup remove --retry -- "$dev"` on the `/dev/dm-*` dependency (the intermediate `/dev/mapper/snapshot-<base>-<src_cow>`). Because Linux `dm-snap`'s `snapshot-origin` target (`/dev/mapper/origin-<base>`) does not increment the block-device open count of `/dev/mapper/snapshot-<base>-<src_cow>`, shutting down an untrusted AppVM or DispVM destroys the running TemplateVM/DVMTemplate's live COW snapshot.
- **Additional state-machine / cleanup defect in `destroy-snapshot:42-50, 57-59, 62-73`:**
  - When `destroy-snapshot /dev/mapper/origin-<base>` runs, bash expands `"${node/origin/snapshot}-"*` in lexicographic order, visiting the shorter 2-pair `snapshot-<base>-<src_cow>` before any orphaned 3-pair `snapshot-<base>-<src_cow>-<vm_cow>` (which happens if the TemplateVM stopped and committed while an AppVM was still running, changing `src_cow`'s inode so the AppVM's later `stop()` skips `destroy-snapshot`). Because the 3-pair snapshot still holds the 2-pair snapshot open, `is_unused` falsely sets `has_snapshot=true`, then removes the 3-pair snapshot, leaves `origin-<base>` unremoved at line 57, and then removes the 2-pair snapshot at line 69 — leaving `origin-<base>` orphaned with zero snapshots and leaking the source COW loop device.

## g. Network & firewall
- Not applicable: this chunk performs local dom0 loop/device-mapper storage snapshot setup and teardown only, with no network interfaces, routing, or nftables/iptables rules.

## h. Error paths & resource exhaustion
- **Loop device leak in `destroy-snapshot:62-73` (part of LEAD Q44-G-0088-01):** When `destroy-snapshot` removes `/dev/dm-*` (`snapshot-<base>-<src_cow>`) at line 69, it never collects that DM device's underlying loop dependencies (`loop(base.img)` and `loop(src_cow.img)`) before removing it. Consequently:
  - Stopping an AppVM/DispVM when the TemplateVM/DVMTemplate is halted leaks both source loop devices (though `losetup --find --nooverlap` reuses them on subsequent starts of the same inodes).
  - When combined with LEAD Q44-G-0088-01 (AppVM/DispVM stops while TemplateVM/DVMTemplate is running, then TemplateVM/DVMTemplate stops and `commit()` rotates `*-cow.img` to `*-cow.img.old` and creates a new inode), the old `*-cow.img` loop device is never detached and remains pinned to the rotated/later-unlinked COW file across every cycle.
- **Minor error-path defects in `create-snapshot` (not guest-triggerable DoS):**
  - `create-snapshot:24-25`: under `set -e`, a failing `losetup` exits the subshell at line 24 before reaching line 25's `if [[ $? -ne 0 ]]` diagnostic (`fatal 'Failed to find an unused loop device'`). The script still aborts safely with non-zero status.
  - `create-snapshot:57-72`: if `get_dev "$cow"`, `get_dev "$4"`, or `dmsetup create` fails after `get_dev "$base"` already attached a loop device, `create-snapshot` exits without detaching the newly attached loop device(s).

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/{advisories,docs/submissions.md}` for `create-snapshot`, `destroy-snapshot`, `FilePool`, `FileVolume`, `file.py`, `snapshot-origin`, `dm-snap`, `dmsetup`, and `losetup`.
- No historical QSB, prior advisory, or open/merged submission covers `create-snapshot`, `destroy-snapshot`, or `FilePool` DM snapshot teardown (QSB-078 / PR #255 / #11413 relate to LVM scanning/filtering on guest disks, an unrelated issue).
- Checked `r43` vs `r44`: `create-snapshot` and `destroy-snapshot` are byte-for-byte identical in `r43` and `r44`, and the relevant `FileVolume` start/stop/`_block_device_path` logic in `qubes/storage/file.py` is unchanged between `r43` and `r44`.
