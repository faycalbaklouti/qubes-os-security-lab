# Bug-Class Sweep Checklist — Chunk Q43-D-0010

Target: `r43` / `qubes-gui-daemon/qubesguidaemon/mic.py:1-293` (14 functions, Python `qubesd` extension loaded via `qubes.ext` and `qubes.devices` entry points in `setup.py:31-34`).

## a. C memory & integer safety
- **Checked**: Full file `qubes-gui-daemon/qubesguidaemon/mic.py:1-293` (pure Python) and C boundary bindings (`qubes-core-qubesdb/python/qubesdb.c:83-112`, `qubes-core-qubesdb/include/qubesdb.h:93-94`, `qubes-gui-daemon/pulse/pacat-simple-vchan.c:910-1035`).
- **Findings**: Not directly applicable to Python source in `mic.py`. Checked QubesDB path-length bounds across the Python-to-C FFI boundary: `QDB_MAX_PATH = 64` (`qubes-core-qubesdb/include/qubesdb.h:94`), while `qubes.vm.validate_name` (`qubes-core-admin/qubes/vm/__init__.py:44-65`) caps VM names at 31 bytes. Longest QubesDB key built in `mic.py` is `f"/audio-input-request/{vm.name}"` (`mic.py:241`), max length `21 + 31 = 52 < 64`. Clean.

## b. Shared memory & double-fetch (TOCTOU)
- **Checked**: All `untrusted_qdb` accesses in `mic.py:106-111` (`on_device_list_attached_mic`), `mic.py:150` (`on_device_pre_attach_mic`), `mic.py:185` (`on_device_pre_detach_mic`), `mic.py:209-227` (`on_property_set`), `mic.py:239-241` (`on_domain_qdb_create`), and the async confirmation flow in `mic.py:243-258` (`attach_and_notify`).
- **Findings**:
  - **LEAD (`mic.py:106-111, 209-227`)**: `on_device_list_attached_mic` and `on_property_set` read `/audio-input-config/{vm.name}` from `audiovm.untrusted_qdb` / `oldvalue.untrusted_qdb`. For a non-dom0 AudioVM (`sys-audio`), that QubesDB is writable by the untrusted AudioVM at any time, allowing spoofing of dom0 attachment state, injection of `"1"` into `dom0`'s QubesDB during `audiovm` migration (`LEAD Q43-D-0010-04`), and TOCTOU/poisoning of non-ASCII or invalid values that throw `QubesVMError` during `property-set:audiovm` (`LEAD Q43-D-0010-03`).
  - **Note (`mic.py:243-258`)**: `attach_and_notify` awaits `confirm_device_attachment(...)` without re-checking `vm.is_running()` before calling `on_device_pre_attach_mic`. If `vm` halts while the user prompt is open and the user later approves, `/audio-input-config/{vm.name} = "1"` is written for a halted VM (cleared on the VM's next boot by `on_domain_qdb_create`; non-security functional race).
  - **Note (`mic.py:103-108, 237-241`)**: `audiovm.is_running()` is checked without guarding `audiovm.untrusted_qdb is None` (unlike `qubes/ext/audio.py:42` and `r44`'s `on_audio_input_request` at `r44/mic.py:272`).

## c. Path, filename & filesystem safety
- **Checked**: All QubesDB path strings (`mic.py:107, 150, 185, 210, 225, 239-241`) and RPC service names (`mic.py:140, 175`). No direct filesystem I/O occurs in `mic.py`.
- **Findings**: All dynamic path/argument components come exclusively from `vm.name` / `subject.name`, which are validated at VM creation and API ingestion by `qubes.vm.validate_name` (`qubes-core-admin/qubes/vm/__init__.py:44-75`: `<= 31` chars, ASCII alphanumerics plus `-`, `_`, `.`, cannot start with `-`, `_`, `.`, or digit). No `/`, `..`, or NUL bytes can enter QubesDB paths. Clean.

## d. Protocol framing & escaping
- **Checked**: `MicDevice.__init__` (`mic.py:37-46`), `MicDevice.device_id` (`mic.py:48-53`), `on_device_get_mic` (`mic.py:76-91`), `on_property_set` ASCII decoding (`mic.py:213-233`), `attach_and_notify` response parsing (`mic.py:247-251`), and `qubes/ext/utils.py:222-265`.
- **Findings**:
  - `MicDevice` uses hardcoded safe metadata (`port_id="mic"`, `device_id="dom0:mic::m000000"`, interface `m000000`).
  - `attach_and_notify` strips `allowed` and requires exact string equality `vm.name != allowed` (`mic.py:249-251`), and `_do_confirm_device_attachment` enforces `chosen in front_names` (`qubes/ext/utils.py:262`).
  - **LEAD (`mic.py:213-222, 228-233`)**: `on_property_set` decodes untrusted `oldvalue.untrusted_qdb` bytes as ASCII and raises `QubesVMError` on `UnicodeError` or values outside `("0", "1")`. In addition to aborting property updates (`LEAD Q43-D-0010-03`), line 231 interpolates unsanitized ASCII control/escape sequences from untrusted `mic_allowed_value` (up to `QDB_MAX_DATA = 3072` bytes) into the `QubesVMError` message returned to dom0 callers/logs.

## e. Command & option injection (Shell/C/Python)
- **Checked**: `audiovm.run_service_for_stdio(f"qubes.AudioInputEnable+{vm.name}")` (`mic.py:139-141`), `audiovm.run_service_for_stdio(f"qubes.AudioInputDisable+{vm.name}")` (`mic.py:174-176`), `QubesVM.run_service` (`qubes/vm/qubesvm.py:1902-1910`), `AdminVM.run_service` (`qubes/vm/adminvm.py:338-353`), and `options` handling in `mic.py:120, 191`.
- **Findings**:
  - `run_service` invokes `qrexec-client` (or `runuser`/`qrexec-rpc-multiplexer` on `AdminVM`) via `asyncio.create_subprocess_exec` (no shell), and `vm.name` is strictly validated by `validate_name` (no whitespace, `+`, or metacharacters).
  - Non-empty `options` are rejected in both `on_device_pre_attach_mic` (`mic.py:120`) and `on_device_assign_mic` (`mic.py:191`).
  - However, the `run_service_for_stdio` calls themselves are attacker-reachable via `qubes.FeaturesRequest` and omit `DEVNULL`/timeout (see section h and `LEAD Q43-D-0010-01`).

## f. Policy, authorization & state machine
- **Checked**:
  - Default qrexec policy for `admin.vm.device.mic.*` (`qubes-core-admin/qubes-rpc-policy/90-admin-default.policy.header:23-30`, `admin-local-rwx`, `admin-local-ro`) and `qubes.FeaturesRequest` (`qubes-rpc-policy/qubes.FeaturesRequest.policy:7`: `$anyvm dom0 allow`).
  - `SupportedFeaturesExtension.supported_rpc` (`qubes-core-admin/qubes/ext/supported_features.py:76-106`), which accepts `supported-rpc.* = "1"` from any VM (including template-based AppVMs).
  - `AdminExtension.on_device_attach` (`qubes-core-admin/qubes/ext/admin.py:205-235`) for `devices_denied` enforcement.
  - All `MicDeviceExtension` lifecycle handlers (`mic.py:67-293`) and `qubes-core-admin/qubes/ext/audio.py:29-170`.
- **Findings**:
  - **LEAD (`mic.py:135-137, 170-172`)**: `audiovm.features.check_with_netvm("supported-rpc.qubes.AudioInput{Enable,Disable}", False)` walks `audiovm`'s `netvm` chain (`qubes/features.py:165-177, 200-203`), letting a compromised NetVM of a networked AudioVM hijack mic attach/detach into failing nonexistent legacy RPCs (`LEAD Q43-D-0010-02`).
  - **LEAD (`mic.py:106-111, 196-233`)**:
    1. Trusting `audiovm.untrusted_qdb` for attachment state and migrating `oldvalue.untrusted_qdb` into `newvalue.untrusted_qdb` (e.g., `dom0`) lets a compromised `sys-audio` grant unauthorized dom0 microphone access on `audiovm` switch without user consent or `devices_denied` checks (`LEAD Q43-D-0010-04`).
    2. Returning early when `not newvalue` (`mic.py:199`) without clearing `oldvalue.untrusted_qdb`, never clearing `oldvalue.untrusted_qdb` on `audiovm` switch (`mic.py:224`), and registering no handler for `property-reset:audiovm` (`mic.py:196`, unlike `qubes/ext/audio.py:95` and `qvm_start_daemon.py:1037`) leaves stale `/audio-input-config/<vm> = "1"` in `dom0` QubesDB; resetting or restoring `audiovm` to `dom0` silently re-enables live microphone capture even after explicit detach on `sys-audio` or `audiovm=''` revocation (`LEAD Q43-D-0010-04`).
    3. Raising `QubesVMError` on poisoned `oldvalue.untrusted_qdb` aborts `admin.vm.property.Set` and `AUDIO.on_property_set_default_audiovm` (`qubes/ext/audio.py:147-159`) mid-loop before `app.save()` (`LEAD Q43-D-0010-03`).
  - **Non-security functional notes**:
    - `on_domain_shutdown` (`mic.py:286-293`) emits `device-detach:mic` but does not clear `/audio-input-config/<vm>` in `audiovm.untrusted_qdb`, and `on_device_list_attached_mic` (`mic.py:93-111`) does not check `vm.is_running()`. Consequently a halted VM still shows as attached until its next start triggers `on_domain_qdb_create` (`mic.py:235-241`), which clears the keys before `domain-start` launches `pacat-simple-vchan`. It also does not notify client VMs if a non-dom0 `audiovm` shuts down.
    - `on_domain_qdb_create` (`mic.py:235-241`) hooks `domain-qdb-create` rather than `domain-spawn`. In older R4.3 `qubes-core-dom0 <= 4.3.53` (tracker `EXP-U5/finding-01`), `netvm` changes called `create_qdb_entries()` and wiped `/audio-input-config/<vm>` while `pacat-simple-vchan` kept capturing; in the audited `r43` `qubes-core-admin` tree (`qubes/vm/mix/net.py:648`), `on_property_set_netvm` now calls `update_qdb_netvm_entries()`, so `create_qdb_entries()` is only called in `QubesVM.start()` (`qubes/vm/qubesvm.py:1558`).
    - `on_domain_start` (`mic.py:284`) uses unawaited `asyncio.ensure_future(self.attach_and_notify(...))`; if `audiovm` is stopped, a `required` mic assignment fails asynchronously with an unhandled task exception instead of blocking start.

## g. Network & firewall
- **Checked**: All lines of `mic.py:1-293`.
- **Findings**: No network interfaces, nftables/iptables rules, routing, DNS, or proxy logic exist in `mic.py`. The only network-adjacent call is the erroneous `audiovm.features.check_with_netvm(...)` at `mic.py:135, 170` (covered under section f and `LEAD Q43-D-0010-02`).

## h. Error paths & resource exhaustion
- **Checked**: Every `await`, `raise`, `asyncio.ensure_future`, and QubesDB call in `mic.py:93-293`.
- **Findings**:
  - **LEAD (`mic.py:139-141, 174-176`)**: `await audiovm.run_service_for_stdio(f"qubes.AudioInputEnable+{vm.name}")` and `qubes.AudioInputDisable+{vm.name}` discard their return values yet omit `stdout=subprocess.DEVNULL`, `stderr=subprocess.DEVNULL`, and any `asyncio.wait_for(..., timeout=...)`. Because `QubesVM.run_service_for_stdio` (`qubes/vm/qubesvm.py:1912-1935`) defaults both streams to `subprocess.PIPE` and awaits `p.communicate()`, and `qubes.FeaturesRequest` (`$anyvm dom0 allow`) lets any non-dom0 `audiovm` self-advertise `supported-rpc.qubes.AudioInput{Enable,Disable} = "1"`, a compromised `sys-audio` can OOM-kill dom0 `qubesd` (or dom0) by streaming unbounded stdout/stderr, or hang attach/detach RPCs and `qrexec-client` processes indefinitely (`LEAD Q43-D-0010-01`).
  - **LEAD (`mic.py:201-205, 224`)**: `on_property_set` logs a warning when `not newvalue.is_running()` (`mic.py:201-205`) but **omits `return`**. If `oldvalue` has `/audio-input-config/{subject.name}` set to `b"0"` or `b"1"`, execution falls through to `newvalue.untrusted_qdb.write(...)` (`mic.py:224`) where `newvalue.untrusted_qdb` is `None` (`qubes/vm/qubesvm.py:1089-1095`), raising `AttributeError` and aborting `admin.vm.property.Set` / `default_audiovm` migration before `app.save()` (`LEAD Q43-D-0010-03`).
  - **Note (`mic.py:139-148, 174-183`)**: Only `subprocess.CalledProcessError` is caught around `run_service_for_stdio`; other exceptions (`QubesVMError` if qrexec is not connected in `audiovm`, `OSError`) propagate cleanly as Qubes/internal errors.
  - **Note (`mic.py:286-293`)**: Deleted `DispVM` names that had mic attached leave orphaned `/audio-input-config/dispXXXX = "1"` keys in `dom0` QubesDB until reboot (requires repeated manual user mic-attach to disposables; not attacker-triggerable).

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv` (122 matching records across `qubes-gui-daemon`, `mic.py`, `audio`, `pacat`), `/srv/lanes/qubeswave/ref/tracker/advisories/`, `/srv/lanes/qubeswave/ref/tracker/patches/`, and `/srv/lanes/qubeswave/ref/tracker/work/`.
- **Prior items touching `mic.py` or microphone control**:
  - `ADV:05-HIGH-pacat-simple-vchan-mic-detach-eavesdropping` (`qubes-issues#11368`, `qubes-gui-daemon#198`): `pacat-simple-vchan.c` blocking vchan starves QubesDB watch reads on detach; references `mic.py:102-199` as the QubesDB writer, distinct from our `mic.py` leads.
  - `ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic` (`H03-04`, unsubmitted patch `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch`): Covers untrusted `sys-audio` QubesDB spoofing in `on_device_list_attached_mic` and `on_property_set` (`LEAD Q43-D-0010-04`). Its unsubmitted patch also removes the `oldvalue.untrusted_qdb.read()` exception path and adds the missing `return` on halted `newvalue` (`LEAD Q43-D-0010-03`), though Advisory 23 itself did not analyze the `QubesVMError` revocation-blocking DoS or `AttributeError` crash.
  - `ref/tracker/work/LEFTOVER-XFAM-20261217/SUMMARY.md` & `FINDINGS-ENTRY-POINTS-20261217/SUMMARY.md`: Internal tracker note (not an advisory/PR, not in `history.tsv`) confirming the `check_with_netvm` lookup bug (`LEAD Q43-D-0010-02`).
  - `ref/tracker/work/EXP-U5/finding-01/report.md`: Changing a running qube's `netvm` triggered `on_domain_qdb_create` on older `qubes-core-dom0 <= 4.3.53`, wiping `/audio-input-config/<vm>` while `pacat-simple-vchan` kept recording (mitigated in audited `r43` `qubes-core-admin` via `update_qdb_netvm_entries` at `qubes/vm/mix/net.py:648`).
  - **Net-new findings not in `history.tsv` or `ref/tracker/`**: `LEAD Q43-D-0010-01` (AudioVM-to-dom0 `qubesd` OOM/hang DoS via self-advertised `supported-rpc.qubes.AudioInput{Enable,Disable}` and unbounded `run_service_for_stdio`), plus the `QubesVMError` `default_audiovm`/revocation abort and halted-`newvalue` `AttributeError` crash analysis in `LEAD Q43-D-0010-03`.
- **Other tree (`r44`)**: Checked `/srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/qubesguidaemon/mic.py` (`diff -u`). All 14 `r43` functions are byte-for-byte identical in `r44` (shifted by +9 lines after line 59 and +50 lines after line 233 due to the new `audio-input-blocked` watch handlers); every lead applies identically to `r44`.
