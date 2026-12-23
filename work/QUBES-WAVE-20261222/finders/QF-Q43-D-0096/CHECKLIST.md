# Bug-Class Sweep Checklist — Chunk Q43-D-0096

Chunk: `Q43-D-0096` (`r43`, class `R43D`, 342 lines, 10 functions)
Files:
- `qubes-core-agent-linux/vm-systemd/bind-dirs.sh` (lines 1-232)
- `qubes-core-agent-linux/vm-systemd/mount-dirs.sh` (lines 1-40)
- `qubes-core-agent-linux/vm-systemd/qubes-sysinit.sh` (lines 1-70)

## a. C memory & integer safety
- **Checked:** All three files in this chunk are Bash scripts (`#!/bin/bash`); no C/C++ memory allocations, pointer arithmetic, or format strings exist in the chunk. Checked Bash arithmetic expressions in `bind-dirs.sh:83` (`symlink_level_counter="$(( symlink_level_counter + 1 ))"`), `bind-dirs.sh:90` (`-ge "$symlink_level_max"`), and `bind-dirs.sh:143,145` (`[[ "$depth" -gt 100 ]]`, `$(( depth + 1 ))`).
- **Found:** No memory-safety or integer-overflow issues. In `mk_parent_dirs()` (`bind-dirs.sh:138-149`), initial callers pass 3 arguments so `$depth` starts empty (`""`), which Bash evaluates as `0` in `[[ "$depth" -gt 100 ]]` and `$(( depth + 1 ))` (`set -u` is not enabled in `bind-dirs.sh`).

## b. Shared memory & double-fetch / TOCTOU
- **Checked:** QubesDB reads (`bind-dirs.sh:35,177,226`; `mount-dirs.sh:13,20`; `qubes-sysinit.sh:31,41,55`) and check-then-use filesystem operations (`bind-dirs.sh:80-86,106-131,144-147,166-172,198-220`; `mount-dirs.sh:10`).
- **Found:** No Xen grant-ring or X11 SHM operations exist in this chunk. All three scripts run as `root` during early single-threaded boot (`qubes-sysinit.service` -> `qubes-mount-dirs.service` -> `qubes-bind-dirs.service`, all before `qubes-gui-agent.service` and user sessions), so concurrent local-user TOCTOU races do not apply; however, persistent `/rw` filesystem objects planted during a prior boot of a `custom-persist` AppVM remain in place deterministically across `[ -e ]`/`[ -d ]`/`[ -f ]` checks and subsequent privileged operations (`touch`, `mkdir`, `chown`, `chmod`, `mount --bind`).

## c. Path, filename & filesystem safety
- **Checked:**
  - `bind-dirs.sh:44`: `mkdir --parents "$rw_dest_dir"` (`/rw/bind-dirs`, does not reject symlinked `/rw/bind-dirs`).
  - `bind-dirs.sh:54-67` (`rw_from_ro`): string prefix mapping for `^/home/` -> `/rw${ro}`, `^/usr/local/` -> `/rw/usrlocal/...`, else `${rw_dest_dir}${ro}`; no `..` canonicalization (paths come from dom0 QubesDB `/persist/*` or `.conf` files, except when rewritten by `realpath` in `bind_dirs()`).
  - `bind-dirs.sh:79-96,106-132` (`bind_dirs`): resolves `[ -h "$fso_ro" ]` with `realpath "$fso_ro"` and overwrites `fso_ro`, then maps `fso_rw`, creates missing `$fso_ro` parents/files, copies with `cp --archive --recursive`, and executes `mount --bind -o x-gvfs-hide "$fso_rw" "$fso_ro"` without rejecting symlinks in either `$fso_ro` (leaf or intermediate) or `$fso_rw`.
  - `bind-dirs.sh:138-149` (`mk_parent_dirs`): stops at `[ -e "$target" ]` (follows symlinks instead of rejecting `-L`) and runs `mkdir "$target"` + `chown "$owner":"$group" "$target"` on every missing ancestor directory up to `/rw`.
  - `bind-dirs.sh:196-222` (`<script-main>` `custom-persist` pre-creation): checks `! [ -e "${path}" ] && ! [ -e "$rw_path" ]` (treats a dangling symlink at `$rw_path` as non-existent), then runs `mk_parent_dirs`, `touch "${rw_path}"`, `chown "$owner":"$group" "${rw_path}"` (missing `-h`), and `chmod "$mode" "${rw_path}"`.
  - `mount-dirs.sh:10,27-37`: mounts `/rw` via `/etc/fstab` (`filesystem/fstab:8` specifies `nosuid,nodev`, which Linux propagates to child bind mounts from `/rw`); under `custom-persist` with `mount_home=false`, touches only clean ephemeral `/home` (`initialize_home "/home" unconditionally`) and does not touch `/rw/home`.
  - `qubes-sysinit.sh:22-24`: creates `/run/qubes` (`root:qubes 0775`, non-sticky; intra-VM group `qubes` design) and `/run/qubes-service` (`root:root 0755`).
- **Found:**
  - **LEAD Q43-D-0096-01** (`bind-dirs.sh:138-149,196-222`): `mk_parent_dirs` chowns `/rw/home` and `/rw/home/user` to `user:user` on virgin boot, and `custom-persist` pre-creation follows dangling symlinks and parent directory symlinks on `/rw` as `root` during `touch`/`mkdir`/`chown`/`chmod`, allowing creation and chown of arbitrary non-existent rootfs files (e.g., `/etc/ld.so.preload`, `/etc/sudoers.d/*`).
  - **LEAD Q43-D-0096-02** (`bind-dirs.sh:79-132`): `bind_dirs()` follows symlinks in `$fso_ro` via `realpath` (recomputing `$fso_rw` under `/rw/bind-dirs`) and follows intermediate `$fso_ro` and `$fso_rw` symlinks in `mount --bind`, enabling persistent root code execution across reboot in `custom-persist` AppVMs with nested persisted paths and exposing files behind `0700` root-only directories.

## d. Protocol framing & escaping
- **Checked:** QubesDB `qubesdb-multiread` parsing in `bind-dirs.sh:178-194`, `mount-dirs.sh:17-20`, and `qubes-sysinit.sh:54-65`.
- **Found:**
  - `qubes-sysinit.sh:54-65`: sets `IFS=$'\n'` with `set -euf` (`-f` disables globbing) and enforces strict regex `^([[:alnum:]_][[:alnum:]._-]*)\ =\ ([01])$` before `touch`/`rm -f`, preventing traversal, option injection, and splitting.
  - `mount-dirs.sh:17-20`: matches `\=\ /home$` and `\=\ /usr/local$` on dom0-populated `/persist/` entries. Functional bug (not security): metadata-formatted entries like `dir:root:root:0755:/home` do not match `\=\ /home$` in `mount-dirs.sh` and are also skipped by `bind-dirs.sh:224`, silently leaving `/home` non-persistent.
  - `bind-dirs.sh:178-194`: parses `=~ =\ (.*)$` and splits non-`/` values with `cut -d':' -f1..5-`, verifying `path` starts with `/`. Values come from dom0 `qubes/ext/custom_persist.py`, which validates `os.path.isabs`, `resource_type in ("file", "dir")`, and octal `mode` in `0..0o7777`. `while read -r` with default `IFS` trims leading/trailing whitespace on `qubes_persist_entry` (minor edge case for dom0-configured paths with trailing spaces).

## e. Command & option injection (Shell/C/Python)
- **Checked:** Every variable expansion, command substitution, globbing option (`shopt -s nullglob dotglob` in `bind-dirs.sh:2`, `set -euf` in `qubes-sysinit.sh:2`), and missing `--` terminators across all three scripts.
- **Found:**
  - `bind-dirs.sh:111,115`: unquoted `$(stat --printf "%U %G" "$fso_rw")` relies on word splitting (with `nullglob dotglob` enabled) to pass two arguments to `mk_parent_dirs`. On `r43`, an unmapped UID/GID prints `UNKNOWN`, causing `chown UNKNOWN:UNKNOWN` to fail and abort `bind-dirs.sh` under `set -e` (fixed to `%u %g` in `r44`).
  - `bind-dirs.sh:85,99,111,115,116,123,131,146,147,208,219,220`: `realpath`, `umount`, `stat`, `touch`, `cp`, `mount`, `mkdir`, `chown`, `chmod`, and `dirname` omit `--`, though paths are validated to start with `/` (or come from `realpath`) and `owner`/`group`/`mode` come from dom0 QubesDB `/persist/*`.
  - `bind-dirs.sh:169-172`: executes `source "$file_name"` as `root` on `.conf` files; `/rw/config/qubes-bind-dirs.d` is intentionally excluded when `custom-persist` is enabled (`bind-dirs.sh:160`), leaving only template-owned `/usr/lib/qubes-bind-dirs.d` and `/etc/qubes-bind-dirs.d`.
  - `qubes-sysinit.sh:50-56`: `set -f` disables globbing for `for srv in $DEFAULT_ENABLED` and `for i in $services` (note: `r44` dropped `-f` to `set -eu` for PCI device globbing, outside this `r43` chunk).

## f. Policy, authorization & state machine
- **Checked:** `custom-persist` enforcement across `bind-dirs.sh` and `mount-dirs.sh`, `is_fully_persistent` handling, and VM-type/persistence flag initialization in `qubes-sysinit.sh`.
- **Found:**
  - **LEAD Q43-D-0096-03** (`bind-dirs.sh:159-174`): when `custom-persist` is enabled, `bind-dirs.sh` skips `/rw/config/qubes-bind-dirs.d` but still sources `/usr/lib/qubes-bind-dirs.d/*.conf` and `/etc/qubes-bind-dirs.d/*.conf`. Because `qubes-core-agent-linux` ships `/usr/lib/qubes-bind-dirs.d/30_cron.conf` (`binds+=( '/var/spool/cron' )`), `/var/spool/cron` persists across reboots in every `custom-persist` AppVM (enabling persistent root code execution if `service.crond` is enabled).
  - Non-security state-machine/ordering bugs:
    1. `bind-dirs.sh:164-230` runs `.conf` sourcing and `custom-persist` pre-creation in `/rw` *before* `main "$@"` calls `prerequisite "$@"` (`is_fully_persistent`).
    2. `mount-dirs.sh:13` (`r43`) does not guard `is_custom_persist_enabled` with `is_fully_persistent` (fixed in `r44`), so enabling `custom-persist` on a TemplateVM/StandaloneVM runs `initialize_home "/home" unconditionally` and overwrites `/home/user` from `/etc/skel`.
  - `qubes-sysinit.sh:31-47`: strictly validates `/qubes-vm-type` and `/qubes-vm-persistence` from dom0 QubesDB (`r3compatibility.py` sets `ProxyVM`/`NetVM` even for disposable network qubes).

## g. Network & firewall
- **Checked:** Searched all three scripts for network interface, routing, nftables/iptables, DNS, or proxy logic.
- **Found:** None in this chunk. `qubes-sysinit.sh:9-10` only creates `/run/qubes-service/{qubes-network,qubes-firewall,network-manager,qubes-updates-proxy}` default marker files based on dom0-provided `/qubes-vm-type`.

## h. Error paths & resource exhaustion
- **Checked:** `set -e` abort behavior in `bind-dirs.sh:1` and `mount-dirs.sh:7`, recursion bounds in `mk_parent_dirs` (`bind-dirs.sh:143`), wait loop in `qubes-sysinit.sh:16-18`, and `systemctl daemon-reload` in `mount-dirs.sh:40`.
- **Found:**
  - In `bind-dirs.sh`, `set -e` causes any failing `realpath` (e.g., symlink loop or broken parent path), failing `chown UNKNOWN:UNKNOWN` (on unmapped UID/GID in `r43`), or failing `mount --bind` to abort the script and skip all remaining bind mounts (self-VM DoS only).
  - `mk_parent_dirs` bounds recursion depth at `> 100` (`bind-dirs.sh:143`).
  - `qubes-sysinit.sh:16-18` waits indefinitely for `/dev/xen/xenbus` (expected boot prerequisite inside Xen guest).
  - `mount-dirs.sh:40` invokes `systemctl daemon-reload` on every boot (already tracked as performance PR `QubesOS/qubes-core-agent-linux#709`).

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/` (advisories, docs, proofs) for `bind-dirs`, `mount-dirs`, `qubes-sysinit`, `custom-persist`, `mk_parent_dirs`, `30_cron`, and `rc.local`.
- **Found:**
  - `QubesOS/qubes-core-agent-linux#709` (`history.tsv:304`, tracker proof `proofs/QubesOS__qubes-core-agent-linux__709-mount-dirs-v3`) covers removing `systemctl daemon-reload` from `mount-dirs.sh` (`[perf:low]`).
  - No historical QSB, tracker advisory, or open/merged submission in `history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` covers any of the three `bind-dirs.sh` `custom-persist` leads (`Q43-D-0096-01`, `Q43-D-0096-02`, `Q43-D-0096-03`).
