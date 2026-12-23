# Audit Summary — Chunk Q43-D-0096

- **Chunk:** `Q43-D-0096` (`tree: r43`, `class: R43D`, `342 lines`)
- **Files audited:**
  - `qubes-core-agent-linux/vm-systemd/bind-dirs.sh` (lines 1-232; 8 functions)
  - `qubes-core-agent-linux/vm-systemd/mount-dirs.sh` (lines 1-40; 1 function)
  - `qubes-core-agent-linux/vm-systemd/qubes-sysinit.sh` (lines 1-70; 1 function)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Ledger Counts (`LEDGER.tsv`)
- **Total functions:** 10
- **clean:** 7
- **lead:** 3 (`bind-dirs.sh:<script-main>`, `bind-dirs.sh:bind_dirs`, `bind-dirs.sh:mk_parent_dirs`)
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence (`FINDINGS.md`)
All three leads concern the opt-in Qubes OS 4.3 `custom-persist` minimal-state AppVM anti-persistence boundary (and `user -> root` when `qubes-core-agent-passwordless-root` is removed). No cross-domain (`guest -> dom0`, `guest -> GuiVM`, `guest -> VaultVM`, `USBVM -> dom0`, `AppVM -> NetVM`, `guest -> stubdom`, or `cross-qube RPC`) vulnerabilities were found in this chunk.

- **high (0):** none
- **medium (2):**
  - `LEAD Q43-D-0096-01` (`qubes-core-agent-linux/vm-systemd/bind-dirs.sh:198`, with `mk_parent_dirs` at `138-149`): Symlink following in `custom-persist` pre-creation (`touch`/`chown`/`chmod`/`mk_parent_dirs`) plus `mk_parent_dirs` chowning `/rw/home` and `/rw/home/user` to `user:user` allows creating and chowning arbitrary non-existent rootfs files as `root` on next boot (`r44`: also vulnerable).
  - `LEAD Q43-D-0096-02` (`qubes-core-agent-linux/vm-systemd/bind-dirs.sh:85`): Symlink resolution via `realpath "$fso_ro"` and symlink-following `mount --bind` in `bind_dirs()` allows persistent root code execution across reboot in `custom-persist` AppVMs with nested persisted paths (overmounting `/usr/lib/qubes/init/misc-post.sh` from `/rw/bind-dirs/`) and exposes files behind `0700` root-only parent directories via `$fso_rw` symlinks (`r44`: also vulnerable).
- **low (1):**
  - `LEAD Q43-D-0096-03` (`qubes-core-agent-linux/vm-systemd/bind-dirs.sh:159`): `/usr/lib/qubes-bind-dirs.d/30_cron.conf` remains sourced under `custom-persist`, unconditionally persisting `/var/spool/cron` across reboots (persistent root code execution if `service.crond` is also enabled; `r44`: also vulnerable).

## Non-Security Functional/Reliability Notes (Not Leads)
- `bind-dirs.sh:111,115` (`r43` only; fixed in `r44`): `stat --printf "%U %G"` outputs `UNKNOWN` for unmapped UIDs/GIDs, causing `chown UNKNOWN:UNKNOWN` to abort `bind-dirs.sh` under `set -e`.
- `bind-dirs.sh:164-230` (`r43` and `r44`): sources `.conf` files and runs `custom-persist` pre-creation in `/rw` before `main "$@"` calls `prerequisite "$@"` (`is_fully_persistent`).
- `mount-dirs.sh:13` (`r43` only; fixed in `r44`): missing `is_fully_persistent` check causes `initialize_home "/home" unconditionally` to overwrite `/home/user` from `/etc/skel` if `custom-persist` is enabled on a TemplateVM/StandaloneVM.
- `mount-dirs.sh:18-19` & `bind-dirs.sh:224` (`r43` and `r44`): metadata-form `custom-persist` entries for `/home` or `/usr/local` (e.g., `dir:root:root:0755:/home`) fail to match `\=\ /home$` in `mount-dirs.sh` and are skipped by `bind-dirs.sh:224`.
- `mount-dirs.sh:40`: `systemctl daemon-reload` on every boot (already tracked as `QubesOS/qubes-core-agent-linux#709`).
