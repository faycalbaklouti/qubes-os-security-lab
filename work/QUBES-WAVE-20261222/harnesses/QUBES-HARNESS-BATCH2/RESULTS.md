# QUBES-HARNESS-BATCH2 Verification Results

Pinned source revisions verified (read-only, zero edits to `/srv/lanes/qubeswave/trees/`):
- `qubes-core-admin`: `r44` `f4313e5`, `r43` `d092db8`
- `qubes-core-agent-linux`: `r44` `8966e19`, `r43` `e1cf558`
- `qubes-core-qubesdb`: `r44` `ec6e829`, `r43` `ec6e829`
- `qubes-gui-daemon`: `r44` `cd07ead`, `r43` `89e98a4`
- `qubes-app-linux-usb-proxy`: `r44` & `r43` checked on `qubesusbproxy/core3ext.py`

Host: `<runner-host>` (Linux 6.8.0-155-generic x86_64, GCC with `-Wall -Wextra -fsanitize=address,undefined`, Python 3.12, GraphicsMagick 1.3.42, `pidwait` from `procps-ng 4.0.4`).

## Per-Lead Summary Table

| # | `lead_id` | `verdict` | `r43_affected` | `evidence_tier` | `decisive_lines` | `real_qubes_impact` | `remaining_live_gap` |
|---|---|---|---|---|---|---|---|
| 1 | `Q44-G-0134-01` | `reproduced-harness` | `yes` (`r43/qubes-core-admin/qubes/vm/qubesvm.py:138`, `r43/qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:244`) | `source-bound-python-harness` (`work/harness_01_usb_devices_denied.py`) | `_setter_denied_list` rejects `?******` and `u0E****`; `AdminExtension.on_device_attach` returns `ALLOWED (BYPASS)` for `b""`/`None` vs `u******`, `b":0E0100:"` vs `u0e****`, `b":0301010:"` and `b":"` vs both `u******` and `*******` (controls `b":0e0100:"` raise `PermissionDenied`). New finding (even with open PR `qubes-app-linux-usb-proxy#66`, `?******` still bypasses `u******`). | Compromised `sys-usb` (or zero-interface USB device with empty `ID_USB_INTERFACES`) bypasses administrator-configured `devices_denied` policies (including `u******` and `*******`) on manual USB attach. | Confirm live `udev-usb-add-change` empty `ID_USB_INTERFACES` behavior and end-to-end `qvm-usb attach` enforcement on dom0. |
| 2 | `Q44-G-0131-01` | `duplicate` (tracker `AUDIT:exp-u36-2026-12-14`, unsubmitted upstream; also reproduced in `work/harness_02_active_template_clone.py`) | `no` (`r43` `appvm.py` has no `active_template` and forbids changing `template` while running) | `source-bound-python-harness` (`work/harness_02_active_template_clone.py`) | `AppVM.active_template.clone = True`; `disp1001.active_template=tpl1 (TemplateVM)`; `disp.active_template.template_for_dispvms` raises `AttributeError`; `<property name="active_template">tpl1</property>` persisted to `qubes.xml`; reload crashes with `QubesPropertyValueError: template for disposable must have template_for_dispvms=True`. | R4.4-only persistent `qubesd` startup wedge when dom0 switches a running disposable template's `template` and a guest triggers `@dispvm` creation. Already live-proven in `ref/tracker/proofs/QubesOS__qubes-core-admin__disposable-copies-active-template/`. | None for reproduction (already live-proven on R4.4 in `exp-u36`; needs upstream submission only). |
| 3 | `Q44-G-0131-04` | `reproduced-harness` | `partial (sibling only)` (`r43` `appvm.py` lacks `apply_deferred_template`, but sibling `r43/qubes-core-admin/qubes/vm/mix/dvmtemplate.py:122` also calls `self.app.save()` inside `domain-load`) | `source-bound-python-harness` (`work/harness_03_deferred_template_save.py`) | `[AFTER Qubes.load()] z-appvm <volume-config> on disk: <volume-config />`; reload reverts `volatile.ephemeral` from `True` to `False`, `private.size` from `4294967296` to `2147483648`, `revisions_to_keep` from `0` to `1`; `CallbackPool.get_volume()` returns distinct wrappers (`is` -> `False`). New finding. | Mid-`Qubes.load()` `vm.app.save()` immediately overwrites `<volume-config>` to empty `<volume-config />` on disk for every alphabetically-later VM, silently stripping `ephemeral="True"` volatile encryption and custom pool/size/revision settings if `qvm-backup`, a later load error, or unclean shutdown occurs before another save. | Verify live `qubesd` restart + `qvm-backup` on R4.4 (and `dvmtemplate.py:122` sibling on R4.3/R4.4) with `lvm_thin` pool. |
| 4 | `Q44-G-0129-02` | `reproduced-harness` (partial duplicate of unsubmitted `ADV:11-LOW`; new untrusted trigger via `85-admin-backup-restore.policy`) | `yes` (`r43/qubes-core-admin/qubes/vm/__init__.py:79,182`) | `source-bound-python-harness` (`work/harness_04_dotted_vm_name.py`) | `validate_name('a.b') -> ACCEPTED`; `victim.guivm = ab` raises `ValueError: Invalid character in tag` yet leaves `victim.guivm == 'a.b'` in memory; subsequent benign `app.save()` writes `<property name="guivm">a.b</property>`; `Qubes.load()` crashes with `ValueError: Invalid character in tag`. | Compromised paranoid backup-restore DispVM (`@tag:backup-restore-mgmt`, default `85-admin-backup-restore.policy`) can create a dotted VM name, poison `guivm`/`audiovm`, persist it via a benign save, and brick dom0 `qubesd` startup across reboots until manual XML repair. | Confirm live end-to-end `qvm-backup-restore --paranoid-mode` policy flow and `systemctl restart qubesd` failure on dom0. |
| 5 | `Q44-G-0092-02` + `Q44-G-0105-01` | `reproduced-harness` | `yes` (`r43/qubes-core-admin/qubes/backup.py:488`, `r43/qubes-core-admin/qubes/api/admin.py:2033`) | `source-bound-python-harness` (`work/harness_05_backup_summary_leak.py`) | With `filtered_domains=[work]` (hiding `vault` and `hidden-excluded`), `QubesAdminAPI.backup_info()` returns row `vault \| VM \| 4.0 MiB \| <-- The VM is running...` and unfiltered `Total size: \| 5.0 MiB \|` while only filtering `hidden-excluded` from the trailing list. New finding (not in `ADV:89`). | Scoped Admin API client / limited GuiVM granted `admin.backup.Info` (e.g. `admin-global-ro`) learns names, VM types, disk usage sizes, live running state, and total backup size of hidden qubes excluded by `admin.vm.List`. | Confirm live qrexec call `admin.backup.Info+<profile>` from a limited GuiVM with restricted `admin.vm.List` policy on dom0. |
| 6 | `Q44-G-0099-01` | `reproduced-harness` | `yes` (identical file `r43/qubes-core-admin/qubes/tarwriter.py:179`, 0 diff lines) | `source-bound-python-harness` (`work/harness_06_tarwriter_oom.py`) | Alternating 512B blocks: `16 MiB` -> `16385` entries, `3.17 MiB` traced peak (`202.7 B/entry`), `16385` seeks; `64 MiB` -> `65537` entries, `12.64 MiB` traced peak (`202.2 B/entry`, `3.99x` linear scaling), `65537` seeks; projected traced peak `1.97 GiB` at `10 GiB` and `3.95 GiB` at `20 GiB`. New finding (not addressed by closed PR `#1007`). | Compromised guest (even unprivileged user writing to `/home/user` on default `lvm_thin` pool) triggers multi-GiB dom0 RAM exhaustion / OOM kill and millions of seeks when `qvm-backup` runs `python3 -m qubes.tarwriter` in dom0 (`dom0_mem=max:4096M`). | Measure live dom0 RSS/VmHWM and OOM-killer behavior during `qvm-backup` on a default 4 GiB dom0 with an `lvm_thin` volume. |
| 7 | `Q44-G-0116-01` + `Q44-G-0116-02` | `reproduced-harness` | `yes` (`r43/qubes-core-admin/qubes/storage/__init__.py:710`) | `source-bound-python-harness` (`work/harness_07_storage_resize_stderr.py`) | `0116-01`: raw `\x1b[31m...\r\n` passes verbatim into `0x32` wire frame; guest `\x00` increases NUL count from 4 to 5 and crashes `qubesadmin` `0x32` parser with `TypeError: not all arguments converted during string formatting`. `0116-02`: unused `8.00 MiB` guest stdout buffered to `16.03 MiB` `tracemalloc` peak; sleeping guest hangs `Storage.resize` past timeout with `finally: app.save()` unreached. New finding. | Compromised running qube being resized via `qvm-volume resize` or Qubes Settings can inject ANSI/VT100 terminal escapes into dom0 CLI/logs, corrupt Admin API `0x32` framing via NUL, OOM dom0 `qubesd` via unbounded unused stdout/stderr, or wedge resize indefinitely before `app.save()`. | Confirm live `qvm-volume resize` terminal rendering on dom0 XFCE Terminal and `qubesd` RSS growth over real `qrexec-client`. |
| 8 | `Q44-G-0150-02` | `reproduced-harness` (partial duplicate of unsubmitted `ADV:41-MEDIUM` `S6-01` for unmount/traversal; new `mount(abs,abs)` two-lookup symlink-swap TOCTOU LPE angle) | `no` (`r43` lacks `is_mounted` and uses `mount(".", ".", ...)` at `r43:206`, though `r43` still lacks `QREXEC_REMOTE_DOMAIN` validation) | `source-bound-asan` (`work/harness_08_qfile_unpacker.sh` + `harness_08_stubs.c` compiling real `r44` `qfile-unpacker.c` with `-Wall -Wextra -fsanitize=address,undefined`) | `[BUILD ASAN/UBSAN] rc=0`; Test 1 (argv): root-owned `tmpfs` mountpoint `mounted_before=1 mounted_after=0` (`rc=0`); Test 2 (`QREXEC_REMOTE_DOMAIN=../../../../../../..$T/root_mnt2`): `mounted_before=1 mounted_after=0` (`rc=0`); Test 3 (`strace`): `mount("<user_dir>/sub", "<user_dir>/sub", NULL, MS_NOSUID\|MS_NODEV\|MS_NOEXEC\|MS_BIND, NULL) = 0`. | Unprivileged local user inside an R4.4 VM (where passwordless-root is removed or service is confined) can unmount arbitrary traversable mountpoints with zero race and exploit the two-lookup `mount(abs_path, abs_path)` symlink-swap TOCTOU window for local root privilege escalation. | Test live symlink-swap timing race winning `do_mount`/`do_loopback` and real SUID execution on an R4.4 template without passwordless-root. |
| 9 | `Q44-G-0152-01` | `reproduced-harness` | `yes` (identical file `r43/qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA`, 0 diff lines) | `source-bound-shell-harness` (`work/harness_09_get_image_rgba.sh` running real `r44` `qubes.GetImageRGBA`) | `msl:-` executes `<write>` during `gm identify` creating arbitrary PNG (`73 bytes, 4 4 PNG`) and `txt:` (`27 bytes`) files on disk; `QREXEC_REMOTE_DOMAIN=untrusted-peer` reads arbitrary local PNG path returning `6 6` + `148` RGBA bytes; `-verbose:-` parsed as CLI option (`Unrecognized option (-verbose:/tmp/qimg-...)`); 4 failing runs permanently leak `/tmp/qimg-*` (including `65536`-byte payload). New finding. | Peer qube granted `qubes.GetImageRGBA` (`ask` under default `90-default.policy:42`) gets arbitrary file write via GraphicsMagick `msl:-` (leading to code execution via autostart/shell files), arbitrary local image/readable-file exfiltration as RGBA, CLI option injection, and unbounded `/tmp` exhaustion. | Confirm stock Qubes Fedora/Debian template GraphicsMagick coder/delegate set (including `TEXT:` font/Ghostscript support and `x:`/`ephemeral:` coders) under live `qrexec-client-vm`. |
| 10 | `Q44-G-0151-02` | `reproduced-harness` | `yes` (`r43/qubes-core-agent-linux/qubes-rpc/qubes-open:25` identical `pidwait -A -f "$1"`) | `source-bound-shell-harness` (`work/harness_10_qubes_open_pidwait.sh` running real `r44` `qubes.OpenURL` + `qubes-open` + `pidwait 4.0.4`) | With marker process `q44_secret_marker_99123` running: `https://example.com/#\|nonexistent_marker_99999` exits `rc=0` in `0.261s`; `https://example.com/#\|q44_secret_marker_99123` blocks until `timeout 1.5` (`rc=124`, `1.519s`); after marker exits, same URL exits `rc=0` in `0.278s`; `qubes-open /tmp/src-123456/c++.txt` fails to wait (`rc=0` while viewer alive). New finding (not touched by PR `#715`). | Cross-qube process/command-line existence and exit-time oracle via `qubes.OpenURL` (`ask` to AppVM), persistent DispVM auto-shutdown hang under default `@anyvm @dispvm allow` (e.g. `#\|qubes-gui`), and broken wait on `+` filenames in `qubes.OpenInVM`. | Confirm live browser remote-tab handoff behavior (Firefox/Chromium cmdline) and DispVM non-shutdown on live Fedora/Debian Qubes templates. |
| 11 | `Q44-G-0055-02` + `Q44-G-0053-01` | `reproduced-harness` (`0055-02` partial overlap with unsubmitted tracker draft, NOT fixed by open PR `#88`; `0053-01` completely new) | `yes` (identical `r43/qubes-core-qubesdb/{daemon/db-cmds.c,daemon/buffer.c,client/qdb-client.c}`, 0 diff lines) | `source-bound-asan` (`work/harness_11_qubesdb.sh` compiling real `r44` `db-cmds.c`, `db-core.c`, `buffer.c`, `qdb-client.c` with `-Wall -Wextra -fsanitize=address,undefined`) | `0055-02`: 2000 `QDB_CMD_RM /x` with paused RX -> `db_entries=0`, `vchan_buffer.data_count=144000`, `17` linear reallocs (`1,255,824 B` copied); on injected `malloc` OOM `write_vchan_or_client` still returns `1` (`frame_dropped=1`); UBSan catches `buffer.c:63:14: runtime error: signed integer overflow: 72 + 2147483637 cannot be represented in type 'int'`. `0053-01`: real `AF_UNIX` `SOCK_STREAM` nonblock write returns `219264` (`% 72 == 24`); `qdb_read_watch()` on trailing 24B returns `NULL` (`errno=0 != EPIPE`, `h.connected=1`); next call aborts with `qdb-client.c:808: qdb_read_watch: Assertion 'hdr.type == QDB_RESP_WATCH' failed` (`SIGABRT`). | Any default running qube can (a) exhaust dom0 `qubesdb-daemon` RAM/CPU via `d->vchan_buffer` with 0 DB entries (bypassing PR `#88`), silently desync frames on OOM, and hit signed `int` overflow UB in `buffer.c:63`; and (b) trigger a partial `AF_UNIX` watch read that aborts dom0 `qubesd` via `SIGABRT` (repeating 5x/10s hits systemd `StartLimitBurst=5`, halting `qubesd`). | Confirm live guest vchan RX-pause flood timing and live `qubesd` `SIGABRT` via `qubesdb-daemon` watch burst on Xen dom0. |
| 12 | `Q44-G-0020-04` + `Q44-G-0012-03` | `reproduced-harness` for `Q44-G-0020-04` (new default-dom0 confidentiality angle; partial overlap with unsubmitted `ADV:23`); `duplicate` for `Q44-G-0012-03` (exact duplicate of open upstream PR `QubesOS/qubes-gui-daemon#201` & `ADV:43-LOW`) | `yes` (`r43/qubes-gui-daemon/qubesguidaemon/mic.py:287`, `r43/qubes-gui-daemon/gui-daemon/xside.c:4650`) | `source-bound-python-harness` (`work/harness_12a_mic_stale_qdb.py`) + `source-bound-asan` (`work/harness_12b_xside_screensaver.c`) | `0020-04`: after mic attach + `domain-shutdown`, `device-detach:mic` fires yet `dom0` `/audio-input-config/work` stays `b'1'` and halted VM stays listed as attached; Path A (`audiovm=''` -> `domain-qdb-create` -> `audiovm=dom0`) and Path B (running `audiovm=''` -> `property-reset:audiovm`) both leave `/audio-input-config/work == b'1'`. `0012-03`: default `screensaver_names[0]="xscreensaver"`, `screensaver_names[1]=NULL`, `match("xfce4-screensaver")=0` (same in `r43:4650`). | `0020-04`: under default `audiovm=dom0`, stale `/audio-input-config/<vm>=1` survives VM shutdown and `audiovm=''` revocation, silently re-granting microphone capture to a previously mic-attached qube when audio is re-enabled/reset. `0012-03`: compromised qube popups stack above `xfce4-screensaver` lock screen (already tracked/open in PR `#201`). | For `0020-04`: confirm live `pacat-simple-vchan` capturing audio after Path A/B on default `dom0` audio. For `0012-03`: none (already live-proven in PR `#201`). |

---

## Verbatim Decisive Outputs

### Lead 1 — `Q44-G-0134-01` (`work/harness_01_usb_devices_denied.log`)
```text
[SETTER] '?******' -> REJECTED (QubesPropertyValueError: Interface code list should be in the form chhhhhhchhhhhh...,where c is one of "b", "u", "m", "p", "*" and h is a hexdigit or "*".)
[SETTER] 'u0E****' -> REJECTED (QubesPropertyValueError: Interface code list should be in the form chhhhhhchhhhhh...,where c is one of "b", "u", "m", "p", "*" and h is a hexdigit or "*".)
[CASE] control-lowercase-webcam-vs-u0e: raw=b':0e0100:' parsed=['u0e0100'] denied='u0e****' -> DENIED (Device exposes a banned interface: Video Control)
[CASE] bypass1-empty-qdb-vs-u*: raw=b'' parsed=['?******'] denied='u******' -> ALLOWED (BYPASS)
[CASE] bypass2-uppercase-hex-vs-u0e: raw=b':0E0100:' parsed=['u0E0100'] denied='u0e****' -> ALLOWED (BYPASS)
[CASE] bypass3-7hex-len8-vs-u*: raw=b':0301010:' parsed=['u0301010'] denied='u******' -> ALLOWED (BYPASS)
[CASE] bypass3-7hex-len8-vs-all*: raw=b':0301010:' parsed=['u0301010'] denied='*******' -> ALLOWED (BYPASS)
[CASE] bypass4-colon-only-empty-list-vs-u*: raw=b':' parsed=[] denied='u******' -> ALLOWED (BYPASS)
[CASE] bypass4-colon-only-empty-list-vs-all*: raw=b':' parsed=[] denied='*******' -> ALLOWED (BYPASS)
RESULT: REPRODUCED
```

### Lead 2 — `Q44-G-0131-01` (`work/harness_02_active_template_clone.log`, duplicate of `AUDIT:exp-u36-2026-12-14`)
```text
[PROP] AppVM.active_template.clone = True
[DEFERRED] dvm-tpl.template=tpl2, dvm-tpl.active_template=tpl1 (class=TemplateVM)
[CLONED] disp1001.active_template=tpl1 (TemplateVM)
[START-CHECK] AttributeError as in DispVM.start(): 'TemplateVM' object has no attribute 'template_for_dispvms'
[CLEANUP-CHECK] AttributeError as in DispVM._preload_cleanup(): 'TemplateVM' object has no attribute 'get_feat_preload'
[XML] <property name="active_template">tpl1</property>
[RELOAD] CRASHED as expected: QubesPropertyValueError: template for disposable must have template_for_dispvms=True
RESULT: REPRODUCED
```

### Lead 3 — `Q44-G-0131-04` (`work/harness_03_deferred_template_save.log`)
```text
[BEFORE Qubes.load()] z-appvm <volume-config>:
<volume-config>
        <volume name="root" pool="varlibqubes" vid="appvms/z-appvm/root" rw="True" save_on_stop="False" snap_on_start="True" source="vm-templates/a-tpl1/root" size="10737418240" />
        <volume name="private" pool="varlibqubes" vid="appvms/z-appvm/private" rw="True" save_on_stop="True" snap_on_start="False" size="4294967296" revisions_to_keep="0" />
        <volume name="volatile" pool="varlibqubes" vid="appvms/z-appvm/volatile" rw="True" save_on_stop="False" snap_on_start="False" ephemeral="True" size="10737418240" />
        <volume name="kernel" pool="linux-kernel" vid="" rw="False" />
      </volume-config>

[AFTER Qubes.load()] z-appvm <volume-config> on disk:
<volume-config />

[CHECK] z-appvm volume-config wiped on disk = True
[RELOAD-AFTER-WIPE] z-appvm volatile.ephemeral=False, private.size=2147483648, private.revisions_to_keep=1
[CALLBACK-POOL] get_volume('vid-1') is get_volume('vid-1') -> False (same vid=True)
RESULT: REPRODUCED
```

### Lead 4 — `Q44-G-0129-02` (`work/harness_04_dotted_vm_name.log`)
```text
[VALIDATE_NAME] validate_name('a.b') -> ACCEPTED
[SET-GUIVM] Raised expected ValueError: Invalid character in tag
[IN-MEMORY] victim.guivm is STILL 'a.b' after ValueError
[XML] <property name="guivm">a.b</property>
[RELOAD] CRASHED as expected on Qubes.load(): ValueError: Invalid character in tag
RESULT: REPRODUCED
```

### Lead 5 — `Q44-G-0092-02` + `Q44-G-0105-01` (`work/harness_05_backup_summary_leak.log`)
```text
[FILTERED_DOMAINS] allowed=['work'], hidden=['vault', 'hidden-excluded']
[ADMIN.BACKUP.INFO OUTPUT]
------------------+--------------+--------------+
               VM |         type |         size |
------------------+--------------+--------------+
             work |           VM |      1.0 MiB |
            vault |           VM |      4.0 MiB | <-- The VM is running, backup will contain its state from before its start!
------------------+--------------+--------------+
      Total size: |                     5.0 MiB |
------------------+--------------+--------------+
VMs not selected for backup:
 - 
[CHECKS] leaked_vault_row=True, leaked_running_state=True, leaked_unfiltered_total=True, excluded_vm_properly_filtered=True
RESULT: REPRODUCED
```

### Lead 6 — `Q44-G-0099-01` (`work/harness_06_tarwriter_oom.log`)
```text
[SIZE=16 MiB] entries=16385 peak_map=2.40 MiB peak_info=3.17 MiB peak_tobuf=3.17 MiB (202.7 B/entry) sparsemap_buf=0.19 MiB copy_seeks=16385 copy_reads=16384
[SIZE=64 MiB] entries=65537 peak_map=8.33 MiB peak_info=12.64 MiB peak_tobuf=12.64 MiB (202.2 B/entry) sparsemap_buf=0.80 MiB copy_seeks=65537 copy_reads=65536
[SCALING] 16->64 MiB: entries_ratio=4.00x, peak_mem_ratio=3.99x; projected traced peak: 10 GiB=1.97 GiB, 20 GiB=3.95 GiB
RESULT: REPRODUCED
```

### Lead 7 — `Q44-G-0116-01` + `Q44-G-0116-02` (`work/harness_07_storage_resize_stderr.log`)
```text
[0116-01 ESC] raw ESC in 0x32 wire=True, wire_tail=b'lesystem manually): \x1b[31mFAKE_DOM0_PROMPT\x1b[0m\r\n\x00'
[0116-01 NUL] 0x32 frame NUL count=5 (expected 4 for clean frame), wire=b'2\x00StoragePoolException\x00\x00Online resize of volume varlibqubes:appvms/victim/private failed (you need to resize filesystem manually): disk_full\x00extra_arg_from_guest\x00'
[0116-01 NUL] qubesadmin 0x32 client decode crashed: TypeError: not all arguments converted during string formatting
[0116-02 OOM] unused guest stdout 8.00 MiB buffered in Storage.resize: tracemalloc peak=16.03 MiB
[0116-02 HANG] Storage.resize hung past 1.0s (no internal timeout); finally app.save() reached=False
[SOURCE] Storage.resize uses sanitize_stderr_for_log=False, filter_esc=False, wait_for=False, DEVNULL=False
RESULT: REPRODUCED
```

### Lead 8 — `Q44-G-0150-02` (`work/harness_08_qfile_unpacker.log`)
```text
[BUILD ASAN/UBSAN] rc=0
[TEST 1: zero-race arbitrary mountpoint unmount] rc=0 mounted_before=1 mounted_after=0
[TEST 2: QREXEC_REMOTE_DOMAIN path traversal unmount] remote_domain=../../../../../../../srv/lanes/QUBES-HARNESS-BATCH2/work/tmp_08/root_mnt2 rc=0 mounted_before=1 mounted_after=0
[TEST 3: mount(abs_path, abs_path) two-lookup trace] rc=0
mount("/srv/lanes/QUBES-HARNESS-BATCH2/work/tmp_08/user_dir/sub", "/srv/lanes/QUBES-HARNESS-BATCH2/work/tmp_08/user_dir/sub", NULL, MS_NOSUID|MS_NODEV|MS_NOEXEC|MS_BIND, NULL) = 0
umount2("/srv/lanes/QUBES-HARNESS-BATCH2/work/tmp_08/user_dir/sub", MNT_DETACH) = 0
RESULT: REPRODUCED
```

### Lead 9 — `Q44-G-0152-01` (`work/harness_09_get_image_rgba.log`)
```text
GraphicsMagick 1.3.42 2023-09-23 Q16 http://www.GraphicsMagick.org/
[V1 msl:- write] rc=1 canary_created=YES (73 bytes, 4 4 PNG)
[V1b msl:- write txt: file] rc=1 created=YES (27 bytes, first_line='0,0: (255,  0,  0) #FF0000')
[V2 local path exfil as untrusted-peer] rc=0 header='6 6' total_output_bytes=148 (expected 4 + 6*6*4 = 148)
[V3 option prefix -verbose:-] rc=1 stderr='gm identify: Unrecognized option (-verbose:/tmp/qimg-RGFHb5au). gm convert: Option '-size' requires an argument or argument is malformed. '
[V4 leaked tmpfile] /tmp/qimg-ZT3NUhPl size=65536 bytes
[V4] rc=1 new_leaked_tmpfile_count=4
RESULT: REPRODUCED
```

### Lead 10 — `Q44-G-0151-02` (`work/harness_10_qubes_open_pidwait.log`)
```text
pidwait from procps-ng 4.0.4
[ORACLE NEGATIVE] url='https://example.com/#|nonexistent_marker_99999' rc=0 elapsed=0.261s
[ORACLE POSITIVE] url='https://example.com/#|q44_secret_marker_99123' rc=124 (124=blocked/timeout) elapsed=1.519s
[ORACLE AFTER MARKER EXIT] url='https://example.com/#|q44_secret_marker_99123' rc=0 elapsed=0.278s
[OPENINVM c++.txt viewer alive] rc=0 (0=failed to wait for viewer!) elapsed=0.287s stderr=''
RESULT: REPRODUCED
```

### Lead 11 — `Q44-G-0055-02` + `Q44-G-0053-01` (`work/harness_11_qubesdb.log`)
```text
[TEST A: RM flood with paused RX] requests=2000 db_entries=0 vchan_buffer.data_count=144000 buffer_size=147728 linear_reallocs=17 cumulative_copied_bytes=1255824
[TEST B: ignored buffer_append OOM] write_vchan_or_client_ret=1 (1=claimed success) data_count_before=147728 data_count_after=147728 (frame_dropped=1)
/srv/lanes/qubeswave/trees/r44/qubes-core-qubesdb/daemon/buffer.c:63:14: runtime error: signed integer overflow: 72 + 2147483637 cannot be represented in type 'int'
[TEST C: UBSan signed int overflow at buffer.c:63] child_exited=1 exit_code=1 signaled=0 ubsan_detected=1
RESULT: REPRODUCED

[KERNEL AF_UNIX NONBLOCK WRITE] attempted=360000 wrote=219264 complete_hdrs=3045 partial_remainder_mod_72=24
[DRAINED] 3045 complete watch headers read cleanly
[PARTIAL READ] qdb_read_watch() on trailing 24 bytes returned NULL, errno=0 (EPIPE=32), h.connected=1, h.fd=3
[FLUSH TAIL] wrote 120 bytes (remaining 48 tail bytes + next 72B header)
harness_11b_qdb_client_watch: /srv/lanes/qubeswave/trees/r44/qubes-core-qubesdb/client/qdb-client.c:808: qdb_read_watch: Assertion `hdr.type == QDB_RESP_WATCH' failed.
[DESYNC NEXT CALL] child_signaled=1 signal=6 (SIGABRT=6)
RESULT: REPRODUCED
```

### Lead 12 — `Q44-G-0020-04` (`work/harness_12a_mic_stale_qdb.log`) + `Q44-G-0012-03` (`work/harness_12b_xside_screensaver.log`, duplicate of `QubesOS/qubes-gui-daemon#201`)
```text
[PATH A: attach] dom0 /audio-input-config/work = b'1'
[PATH A: shutdown] emitted_events=['device-detach:mic'], dom0 /audio-input-config/work = b'1', attached_while_halted = ['dom0:mic:dom0:mic::m000000']
[PATH A: restart w/ audiovm='' then re-enable dom0] dom0 /audio-input-config/work = b'1'
[PATH B: running audiovm='' then property-reset] after_revoke=b'1', after_reset(audiovm=dom0)=b'1'
RESULT: REPRODUCED

[DEFAULT] screensaver_names[0]=xscreensaver, screensaver_names[1]=NULL
[MATCH] xscreensaver=1, xfce4-screensaver=0
[r44 xside.c:4922-4923]     if (screensaver_name_num == 0) |         g->screensaver_names[0] = "xscreensaver";
[r43 xside.c:4650-4651]         g->screensaver_names[0] = "xscreensaver"; |
```
