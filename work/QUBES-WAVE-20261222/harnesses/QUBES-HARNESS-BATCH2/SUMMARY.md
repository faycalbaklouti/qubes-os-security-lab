# QUBES-HARNESS-BATCH2 Summary

Deterministic, defensive, source-bound verification harnesses were built and executed inside `/srv/lanes/QUBES-HARNESS-BATCH2/work/` against the pinned `r44` source trees under `/srv/lanes/qubeswave/trees/r44/` (verified untouched via `git status --porcelain`), with duplicate checks against `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` and `r43` parity checks against `/srv/lanes/qubeswave/trees/r43/`.

## Outcome
- **11/12 leads `reproduced-harness`**, **0 `refuted`**, **1 `duplicate`** (`Q44-G-0131-01`, exact duplicate of `AUDIT:exp-u36-2026-12-14` / `proofs/QubesOS__qubes-core-admin__disposable-copies-active-template`, unsubmitted upstream; also independently reproduced in `work/harness_02_active_template_clone.py`).
- Inside Lead 12, `Q44-G-0020-04` (`mic.py` default `dom0` audio stale `/audio-input-config/<vm>=1` bypass) is newly reproduced as a default-dom0 confidentiality issue (partial overlap with unsubmitted `ADV:23` `h03` patch), whereas `Q44-G-0012-03` (`xside.c:4922` missing `xfce4-screensaver`) is an exact duplicate of open upstream PR `QubesOS/qubes-gui-daemon#201` (`ADV:43-LOW`, also verified in `work/harness_12b_xside_screensaver.c`).
- Partial unsubmitted tracker overlaps (all unmerged in `r44`/`r43` and containing new verified angles):
  - Lead 4 (`Q44-G-0129-02`): `ADV:11-LOW` documented the dotted-name `qubesd` crash as dom0-local; this lead adds the default `85-admin-backup-restore.policy` paranoid-restore untrusted trigger.
  - Lead 8 (`Q44-G-0150-02`): `ADV:41-MEDIUM` (`S6-01`) documented the unmount and traversal; this lead adds the `mount(abs_path, abs_path)` two-lookup symlink-swap TOCTOU LPE angle (verified by `strace` on compiled `r44` `qfile-unpacker.c`).
  - Lead 11 (`Q44-G-0055-02` + `Q44-G-0053-01`): `0055-02` bypasses open PR `QubesOS/qubes-core-qubesdb#88` (`db_entries=0`, UBSan caught signed `int` overflow at `buffer.c:63`); `0053-01` (`AF_UNIX` partial read `219264 % 72 = 24` -> `assert(hdr.type == QDB_RESP_WATCH)` `SIGABRT` at `qdb-client.c:808`) is completely new.

## Highest-Priority Completely New Reproduced Leads
1. **`Q44-G-0053-01` (`qubes-core-qubesdb/client/qdb-client.c:800,808`, `r43` + `r44`)**: Default-configuration `guest -> dom0` deterministic `SIGABRT` crash of `qubesd` via `AF_UNIX` `SOCK_STREAM` partial 72-byte watch read (`source-bound-asan`).
2. **`Q44-G-0152-01` (`qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA:12`, `r43` + `r44`)**: Arbitrary file write via GraphicsMagick `msl:-` coder during `gm identify`, arbitrary local image RGBA exfiltration by non-dom0 callers, CLI option injection (`-verbose:-`), and permanent `/tmp/qimg-*` leaks (`source-bound-shell-harness`).
3. **`Q44-G-0134-01` (`qubes-core-admin/qubes/vm/qubesvm.py:147`, `r43` + `r44`)**: Four distinct `devices_denied` bypasses (including `b""`, `b":"`, `b":0301010:"`, `b":0E0100:"`) defeating `u******` and `*******` even if `qubes-app-linux-usb-proxy#66` is applied (`source-bound-python-harness`).
4. **`Q44-G-0131-04` (`qubes-core-admin/qubes/vm/appvm.py:96`, `r44` + `r43` sibling `dvmtemplate.py:122`)**: Mid-`Qubes.load()` `vm.app.save()` wiping `<volume-config/>` on disk for all alphabetically-later VMs, silently disabling `ephemeral="True"` volatile encryption (`source-bound-python-harness`).
5. **`Q44-G-0116-01` + `Q44-G-0116-02` (`qubes-core-admin/qubes/storage/__init__.py:714`, `r43` + `r44`)**: Unsanitized `qubes.ResizeDisk` guest stderr injecting raw ESC into dom0 and corrupting Admin API `0x32` framing via NUL (`TypeError` client crash), plus unbounded unused stdout buffering and missing timeout (`source-bound-python-harness`).
6. **`Q44-G-0099-01` (`qubes-core-admin/qubes/tarwriter.py:179`, `r43` + `r44`)**: Alternating 512-byte blocks scaling linearly at `~202 B/entry` traced (`~1.97 GiB` at 10 GiB, `~3.95 GiB` at 20 GiB) against dom0's default 4 GiB RAM ceiling (`source-bound-python-harness`).
7. **`Q44-G-0151-02` (`qubes-core-agent-linux/qubes-rpc/qubes-open:25`, `r43` + `r44`)**: `pidwait -A -f` POSIX ERE injection giving a cross-qube process/cmdline oracle and persistent DispVM auto-shutdown hang (`source-bound-shell-harness`).
8. **`Q44-G-0092-02` + `Q44-G-0105-01` (`qubes-core-admin/qubes/{backup.py:481,api/admin.py:2585}`, `r43` + `r44`)**: `admin.backup.Info` leaking hidden qubes' names, sizes, and live running status past `filtered_domains` (`source-bound-python-harness`).
9. **`Q44-G-0020-04` (`qubes-gui-daemon/qubesguidaemon/mic.py:336`, `r43` + `r44`)**: Stale `/audio-input-config/<vm>=1` under default `dom0` audio surviving VM shutdown and `audiovm=''` revocation to silently re-grant mic access (`source-bound-python-harness`).

## Artifacts in `work/`
- `r44_env.py` + `pymeta/` (read-only entry-point metadata mirroring `r44` `setup.py` files)
- `harness_01_usb_devices_denied.py` / `.log`
- `harness_02_active_template_clone.py` / `.log`
- `harness_03_deferred_template_save.py` / `.log`
- `harness_04_dotted_vm_name.py` / `.log`
- `harness_05_backup_summary_leak.py` / `.log`
- `harness_06_tarwriter_oom.py` / `.log`
- `harness_07_storage_resize_stderr.py` / `.log`
- `harness_08_stubs.c`, `harness_08_qfile_unpacker.sh` / `.log`
- `harness_09_get_image_rgba.sh` / `.log`
- `harness_10_qubes_open_pidwait.sh` / `.log`
- `harness_11a_qubesdb_buffer.c`, `harness_11b_qdb_client_watch.c`, `harness_11_qubesdb.sh` / `.log`
- `harness_12a_mic_stale_qdb.py` / `.log`, `harness_12b_xside_screensaver.c` / `.log`
