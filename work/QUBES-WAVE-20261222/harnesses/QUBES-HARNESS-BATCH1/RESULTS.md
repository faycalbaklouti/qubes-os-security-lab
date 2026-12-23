# QUBES-HARNESS-BATCH1 Verification Results

Host: `<runner-host>` (Ubuntu 24.04 x86_64, `gcc 13.3.0`, `python3 3.12.3`).
Pinned source trees verified (both confirmed `git status --porcelain` clean before and after):
- `r44`: `qubes-core-admin@f4313e5`, `qubes-gui-daemon@cd07ead`, `qubes-core-qrexec@b36b251`, `qubes-app-linux-usb-proxy@7c09f19`
- `r43`: `qubes-core-admin@d092db8` (4.3.55), `qubes-gui-daemon@89e98a4` (4.3.21), `qubes-core-qrexec@205db68` (4.3.15), `qubes-app-linux-usb-proxy@ae8b603` (4.3.8)

Note on verdict accounting: All 12 leads were exercised with deterministic source-bound harnesses and reproduced the claimed code behavior in `r44`. Two items (`#7 Q44-G-0012-02` and `#4 Q44-G-0104-01`) are already tracked/published in `history.tsv` and `ref/tracker` (plus `#2` and parts of `#9` and `#11` overlap earlier internal tracker notes/PRs, explicitly annotated below). Thus the top-level ledger is **`10/12 reproduced-harness` (net new / non-duplicate), `0 refuted`, `2 duplicate`** (with both duplicate leads also harness-confirmed in `work/`).

## Per-Lead Summary Table

| # | `lead_id` | `verdict` | `r43_affected` | `evidence_tier` | `decisive_lines` | `real_qubes_impact` | `remaining_live_gap` |
|---|---|---|---|---|---|---|---|
| 1 | `Q44-G-0094-01` | `reproduced-harness` | Yes (identical `DeviceInterface.__init__` at `r43:748`) | `source-bound-python-harness` | `raw='0806500' -> repr=u0806500 (len=8) vs denied='u******'/'*******' -> matches=False \| on_device_attach=ALLOWED`; `raw='08065A' vs denied='u08065a' -> matches=False \| on_device_attach=ALLOWED` (`work/test_01_device_interface_denied.log`) | Compromised `sys-usb` (or any VM writing QubesDB `/qubes-usb-devices/<port>/interfaces`) bypasses `devices_denied` (including `u******` and `*******`) on manual `admin.vm.device.usb.Attach`. Note: per `qubes-issues#11323`, maintainers view `devices_denied` mainly as a UI accident guard against attaching the wrong device rather than a strict security boundary against a compromised USBVM, though `u******`/`*******` failing on a 7-char or uppercase hex interface is a concrete functional/hardening bug. | Live dom0 `qubesd` + `sys-usb` QubesDB write + `qvm-device usb attach` against a qube with `devices_denied=u******` and `u08065a`. |
| 2 | `Q44-G-0094-02` | `reproduced-harness` (note: internal phase1 note `audit/phase1/core-admin.md` L5, unsubmitted, not in `history.tsv`) | Yes (identical `unpack_properties` at `r43:79`) | `source-bound-python-harness` | `name="SanDisk' _interfaces=" -> options={'interfaces': ''} -> merged['interfaces']==''`; `name="SanDisk' _vendor=" -> merged['vendor']==''`; `serial="device_id=" -> properties={'serial': '', 'device_id': ''}` (`work/test_02_unpack_properties.log`) | Physical USB device string descriptor (`iManufacturer`/`iProduct` ending in `=`) or compromised `sys-usb`/block backend injects arbitrary `_option` keys or overwrites `vendor`/`interfaces`/`device_id` on `DeviceInfo.deserialize()` and `DeviceAssignment.deserialize()`. | Live `sys-usb` / USB gadget or QubesDB `desc` -> `qvm-device usb list` / `qui-devices` client deserialization and `admin.vm.device.*.Attach` option injection check. |
| 3 | `Q44-G-0103-01` | `reproduced-harness` | Yes (`_property_set`/`_property_reset` + `ext/gui.py`, `ext/audio.py`, `ext/relay.py` have identical logic in `r43`) | `source-bound-python-harness` | Direct `admin.vm.tag.Set('guivm-vault')` blocked by `PROTECTED_TAG_PREFIXES`, while `QubesAdminAPI._property_set(victim, b'vault')` for `guivm`/`audiovm`/`relayvm` and `_property_reset('guivm')` succeed and mutate `guivm-*`/`audiovm-*`/`relayvm-*` tags; unknown vs existing VM names return distinct `QubesPropertyValueError` (`work/test_03_vmproperty_protected_tags.log`) | Caller with `admin.vm.property.Set`/`Reset *` (e.g. `@tag:backup-restore-mgmt` under shipped `85-admin-backup-restore.policy:20`, or opt-in `sys-gui*`/`admin-local-rwx` management VM) bypasses `PROTECTED_TAG_PREFIXES`, rebinds `guivm`/`audiovm`/`relayvm` to out-of-scope VMs (or `dom0`), and probes hidden VM existence/class. Distinct from withdrawn `#1010` (`tag-created-vm-with`) and `#1014` (clone tag sync). | Live dom0 test with `@tag:backup-restore-mgmt` and a scoped `sys-gui` policy verifying `admin.vm.property.Set+guivm` / `audiovm` / `Reset` across real `qrexec-policy-daemon` + `qubesd`. |
| 4 | `Q44-G-0104-01` | `duplicate` (harness-confirmed; matches `ref/tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md` & `audit/phase1/core-admin.md` M4; unsubmitted upstream) | Yes (identical `BlockDevice.device_id` at `r43:266`) | `source-bound-python-harness` | `vm.fire_event("device-added:block", device=dev)` with `/qubes-block-devices/loop0/parent=b"loop0"` raises `RecursionError` (depth=1000) inside `QubesMgmtEventsDispatcher.vm_handler -> QubesDaemonProtocol.send_event -> BlockDevice.device_id`; 2-node cycle (`loop0 <-> loop1`) also raises `RecursionError` (`work/test_04_blockdevice_cycle_events.log`) | Any running guest writing a self-parent or 2-node cycle in `/qubes-block-devices/<dev>/parent` triggers unhandled `RecursionError` in dom0 `qubesd` `admin.Events` delivery, `qvm-block`, and startup of qubes with assignments from that backend (guest->dom0 DoS). | Live dom0 `qubesd` + `qvm-start-daemon` / `qui-devices` `admin.Events` session after guest runs `qubesdb-write /qubes-block-devices/loop0/parent loop0`. |
| 5 | `Q44-G-0114-02` | `reproduced-harness` | Yes (same `squeezed_mem -= avail` at `r43:202`) | `source-bound-python-harness` | `algo.balance(150 MiB, dom0_need=+670, dom7_avail=480)` returns `[('7', 520)]` (drops acceptor `'0'` completely because `150 - 480 = -330 < 0`); after 5 real `SystemState.do_balance()` cycles, `debug_stuck_balance calls: 0`, `dom['7'].no_progress: False`, dom0 gets 0 of 150 MiB free RAM; second case `xen_free=200, avail~100` gives dom0 `+99 MiB` instead of `+~300 MiB` (`work/test_05_qmemman_algo_sign.log`) | Inverted sign (`squeezed_mem -= avail` instead of `+= avail`) in `qmemman/algo.py:204` under memory pressure drops or under-allocates acceptors whenever any donor has `avail > 10 MiB`, letting a non-cooperating guest evade `dom.no_progress = True` indefinitely and starve `dom0` and peer qubes. | Live Xen + `qmemmand` dom0 test under memory pressure with a guest refusing balloon-down (`memory/meminfo` spoofed + pinned RAM) observing real `qmemmand` logs and `xl list`. |
| 6 | `Q44-G-0097-01` | `reproduced-harness` | No (`r43/qubes/events.py` has no `@functools.cache`; regression introduced in `r44` `main`) | `source-bound-python-harness` | `Emitter._match_event_handlers.cache_info()` shows `maxsize=None`; 20,000 rotated 1-key `supported-rpc.*` set+delete cycles (80,000 unique event names) grow `currsize=80000`, `+49.54 MiB` (`649.3 bytes/entry`), and remain `currsize=80000` even after `del vm; gc.collect()` (`work/test_06_events_cache_oom.log`) | Any unprivileged AppVM/DispVM can rotate 1 key per `qubes.FeaturesRequest` (`90-default.policy:25` allows `@anyvm -> dom0`) and grow `qubesd` dom0 RSS without bound until OOM, bypassing fixed-key-count caps (like `#1023`). Entries survive VM deletion. | Live R4.4 dom0 `qubesd` RSS measurement while an unprivileged AppVM loops `qubesdb-write /features-request/supported-rpc.<n> 1` + `qrexec-client-vm dom0 qubes.FeaturesRequest`. |
| 7 | `Q44-G-0012-02` | `duplicate` (harness-confirmed; already tracked in `history.tsv` Advisory `27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md`, `qubes-issues#11330`, and submitted PR `QubesOS/qubes-gui-daemon#191`) | Yes (identical `malloc(nelements * 4)` + `assert(i == nelements)` at `r43:4433,4449`) | `source-bound-asan` | ASan `ERROR: AddressSanitizer: heap-buffer-overflow` `WRITE of size 8` at `xside.c:4702` into 4-byte region allocated at `xside.c:4694` (`_TEST=c:1`); non-ASan `_TEST=c:1,,2` aborts with `xside.c:4710: parse_cmdline_prop: Assertion 'i == nelements' failed` (`work/test_07_overflow.log`, `work/test_07_empty_assert.log`) | Local dom0/GuiVM `qubes`-group user passing `-p PROP=c:...` to setuid-root `/usr/bin/qubes-guid` (`4750 root:qubes`) triggers deterministic 2x LP64 heap overflow while `EUID == 0` (already proven live on bare-metal R4.3.2 in `proofs/QubesOS__qubes-gui-daemon__191/`). | Already live-tested in `#191` on R4.3.2; no new live test needed unless re-checking R4.4. |
| 8 | `Q44-G-0013-01` | `reproduced-harness` | Yes (identical `cleanup()`, `restart_guid()`, `vchan_close()`, `x11_error_handler()` at `r43:4911-4947` and `txrx-vchan.c:125-133`) | `source-bound-asan` | Compiled real `r44` `gui-common/txrx-vchan.c` + verbatim `xside.c` `cleanup()`/`restart_guid()`/`x11_error_handler()`/`vchan_close()`: ASan `ERROR: AddressSanitizer: heap-use-after-free` `READ of size 4` in `libvchan_close <- vchan_close (xside.c:5177) <- exit <- x11_error_handler (xside.c:276) <- XCloseDisplay <- cleanup (xside.c:5204) <- restart_guid (xside.c:5211) <- wait_for_vchan_or_argfd_once (txrx-vchan.c:129)`; same UAF/double-free reproduced on failed `execv()` (`work/test_08_x11_error.log`, `work/test_08_execv_fail.log`) | When `wait_for_vchan_or_argfd_once()` sees guest vchan EOF, it calls `libvchan_close(vchan)` (`txrx-vchan.c:127`) without clearing `ghandles.vchan`, then invokes `restart_guid() -> cleanup() -> XCloseDisplay()`. If a pending guest-induced X11 error flushes inside `XCloseDisplay()`, `x11_error_handler()` calls `exit(1)`, firing `atexit(vchan_close)` on the already-freed `ghandles.vchan` (heap UAF / double-free in dom0/GuiVM `qubes-guid`). | Live dom0/GuiVM `qubes-guid` test with a guest queuing an asynchronous invalid X11 request (e.g. `MSG_CREATE` triggering `BadValue`/`BadWindow` not on the allowlist) immediately followed by closing vchan port 6000 before the X error reply is processed. |
| 9 | `Q44-G-0010-05` | `reproduced-harness` (note: `0xF4` noted as fail-closed in `audit/phase1/gui-daemon.md:130`; Bidi titlebar behavior previously tested on Xfce/i3/AwesomeWM in `docs/audits/exp-u50-2026-12-14.md` & `exp-u65-2026-12-15.md` where real `[qube]` prefix stayed first) | Yes (identical `validate_utf8_char` at `r43:3109`) | `source-bound-asan` | Real `validate_utf8_char` + `sanitize_string_from_vm(allow_utf8=1)`: C1 `U+009B` (`C29B33316D`) and `U+009D..U+009C` pass unchanged; Bidi `RLO U+202E` (`E280AE...`) and `RLI U+2067` pass unchanged; valid 4-byte `0xF4` (`F4808080`, `F48FBFBF`) returns `0` and is replaced with `____` (`5F5F5F5F`) due to missing `total_size = 4;` (`work/test_09_run.log`) | When opt-in `allow_utf8_titles` is enabled, C1 controls and Bidi overrides pass into dom0 WM titles/logs (previous live WM checks in `exp-u50`/`exp-u65` showed `[qube]` stayed first on Xfce/i3/AwesomeWM, so titlebar spoofing impact is low/WM-dependent; C1 sequences in logs/terminals remain a hardening issue). The `0xF4` bug is fail-closed (corrupts valid U+100000..U+10FFFF chars to `____`). | Live dom0/GuiVM test with `allow_utf8_titles=true` checking C1 control sequences in `qubes-guid` logs/window titles and non-Xfce WMs/panels. |
| 10 | `Q44-G-0039-01` + `Q44-G-0040-01` | `reproduced-harness` | Yes (`libqrexec/process_io.c` and `remote.c` are byte-identical in `r43`) | `source-bound-asan` | Compiled real `r44` `libqrexec/{process_io.c,remote.c,txrx-vchan.c,...}` under ASan/UBSan: `local=1, remote=0 -> rc=1`; `local=1, remote=256 -> rc=256` and OS `waitpid()` reports `WIFEXITED=1 WEXITSTATUS=0`; `local=1, remote=-1` (vchan close) logs `vchan connection closed early (fds: -1 -1 -1, status: -1 -1)` and returns `-1`; `local=1, remote=-256` returns `-256` (`rc & 0xff == 0`) (`work/test_10_run.log`) | An untrusted target qube sending `MSG_DATA_EXIT_CODE = 256` (or `-256`) over `data_vchan` causes `qrexec_process_io` to discard a failing `local_status` (e.g. `qfile-agent` failing with `1`) and return `256` from `qrexec-client-vm`/`qrexec-client` `main()`, which POSIX truncates to exit code `0`. For `qvm-move` / `qvm-move-to-vm` (`qvm-copy:111-116`), exit `0` triggers `rm -rf -- "${SOURCE[@]}"`, letting a malicious target qube cause data loss of source files even when local `qfile-agent` failed! Negative values (`-1`) also collide with the `remote_status == -1` sentinel. | Live cross-qube `qvm-move` test where a modified target sends `MSG_DATA_EXIT_CODE=256` while local `qfile-agent` fails, confirming `qrexec-client-vm` exits `0` and `qvm-move` deletes the source file. |
| 11 | `Q44-G-0076-01` + `Q44-G-0076-02` + `Q44-G-0076-03` | `reproduced-harness` (note: `-01` and `-02` are **net new**; `-03` malformed `/interfaces` crash is a duplicate of submitted PR `qubes-app-linux-usb-proxy#66` / `qubes-issues#11339`, while the `b":::"` empty-list & 13-hex devclass-spoof sub-cases remain present in `r44`) | Partial: `-01` affects both `r44` (`allow_usb_service`) and `r43` (`modify_qrexec_policy` has same `try/finally` around `qubes.USBAttach`); `-02` is **`r44`-only** (uppercase filename breaks `RUNTIME_POLICY_DIR` qrexec v2 `FilePolicy`; `r43` uses legacy `/etc/qubes-rpc/policy/qubes.USB+<port_id>`); `-03` affects both `r44` and `r43` | `source-bound-python-harness` | **-01**: holding `qubes.USBAttach` open keeps `50-usb-proxy-1-1-*.policy` after `on_device_detach_usb` finishes, and real `qrexec.policy.parser.FilePolicy.evaluate('qubes.USB', '+1-1', 'attacker-vm', 'sys-usb')` returns `AllowResolution sys-usb root`. **-02**: `on_device_get_usb(port_id='A')` yields `USBDevice`, `allow_usb_service('A')` writes `50-usb-proxy-A-*.policy`, and real `FilePolicy` raises `AccessDenied: invalid filename`. **-03**: `:zz0101:` raises `ProtocolError`; `:::` returns `[]`; `:080650b123456:` deserializes via `from_str_bulk` into `[('u080650', 'usb'), ('b123456', 'block')]` (`work/test_11_usb_proxy_core3ext.log`) | **-01 (HIGH security)**: compromised frontend qube holds `qubes.USBAttach` open, survives user `qvm-usb detach`, retains permanent `qubes.USB+<port_id>` allow policy in dom0, and can re-attach/hijack any future USB device plugged into that port on `sys-usb` without user consent. **-02 (r44 DoS)**: scoped mgmt/GUI VM triggers host-wide qrexec `AccessDenied` DoS via uppercase `port_id`. **-03**: duplicate of `#66` for crash + empty/spoofed interfaces edge cases. | Live dom0 + `sys-usb` + frontend VM test for **-01** (block `/etc/qubes-rpc/qubes.USBAttach`, detach device, plug second USB device into same port, call `qrexec-client-vm sys-usb qubes.USB+<port_id>`) and live R4.4 `qrexec-policy-daemon` test for **-02**. |
| 12 | `Q44-G-0101-01` + `Q44-G-0027-01` | `reproduced-harness` | Yes (both `admin.vm.volume.Import`, `qubesd_query.py`, `qrexec-client.c`, and `core_features.py` boot-mode handling are present/identical in `r43`) | `source-bound-python-harness` + `source-bound-asan` | **12a (`Q44-G-0101-01`)**: real `r44` `admin.vm.volume.Import` run with `$1='-cvictim.sock'` redirects `qubesd-query` from `/var/run/qubesd.internal.sock` to cwd socket `victim.sock`, which receives `b'internal.vm.volume.ImportBegin+ backup-dispvm name target-vm\x00'` (`work/test_12a_volume_import_opt.log`). **12b (`Q44-G-0027-01`)**: compiled real `r44` `qrexec-client` invoked with `-d work "-x:QUBESRPC qubes.StartApp dom0"`, `"-k:QUBESRPC ..."`, and `"--evil:QUBESRPC ..."` prints usage to `stdout` and **exits `0`** (vs `exit=125` for normal `user:...`); `CoreFeatures.qubes_features_request` stores `boot-mode.default-user.m1 = '-x'` (`work/test_12b_qrexec_client.log`). | **12a**: `@tag:backup-restore-mgmt` DispVM (default policy) or scoped `admin-local-rwx` VM can redirect dom0 `qubesd-query` to arbitrary Unix sockets in `/var/run/qubes` (qrexec-daemon `cwd`) via `$1=-c<sock>` (and send up to 20 controlled bytes via `ImportWithSize`). **12b**: Compromised TemplateVM/StandaloneVM setting `boot-mode.default-user.<mode>` starting with `-` turns dom0 `vm.run_service()`/`vm.run()` calls into silent no-ops returning exit `0` with `qrexec-client` usage on stdout (and can inject short flags like `-k` before an unrecognized char). | **12a**: Live dom0 test invoking `admin.vm.volume.Import+-cqmemman.sock` (or test socket in `/var/run/qubes`) from a `@tag:backup-restore-mgmt` VM to verify what arbitrary sockets accept/react to. **12b**: Live dom0 test setting `boot-mode.default-user` from a TemplateVM via `qubes.FeaturesRequest` and invoking `qvm-run` / `vm.run_service` from dom0. |

---

## Verbatim Decisive Outputs (All 12 Leads)

### 1. `Q44-G-0094-01` (`work/test_01_device_interface_denied.log`)
```text
_setter_denied_list('u******') -> 'u******'
_setter_denied_list('u0806500') -> QubesValueError (strict 7-char lowercase enforced)
_setter_denied_list('u08065A') -> QubesValueError (strict 7-char lowercase enforced)
CASE [baseline lowercase 6-hex]: raw='080650' -> repr=u080650 (len=7) vs denied='u080650' -> matches=True | on_device_attach=DENIED (Device exposes a banned interface: SCSI)
CASE [overlong 7-hex vs u******]: raw='0806500' -> repr=u0806500 (len=8) vs denied='u******' -> matches=False | on_device_attach=ALLOWED (BYPASSED devices_denied)
  stderr: interface_encoding='0806500' is too long (is 7, expected max. 6) for given devclass='usb'
CASE [overlong 7-hex vs *******]: raw='0806500' -> repr=u0806500 (len=8) vs denied='*******' -> matches=False | on_device_attach=ALLOWED (BYPASSED devices_denied)
CASE [uppercase hex vs u08065a]: raw='08065A' -> repr=u08065A (len=7) vs denied='u08065a' -> matches=False | on_device_attach=ALLOWED (BYPASSED devices_denied)
```

### 2. `Q44-G-0094-02` (`work/test_02_unpack_properties.log`)
```text
Serialized bytes: b"vendor='RealVendor' name='SanDisk\\' _interfaces=' attachment='vault' interfaces='u080650u030101'"
Unpacked properties: {'vendor': 'RealVendor', 'name': 'SanDisk\\', 'attachment': 'vault', 'interfaces': 'u080650u030101'}
Unpacked options: {'interfaces': ''}
Merged (as in DeviceInfo._deserialize line 1216): {'vendor': 'RealVendor', 'name': 'SanDisk\\', 'attachment': 'vault', 'interfaces': ''}
CONFIRMED: trailing '=' in name split into option key '_interfaces' and wiped interfaces.

Case B serialized: b"vendor='RealVendor' name='SanDisk\\' _vendor=' serial='12345'"
Case B merged (props.update(opts)): {'vendor': '', 'name': 'SanDisk\\', 'serial': '12345'}
CONFIRMED: vendor overwritten from 'RealVendor' to ''
```

### 3. `Q44-G-0103-01` (`work/test_03_vmproperty_protected_tags.log`)
```text
1. Direct admin.vm.tag.Set('guivm-vault'): BLOCKED as expected -> changing this tag is prohibited by qubes.ext.admin.AdminExtension
   Before _property_set: victim.tags=['audiovm-sys-gui', 'backup-restore-in-progress', 'guivm-sys-gui']
2. admin.vm.property.Set('guivm', b'vault'): SUCCEEDED -> victim.guivm=vault, victim.tags=['audiovm-sys-gui', 'backup-restore-in-progress', 'guivm-vault']
3. admin.vm.property.Set('audiovm', b'vault'): SUCCEEDED -> victim.audiovm=vault, victim.tags=['audiovm-vault', 'backup-restore-in-progress', 'guivm-vault']
4. admin.vm.property.Set('relayvm', b'vault'): SUCCEEDED -> victim.relayvm=vault, victim.tags=['audiovm-vault', 'backup-restore-in-progress', 'guivm-vault', 'relayvm-vault']
5. admin.vm.property.Reset('guivm'): SUCCEEDED -> victim.guivm=dom0, victim.tags=['audiovm-vault', 'backup-restore-in-progress', 'guivm-dom0', 'relayvm-vault']
6. Oracle probe b'nonexistent-secret-qube': QubesPropertyValueError -> Can't set guivm to non-existing qube nonexistent-secret-qube
6. Oracle probe b'vault': EXISTS (set succeeded)
```

### 4. `Q44-G-0104-01` (`work/test_04_blockdevice_cycle_events.log` — DUPLICATE of Advisory 11 / M4)
```text
CONFIRMED: RecursionError raised through real QubesMgmtEventsDispatcher.vm_handler -> QubesDaemonProtocol.send_event! depth=1000
Top frames:
  /srv/lanes/QUBES-HARNESS-BATCH1/work/test_04_blockdevice_cycle_events.py:61 in <module>: vm.fire_event("device-added:block", device=dev)
  /srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/api/admin.py:87 in vm_handler: self.send_event(subject, event, **kwargs)
  /srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/api/__init__.py:573 in send_event: data += "".join(f"{k}\0{v}\0" for k, v in kwargs.items()).encode(
  /srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/device_protocol.py:586 in __str__: return f"{self.port}:{self.device_id}"
CONFIRMED: 2-node cycle (loop0 <-> loop1) also raises RecursionError in BlockDevice.device_id
```

### 5. `Q44-G-0114-02` (`work/test_05_qmemman_algo_sign.log`)
```text
mem_info: total_available_mem=-40 MiB, donors=['7'], acceptors=['0']
  dom '0' pref_mem=1170 MiB, needed=670 MiB
  dom '7' pref_mem=520 MiB, needed=-480 MiB (avail=480 MiB)
algo.balance() returned memset_reqs (MiB): [('7', 520)]
Acceptor dom '0' included in memset_reqs? False
After 5 real SystemState.do_balance() cycles with non-cooperating donor '7':
  mem_set_calls (MiB): [('7', 520), ('7', 520), ('7', 520), ('7', 520), ('7', 520)]
  debug_stuck_balance calls: 0
  dom['7'].no_progress: False
  dom['0'] received any of the 150 MiB free Xen RAM? False

Second case (xen_free=200 MiB, donor avail~100 MiB): dom0 actual=500 MiB -> target=599 MiB (+99 MiB instead of +~300 MiB)
```

### 6. `Q44-G-0097-01` (`work/test_06_events_cache_oom.log`)
```text
Initial _match_event_handlers.cache_info(): CacheInfo(hits=0, misses=0, maxsize=None, currsize=0)
After 20000 rotated 1-key feature set+delete cycles (4 events each = 80000 unique event strings):
  _match_event_handlers.cache_info(): CacheInfo(hits=0, misses=80000, maxsize=None, currsize=80000)
  tracemalloc positive growth: 49.54 MiB (649.3 bytes/entry)
  After deleting VM + gc.collect(): currsize=80000 (permanently pinned in staticmethod cache)
```

### 7. `Q44-G-0012-02` (`work/test_07_overflow.log`, `work/test_07_empty_assert.log` — DUPLICATE of PR `qubes-gui-daemon#191` / Advisory 27)
```text
==3749193==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x502000000030 at pc 0x60fb7aab3759 bp 0x7fff7a6116e0 sp 0x7fff7a6116d0
WRITE of size 8 at 0x502000000030 thread T0
    #0 0x60fb7aab3758 in parse_cmdline_prop /srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:4702
0x502000000034 is located 0 bytes after 4-byte region [0x502000000030,0x502000000034)
allocated by thread T0 here:
    #1 0x60fb7aab35b1 in parse_cmdline_prop /srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:4694

test_07_parse_cmdline_prop_noasan: /srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:4710: parse_cmdline_prop: Assertion `i == nelements' failed.
```

### 8. `Q44-G-0013-01` (`work/test_08_x11_error.log`, `work/test_08_execv_fail.log`)
```text
=== Mode 1: vchan EOF -> libvchan_close -> restart_guid -> cleanup -> XCloseDisplay -> x11_error_handler -> exit(1) -> atexit(vchan_close) ===
libvchan_is_eof
[libvchan_close] ctrl=0x502000000010 magic=0x5643484e
[XCloseDisplay] flushing pending X11 requests before close
[dummy_handler] X11 error req=1 err=2
==3749260==ERROR: AddressSanitizer: heap-use-after-free on address 0x502000000018 at pc 0x60276a8cf6c3 bp 0x7ffe68cd8560 sp 0x7ffe68cd8550
READ of size 4 at 0x502000000018 thread T0
    #0 0x60276a8cf6c2 in libvchan_close /srv/lanes/QUBES-HARNESS-BATCH1/work/test_08_vchan_uaf.c:18
    #1 0x60276a8d02b5 in vchan_close /srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:5177
    #3 0x7dfd63047bbd in exit (/lib/x86_64-linux-gnu/libc.so.6+0x47bbd)
    #4 0x60276a8d0298 in x11_error_handler /srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:276
    #6 0x60276a8d02de in cleanup /srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:5204
    #7 0x60276a8d030a in restart_guid /srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-daemon/xside.c:5211
    #8 0x60276a8d0ffe in wait_for_vchan_or_argfd_once /srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/gui-common/txrx-vchan.c:129
```

### 9. `Q44-G-0010-05` (`work/test_09_run.log`)
```text
[C1 CSI U+009B] validate_utf8_char(first)=2 | in_hex=C29B33316D -> out_hex=C29B33316D (unchanged=YES)
[C1 OSC U+009D..ST U+009C] validate_utf8_char(first)=2 | in_hex=C29D303B58C29C -> out_hex=C29D303B58C29C (unchanged=YES)
[Bidi RLO U+202E] validate_utf8_char(first)=3 | in_hex=E280AE5D746C7561765B -> out_hex=E280AE5D746C7561765B (unchanged=YES)
[Bidi RLI U+2067] validate_utf8_char(first)=3 | in_hex=E281A741 -> out_hex=E281A741 (unchanged=YES)
[Valid 0xF4 U+100000 (missing total_size=4)] validate_utf8_char(first)=0 | in_hex=F4808080 -> out_hex=5F5F5F5F (unchanged=NO)
[Valid 0xF4 U+10FFFF (missing total_size=4)] validate_utf8_char(first)=0 | in_hex=F48FBFBF -> out_hex=5F5F5F5F (unchanged=NO)
[Control valid 0xF0 U+1F512] validate_utf8_char(first)=4 | in_hex=F09F9492 -> out_hex=F09F9492 (unchanged=YES)
[Control C0 ESC 0x1B] validate_utf8_char(first)=1 | in_hex=1B5B33316D -> out_hex=5F5B33316D (unchanged=NO)
```

### 10. `Q44-G-0039-01` + `Q44-G-0040-01` (`work/test_10_run.log`)
```text
CASE [baseline: remote=0, local=1]: local_exit=1, remote_msg=0 (0x00000000), vchan_open=1 -> qrexec_process_io()=1 | POSIX main() exit status (rc & 0xff)=1
CASE [mask via 256: remote=256, local=1]: local_exit=1, remote_msg=256 (0x00000100), vchan_open=1 -> qrexec_process_io()=256 | POSIX main() exit status (rc & 0xff)=0
CASE [sentinel collision: remote=-1, local=1 (vchan closes)]: local_exit=1, remote_msg=-1 (0xffffffff), vchan_open=0 -> qrexec_process_io()=-1 | POSIX main() exit status (rc & 0xff)=255
CASE [mask via -256: remote=-256, local=1 (vchan closes)]: local_exit=1, remote_msg=-256 (0xffffff00), vchan_open=0 -> qrexec_process_io()=-256 | POSIX main() exit status (rc & 0xff)=0
OS waitpid() verification of main() returning 256 -> WIFEXITED=1 WEXITSTATUS=0
STDERR:
2026-12-23 01:44:17.459 qrexec[3804413]: /srv/lanes/qubeswave/trees/r44/qubes-core-qrexec/libqrexec/process_io.c:251:qrexec_process_io: vchan connection closed early (fds: -1 -1 -1, status: -1 -1)
```

### 11. `Q44-G-0076-01`, `Q44-G-0076-02`, `Q44-G-0076-03` (`work/test_11_usb_proxy_core3ext.log`)
```text
--- Q44-G-0076-01: Held qubes.USBAttach retains runtime policy file after detach ---
Policy files while qubes.USBAttach is held open: ['50-usb-proxy-1-1-6a8a07614d6a4c4d9a81803f5613d267.policy']
Policy line: qubes.USB +1-1 attacker-vm sys-usb allow user=root
on_device_detach_usb completed! sys-usb detach calls: [b'1-1\n']
Policy files AFTER detach: ['50-usb-proxy-1-1-6a8a07614d6a4c4d9a81803f5613d267.policy']
Real qrexec FilePolicy.evaluate('qubes.USB', '+1-1', 'attacker-vm', 'sys-usb') -> AllowResolution sys-usb root

--- Q44-G-0076-02: Unvalidated port_id -> uppercase policy filename -> host-wide AccessDenied ---
Before uppercase port_id: FilePolicy loaded cleanly, rules= 1
on_device_get_usb(port_id='A') yielded: [managed-vm+A:0000:0000::?******]
Files in policy dir during allow_usb_service('A'): ['50-usb-proxy-A-73e6309e26dc42dabb289eadd1aa7570.policy', '90-default.policy']
Real qrexec FilePolicy raised AccessDenied: invalid filename: /srv/lanes/QUBES-HARNESS-BATCH1/tmp/usbpol02_y7gmd6k6/50-usb-proxy-A-73e6309e26dc42dabb289eadd1aa7570.policy

--- Q44-G-0076-03: Malformed /interfaces crashes API and b':::' yields empty interfaces ---
Case 1 (/interfaces=b':zz0101:'): raises ProtocolError -> Invalid characters in interface encoding
Case 2 (/interfaces=b':::'): returns [] (empty list instead of [DeviceInterface.unknown()])
Case 4 (/interfaces=b':080650b123456:'): joined='u080650b123456' -> from_str_bulk=[('u080650', 'usb'), ('b123456', 'block')]
```

### 12. `Q44-G-0101-01` + `Q44-G-0027-01` (`work/test_12a_volume_import_opt.log`, `work/test_12b_qrexec_client.log`)
```text
Normal $1='root': socket='/var/run/qubesd.internal.sock', arg='root'
Attack $1='-cqmemman.sock': socket='qmemman.sock', arg=''
Real r44 admin.vm.volume.Import executed with $1='-cvictim.sock': rc=1
Bytes received on redirected socket 'victim.sock': [b'internal.vm.volume.ImportBegin+ backup-dispvm name target-vm\x00']

=== unrecognized option -x:QUBESRPC qubes.StartApp dom0 ===
exit=0
stdout_first_line='usage: /srv/lanes/QUBES-HARNESS-BATCH1/work/test_12b_qrexec_client [options] -d domain_name [-l local_prog|-c request_id,src_domain_name,src_domain_id|-e] user:remote_cmdline'
stderr="/srv/lanes/QUBES-HARNESS-BATCH1/work/test_12b_qrexec_client: invalid option -- 'x'"

=== control normal user:QUBESRPC (fails non-zero when socket missing) ===
exit=125

=== Python CoreFeatures boot-mode.default-user='-x' check [rc=0] ===
CoreFeatures stored features: {'boot-mode.kernelopts.m1': '', 'boot-mode.default-user.m1': '-x', 'boot-mode.active': 'm1'}
```
