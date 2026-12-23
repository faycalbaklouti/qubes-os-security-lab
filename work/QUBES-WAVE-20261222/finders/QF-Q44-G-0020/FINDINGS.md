# Security Audit Findings — Chunk Q44-G-0020

Chunk: `Q44-G-0020` (`r44`, `qubes-gui-daemon/qubesguidaemon/mic.py:1-343`)

---

## LEAD Q44-G-0020-01 | qubes-gui-daemon/qubesguidaemon/mic.py:102 | Compromised non-dom0 AudioVM controls dom0 microphone attachment state via `untrusted_qdb`, escalates to `dom0` QubesDB on `audiovm` switch, and can disrupt `property-set:audiovm`

- **Trust boundary:** `AudioVM (sys-audio) -> dom0 (qubesd / dom0 QubesDB / pacat-simple-vchan)`.
- **Exact call chain:**
  1. Device status / attach / detach gating: Admin API `admin.vm.device.mic.Attached` / `Attach` / `Detach` (`qubes-core-admin/qubes/api/admin.py:1986,2146,2176`) -> `DeviceCollection.get_attached_devices()` (`qubes-core-admin/qubes/devices.py:421`) -> event `device-list-attached:mic` -> `MicDeviceExtension.on_device_list_attached_mic()` (`qubes-gui-daemon/qubesguidaemon/mic.py:102-120`).
  2. AudioVM reassignment: Admin API `admin.vm.property.Set` (`+audiovm`, `qubes/api/admin.py:352-380`) or `admin.property.Set` (`+default_audiovm` -> `AUDIO.on_property_set_default_audiovm()`, `qubes/ext/audio.py:148-158`) -> `PropertyHolder.__set__()` (`qubes/__init__.py:267-275`) -> event `property-set:audiovm` -> `MicDeviceExtension.on_property_set()` (`qubes-gui-daemon/qubesguidaemon/mic.py:205-242`).
- **Attacker-controlled input and vulnerable code:**
  A compromised non-dom0 AudioVM (`sys-audio`) has full write access to its own QubesDB, including `/audio-input-config/<vm.name>`. `mic.py` treats `audiovm.untrusted_qdb` as authoritative in both `on_device_list_attached_mic` and `on_property_set`:

  ```python
  # qubes-gui-daemon/qubesguidaemon/mic.py:102-120
      @qubes.ext.handler("device-list-attached:mic")
      def on_device_list_attached_mic(self, vm, event, persistent=None):
          """List attached microphone to the VM"""
          # pylint: disable=unused-argument

          if persistent is True:
              return

          audiovm = getattr(vm, "audiovm", None)

          if audiovm is None or not audiovm.is_running():
              return

          untrusted_audio_input = audiovm.untrusted_qdb.read(
              f"/audio-input-config/{vm.name}"
          )
          if untrusted_audio_input == b"1":
              # (device, options)
              yield self.get_device(vm.app), {}
  ```

  ```python
  # qubes-gui-daemon/qubesguidaemon/mic.py:205-242
      @qubes.ext.handler("property-set:audiovm")
      def on_property_set(self, subject, event, name, newvalue, oldvalue=None):
          # pylint: disable=too-many-arguments
          if not subject.is_running() or not newvalue:
              return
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

- **What goes wrong:**
  1. **UI spoofing & attach/detach interference (`mic.py:115-120`):** A compromised `sys-audio` can write `"1"` or `"0"` to `/audio-input-config/<vm>` in its own QubesDB to spoof dom0's `qvm-device mic ls` and Devices Widget state, or cause `DeviceCollection.attach()` / `detach()` (`qubes/devices.py:231,365`) to reject legitimate operations with `DeviceAlreadyAttached` / `DeviceNotAssigned`.
  2. **Unauthorized mic injection into `dom0` (or another AudioVM) (`mic.py:218-236`):** When an administrator reassigns a running qube's `audiovm` from a compromised `sys-audio` (`oldvalue`) to `dom0` (or a fresh `AudioVM`, `newvalue`), `on_property_set` copies the untrusted `b"1"` directly into `newvalue.untrusted_qdb` (`dom0` QubesDB when `newvalue` is `dom0`, watched by `pacat-simple-vchan` in `dom0`), granting microphone capture without user authorization and bypassing `devices_denied` (`qubes/ext/admin.py:242-265`).
  3. **Disrupting `property-set:audiovm` and `default_audiovm` (`mic.py:210-214, 224-242`):**
     - If `oldvalue` (`sys-audio`) writes non-ASCII bytes or any string other than `"0"`/`"1"` to `/audio-input-config/<subject.name>`, `on_property_set` raises `QubesVMError` *after* `PropertyHolder.__set__` (`qubes/__init__.py:267`) has already mutated the property in memory and *before* `self.app.save()` (`qubes/api/admin.py:380`), and aborts `AUDIO.on_property_set_default_audiovm`'s loop (`qubes/ext/audio.py:151-158`) mid-way, desyncing `qubesd` state from `qubes.xml` and preventing clean migration off the compromised `sys-audio`. The untrusted ASCII string is also interpolated unsanitized into the exception message (`mic.py:240`).
     - Lines `210-214` log a warning when `not newvalue.is_running()` but omit `return`, falling through to `newvalue.untrusted_qdb.write(...)` at line `233` where `newvalue.untrusted_qdb` is `None` (`AttributeError`), which a compromised `oldvalue` can trigger for any running client qube reassigned to a halted `newvalue` by populating `/audio-input-config/<subject.name>` with `"0"` or `"1"`.
- **Preconditions and unverified assumptions:**
  - Requires a non-default dedicated AudioVM (`sys-audio`), which is opt-in on Qubes OS 4.3/4.4 (default `audiovm` is `dom0`).
  - Escalating to `dom0` microphone capture additionally requires an administrator to switch a running qube's `audiovm` from `sys-audio` to `dom0` (or another AudioVM) and audio capture hardware present in the target `newvalue`.
- **Decisive observation for verification:**
  1. With `work.audiovm = sys-audio`, write `b"1"` to `sys-audio`'s `/audio-input-config/work` without calling `qvm-device mic attach`, then change `work.audiovm = dom0` while `work` is running and observe `dom0`'s `/audio-input-config/work` become `b"1"` (and `qvm-device mic ls` report `dom0:mic` attached to `work`).
  2. Write `b"invalid"` to `sys-audio`'s `/audio-input-config/work` (or write `b"0"` and set `work.audiovm` to a halted VM) and observe `QubesVMError` / `AttributeError` aborting `admin.vm.property.Set+audiovm` before `app.save()` while leaving `work.audiovm` mutated in memory.
- **Duplicate check:**
  - **Partially already tracked (not upstreamed):** The `untrusted_qdb` trust in `on_device_list_attached_mic` and the forged-`"1"` copy in `on_property_set` (plus missing `property-reset:audiovm`) are documented in `history.tsv` (`ADV:23-MEDIUM-gui-daemon-frame-extents-mapnotify-mic`, `H03-04`, unsent upstream) with an unsubmitted fix in `ref/tracker/patches/verified/userspace-c/h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch`.
  - **New details not documented in `ADV:23`:** The missing `return` causing `AttributeError` when `not newvalue.is_running()` (`mic.py:210-214,233`) and the `QubesVMError` mid-loop/pre-`app.save()` DoS against `property-set:audiovm` and `default_audiovm` (`mic.py:224-242`).
- **Presence in `r43`:** Yes — identical vulnerable code in `r43` (`qubes-gui-daemon/qubesguidaemon/mic.py:93-111` and `196-233`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/qubesguidaemon/mic.py:MicDeviceExtension.on_property_set` top hits checked: `qubes-core-admin/qubes/ext/audio.py:AUDIO.on_property_set` (120-141, writes trusted `audiovm.xid` only; clean), `AUDIO.on_property_set_default_audiovm` (147-158, propagates `property-set:audiovm` in a loop that is aborted by `mic.py`'s unhandled `QubesVMError`/`AttributeError`).
  - `qubesidx.py query --tree r44 "untrusted_qdb read property-set copy state between VMs"` top hits checked: `AdminVM.untrusted_qdb`, `QubesVM.untrusted_qdb`, `QubesAdminAPI.vm_property_set`, `R3Compatibility.on_domain_qdb_create`, `QubesVM.create_qdb_entries` — none copy untrusted QubesDB values from one VM into another VM's QubesDB.
- **Confidence:** `high` — directly visible in source and previously unit-verified (`ADV:23`) for the core QubesDB copy; the missing `return` and exception ordering follow deterministically from `mic.py:210-242` and `qubes/__init__.py:267-275`.

---

## LEAD Q44-G-0020-02 | qubes-gui-daemon/qubesguidaemon/mic.py:144 | `check_with_netvm` lets a networked AudioVM's NetVM block microphone detach/attach, and unguarded `run_service_for_stdio` lets a compromised AudioVM OOM or hang `qubesd`

- **Trust boundary:**
  - Sub-issue A (`check_with_netvm`): `NetVM (sys-net / sys-firewall) -> AudioVM / dom0 (mic attach & detach revocation)`.
  - Sub-issue B (unguarded `run_service_for_stdio`): `AudioVM (sys-audio) -> dom0 (qubesd availability / memory exhaustion)`.
- **Exact call chain:**
  1. Attacker feature advertisement: Compromised NetVM (Sub-issue A) or compromised AudioVM (Sub-issue B) invokes `qrexec-client-vm dom0 qubes.FeaturesRequest` (permitted for `@anyvm` by `qubes-core-admin/qubes-rpc-policy/90-default.policy:25`) -> `qubes/api/misc.py:37` -> `SupportedFeaturesExtension.supported_rpc()` (`qubes-core-admin/qubes/ext/supported_features.py:76-107`, which has *no* template-based VM restriction) -> sets `vm.features["supported-rpc.qubes.AudioInputEnable"] = True` and/or `vm.features["supported-rpc.qubes.AudioInputDisable"] = True`.
  2. Trigger in `mic.py`:
     - Detach: `admin.vm.device.mic.Detach` -> `DeviceCollection.detach()` (`qubes/devices.py:384`) -> `MicDeviceExtension.on_device_pre_detach_mic()` (`mic.py:162-194`).
     - Attach: `admin.vm.device.mic.Attach` (or `on_domain_start` -> `attach_and_notify`, `mic.py:303`) -> `MicDeviceExtension.on_device_pre_attach_mic()` (`mic.py:122-159`).
  3. Feature traversal: `audiovm.features.check_with_netvm(...)` (`qubes/features.py:169-176, 202-205`) walks `audiovm` -> `audiovm.netvm` -> `audiovm.netvm.netvm` ... until a domain defines the key.
  4. Service execution: `await audiovm.run_service_for_stdio(...)` (`qubes/vm/qubesvm.py:2327-2356`) sets `stdout=subprocess.PIPE, stderr=subprocess.PIPE` and awaits `p.communicate(input=b"")` with no size limit and no timeout.
- **Attacker-controlled input and vulnerable code:**

  ```python
  # qubes-gui-daemon/qubesguidaemon/mic.py:144-159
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

  ```python
  # qubes-gui-daemon/qubesguidaemon/mic.py:179-194
          if audiovm.features.check_with_netvm(
              "supported-rpc.qubes.AudioInputDisable", False
          ):
              try:
                  await audiovm.run_service_for_stdio(
                      f"qubes.AudioInputDisable+{vm.name}"
                  )
              except subprocess.CalledProcessError:
                  # pylint: disable=raise-missing-from
                  raise qubes.exc.QubesVMError(
                      vm,
                      f"Failed to detach audio input from {audiovm} to {vm}: "
                      "pulseaudio agent not running",
                  )
          else:
              audiovm.untrusted_qdb.write(f"/audio-input-config/{vm.name}", "0")
  ```

- **What goes wrong:**
  1. **Sub-issue A (`check_with_netvm` hijack):** `qubes.AudioInputEnable` and `qubes.AudioInputDisable` were removed in Qubes R4.3 (QubesDB `/audio-input-config/<vm>` replaced them), so an R4.3/R4.4 `sys-audio` never sets those `supported-rpc.*` features on itself. Because `mic.py:144,179` mistakenly uses `check_with_netvm` instead of checking `audiovm` directly (or `check_with_template`), if `sys-audio` has a `netvm` (e.g., `sys-firewall` -> `sys-net`, the default when creating an AppVM if the user omits `qvm-prefs sys-audio netvm ''`), a compromised NetVM anywhere in that chain can advertise `supported-rpc.qubes.AudioInputDisable=1` via `qubes.FeaturesRequest`. Every subsequent `qvm-device mic detach` then attempts to run the non-existent `qubes.AudioInputDisable+<vm>` RPC inside `sys-audio`, fails with `CalledProcessError` -> `QubesVMError`, and **never writes `"0"` to `/audio-input-config/<vm>`**, keeping the microphone attached to the target client qube (and similarly breaking attach if `AudioInputEnable` is advertised).
  2. **Sub-issue B (unguarded `run_service_for_stdio` OOM/hang in `qubesd`):** Even when `sys-audio` is completely offline (`netvm=None`), a compromised `sys-audio` can advertise `supported-rpc.qubes.AudioInputEnable=1` or `AudioInputDisable=1` on itself via `qubes.FeaturesRequest` and install a rogue `/etc/qubes-rpc/qubes.AudioInputEnable` (or `Disable`) handler (or run one in a StandaloneVM / root-compromised AppVM). Because `mic.py:148,183` discards the return value yet leaves `stdout=subprocess.PIPE, stderr=subprocess.PIPE` (unlike `qubes/ext/audio.py:112-113`, which passes `DEVNULL`), `p.communicate()` inside `qubesd` (`qubesvm.py:2349`) buffers arbitrary gigabytes of stdout/stderr from `sys-audio` into root `qubesd` memory until dom0 OOM-kills `qubesd`, or blocks the attach/detach/startup coroutine indefinitely if the RPC handler never exits.
- **Preconditions and unverified assumptions:**
  - Default `dom0` AudioVM is NOT affected by Sub-issue A (`AdminVM` has no `netvm` attribute, so `check_with_netvm` checks only `dom0`) or Sub-issue B (`dom0` is already dom0).
  - Sub-issue A requires an opt-in non-dom0 `sys-audio` that has a non-empty `netvm` (official Salt sets `netvm=''`, but manual AppVM setups frequently inherit `default_netvm`).
  - Sub-issue B requires a compromised opt-in non-dom0 `sys-audio` (with root or write access to `/etc/qubes-rpc/` or `/usr/local/etc/qubes-rpc/`) and a mic attach/detach or auto-attach event.
- **Decisive observation for verification:**
  - Sub-issue A: With `sys-audio` having `netvm = sys-firewall`, have `sys-firewall` send `supported-rpc.qubes.AudioInputDisable=1` via `qubes.FeaturesRequest` while `dom0:mic` is attached to `work`; run `qvm-device mic detach work dom0:mic` and observe `QubesVMError` while `/audio-input-config/work` stays `b"1"`.
  - Sub-issue B: With `sys-audio` advertising `supported-rpc.qubes.AudioInputEnable=1` and a handler in `sys-audio` streaming continuous data to stdout (or sleeping), trigger `qvm-device mic attach work dom0:mic` and observe `qubesd` RSS growing linearly with streamed bytes (or the attach RPC hanging indefinitely).
- **Duplicate check:**
  - **Sub-issue A:** Previously recorded as a tracker-only note in `ref/tracker/work/LEFTOVER-XFAM-20261217/SUMMARY.md` (`ENTRY-VMDATA-ver note`, rated `bug:low`, not in `history.tsv`, not sent upstream).
  - **Sub-issue B:** **New** — not present in `history.tsv` or `ref/tracker/`.
- **Presence in `r43`:** Yes — identical vulnerable code in `r43` (`qubes-gui-daemon/qubesguidaemon/mic.py:135-150` and `170-185`).
- **Cross-repo variant check:**
  - Grep of all `check_with_netvm` calls in `r44`: only `qubes-core-admin/qubes/vm/mix/net.py:61,195,249` (legitimately checking `"ipv6"` on netvm chain) and `qubes/api/admin.py:1471` (`CheckWithNetvm` API). `mic.py:144,179` are the only callers misusing `check_with_netvm` for `supported-rpc.*`.
  - `qubesidx.py query --tree r44 "check_with_netvm supported-rpc run_service_for_stdio"` and grep of `run_service_for_stdio` across `r44` found sibling unguarded `run_service_for_stdio` calls without `DEVNULL`/size cap/timeout in `qubes-desktop-linux-common/qubesappmenusext/__init__.py:74,100` (`guivm.run_service_for_stdio`, using `check_with_template`, buffering unbounded stdout/stderr in `qubesd`) and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714` (`vm.run_service_for_stdio("qubes.USBAttach", ...)` where an untrusted target AppVM can stream unbounded stdout/stderr into `qubesd` during USB attach). By contrast, `qubes-core-admin/qubes/ext/audio.py:108-115` properly passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL`.
- **Confidence:** `high` — Sub-issue A was previously confirmed live in `LEFTOVER-XFAM-20261217`, and Sub-issue B follows directly from `qubes/vm/qubesvm.py:2340-2350` (`PIPE` + `communicate()`) and `qubes/ext/supported_features.py:76-107`.

---

## LEAD Q44-G-0020-03 | qubes-gui-daemon/qubesguidaemon/mic.py:250 | Unprivileged default AppVM can flood `dom0` `qubesdb-daemon` write queue and `qubesd` event loop via `/audio-input-request/` watch events (`r44`-only)

- **Trust boundary:** `guest (any default AppVM/DispVM with audio) -> dom0 (qubesdb-daemon for dom0 and single-threaded qubesd)`.
- **Exact call chain:**
  1. Extension startup: `Qubes.load()` (`qubes-core-admin/qubes/app.py:1499`) / `QubesVM.__init__()` (`qubesvm.py:1316`) -> `MicDeviceExtension.on_domain_init_load()` (`qubes-gui-daemon/qubesguidaemon/mic.py:244-248`) -> `vm.watch_qdb_path("/audio-input-request/")` on `dom0` (and every VM).
  2. Guest trigger: Any unprivileged AppVM sends repeated 4-byte `QUBES_PA_SOURCE_START_CMD` or `QUBES_PA_SOURCE_STOP_CMD` packets on audio record vchan port `4714` -> `dom0`'s `pacat-simple-vchan` `vchan_rec_callback()` (`qubes-gui-daemon/pulse/pacat-simple-vchan.c:454-485`) unconditionally calls `qdb_write(u->qdb, "/audio-input-request/<vm>", "1"|"0", 1)` on every command without checking whether `u->rec_requested` changed.
  3. Watch amplification: `dom0`'s `qubesdb-daemon` `handle_write()` (`qubes-core-qubesdb/daemon/db-cmds.c:429-448`) calls `qubesdb_fire_watches()` on every write -> `write_client_buffered()` (`db-cmds.c:332-380`) -> when `qubesd` lags, appends to `client->write_queue` with no cap (`qubes-core-qubesdb/daemon/buffer.c:61-81`).
  4. `qubesd` callback: `LocalVM._qdb_watch_reader()` (`qubes-core-admin/qubes/vm/__init__.py:650-669`) fires `domain-qdb-change:/audio-input-request/` -> `MicDeviceExtension.on_audio_input_request()` (`mic.py:250-283`).
- **Attacker-controlled input and vulnerable code:**

  ```python
  # qubes-gui-daemon/qubesguidaemon/mic.py:244-283
      @qubes.ext.handler("domain-init", "domain-load")
      def on_domain_init_load(self, vm, event):
          """Watch recording requests, in case this qube is an AudioVM"""
          # pylint: disable=unused-argument
          vm.watch_qdb_path("/audio-input-request/")

      @qubes.ext.handler("domain-qdb-change:/audio-input-request/")
      def on_audio_input_request(self, vm, event, path):
          # pylint: disable=unused-argument
          untrusted_name = path[len("/audio-input-request/") :]
          try:
              target = vm.app.domains[untrusted_name]
          except KeyError:
              return
          # the AudioVM can only report about qubes it serves
          if getattr(target, "audiovm", None) != vm:
              return
          qdb = vm.untrusted_qdb
          if qdb is None or qdb.read(path) != b"1":
              return
          if qdb.read(f"/audio-input-config/{target.name}") == b"1":
              # microphone is attached
              return
          now = time.monotonic()
          last = self.last_blocked_event.get(target.name)
          if last is not None and now - last < self.blocked_event_interval:
              return
          self.last_blocked_event[target.name] = now
          target.fire_event("audio-input-blocked")
  ```

- **What goes wrong:**
  Even when the microphone is *never* attached, any unprivileged AppVM on default Qubes OS 4.4 (`audiovm=dom0`) can stream 4-byte `QUBES_PA_SOURCE_START_CMD` (or `STOP_CMD`) commands over vchan port `4714`. Each 4-byte command causes `pacat-simple-vchan` to perform a `qdb_write` into `dom0`'s shared `qubesdb-daemon`, which fires a `QDB_RESP_WATCH` notification to `qubesd` on every single write. Because `on_audio_input_request` places its 10-second `blocked_event_interval` check (`mic.py:278-281`) *after* the linear `vm.app.domains[untrusted_name]` lookup (`qubes/app.py:819-822`) and *after* two synchronous blocking `qdb.read()` round-trips (`mic.py:273, 275`), every 4-byte guest command forces single-threaded `qubesd` to execute Python dispatch plus 1–2 synchronous IPC round-trips to `dom0`'s `qubesdb-daemon`. Because the C producer (`pacat-simple-vchan` -> `qubesdb-daemon`) outpaces single-threaded `qubesd`, `qubesdb-daemon` buffers queued `QDB_RESP_WATCH` packets into `client->write_queue` via `buffer_append()` (`buffer.c:61-81`) with no upper bound, risking dom0 CPU starvation (`qubesd` Admin API / lifecycle latency) and memory growth in `dom0`'s shared `qubesdb-daemon`. (Separately, watching `/audio-input-request/` on every non-AudioVM also lets any AppVM wake `qubesd`'s watch reader via writes to its own QubesDB, though that only hits the VM's per-VM `qubesdb-daemon` and returns at line 270.)
- **Preconditions and unverified assumptions:**
  - **Default Qubes OS 4.4 configuration** (`audiovm=dom0`, audio enabled on AppVM, microphone NOT attached, no user interaction).
  - Real-world throughput, `qubesd` responsiveness degradation, and `dom0` `qubesdb-daemon` `write_queue` RSS growth rate under sustained command flooding have not been measured on a live 4.4 system (source review only).
- **Decisive observation for verification:**
  On Qubes OS 4.4 (`audiovm=dom0`), from an unprivileged AppVM with no microphone attached, send a sustained stream of `QUBES_PA_SOURCE_START_CMD` commands on vchan port `4714` and measure (a) `qubesd` CPU usage and Admin API response latency (`qvm-ls` / `qvm-prefs`), and (b) `dom0`'s `qubesdb-daemon` RSS / `write_queue` growth.
- **Duplicate check:**
  - **Already noted in tracker (not in `history.tsv`, not upstreamed):** `ref/tracker/docs/audits/entry-points-2026-12-17.md:142` ("On 4.4, audio commands from a qube become qubesd work", source review only, `bug:low`). This audit additionally identifies the unbounded `client->write_queue` accumulation in `dom0`'s shared `qubesdb-daemon` (`daemon/buffer.c:61-81`) when `qubesd` cannot drain watch notifications as fast as `pacat-simple-vchan` generates them.
- **Presence in `r43`:** No — `on_domain_init_load` and `on_audio_input_request` were added in `r44` (`main` only) and are absent from `r43`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/qubesguidaemon/mic.py:MicDeviceExtension.on_audio_input_request` and `qubesidx.py query --tree r44 "watch_qdb_path domain-qdb-change rate limit flood"` checked `LocalVM.watch_qdb_path` / `_qdb_watch_reader` (`qubes/vm/__init__.py:636-669`) and the only other `watch_qdb_path` extensions in `r44`: `qubes-core-admin/qubes/ext/block.py:340` (`/qubes-block-devices`) and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:564` (`/qubes-usb-devices`). Both watch per-VM QubesDB instances (not `dom0` written by a guest-driven daemon) and neither is triggered by an unprivileged AppVM writing via `pacat-simple-vchan` into `dom0`'s `qubesdb-daemon`.
- **Confidence:** `medium` — the call chain and unbounded `buffer_append` are confirmed directly in source, while practical dom0 impact severity (CPU/latency vs `qubesdb-daemon` OOM) depends on live scheduling rates between `pacat-simple-vchan`, `qubesdb-daemon`, and `qubesd` (which is also throttled by `pacat-simple-vchan`'s synchronous `qdb_write` round-trip).

---

## LEAD Q44-G-0020-04 | qubes-gui-daemon/qubesguidaemon/mic.py:336 | `on_domain_shutdown` and `audiovm` revocation leave stale `/audio-input-config/<vm>=1` in `dom0` QubesDB, silently re-granting microphone access on `audiovm` re-enable/reset under default `dom0` audio

- **Trust boundary:** `guest (previously mic-attached AppVM) -> dom0 (microphone confidentiality boundary after VM shutdown or audiovm revocation)`.
- **Exact call chain:**
  1. Initial manual attach (default `audiovm=dom0`): `admin.vm.device.mic.Attach` -> `MicDeviceExtension.on_device_pre_attach_mic()` (`mic.py:159`) writes `dom0.untrusted_qdb.write("/audio-input-config/<vm>", "1")`.
  2. VM shutdown (or `audiovm` revocation):
     - Path A (shutdown): `QubesVM._domain_stopped_coro()` (`qubes-core-admin/qubes/vm/qubesvm.py:1971`) -> event `domain-shutdown` -> `MicDeviceExtension.on_domain_shutdown()` (`mic.py:336-343`). Emits `device-detach:mic` **without** writing `"0"` or removing `/audio-input-config/<vm>` in `dom0` QubesDB.
     - Path B (revoking audio while running): `qvm-prefs <vm> audiovm ''` -> `MicDeviceExtension.on_property_set()` (`mic.py:208`: `if not subject.is_running() or not newvalue: return`) returns immediately **without** clearing `/audio-input-config/<vm>` in `oldvalue` (`dom0`) QubesDB.
  3. Re-enabling audio later without attaching microphone:
     - After Path A, if `<vm>` has `audiovm` changed while halted (e.g., `audiovm=''` or `sys-audio`), starts (`on_domain_qdb_create` at `mic.py:287-291` only cleans the *current* `vm.audiovm`, leaving `dom0`'s `/audio-input-config/<vm>=1` intact), and later has `audiovm` set back to `dom0` (from `None`, where `mic.py:217` skips because `oldvalue` is `None`) or reset via `qvm-prefs -D <vm> audiovm` (which fires `property-reset:audiovm`, unhandled by `mic.py`).
     - After Path B, running `qvm-prefs <vm> audiovm dom0` (or `qvm-prefs -D <vm> audiovm`) skips `mic.py:217` because `oldvalue` is `None` (or skips `on_property_set` entirely on `property-reset:audiovm`), while `qubes/ext/audio.py:95-141` sets `/qubes-audio-domain-xid = 0` and `qvm-start-daemon` starts `pacat-simple-vchan` in `dom0`.
  4. `pacat-simple-vchan` (`pulse/pacat-simple-vchan.c:1020-1024`) reads `/audio-input-config/<vm> == "1"` from `dom0` QubesDB and immediately enables live microphone capture (`u->rec_allowed = 1`) for `<vm>` without user mic attach.
- **Attacker-controlled input and vulnerable code:**

  ```python
  # qubes-gui-daemon/qubesguidaemon/mic.py:205-218
      @qubes.ext.handler("property-set:audiovm")
      def on_property_set(self, subject, event, name, newvalue, oldvalue=None):
          # pylint: disable=too-many-arguments
          if not subject.is_running() or not newvalue:
              return
          ...
          if oldvalue and oldvalue.is_running():
  ```

  ```python
  # qubes-gui-daemon/qubesguidaemon/mic.py:285-291
      @qubes.ext.handler("domain-qdb-create")
      def on_domain_qdb_create(self, vm, event):
          if vm.audiovm and vm.audiovm.is_running():
              # Remove previous config, status and request entries on audiovm start
              vm.audiovm.untrusted_qdb.rm(f"/audio-input-config/{vm.name}")
              vm.audiovm.untrusted_qdb.rm(f"/audio-input/{vm.name}")
              vm.audiovm.untrusted_qdb.rm(f"/audio-input-request/{vm.name}")
  ```

  ```python
  # qubes-gui-daemon/qubesguidaemon/mic.py:336-343
      @qubes.ext.handler("domain-shutdown")
      async def on_domain_shutdown(self, vm, _event, **_kwargs):
          # pylint: disable=unused-argument
          mic = self.get_device(vm.app)
          if mic in vm.devices["mic"].get_attached_devices():
              asyncio.ensure_future(
                  vm.fire_event_async("device-detach:mic", port=mic.port)
              )
  ```

- **What goes wrong:**
  1. **Stale `/audio-input-config/<vm>=1` survives shutdown and `audiovm` revocation in default `dom0` audio:** `on_domain_shutdown` announces `device-detach:mic` (so GUI widgets believe the microphone was detached on shutdown), yet leaves `/audio-input-config/<vm> = "1"` in `dom0`'s QubesDB. Similarly, `on_property_set` returns early when `newvalue` is `None` (`audiovm=''`) without clearing `oldvalue`'s QubesDB, and `mic.py` does not handle `property-reset:audiovm` at all. If audio is later re-enabled on that qube (either directly after `audiovm=''` or after a shutdown + `audiovm` toggle/reset), the stale `"1"` in `dom0` QubesDB silently re-grants live microphone capture to the qube without a new microphone attach.
  2. **Halted VM falsely reported as mic-attached:** While `<vm>` is halted after shutting down with the mic attached, `on_device_list_attached_mic` (`mic.py:102-120`) does not check `vm.is_running()`, so `qvm-device mic ls` / `admin.vm.device.mic.Attached` still lists `dom0:mic` as attached to the halted qube despite `on_domain_shutdown` having emitted `device-detach:mic`.
  3. **Cooperating defect with `on_domain_qdb_create` (`rm` vs `write "0"`):** Even when `on_domain_qdb_create` (`mic.py:289`) runs `rm("/audio-input-config/<vm>")`, `pacat-simple-vchan.c:910-971` returns `-ENOENT` (`< 0`) on a missing key and ignores it (`if (new_rec_allowed >= 0)` is false), so `rm()` can never disable an already-running `pacat-simple-vchan` instance that previously observed `"1"`.
  4. **Missing client detach events on AudioVM shutdown:** If a non-dom0 `audiovm` shuts down, `on_domain_shutdown` only checks `vm`'s own attachments and never emits `device-detach:mic` for client qubes that had the mic attached via that `audiovm`.
- **Preconditions and unverified assumptions:**
  - Works under **default Qubes OS 4.3/4.4 (`audiovm=dom0`)** with no `sys-audio` required.
  - Requires that the user previously manually attached the microphone to the untrusted qube, then either shut down the qube without manually detaching first (and toggled/reset `audiovm` before/after restart) OR revoked audio (`audiovm=''`) without manually detaching the mic first and later re-enabled `audiovm=dom0` (or reset `audiovm`).
  - Under a simple shutdown + immediate restart with unchanged `audiovm=dom0`, `on_domain_qdb_create` (`qubesvm.py:1705`) runs before `domain-start` (`qubesvm.py:1723`), clearing the stale key before `qvm-start-daemon` launches the new `pacat-simple-vchan`.
- **Decisive observation for verification:**
  1. On default Qubes OS (`audiovm=dom0`), attach `dom0:mic` to running `work`, then shut down `work` without detaching: verify `qubesdb-read -d dom0 /audio-input-config/work` still returns `1` and `qvm-device mic ls` still shows `work` attached.
  2. Either (Path B) while `work` is running with mic attached, set `qvm-prefs work audiovm ''` and then `qvm-prefs work audiovm dom0` (or `qvm-prefs -D work audiovm`), OR (Path A) after shutting down `work` with mic attached, set `qvm-prefs work audiovm ''`, start `work`, and set `qvm-prefs work audiovm dom0`: observe `dom0`'s `/audio-input-config/work` remain `1` and `pacat-simple-vchan` grant live microphone recording to `work` without any `qvm-device mic attach`.
- **Duplicate check:**
  - **Partially new (not in `history.tsv`, not upstreamed):** `ADV:23` (`h03` patch) added `_forget_attached` to `on_domain_shutdown` and `on_property_set` and added `property-reset:audiovm` while fixing opt-in `sys-audio` state spoofing, but `ADV:23` never documented this **default `dom0`-audio** confidentiality bypass across `domain-shutdown` / `audiovm=''` + re-enable/reset, nor the `on_domain_qdb_create` `rm()` vs `pacat-simple-vchan` `-ENOENT` mismatch.
- **Presence in `r43`:** Yes — identical vulnerable code in `r43` (`qubes-gui-daemon/qubesguidaemon/mic.py:196-233`, `235-241`, `286-293`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-gui-daemon/qubesguidaemon/mic.py:MicDeviceExtension.on_domain_shutdown` and `qubesidx.py query --tree r44 "domain-shutdown device-detach without clearing QubesDB"` checked:
    - `qubes-core-admin/qubes/ext/block.py:BlockDeviceExtension.on_domain_shutdown` (641-658): calls `detach_and_notify` (which runs `on_device_pre_detached_block`) for exposed devices and `utils.detach_attached_devices_on_shutdown` for attached devices (clean; libvirt detaches frontend disks on domain stop).
    - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:USBDeviceExtension.on_domain_shutdown` (778-788): clears `devices_cache`, calls `device_list_change(self, {}, vm, None, USBDevice)` and `detach_attached_devices_on_shutdown` (clean; USBIP terminates on domain stop).
    - `mic.py` is unique in persisting attachment state in a separate long-lived daemon's QubesDB (`dom0`) while only emitting a notification event in `on_domain_shutdown`.
- **Confidence:** `high` — every step of both Path A and Path B is deterministically verified in `mic.py`, `qubes/ext/audio.py`, `qubes/__init__.py`, and `pulse/pacat-simple-vchan.c`.
