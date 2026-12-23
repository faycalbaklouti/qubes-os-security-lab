# Findings — Chunk Q43-D-0010

## LEAD Q43-D-0010-01 | qubes-gui-daemon/qubesguidaemon/mic.py:139 | Unbounded `run_service_for_stdio` without `DEVNULL` or timeout allows compromised AudioVM to OOM-kill or hang dom0 `qubesd`

- **Trust boundary & call chain**: `AudioVM (sys-audio) -> dom0 (qubesd)`
  1. Compromised `sys-audio` writes `/features-request/supported-rpc.qubes.AudioInputEnable = "1"` and/or `/features-request/supported-rpc.qubes.AudioInputDisable = "1"` into its own QubesDB and invokes `qubes.FeaturesRequest` (`qubes-core-admin/qubes-rpc-policy/qubes.FeaturesRequest.policy:7` allows `$anyvm dom0 allow`).
  2. `QubesMiscAPI.qubes_features_request` (`qubes-core-admin/qubes/api/misc.py:35-69`) fires `features-request`.
  3. `SupportedFeaturesExtension.supported_rpc` (`qubes-core-admin/qubes/ext/supported_features.py:76-106`) accepts any `supported-rpc.*` entry set to `"1"` from any VM (unlike `supported_features`, it does not reject template-based AppVMs) and sets `audiovm.features["supported-rpc.qubes.AudioInputEnable"] = True` (and/or `Disable`).
  4. When dom0 attaches or detaches the microphone for any qube served by `sys-audio` (`admin.vm.device.mic.Attach`/`Detach` -> `qubes-core-admin/qubes/api/admin.py:1669,1694` -> `qubes-core-admin/qubes/devices.py:221,353` -> `qubes-gui-daemon/qubesguidaemon/mic.py:113,153`), `on_device_pre_attach_mic` (`mic.py:135-141`) or `on_device_pre_detach_mic` (`mic.py:170-176`) invokes `await audiovm.run_service_for_stdio(...)`.
  5. `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:1912-1935`) sets `stdout=subprocess.PIPE`, `stderr=subprocess.PIPE`, runs `/usr/bin/qrexec-client -d <audiovm> <user>:QUBESRPC qubes.AudioInput{Enable,Disable}+<vm> dom0` (`qubes/vm/qubesvm.py:1902-1910`; `qubes-core-qrexec/daemon/qrexec-client.c:414-423` -> `handshake_and_go`), and awaits `p.communicate(input=b"")` with no byte cap and no timeout.

- **Attacker control, vulnerable code, and failure mode**:
  The attacker controls `sys-audio`'s QubesDB `/features-request/*` keys and `/usr/local/etc/qubes-rpc/qubes.AudioInputEnable` (or `/etc/qubes-rpc/...` as root inside `sys-audio`), as well as the stdout, stderr, and lifetime of that RPC handler.

  Vulnerable code (`qubes-gui-daemon/qubesguidaemon/mic.py:135-148`, mirrored identically at `mic.py:170-183` for `qubes.AudioInputDisable`):
  ```python
        if audiovm.features.check_with_netvm(
            "supported-rpc.qubes.AudioInputEnable", False
        ):
            try:
                await audiovm.run_service_for_stdio(
                    f"qubes.AudioInputEnable+{vm.name}"
                )
            except subprocess.CalledProcessError:
                # pylint: disable=raise-missing-from
                raise qubes.exc.QubesVMError(
                    vm,
                    f"Failed to attach audio input from {audiovm} to {vm}: "
                    "pulseaudio agent not running",
                )
  ```
  Although `mic.py` completely discards the `(stdout, stderr)` return value, it neither passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL` (unlike `qubes/ext/audio.py:113-114` and `qubes/vm/dispvm.py:509-510`) nor wraps the call in `asyncio.wait_for(..., timeout=...)` (unlike `qubes/vm/dispvm.py:506-513`). A compromised `sys-audio` can opt itself into this dead legacy RPC branch (removed from `qubes-gui-agent-linux` in R4.3) and stream unbounded bytes to stdout/stderr, forcing dom0 `qubesd` to allocate unbounded memory inside `p.communicate()` until `qubesd` (or dom0) is OOM-killed — crashing management for all qubes — or block indefinitely to hang the dom0 attach/detach call and leak `qrexec-client` processes.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires an opt-in dedicated AudioVM (`sys-audio`); under the default Qubes OS 4.3 configuration (`audiovm = dom0`), guests cannot set features on `dom0` via `qubes.FeaturesRequest`, so this branch is unreachable by untrusted VMs when `audiovm == dom0`.
  - Unlike `LEAD Q43-D-0010-02`, this affects **even a completely offline, hardened `sys-audio` (`netvm = ''`)** because `sys-audio` advertises `supported-rpc.*` directly on itself and `dom0 -> sys-audio` `qrexec-client` calls do not consult VM-to-dom0 qrexec policy.
  - Assumes no external cgroup/systemd memory cap on `qubesd.service` prevents `qubesd` OOM from destabilizing dom0 (even with a per-service cap, OOM-killing `qubesd` breaks dom0 management for all qubes).

- **Decisive verification observation**:
  With a throwaway AudioVM whose `netvm` is empty (`''`), advertise `supported-rpc.qubes.AudioInputEnable=1` via `qubes.FeaturesRequest`, place a bounded test handler in the AudioVM that emits a measured payload (e.g. 64 MiB) to stdout or sleeps beyond a test deadline, invoke `qvm-device mic attach <client> dom0:mic`, and observe `qubesd` RSS growing by the streamed payload size (or the attach call remaining blocked with a live `qrexec-client` child in dom0) before the fix, versus zero `qubesd` RSS growth and immediate QubesDB fallback or bounded timeout after removing the dead RPC branch or passing `stdout=DEVNULL, stderr=DEVNULL` with a timeout.

- **Duplicate check**:
  **New.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (advisories, patches, and `work/`): neither `ADV:23` (`H03-04`) nor `LEFTOVER-XFAM-20261217` (which examined `check_with_netvm` only) identifies the `sys-audio -> dom0 qubesd` unbounded `run_service_for_stdio` OOM/hang DoS on lines 139 and 174.

- **Other tree (`r44`)**:
  **Affected identically.** `/srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/qubesguidaemon/mic.py:144-157` (`on_device_pre_attach_mic`) and `179-192` (`on_device_pre_detach_mic`) contain the exact same unguarded `await audiovm.run_service_for_stdio(...)` calls.

- **Cross-repo variant check**:
  - `qubesidx.py similar` on `r43:qubes-gui-daemon/qubesguidaemon/mic.py:MicDeviceExtension.on_device_pre_attach_mic`: top hit `MicDeviceExtension.on_device_pre_detach_mic` (`mic.py:153-185`, score 0.8965) — **same bug** at `mic.py:174-176`.
  - `qubesidx.py query --tree all 'run_service_for_stdio unbounded stdout stderr OOM hang no timeout'` returned `QubesVM.run_service_for_stdio` (`r43` `qubes/vm/qubesvm.py:1912-1941`, `r44` `2327-2356`), plus grep of all non-test `run_service_for_stdio` callers in `r43`:
    - `qubes-core-admin/qubes/ext/pci.py:506` (`qubes.DetachPciDevice`, no `DEVNULL`, no timeout, return value discarded — sibling variant triggered by a PCI-attached VM during detach);
    - `qubes-core-admin/qubes/storage/__init__.py:709` (`qubes.ResizeDisk`, no `stdout=DEVNULL`, no timeout — sibling variant during online resize);
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:744,786` (`qubes.USBAttach` / `qubes.USBDetach`, no `DEVNULL`, no timeout — sibling variant for guest/`sys-usb`);
    - `qubes-core-admin/qubes/vm/qubesvm.py:1745,1799` (`qubes.SuspendPre`/`SuspendPost`) and `qubes/vm/mix/net.py:395` (`qubes.WaitForNetworkUplink`) have `asyncio.wait_for` timeouts but still lack `stdout=subprocess.DEVNULL`;
    - `qubes-core-admin/qubes/ext/audio.py:109-115` (`qubes.SetAudioVM`) passes `DEVNULL` (no timeout), and `qubes-core-admin/qubes/vm/dispvm.py:506-513` (`wait_operational_preload`) passes both `DEVNULL` and `asyncio.wait_for`.

- **Confidence**: `high` — every step from `qubes.FeaturesRequest.policy` (`$anyvm dom0 allow`) through `SupportedFeaturesExtension.supported_rpc`, `mic.py:135-141,170-176`, `QubesVM.run_service_for_stdio`, and `qrexec-client` is directly verified in the `r43` and `r44` source trees.

---

## LEAD Q43-D-0010-02 | qubes-gui-daemon/qubesguidaemon/mic.py:135 | `check_with_netvm` lookup lets a networked AudioVM's NetVM hijack mic attach/detach into failing legacy RPCs

- **Trust boundary & call chain**: `NetVM (e.g. sys-firewall / sys-net) -> dom0 / AudioVM microphone control`
  1. A compromised VM anywhere in a non-dom0 AudioVM's `netvm` chain advertises `supported-rpc.qubes.AudioInputEnable=1` and `supported-rpc.qubes.AudioInputDisable=1` via `/features-request/*` + `qubes.FeaturesRequest` (`qubes-core-admin/qubes-rpc-policy/qubes.FeaturesRequest.policy:7`, `qubes/api/misc.py:35-69`, `qubes/ext/supported_features.py:76-106`).
  2. On mic attach (`admin.vm.device.mic.Attach` -> `qubes/devices.py:221` -> `mic.py:113`) or mic detach (`admin.vm.device.mic.Detach` -> `qubes/devices.py:353` -> `mic.py:153`), `mic.py:135-137` and `mic.py:170-172` evaluate `audiovm.features.check_with_netvm(...)`.
  3. `Features.check_with_netvm` (`qubes-core-admin/qubes/features.py:165-177,200-203`) traverses `audiovm.netvm` recursively and returns the NetVM's spoofed `"1"` feature.
  4. `mic.py` skips writing `/audio-input-config/{vm.name}` and instead calls `await audiovm.run_service_for_stdio(f"qubes.AudioInputEnable+{vm.name}")` / `qubes.AudioInputDisable+{vm.name}`.

- **Attacker control, vulnerable code, and failure mode**:
  The compromised NetVM controls its own `supported-rpc.*` features via `qubes.FeaturesRequest`.

  Vulnerable code (`qubes-gui-daemon/qubesguidaemon/mic.py:135-150` and `mic.py:170-185`):
  ```python
        if audiovm.features.check_with_netvm(
            "supported-rpc.qubes.AudioInputEnable", False
        ):
            try:
                await audiovm.run_service_for_stdio(
                    f"qubes.AudioInputEnable+{vm.name}"
                )
            except subprocess.CalledProcessError:
                # pylint: disable=raise-missing-from
                raise qubes.exc.QubesVMError(
                    vm,
                    f"Failed to attach audio input from {audiovm} to {vm}: "
                    "pulseaudio agent not running",
                )
        else:
            audiovm.untrusted_qdb.write(f"/audio-input-config/{vm.name}", "1")
  ```
  (Identical `check_with_netvm("supported-rpc.qubes.AudioInputDisable", False)` at `mic.py:170-185`.) Because `qubes.AudioInputEnable` and `qubes.AudioInputDisable` no longer exist in R4.3 (`qubes-gui-agent-linux` / `qubes-gui-daemon`), the RPC fails with `CalledProcessError`, causing `mic.py` to raise `QubesVMError`. In `DeviceCollection.detach` (`qubes/devices.py:352-357`), an exception in `device-pre-detach:mic` aborts the detach without writing `"0"` to `/audio-input-config/{vm.name}`, so an untrusted NetVM blocks the user from detaching an active microphone from any qube served by that AudioVM (leaving `pacat-simple-vchan` streaming microphone audio until shutdown).

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires both a non-default AudioVM (`audiovm != dom0`) AND that the AudioVM has a `netvm` assigned (official Salt `sys-audio` uses `netvm=''`, though manual forum setups that forget `qvm-prefs sys-audio netvm ''` leave the default NetVM attached).
  - Under default Qubes OS 4.3 (`audiovm = dom0`), `AdminVM` has no `netvm` attribute, so `check_with_netvm` checks only `dom0.features` and is not reachable from a NetVM.

- **Decisive verification observation**:
  Configure an AudioVM with a `netvm`, advertise `supported-rpc.qubes.AudioInputDisable=1` from the `netvm` via `qubes.FeaturesRequest`, confirm `audiovm.features.check_with_netvm("supported-rpc.qubes.AudioInputDisable", False)` returns `"1"` while `check_with_template` returns `False`, and verify that `qvm-device mic detach <client> dom0:mic` fails with `QubesVMError` leaving `/audio-input-config/<client>` equal to `"1"`.

- **Duplicate check**:
  **Already reported internally (not upstreamed).** Not in `/srv/lanes/qubeswave/history.tsv` and no advisory/PR submitted, but documented and live-confirmed in `/srv/lanes/qubeswave/ref/tracker/work/LEFTOVER-XFAM-20261217/SUMMARY.md` (and `FINDINGS-ENTRY-POINTS-20261217/SUMMARY.md`, rated `bug:low`, tracker note only).

- **Other tree (`r44`)**:
  **Affected identically.** `/srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/qubesguidaemon/mic.py:144-146` and `179-181`.

- **Cross-repo variant check**:
  - `qubesidx.py similar` on `on_device_pre_attach_mic` flagged `on_device_pre_detach_mic` (`mic.py:153-185`, score 0.8965) — both sites carry the same bug.
  - `qubesidx.py query --tree all 'check_with_netvm supported-rpc feature fallback'` plus full-tree grep of `check_with_netvm` across `r43` and `r44`: all other callers are legitimate network-feature lookups (`qubes/vm/mix/net.py:62,199,253` for `"ipv6"`, and `qubes/api/admin.py:1126` exposing `admin.vm.feature.CheckWithNetvm`). No other `supported-rpc.*` caller uses `check_with_netvm`.

- **Confidence**: `high` — directly confirmed in `mic.py:135,170` and `qubes/features.py:165-177,200-203` (and previously reproduced live in tracker note `LEFTOVER-XFAM-20261217`).

---

## LEAD Q43-D-0010-03 | qubes-gui-daemon/qubesguidaemon/mic.py:213 | Untrusted AudioVM QubesDB poisoning raises `QubesVMError` in `property-set:audiovm`, aborting `audiovm`/`default_audiovm` revocation and `app.save()`

- **Trust boundary & call chain**: `AudioVM (sys-audio) -> dom0 (qubesd)`
  1. Compromised `sys-audio` writes non-ASCII bytes (e.g., `b"\xff"`) or any value outside `("0", "1")` (e.g., `b"2"` or terminal escape sequences up to `QDB_MAX_DATA = 3072` bytes) to `/audio-input-config/<subject.name>` in its own QubesDB for one or more running qubes it serves.
  2. When the administrator revokes `sys-audio` by migrating a running qube (`qvm-prefs <vm> audiovm dom0` -> `admin.vm.property.Set` at `qubes-core-admin/qubes/api/admin.py:296-319` -> `QubesVM.audiovm.__set__` at `qubes/__init__.py:300`) or by switching global `default_audiovm` (`qubes-prefs default_audiovm dom0` -> `AUDIO.on_property_set_default_audiovm` at `qubes-core-admin/qubes/ext/audio.py:147-159`), `property-set:audiovm` fires `MicDeviceExtension.on_property_set` (`mic.py:196-233`).
  3. `on_property_set` reads `oldvalue.untrusted_qdb.read(f"/audio-input-config/{subject.name}")` (`mic.py:209-211`) and raises `qubes.exc.QubesVMError` on `UnicodeError` (`mic.py:216-222`) or on any ASCII string not in `("0", "1")` (`mic.py:228-233`).
  4. Additionally, when migrating to a halted `newvalue`, lines `201-205` log a warning without returning and fall through to `newvalue.untrusted_qdb.write(...)` (`mic.py:224`), where `newvalue.untrusted_qdb` is `None` (`qubes/vm/qubesvm.py:1089-1095`), raising `AttributeError` whenever `oldvalue` has `/audio-input-config/<subject.name>` set to `b"0"` or `b"1"`.

- **Attacker control, vulnerable code, and failure mode**:
  The compromised `oldvalue` AudioVM (`sys-audio`) has unrestricted write access to `/audio-input-config/*` in its own QubesDB.

  Vulnerable code (`qubes-gui-daemon/qubesguidaemon/mic.py:201-233`):
  ```python
        if not newvalue.is_running():
            subject.log.warning(
                f"Cannot attach mic to {subject}: "
                f"AudioVM '{newvalue}' is powered off."
            )
        if newvalue == oldvalue:
            return
        if oldvalue and oldvalue.is_running():
            mic_allowed = oldvalue.untrusted_qdb.read(
                f"/audio-input-config/{subject.name}"
            )
            if mic_allowed is None:
                return
            try:
                mic_allowed_value = mic_allowed.decode("ascii")
            except UnicodeError:
                # pylint: disable=raise-missing-from
                raise qubes.exc.QubesVMError(
                    subject,
                    f"Cannot decode ASCII value for "
                    f"'/audio-input-config/{subject.name}'",
                )
            if mic_allowed_value in ("0", "1"):
                newvalue.untrusted_qdb.write(
                    f"/audio-input-config/{subject.name}",
                    mic_allowed_value,
                )
            else:
                raise qubes.exc.QubesVMError(
                    subject,
                    f"Invalid value '{mic_allowed_value}' for "
                    f"'/audio-input-config/{subject.name}' from {oldvalue}",
                )
  ```
  Three failure modes occur in dom0 `qubesd`:
  1. **Revocation/migration abort**: In `AUDIO.on_property_set_default_audiovm` (`qubes/ext/audio.py:151-159`), raising `QubesVMError` on the first poisoned running VM aborts the `for vm in app.domains:` loop immediately, leaving all remaining running VMs with stale `audiovm-sys-audio` tags and `/qubes-audio-domain-xid` pointing to `sys-audio`, and prevents `self.app.save()` (`qubes/api/admin.py:319`) so `qubes.xml` is never updated (while in-memory `default_audiovm` was already mutated). On single-VM `qvm-prefs <vm> audiovm dom0`, extension handlers in `qubes/events.py:165-174` run in set order; if `MicDeviceExtension.on_property_set` runs before `AUDIO.on_property_set`, the `audiovm-sys-audio` tag and `/qubes-audio-domain-xid` are never updated either, and `self.app.save()` is skipped.
  2. **Halted `newvalue` crash (`AttributeError`)**: Because `mic.py:201-205` omits `return`, switching `audiovm` to any powered-off AudioVM while `oldvalue` has `"0"` or `"1"` crashes inside `property-set:audiovm` with `AttributeError: 'NoneType' object has no attribute 'write'` (`mic.py:224`), similarly aborting the loop and skipping `app.save()`.
  3. **Unsanitized error interpolation**: Line 231 interpolates raw untrusted ASCII bytes (`mic_allowed_value`, including control/ANSI escape sequences up to 3072 bytes) directly into the `QubesVMError` message returned to the dom0 caller.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires a non-default AudioVM (`sys-audio`) as `oldvalue`, and an administrator attempting to switch a running VM's `audiovm` or global `default_audiovm` away from `sys-audio` (for example to revoke a compromised `sys-audio` back to `dom0` or another AudioVM).
  - Under default Qubes OS 4.3 (`audiovm = dom0`), `oldvalue` is `dom0`, whose QubesDB is not writable by untrusted guests (though the missing `return` at line 205 can still trigger an `AttributeError` on a dom0 admin action switching a running qube with `/audio-input-config/<vm>` set from `dom0` to a halted `sys-audio`).

- **Decisive verification observation**:
  With a running client qube served by a throwaway AudioVM, write `b"\xff"` (or `b"invalid"`) to `/audio-input-config/<client>` inside the AudioVM's QubesDB, then run `qubes-prefs default_audiovm dom0` (or `qvm-prefs <client> audiovm dom0`); verify that `qubesd` raises `QubesVMError`, fails before `app.save()`, and aborts updating subsequent running qubes in `default_audiovm` migration. Separately, with `b"0"` in `oldvalue` and a halted `newvalue`, observe `AttributeError` at `mic.py:224`.

- **Duplicate check**:
  **Partially new / uncovered aspect of Advisory 23.** `/srv/lanes/qubeswave/history.tsv` (`ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic`, `H03-04`) only analyzed forging `b"1"` to gain mic access and did not document the `QubesVMError` revocation-abort DoS, control-character interpolation, or halted-`newvalue` `AttributeError`. However, the unsubmitted tracker patch `ref/tracker/patches/verified/userspace-c/h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch` replaces `oldvalue.untrusted_qdb.read()` with dom0-side tracking and adds the missing `return`, which would fix all three if upstreamed. Nothing is fixed upstream.

- **Other tree (`r44`)**:
  **Affected identically.** `/srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/qubesguidaemon/mic.py:210-242` is byte-for-byte identical.

- **Cross-repo variant check**:
  - `qubesidx.py similar` on `r43:qubes-gui-daemon/qubesguidaemon/mic.py:MicDeviceExtension.on_property_set`: checked top cross-file hit `QubesAdminAPI.vm_property_set` (`qubes/api/admin.py:296-301`, score 0.6305 — confirmed `setattr` followed by `self.app.save()` at `admin.py:318-319` with no rollback on handler failure).
  - `qubesidx.py query --tree all 'property-set audiovm untrusted_qdb write NoneType property-reset'` returned `AUDIO.on_property_set` (`qubes/ext/audio.py:120-141`), `AUDIO.set_qubesdb_audiovm` (`audio.py:36-54`), and `AUDIO.on_property_reset` (`audio.py:95-98`): `audio.py` properly guards `if vm.untrusted_qdb is None: return` (`audio.py:42`), handles `property-reset:audiovm` (`audio.py:95`), and never reads `oldvalue.untrusted_qdb` — confirming the defects are specific to `mic.py`.

- **Confidence**: `high` — every branch, exception path, missing `return`, and `default_audiovm` loop abort is directly verified in `mic.py:201-233`, `qubes/ext/audio.py:147-159`, `qubes/api/admin.py:309-319`, and `qubes/events.py:159-175`.

---

## LEAD Q43-D-0010-04 | qubes-gui-daemon/qubesguidaemon/mic.py:106 | Untrusted AudioVM QubesDB trusted for mic attachment state, migration into dom0 QubesDB, and stale dom0 QDB retention across `audiovm` unset/reset

- **Trust boundary & call chain**: `AudioVM (sys-audio) -> dom0` (and cross-qube microphone confidentiality break across `audiovm` transitions)
  1. `on_device_list_attached_mic` (`mic.py:93-111`, called from `DeviceCollection.get_attached_devices` at `qubes/devices.py:390`, `admin.vm.device.mic.Attached` at `qubes/api/admin.py:1509`, and `DeviceCollection.attach`/`detach` at `qubes/devices.py:214,327`) reads `/audio-input-config/{vm.name}` directly from `audiovm.untrusted_qdb` (`mic.py:106-109`).
  2. `on_property_set` (`mic.py:196-233`, triggered by `property-set:audiovm` via `qvm-prefs <vm> audiovm dom0` or `qubes-prefs default_audiovm dom0`) reads `/audio-input-config/{subject.name}` from `oldvalue.untrusted_qdb` (`mic.py:209-211`) and copies `"1"` straight into `newvalue.untrusted_qdb` (`mic.py:224-227`, i.e., `dom0`'s own QubesDB when `newvalue` is `dom0`), bypassing user confirmation and `devices_denied` (`qubes/ext/admin.py:205-235`).
  3. Furthermore, `on_property_set` returns early when `not newvalue` (`mic.py:199`) without clearing `oldvalue.untrusted_qdb`, never clears `oldvalue.untrusted_qdb` when copying to `newvalue` (`mic.py:224`), and `MicDeviceExtension` registers no handler for `property-reset:audiovm` (`mic.py:196`, whereas `qubes/ext/audio.py:95` and `qvm_start_daemon.py:1037` handle `property-reset:audiovm`).

- **Attacker control, vulnerable code, and failure mode**:
  In a `sys-audio` setup, a compromised `sys-audio` controls `/audio-input-config/*` in its own QubesDB.

  Vulnerable code (`qubes-gui-daemon/qubesguidaemon/mic.py:106-111` and `mic.py:196-227`):
  ```python
        untrusted_audio_input = audiovm.untrusted_qdb.read(
            f"/audio-input-config/{vm.name}"
        )
        if untrusted_audio_input == b"1":
            # (device, options)
            yield self.get_device(vm.app), {}
  ```
  ```python
    @qubes.ext.handler("property-set:audiovm")
    def on_property_set(self, subject, event, name, newvalue, oldvalue=None):
        # pylint: disable=too-many-arguments
        if not subject.is_running() or not newvalue:
            return
        ...
        if oldvalue and oldvalue.is_running():
            mic_allowed = oldvalue.untrusted_qdb.read(
                f"/audio-input-config/{subject.name}"
            )
            ...
            if mic_allowed_value in ("0", "1"):
                newvalue.untrusted_qdb.write(
                    f"/audio-input-config/{subject.name}",
                    mic_allowed_value,
                )
  ```
  - **Untrusted state spoofing & migration**: A compromised `sys-audio` can write `b"0"` to hide an active attachment from dom0 (`qvm-device mic list` / Devices widget) and cause `qvm-device mic detach` to fail with `DeviceNotAssigned`, or write `b"1"` to block attach (`DeviceAlreadyAttached`) and cause dom0 to copy `"1"` into `dom0`'s own QubesDB when `subject.audiovm` is switched to `dom0`, granting `subject` unauthorized dom0 microphone capture (even if `subject.devices_denied` bans `m******`).
  - **Stale dom0 QubesDB retention across `audiovm` unset/reset (also affects default `audiovm = dom0`)**: Even without a compromised `sys-audio`, if a running qube had the mic attached under `dom0` (`/audio-input-config/<vm> = "1"` in dom0 QubesDB) and the user either (a) disables audio (`qvm-prefs <vm> audiovm ''`) and later re-enables audio (`qvm-prefs <vm> audiovm dom0` or `qvm-prefs -D <vm> audiovm`), or (b) moves `<vm>` to `sys-audio`, explicitly detaches the mic there, and later runs `qvm-prefs -D <vm> audiovm` (`property-reset:audiovm`), `dom0`'s stale `/audio-input-config/<vm> = "1"` is never cleared. When `qvm-start-daemon` restarts `pacat-simple-vchan` (`pacat-simple-vchan.c:1015-1019`), it reads `"1"` and silently re-enables live microphone capture for `<vm>`.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - The untrusted-QubesDB spoofing/migration path requires a non-default `sys-audio` AudioVM (which already owns audio while assigned) plus an admin switching a running qube's `audiovm` to `dom0` (with a microphone available in `dom0`).
  - The stale dom0 QubesDB retention path on `audiovm=''` followed by restoring `audiovm=dom0` applies on a default `audiovm = dom0` installation, though it requires admin `qvm-prefs` actions on a running qube that previously had the microphone attached.

- **Decisive verification observation**:
  (1) In a `sys-audio` setup with no dom0 mic attach authorized, write `b"1"` to `/audio-input-config/<client>` in `sys-audio` QubesDB, observe `qvm-device mic list` falsely reporting `<client>` attached, then run `qvm-prefs <client> audiovm dom0` and observe `qubesdb-read -d dom0 /audio-input-config/<client>` becoming `"1"`. (2) On default `audiovm = dom0`, attach mic to `<client>`, run `qvm-prefs <client> audiovm ''` then `qvm-prefs -D <client> audiovm`, and observe `dom0` QubesDB still holding `"1"` and the freshly spawned `pacat-simple-vchan` immediately enabling `rec_allowed = 1`.

- **Duplicate check**:
  **Already reported in tracker (not upstreamed).** Recorded in `/srv/lanes/qubeswave/history.tsv` as `ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic` (`H03-04`, rated outside the QSB bar / low-medium) with unsubmitted patches `ref/tracker/patches/verified/userspace-c/h03-qubes-gui-daemon-frame-extents-mapnotify-mic-{main,r43}.patch` (which also fix `property-reset:audiovm` and dom0 QDB cleanup). Not yet submitted or fixed upstream.

- **Other tree (`r44`)**:
  **Affected identically.** `/srv/lanes/qubeswave/trees/r44/qubes-gui-daemon/qubesguidaemon/mic.py:115-120` (`on_device_list_attached_mic`) and `205-242` (`on_property_set`). Note that `r44`'s new `on_audio_input_request` (`r44/mic.py:275`) also reads `/audio-input-config/{target.name}` from `vm.untrusted_qdb`, though for `audio-input-blocked` notification suppression only.

- **Cross-repo variant check**:
  - `qubesidx.py similar` on `on_device_list_attached_mic` and `on_property_set` returned only sibling handlers within `mic.py` and `qubes/api/admin.py`.
  - `qubesidx.py query --tree all 'property-set audiovm untrusted_qdb write NoneType property-reset'` confirmed `qubes-core-admin/qubes/ext/audio.py:95-98` handles `property-reset:audiovm` properly (`on_property_reset`), whereas `mic.py` omits it; `qubes/ext/block.py` and `qubesusbproxy/core3ext.py` track attachment state via dom0-side cache / libvirt XML rather than copying `oldvalue.untrusted_qdb` into `dom0`.

- **Confidence**: `high` — directly verified across `mic.py:93-111,196-233`, `qubes/ext/audio.py:95-141`, `qubes/vm/adminvm.py:285-291`, `qvm_start_daemon.py:1037-1041`, and `pacat-simple-vchan.c:1015-1019` (and part 1 was previously unit-tested in tracker Advisory 23).
