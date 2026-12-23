# Security Audit Findings — Chunk Q43-D-0096

Note on threat-model scope: None of the three `vm-systemd` boot scripts (`bind-dirs.sh`, `mount-dirs.sh`, `qubes-sysinit.sh`) process cross-domain input from another qube, NetVM, USBVM, or stubdomain, nor do they run in dom0. All three leads below target the opt-in **Qubes OS 4.3 `custom-persist` minimal-state AppVM security boundary** (`compromised session N -> clean session N+1 after reboot`, explicitly tested against `root` writes to `/rw` in `qubes-core-admin/qubes/tests/integ/misc.py:test_020_custom_persist`) and, for `Q43-D-0096-01`, the `unprivileged user -> root` boundary in hardened `custom-persist` AppVMs without `qubes-core-agent-passwordless-root`.

---

## LEAD Q43-D-0096-01 | qubes-core-agent-linux/vm-systemd/bind-dirs.sh:198 | Symlink following in custom-persist pre-creation and mk_parent_dirs allows arbitrary rootfs file creation and chown as root

- **Trust boundary:** `compromised custom-persist AppVM (session N, even as unprivileged user) -> clean custom-persist AppVM rootfs (session N+1)` and `unprivileged user -> root` inside a `custom-persist` AppVM where `qubes-core-agent-passwordless-root` is removed.
- **Exact call chain:**
  1. `qubes-bind-dirs.service:11` invokes `/usr/lib/qubes/init/bind-dirs.sh` as `root` at boot after `qubes-mount-dirs.service` has mounted `/rw` (`/dev/xvdb`, `0755 root:root`).
  2. `qubes-core-agent-linux/vm-systemd/bind-dirs.sh:177-196` reads dom0-configured `/persist/*` metadata entries (`<type>:<owner>:<group>:<mode>:<path>`) and computes `rw_path="$(rw_from_ro "${path}")"` (e.g., `/rw/home/user/new_file` or `/rw/home/user/Downloads`).
  3. On virgin Boot 1, `bind-dirs.sh:204` (for `file:`) or `bind-dirs.sh:212` (for `dir:`) calls `mk_parent_dirs()` (`bind-dirs.sh:138-149`), which recurses up to `/rw` and runs `mkdir` + `chown "$owner":"$group"` on every missing ancestor directory — including `/rw/home` and `/rw/home/user`.
  4. On Boot 2, `bind-dirs.sh:198-221` checks `! [ -e "${path}" ] && ! [ -e "$rw_path" ]` and executes `mk_parent_dirs`, `touch "${rw_path}"`, `chown "$owner":"$group" "${rw_path}"`, and `chmod "$mode" "${rw_path}"` as `root`.
- **Attacker control, vulnerable code, and what goes wrong:**
  Because `setup-rw.sh` only creates `/rw/config` and `/rw/usrlocal` and `mount-dirs.sh` skips `initialize_home "/rw/home"` when `mount_home=false`, `/rw/home` does not exist on Boot 1 of a `custom-persist` AppVM. When dom0 configures any metadata entry under `/home/user/...` owned by `user:user` (such as `file:user:user:0644:/home/user/new_file` or `dir:user:user:0755:/home/user/Downloads`, the exact entries used in `qubes/tests/integ/misc.py:test_020_custom_persist`), `mk_parent_dirs()` creates `/rw/home` and `/rw/home/user` owned by `user:user`. Even an unprivileged `user` (no root required) can traverse `/rw` (`0755`) and either:
  1. Replace `/rw/home/user/new_file` with a dangling symlink pointing to any non-existent rootfs path (e.g., `/etc/ld.so.preload`, `/etc/sudoers.d/pwn`, `/etc/profile.d/pwn.sh`, `/etc/cron.d/pwn`), or
  2. Replace `/rw/home/user` with a symlink pointing to an existing rootfs directory (e.g., `/etc/systemd/system`, `/etc/sudoers.d`, `/etc/cron.d`, `/etc/profile.d`).

  Vulnerable code (`qubes-core-agent-linux/vm-systemd/bind-dirs.sh:138-149`):
  ```bash
  mk_parent_dirs() {
    local target="$1"
    local owner="$2"
    local group="$3"
    local depth="$4"
    [[ "$depth" -gt 100 ]] && echo "Maximum recursion depth reached" >&2 && return 1
    [ -e "$target" ] && return 0
    mk_parent_dirs "$(dirname "$target")" "$owner" "$group" "$(( depth + 1 ))" || return 1
    mkdir "$target" || return 1
    chown "$owner":"$group" "$target" || return 1
    return 0
  }
  ```

  Vulnerable code (`qubes-core-agent-linux/vm-systemd/bind-dirs.sh:196-222`):
  ```bash
        rw_path="$(rw_from_ro "${path}")"
        # create resource if it does not exist
        if ! [ -e "${path}" ] && ! [ -e "$rw_path" ]; then
          if [ "$resource_type" = "file" ]; then
            # for files, we need to create parent directories
            parent_directory="$(dirname "$rw_path")"
            echo "custom-persist: pre-creating file ${rw_path} with rights ${owner}:${group} ${mode}"
            if [ ! -d "$parent_directory" ]; then
              if ! mk_parent_dirs "$parent_directory" "$owner" "$group"; then
                echo "Unable to create ${rw_path} parent dirs, skipping"
                continue
              fi
            fi
            touch "${rw_path}"
          elif [ "$resource_type" = "dir" ]; then
            echo "custom-persist: pre-creating directory ${rw_path} with rights ${owner}:${group} ${mode}"
            if ! mk_parent_dirs "$rw_path" "$owner" "$group"; then
              echo "Unable to create ${rw_path} parent dirs, skipping"
              continue
            fi
          else
            echo "Invalid entry ${target}, skipping"
            continue
          fi
          chown "$owner":"$group" "${rw_path}"
          chmod "$mode" "${rw_path}"
        fi
  ```

  On Boot 2, `[ -e "$rw_path" ]` follows symlinks and returns false for a dangling symlink (or for a non-existent child inside a symlinked parent directory). Running as `root`, `bind-dirs.sh` then follows the symlink during `touch "${rw_path}"` (or `mk_parent_dirs`), `chown "$owner":"$group" "${rw_path}"` (missing `-h`), and `chmod "$mode" "${rw_path}"`. This creates the attacker-chosen rootfs file or directory outside `/persist/*`, chowns it to `user:user`, sets it writable (`$mode`), and bind-mounts it onto `$path`. In a `custom-persist` VM without `qubes-core-agent-passwordless-root`, `user` immediately escalates to `root` by writing to `/etc/ld.so.preload` or `/etc/sudoers.d/*` on Boot 2. Even with passwordless-root installed, `user` or a compromised Boot 1 breaks `custom-persist`'s guarantee that Boot 2's rootfs outside `/persist/*` remains clean (and also gains ownership of `/rw/home`, affecting any other users' `/home/*` persist entries).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires opt-in `service.custom-persist = 1` (off by default) with at least one metadata-format `custom-persist.*` entry (`file:` or `dir:`) whose target path does not already exist in the template rootfs (matching the official test suite configuration in `test_020_custom_persist`).
  - For `user -> root` privilege escalation without prior root, requires `qubes-core-agent-passwordless-root` to be removed (otherwise `user` already has passwordless `sudo`).
  - Note: Linux `fs.protected_symlinks=1` does NOT mitigate this because `/rw/home` and `/rw/home/user` are neither sticky nor world-writable (`0755 user:user`); the kernel allows `root` to follow symlinks inside non-sticky directories owned by `user`.
- **Decisive observation for verification test:**
  Boot an AppVM with `service.custom-persist=1` and `custom-persist.f="file:user:user:0644:/home/user/new_file"`. Verify after Boot 1 that `stat -c "%U:%G"` on `/rw/home` and `/rw/home/user` is `user:user`. As `user`, replace `/rw/home/user/new_file` with a symlink to a non-existent rootfs path such as `/etc/custom-persist-symlink-test` and reboot. Observe after Boot 2 that `/etc/custom-persist-symlink-test` now exists on the fresh rootfs and is owned by `user:user` with mode `0644` (and similarly for a `dir:` entry when `/rw/home/user` is symlinked to `/etc/systemd/system`).
- **Duplicate check:** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **Status in `r44`:** **Vulnerable (identical code).** `r44`'s `qubes-core-agent-linux/vm-systemd/bind-dirs.sh` has byte-identical lines 138-149 and 177-227.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-agent-linux/vm-systemd/bind-dirs.sh:mk_parent_dirs:138` and `qubesidx.py query --tree all "mk_parent_dirs mkdir chown parent directory symlink"` returned:
    - `qubes-core-agent-linux/init/functions:initialize_home` (lines 225-252): runs `chown -R` and `find ... -print0 | xargs -0 chown` without `-h` on `/rw/home/<user>` when `mount_home=true` (when UID/GID changes across template switch, symlinks in `/rw/home/user` could be followed by `chown`; only runs when `/home` is persistent, not under `custom-persist` with `mount_home=false`).
    - `qubes-core-admin/qubes/storage/reflink.py:_create_dir` (lines 472-483) and `qubes-core-admin/qubes/storage/file.py:create_dir_if_not_exists` (lines 697-703): dom0-only storage pool directory creation under dom0-owned `/var/lib/qubes`, not exposed to guest symlinks.
    - `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:prepare_creds_return_dir` (lines 25-47) and `qubes-linux-utils/qrexec-lib/unpack.c:process_one_file_dir`: drops privileges with `setfsuid` before unpacking.
    - `qubes-core-agent-linux/vm-systemd/bind-dirs.sh:bind_dirs` (lines 111, 115): calls the same `mk_parent_dirs()` on `$fso_ro` (see `Q43-D-0096-02`).
- **Confidence:** `medium` — the bug is fully deterministic and requires only a single standard `custom-persist` metadata entry as unprivileged `user`, but `custom-persist` is opt-in and `user -> root` only crosses an active boundary when `qubes-core-agent-passwordless-root` is uninstalled (while breaking `custom-persist` rootfs isolation on all `custom-persist` AppVMs).

---

## LEAD Q43-D-0096-02 | qubes-core-agent-linux/vm-systemd/bind-dirs.sh:85 | Symlink resolution via realpath and symlink-following mount --bind in bind_dirs() bypasses custom-persist for persistent root code execution

- **Trust boundary:** `compromised custom-persist AppVM (session N) -> clean custom-persist AppVM (session N+1 after reboot)` (and `unprivileged user -> root` file-disclosure bypass of `0700` root-only parent directories when `$fso_rw` is a symlink).
- **Exact call chain:**
  1. `qubes-bind-dirs.service:11` invokes `/usr/lib/qubes/init/bind-dirs.sh` as `root` after `qubes-mount-dirs.service`, `home.mount`, and `usr-local.mount`.
  2. `bind-dirs.sh:230` calls `main "$@"` -> `bind_dirs "$@"` (`bind-dirs.sh:69-136`).
  3. `bind_dirs()` iterates over `binds[]` in order (template `.conf` entries followed by QubesDB `/persist/*` entries in lexicographical key order).
  4. For each `fso_ro`, lines 79-92 resolve `[ -h "$fso_ro" ]` using `realpath "$fso_ro"` and replace `fso_ro` with the resolved path; line 96 recomputes `fso_rw="$(rw_from_ro "$fso_ro")"`; lines 106-131 create missing mountpoints and run `mount --bind -o x-gvfs-hide "$fso_rw" "$fso_ro"`.
  5. Immediately after `qubes-bind-dirs.service`, `qubes-misc-post.service` (`After=qubes-bind-dirs.service`) executes `/usr/lib/qubes/init/misc-post.sh` as `root`.
- **Attacker control, vulnerable code, and what goes wrong:**
  Vulnerable code (`qubes-core-agent-linux/vm-systemd/bind-dirs.sh:77-132`):
  ```bash
     for fso_ro in "${binds[@]}"; do
        local symlink_level_counter
        symlink_level_counter="0"

        while true; do
           if [ -h "$fso_ro" ]; then
              ## Resolving where there symlink points to, and using the result
              ## for bind mount instead.
              symlink_level_counter="$(( symlink_level_counter + 1 ))"
              true "$fso_ro is a symlink"
              fso_real_location="$(realpath "$fso_ro")"
              fso_ro="$fso_real_location"
           else
              echo "$fso_ro is not a symlink"
              break
           fi
           if [ "$symlink_level_counter" -ge "$symlink_level_max" ]; then
              break
           fi
        done

        true "fso_ro: $fso_ro"
        fso_rw="$(rw_from_ro "$fso_ro")"
  ...
        if [ -d "$fso_rw" ] || [ -f "$fso_rw" ]; then
           if [ ! -e "$fso_ro" ]; then
              ## Create empty file or directory if path exists in /rw to allow to bind mount none existing files/dirs.
              # shellcheck disable=SC2046
              test -d "$fso_rw" && mk_parent_dirs "$fso_ro" $(stat --printf "%U %G" "$fso_rw")
              if [ -f "$fso_rw" ]; then
                parent_directory="$(dirname "$fso_ro")"
                # shellcheck disable=SC2046
                test -d "$parent_directory" || mk_parent_dirs "$parent_directory" $(stat --printf "%U %G" "$fso_rw")
                touch "$fso_ro"
              fi
           fi
        else
  ...
        # Bind the fso.
        echo "Bind mounting $fso_rw onto $fso_ro" >&2
        mount --bind -o x-gvfs-hide "$fso_rw" "$fso_ro"
     done
  ```

  There are three distinct symlink-following failures in `bind_dirs()`:
  1. **Leaf symlink redirection (`bind-dirs.sh:80-96,131`) -> persistent root code execution across reboot:** Whenever a `custom-persist` AppVM persists a parent directory and any child path inside it (for example `/home` + `/home/user/foo`, `/usr/local` + `/usr/local/foo`, or `custom-persist.a = "/home/user/app"` + `custom-persist.b = "/home/user/app/sub"` where `a` mounts before `b`), session 1 (root or user) plants a symlink at the child path inside the persisted parent pointing to any rootfs executable/config (e.g., `/usr/lib/qubes/init/misc-post.sh`), and places its persistent root payload at `/rw/bind-dirs/usr/lib/qubes/init/misc-post.sh`. On Boot 2, after the parent directory is mounted, `bind_dirs()` sees `[ -h "$fso_ro" ]`, rewrites `fso_ro` via `realpath` to `/usr/lib/qubes/init/misc-post.sh`, computes `fso_rw="/rw/bind-dirs/usr/lib/qubes/init/misc-post.sh"`, finds the attacker's planted file on `/rw`, and executes `mount --bind /rw/bind-dirs/usr/lib/qubes/init/misc-post.sh /usr/lib/qubes/init/misc-post.sh`. `qubes-misc-post.service` then executes the attacker's payload as `root` on Boot 2, completely defeating `custom-persist`.
  2. **Intermediate symlink in `$fso_ro` (`bind-dirs.sh:116,131`):** Even without a leaf symlink, if an intermediate directory inside an earlier-mounted persisted parent is symlinked to a rootfs directory (e.g., `/home/user/app/sub -> /etc/profile.d` or `/usr/lib/qubes/init`), `touch "$fso_ro"` and `mount --bind "$fso_rw" "$fso_ro"` follow the intermediate symlink and overmount the target file/directory directly inside the rootfs.
  3. **Symlink at `$fso_rw` (`bind-dirs.sh:106,131`):** Even with a single non-nested `custom-persist` entry (e.g., `file:user:user:0644:/home/user/new_file`), if unprivileged `user` (who owns `/rw/home/user` via `Q43-D-0096-01`) replaces `/rw/home/user/new_file` with a symlink to an existing `0644` file inside a `0700 root:root` directory (e.g., under `/root`), `[ -f "$fso_rw" ]` and `mount --bind "$fso_rw" "$fso_ro"` run as `root`, bypass the `0700` parent directory traversal check, and bind-mount that file into `/home/user/new_file` where `user` can read it.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires opt-in `service.custom-persist = 1` (off by default).
  - Mechanisms (1) and (2) require either persistent `/home` or `/usr/local` combined with a child bind entry, or two nested `custom-persist.*` entries where the parent sorts and mounts before the child.
  - Mechanism (3) requires only a single `custom-persist` metadata entry under a directory `mk_parent_dirs` chowned to `user`, plus a target file with readable file permissions behind a `0700` root-only parent directory.
  - Note: A compromised `root` in session 1 already has access to raw `/dev/xvdb`, so kernel ext4 parser attacks remain out of scope for filesystem-level `custom-persist`; however, Qubes explicitly treats `/rw` filesystem persistence bypasses by `root` in session 1 as `custom-persist` bugs (see `qubes/tests/integ/misc.py:test_020_custom_persist`).
- **Decisive observation for verification test:**
  Configure an AppVM with `service.custom-persist=1`, `custom-persist.a="dir:user:user:0755:/home/user/app"`, and `custom-persist.b="file:user:user:0644:/home/user/app/child"`. In Boot 1, replace `/home/user/app/child` with a symlink to `/usr/lib/qubes/init/misc-post.sh` and write a marker-creating script to `/rw/bind-dirs/usr/lib/qubes/init/misc-post.sh` (`chmod 0755`). Reboot and observe that on Boot 2 `findmnt /usr/lib/qubes/init/misc-post.sh` shows it bind-mounted from `/rw/bind-dirs/usr/lib/qubes/init/misc-post.sh` and the marker created by `qubes-misc-post.service` exists on the clean rootfs.
- **Duplicate check:** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **Status in `r44`:** **Vulnerable (same code).** The only difference in `r44`'s `bind-dirs.sh` is changing `stat --printf "%U %G"` to `stat --printf "%u %g"` at lines 111 and 115; all symlink resolution and `mount --bind` logic is unchanged.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-agent-linux/vm-systemd/bind-dirs.sh:bind_dirs:69` and `qubesidx.py query --tree all "symlink realpath bind mount chown touch custom-persist /rw"` returned:
    - `qubes-core-agent-linux/vm-systemd/mount-dirs.sh:<script-main>`: does not resolve symlinks via `realpath` or touch `/rw/home` when `mount_home=false`.
    - `qubes-core-agent-linux/vm-systemd/misc-post.sh:<script-main>` and `qubes-core-agent-linux/vm-systemd/qubes-early-vm-config.sh:<script-main>`: both guard `/rw/config/rc.local*` with `if ! is_custom_persist_enabled;`.
    - Outside this chunk (noted for completeness during cross-repo `/rw/` audit): `qubes-core-agent-linux/network/setup-ip:187-195` executes `/rw/config/qubes-ip-change-hook` and `/rw/config/qubes_ip_change_hook`, and `qubes-core-agent-linux/network/vif-route-qubes:40-48` executes `/rw/config/network-hooks.d/*`, without checking `is_custom_persist_enabled`.
- **Confidence:** `medium` — deterministic persistent root code execution across reboot in `custom-persist` AppVMs, rated `medium` because `custom-persist` is opt-in and the rootfs overmount path requires nested persisted paths (or `/home`/`/usr/local` plus a child bind).

---

## LEAD Q43-D-0096-03 | qubes-core-agent-linux/vm-systemd/bind-dirs.sh:159 | /usr/lib/qubes-bind-dirs.d/30_cron.conf remains active under custom-persist, persisting /var/spool/cron across reboots

- **Trust boundary:** `compromised custom-persist AppVM (session N) -> clean custom-persist AppVM (session N+1 after reboot)`.
- **Exact call chain:**
  1. `qubes-bind-dirs.service:11` invokes `/usr/lib/qubes/init/bind-dirs.sh` as `root`.
  2. `bind-dirs.sh:159-174` builds `sources=( "/usr/lib/qubes-bind-dirs.d" "/etc/qubes-bind-dirs.d" )`, skips only `/rw/config/qubes-bind-dirs.d` when `/var/run/qubes-service/custom-persist` exists, and sources every `*.conf` file in `sources`.
  3. `qubes-core-agent-linux` installs `/usr/lib/qubes-bind-dirs.d/30_cron.conf` (`binds+=( '/var/spool/cron' )`) into every standard Linux template (`filesystem/Makefile:12`, `rpm_spec/core-agent.spec.in:1054`, `debian/qubes-core-agent.install:167`).
  4. `bind-dirs.sh:230` calls `main "$@"` -> `bind_dirs "$@"` (`bind-dirs.sh:69-136`), bind-mounting `/rw/bind-dirs/var/spool/cron` onto `/var/spool/cron`.
- **Attacker control, vulnerable code, and what goes wrong:**
  Vulnerable code (`qubes-core-agent-linux/vm-systemd/bind-dirs.sh:158-174`):
  ```bash
  binds=()
  sources=( "/usr/lib/qubes-bind-dirs.d" "/etc/qubes-bind-dirs.d" )
  if [ ! -f "/var/run/qubes-service/custom-persist" ]; then
      sources+=( "/rw/config/qubes-bind-dirs.d" )
  fi

  for source_folder in "${sources[@]}"; do
     true "source_folder: $source_folder"
     if [ ! -d "$source_folder" ]; then
        continue
     fi
     for file_name in "$source_folder/"*".conf" ; do
        bash -n "$file_name"
        # shellcheck source=/dev/null
        source "$file_name"
     done
  done
  ```

  Even when `service.custom-persist = 1` is enabled and dom0 did not list `/var/spool/cron` in `custom-persist.*`, `bind-dirs.sh` still sources `/usr/lib/qubes-bind-dirs.d/30_cron.conf` and bind-mounts `/rw/bind-dirs/var/spool/cron` onto `/var/spool/cron`. As a result, any data written under `/var/spool/cron` (or `/rw/bind-dirs/var/spool/cron`) persists across reboots outside the dom0-configured `/persist/*` allowlist. If `service.crond` is also enabled on the `custom-persist` AppVM, a compromised Boot 1 writes a crontab into `/var/spool/cron/root` (or `/rw/bind-dirs/var/spool/cron/root`) and obtains automatic persistent root code execution on Boot 2.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires opt-in `service.custom-persist = 1` (off by default).
  - Achieving automatic persistent code execution additionally requires opt-in `service.crond = 1` (off by default; `crond.service.d/30_qubes.conf` and `cron.service.d/30_qubes.conf` gate cron on `ConditionPathExists=/var/run/qubes-service/crond`).
  - Design assumption to verify with maintainers: `debian/changelog:371-374` indicates skipping only `/rw/config/qubes-bind-dirs.d` was done so template-provided `/usr/lib/qubes-bind-dirs.d/*.conf` (e.g., Whonix) remain active; however, unconditionally persisting `/var/spool/cron` in all templates conflicts with the documented "exhaustive list of bind dirs(and files)" minimal-state model (`qubes/ext/custom_persist.py:30-31`) when `crond` is enabled.
- **Decisive observation for verification test:**
  Boot an AppVM with `service.custom-persist=1` and no `/var/spool/cron` entry in `custom-persist.*` (with `service.crond=1` to verify code execution). In Boot 1, create a file or root crontab in `/var/spool/cron` and reboot. Observe after Boot 2 that `findmnt /var/spool/cron` is still backed by `/rw/bind-dirs/var/spool/cron`, the planted file survived reboot, and (with `crond` enabled) the scheduled job executes as `root`.
- **Duplicate check:** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **Status in `r44`:** **Vulnerable (identical code).** `r44`'s `bind-dirs.sh:158-174` and `filesystem/30_cron.conf` are identical.
- **Cross-repo variant check:**
  - `qubesidx.py query --tree all "qubesdb-multiread /persist/ /qubes-service/ custom-persist"` and `qubesidx.py similar r44:qubes-core-agent-linux/vm-systemd/bind-dirs.sh:<script-main>:2` showed `qubesagent/firewall.py`, `vm-systemd/misc-post.sh`, `vm-systemd/qubes-early-vm-config.sh`, and `qubes-rpc/prepare-suspend` all check `is_custom_persist_enabled` before reading `/rw/config/*`, whereas `network/setup-ip:187-195` (`/rw/config/qubes-ip-change-hook`, `/rw/config/qubes_ip_change_hook`) and `network/vif-route-qubes:40-48` (`/rw/config/network-hooks.d/*`) — outside this chunk — omit the `is_custom_persist_enabled` check altogether (same class of `custom-persist` persistence bypass).
- **Confidence:** `low` — both `custom-persist` and `crond` are opt-in, and keeping `/usr/lib/qubes-bind-dirs.d` active may be partially intentional for template-specific configs like Whonix, though persisting `/var/spool/cron` via `30_cron.conf` directly undermines `custom-persist` when `crond` is enabled.
