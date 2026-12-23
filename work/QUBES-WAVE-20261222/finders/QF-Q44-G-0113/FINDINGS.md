# Findings — Chunk Q44-G-0113

## LEAD Q44-G-0113-01 | qubes-core-admin/qubes/ext/utils.py:110 | Unbounded concurrent device confirmation prompt flood, resource exhaustion, and attach TOCTOU race from untrusted QubesDB toggles

- **Trust boundary & call chain**:
  - `USBVM (sys-usb) or block backend VM -> dom0 (qubesd) & GuiVM (qubes-device-agent)`
  - Call chain:
    1. Guest backend VM writes/removes keys under `/qubes-usb-devices/<port>/*` (or `/qubes-block-devices/<port>/*`) in its QubesDB.
    2. `dom0` `qubesd` QubesDB watcher `BaseVM._qdb_watch_reader` (`qubes-core-admin/qubes/vm/__init__.py:650-669`) fires `domain-qdb-change:/qubes-usb-devices` or `domain-qdb-change:/qubes-block-devices`.
    3. `USBDeviceExtension.on_qdb_change` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:601-609`) or `BlockDeviceExtension.on_qdb_change` (`qubes-core-admin/qubes/ext/block.py:356-365`) calls `qubes.ext.utils.device_list_change(self, current_devices, vm, path, DeviceClass)`.
    4. `device_list_change` (`qubes-core-admin/qubes/ext/utils.py:83-110`) matches `added` ports against running VMs' `auto-attach` / `ask-to-attach` / `required` assignments and unconditionally schedules `asyncio.ensure_future(resolve_conflicts_and_attach(ext, to_attach))` (`utils.py:110`).
    5. `resolve_conflicts_and_attach` (`utils.py:154-174`) calls `await confirm_device_attachment(device, frontends)` (on conflict) or `await ext.attach_and_notify(target, assignment)` (`core3ext.py:576-591`, `block.py:624-639`), which calls `await utils.confirm_device_attachment(...)` for `ask-to-attach` assignments.
    6. `_do_confirm_device_attachment` (`utils.py:221-263`) spawns `asyncio.create_task(call_socket_service(guivm, "device-agent.GUI", "dom0", params, SOCKET_PATH))` (`utils.py:250-252`) and polls indefinitely with `while not socked_call.done(): await asyncio.sleep(0.1)` (`utils.py:254-255`), connecting to `qubes-device-agent` (`DeviceAgent.handle_request` -> `AttachmentConfirmationWindow`, no concurrency limit or deduplication) or spawning a `qrexec-client` subprocess per call when `guivm != "dom0"`.

- **Attacker control, vulnerable code, and defect**:
  - A compromised `sys-usb` (or any running qube exposing a block/USB device that has an `ask-to-attach` assignment, or conflicting `auto-attach` assignments on 2+ running VMs) fully controls the creation, deletion, and contents of its QubesDB entries under `/qubes-usb-devices/` and `/qubes-block-devices/`.
  - Vulnerable code in `qubes-core-admin/qubes/ext/utils.py`:
    ```python
    # lines 109-110
        asyncio.ensure_future(resolve_conflicts_and_attach(ext, to_attach))
    ```
    ```python
    # lines 154-174
    async def resolve_conflicts_and_attach(ext, to_attach):
        for _, frontends in to_attach.items():
            if len(frontends) > 1:
                # unique
                device = tuple(frontends.values())[0].device
                target_name = await confirm_device_attachment(device, frontends)
                for front in frontends:
                    if front.name == target_name:
                        target = front
                        assignment = frontends[front]
                        # already asked
                        if assignment.mode.value == "ask-to-attach":
                            assignment.mode = device_protocol.AssignmentMode.AUTO
                        break
                else:
                    return
            else:
                target = tuple(frontends.keys())[0]
                assignment = frontends[target]

            await ext.attach_and_notify(target, assignment)
    ```
    ```python
    # lines 250-257
        socked_call = asyncio.create_task(
            call_socket_service(guivm, socket, "dom0", params, SOCKET_PATH)
        )

        while not socked_call.done():
            await asyncio.sleep(0.1)

        ask_response = await socked_call
    ```
  - What goes wrong:
    1. **Unbounded modal prompt & FD/task exhaustion (DoS)**: Each remove+add toggle of a matching port in QubesDB makes `compare_device_cache` place the port back into `added`, spawning a fresh `resolve_conflicts_and_attach` task without checking if an attachment or confirmation dialog for `(vm, port_id)` is already pending, without cancelling stale tasks when the port is removed, without any rate limit, and without any timeout on `socked_call`. Because `qubes-device-agent` (`DeviceAgent`, inheriting `SocketService`) accepts every Unix socket connection concurrently and opens a new modal GTK `AttachmentConfirmationWindow` per request without queuing or limiting, rapid QubesDB toggles flood dom0/GuiVM with hundreds of stacked confirmation windows, pin `qubesd` with thousands of 10 Hz `sleep(0.1)` polling tasks, and exhaust open file descriptors / X11 clients in dom0.
    2. **Lock bypass & attach TOCTOU race**: `USBDeviceExtension._auto_attach_devices` (`core3ext.py:528-558`) serializes startup auto-attach using `self.autoattach_locks[vm.uuid]`, but `device_list_change` -> `resolve_conflicts_and_attach` -> `attach_and_notify` never acquires `autoattach_locks` or a per-port lock. Rapidly toggling a port with an `auto-attach` assignment launches concurrent `on_device_attach_usb` calls, spawning overlapping `qubes.USBAttach` qrexec executions and temporary `50-usb-proxy-*.policy` rules. Furthermore, during an `ask-to-attach` or conflict prompt `await`, `resolve_conflicts_and_attach` neither cancels the prompt on device removal nor re-verifies that the port's `device_id` still matches the prompt the user saw before calling `ext.attach_and_notify` (which re-evaluates `assignment.device` from live QubesDB).
    3. *(Related functional bug in the same function)*: On conflict denial (`utils.py:169`), `else: return` aborts the entire `to_attach` loop instead of `continue`, silently dropping unrelated devices added in the same batch.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Default Qubes OS creates `sys-usb` and runs `qubes-device-agent` in dom0.
  - Triggering the modal prompt flood requires at least one running frontend VM with an `ask-to-attach` assignment matching a port/device on the compromised backend VM (e.g., `sys-usb`), OR two running frontend VMs with conflicting `auto-attach` assignments for the same port/device. Triggering the concurrent auto-attach race requires a single running frontend VM with an `auto-attach` assignment.
  - Note: Even with a single `ask-to-attach` assignment on a specific `port_id` (e.g., `sys-usb:1-1`), the backend VM can repeatedly delete and recreate `/qubes-usb-devices/1-1/desc` to satisfy `port_id in added` indefinitely.
  - Unverified assumption: Exact upper bound of simultaneous `Gtk.Window` instances before `qubes-device-agent` or Xorg drops connections has not been live-tested (source review only).

- **Decisive observation for verification**:
  - With a running frontend VM assigned `sys-usb:1-1` in `ask-to-attach` mode, toggle `/qubes-usb-devices/1-1/desc` (write, delete, write) N times (e.g., 50 times) inside `sys-usb`. Observe `qubesd` creating N concurrent `resolve_conflicts_and_attach` / `_do_confirm_device_attachment` asyncio tasks and `qubes-device-agent` opening N simultaneous `AttachmentConfirmationWindow` dialogs (with N open Unix sockets and 10*N timer wakeups/sec in `qubesd`) without deduplicating or cancelling previous prompts on removal. After a fix (per-port single-flight/cancel-on-remove + timeout), only 1 active confirmation prompt exists for `(sys-usb, 1-1)` and removing the port cancels the pending prompt.

- **Duplicate check (`history.tsv` & `ref/tracker/`)**:
  - Checked `history.tsv` and `ref/tracker/`: Prior findings on `utils.py` cover Pango markup injection in `device.description` (`qubes_device_agent.py:162`, `k4-fable.md:50`), Xfce override-redirect popup hiding single-target `default_target` prompts (`ADV:91`), `devices_denied` not applied to auto-attach (`QubesOS/qubes-issues#11323` / `RETRACTED-19`, intended), and `BlockDevice.parent_device` recursion triggered via `device-added:block` (`audit/phase1/core-admin.md:54`). No prior report covers the unbounded concurrent task / modal prompt flood, missing cancel-on-remove, missing timeout, or `autoattach_locks` bypass in `device_list_change` / `resolve_conflicts_and_attach` / `_do_confirm_device_attachment`. **New.**

- **`r43` status**:
  - Confirmed byte-identical (`cmp -s` equal) in `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/ext/utils.py`.

- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/utils.py:device_list_change` and `resolve_conflicts_and_attach` and `_do_confirm_device_attachment` and `qubesidx.py query "QubesDB device list change auto attach confirmation prompt unbounded asyncio task"`:
    - **Confirmed sibling copy**: `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py` (`device_list_change:36-102`, `resolve_conflicts_and_attach:105-125`, `_do_confirm_device_attachment:172-214`) is a near-identical legacy copy with the exact same unbounded `asyncio.ensure_future(resolve_conflicts_and_attach(...))`, missing lock/cancellation, `else: return`, and indefinite `while not socked_call.done(): await asyncio.sleep(0.1)` loop (active when `qubes.ext.utils` cannot be imported).
    - Also checked `qubes-core-admin/qubes/ext/block.py:356-365` and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:601-609` (both directly delegate to `qubes.ext.utils.device_list_change`).
    - Also checked `qubes-gui-daemon/qubesguidaemon/mic.py:293-309` (`MicDeviceExtension.attach_and_notify` calls `confirm_device_attachment` only on `domain-start`, not on guest QubesDB watch, so not guest-toggleable).

- **Confidence**: `high` — every step from guest QubesDB write to `on_qdb_change` -> `device_list_change` -> `asyncio.ensure_future(resolve_conflicts_and_attach)` -> `_do_confirm_device_attachment` -> `DeviceAgent.handle_request` is directly verified in source with zero synchronization, deduplication, cancellation, or timeout on the path.

---

## LEAD Q44-G-0113-02 | qubes-core-admin/qubes/ext/utils.py:49 | Any running qube can spoof `device-attach:usb` and `device-detach:usb` events on arbitrary victim VMs via untrusted QubesDB `/connected-to`

- **Trust boundary & call chain**:
  - `Any compromised AppVM/DispVM/TemplateVM (or sys-usb) -> dom0 (qubesd) & GuiVM/admin.Events listeners (qui-devices)`
  - Call chain:
    1. On initialization of EVERY VM, `USBDeviceExtension.on_domain_init_load` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:560-574`) calls `vm.watch_qdb_path("/qubes-usb-devices")`.
    2. Any running qube writes `/qubes-usb-devices/1-1/desc` and `/qubes-usb-devices/1-1/connected-to` set to any existing VM name (e.g., `vault`, `work`, or `dom0`) into its own QubesDB.
    3. `USBDeviceExtension.on_qdb_change` (`core3ext.py:601-609`) builds `current_devices = {dev.port_id: dev.attachment for dev in self.on_device_list_usb(vm, None)}`, where `USBDevice.attachment` (`core3ext.py:363-391`) trusts the guest's `/qubes-usb-devices/1-1/connected-to` key and resolves it directly to `app.domains[untrusted_connected_to]` with no check that dom0 ever attached that device to that victim VM.
    4. `on_qdb_change` calls `qubes.ext.utils.device_list_change(self, current_devices, vm, path, USBDevice)`.
    5. `compare_device_cache` (`utils.py:177-210`) puts `port_id -> victim_vm` into `attached` (or `detached` when the attacker changes/deletes `/connected-to`).
    6. `device_list_change` (`utils.py:49-58, 71-79`) fires `device-attach:usb` and `device-detach:usb` directly on `front_vm` (`victim_vm`), which `QubesMgmtEventsDispatcher.vm_handler` (`qubes/api/admin.py:70-87`) broadcasts to all `admin.Events` subscribers (including `qui-devices` in dom0/GuiVM and any management/GUI tools tracking attachments on `victim_vm`).

- **Attacker control, vulnerable code, and defect**:
  - Any running qube controls its own `/qubes-usb-devices/<port_id>/connected-to` QubesDB entry (because `/qubes-usb-devices` is watched on all VMs, not only `sys-usb`).
  - Vulnerable code in `qubes-core-admin/qubes/ext/utils.py`:
    ```python
    # lines 49-58
        # send events about devices detached/attached outside by themselves
        for port_id, front_vm in detached.items():
            device = device_class(
                Port(backend_domain=vm, port_id=port_id, devclass=devclass)
            )
            ext.ensure_detach(front_vm, device.port)
            asyncio.ensure_future(
                front_vm.fire_event_async(
                    f"device-detach:{devclass}", port=device.port
                )
            )
    ```
    ```python
    # lines 71-79
        for port_id, front_vm in attached.items():
            device = device_class(
                Port(backend_domain=vm, port_id=port_id, devclass=devclass)
            )
            # options are unknown, device already attached
            asyncio.ensure_future(
                front_vm.fire_event_async(
                    f"device-attach:{devclass}", device=device, options={}
                )
            )
    ```
  - What goes wrong:
    - Unlike `BlockDeviceExtension` (which derives `current_devices` attachment state from trusted libvirt XML in dom0 via `get_device_attachments`), `USBDeviceExtension` supplies `front_vm` from the untrusted backend VM's QubesDB `/connected-to`.
    - `device_list_change` blindly trusts `attached` and `detached` mappings and emits `front_vm.fire_event_async("device-attach:usb", ...)` and `front_vm.fire_event_async("device-detach:usb", ...)` on an attacker-chosen `front_vm` (including `dom0` or `vault`), even though dom0 never executed `qubes.USBAttach` or authorized any attachment between `attacker_vm` and `victim_vm`.
    - Consequences across trust boundaries:
      1. **Cross-qube UI/state spoofing in dom0/GuiVM**: Any unprivileged AppVM can make `qubesd` emit `device-attach:usb` and `device-detach:usb` events whose subject is `vault` or `dom0`, causing `qui-devices` and any `admin.Events` consumer to display forged device attachment/detachment states and notifications for victim qubes (and if a victim/GuiVM user clicks "detach" on the forged entry, `on_device_detach_usb` executes `qubes.USBDetach` in the attacker VM).
      2. **Event flood on arbitrary victim VMs**: An untrusted VM can toggle `/connected-to` rapidly across victim VM names to generate arbitrary `device-attach:usb`/`device-detach:usb` events on subjects it has no permission to interact with, bypassing isolation of per-VM event streams (`admin.Events` filtered on `dest=victim_vm`).
      3. *(Note on `ext.ensure_detach`)*: For `USBDeviceExtension`, `ensure_detach` is a no-op (`core3ext.py:593-600`). For `BlockDeviceExtension`, `front_vm` comes from dom0 libvirt XML, so `ensure_detach` is not attacker-spoofable for block devices. However, any future device extension using `utils.device_list_change` with QubesDB-derived `attachment` and a non-noop `ensure_detach` would immediately gain arbitrary cross-VM detach.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Default Qubes OS 4.3/4.4 with `qubes-usb-proxy-dom0` installed (standard default).
  - Attacker needs code execution in ANY running AppVM/DispVM/TemplateVM (not even `sys-usb`), and only needs to know or guess a target VM name (e.g., `dom0`, `vault`, `work`, `personal`, `sys-net`).
  - Unverified assumption: Whether `qui-devices` emits a desktop notification specifically on `device-attach:usb` / `device-detach:usb` (verified `device_widget.py` updates its tray menu and attachment set; notification behavior on `device-attach` was not inspected past line 520).

- **Decisive observation for verification**:
  - From an ordinary unprivileged AppVM (e.g., `untrusted`) with no USB passthrough or Admin API rights, write `/qubes-usb-devices/1-1/desc` and `/qubes-usb-devices/1-1/connected-to` = `vault` (or `dom0`) in `untrusted`'s QubesDB. Observe `admin.Events` in dom0 emitting `vault device-attach:usb` (with `untrusted:1-1`) and `qubesd` reporting `untrusted:1-1` in `vault`'s `device-list-attached:usb` (`qvm-usb` / `qui-devices`), and deleting `/connected-to` emitting `vault device-detach:usb` — all without dom0 ever attaching a device.

- **Duplicate check (`history.tsv` & `ref/tracker/`)**:
  - Searched `history.tsv` and `ref/tracker/` for `connected-to` and `device-attach` spoofing: zero matches. **New.**

- **`r43` status**:
  - Confirmed byte-identical in `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/ext/utils.py` (and `qubesusbproxy/core3ext.py` uses the same `/connected-to` mechanism).

- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py query "untrusted connected-to QubesDB spoof device-attach device-detach event"` and `qubesidx.py similar r44:qubes-core-admin/qubes/ext/utils.py:device_list_change`:
    - **Confirmed sibling**: `qubes-app-linux-usb-proxy/qubesusbproxy/utils.py:51-75` has the exact same untrusted `front_vm.fire_event_async(f"device-attach:{devclass}" / "device-detach:{devclass}")` logic.
    - **Root input source**: `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:363-391` (`USBDevice.attachment`) and `core3ext.py:601-609` (`on_qdb_change`) construct `current_devices` from untrusted `/connected-to`.
    - Checked `qubes-core-admin/qubes/ext/block.py:367-385`: `BlockDeviceExtension.get_device_attachments` reads from dom0 libvirt XML, so block devices are NOT vulnerable to `front_vm` spoofing.
    - Checked `qubes-gui-daemon/qubesguidaemon/mic.py:249-280`: `on_audio_input_request` explicitly verifies `getattr(target, "audiovm", None) != vm` before firing an event on `target` — demonstrating the exact authorization check missing in the USB/utils path.

- **Confidence**: `medium` — the cross-boundary event spoofing from any AppVM onto arbitrary victim VMs (`vault`/`dom0`) is 100% certain from the source; severity is bounded to UI/event spoofing and state confusion (not code execution), since `USBDeviceExtension.ensure_detach` is a no-op and actual USB passthrough still requires `allow_usb_service`.

---

## LEAD Q44-G-0113-03 | qubes-core-admin/qubes/ext/windows.py:27 | Compromised StandaloneVM or TemplateVM can abuse `qubes.FeaturesRequest`/`NotifyTools` to unilaterally enable full QEMU/audio/qrexec stubdom, leak dom0 timezone, alter clipboard mode, set `qrexec_timeout=6000`, and disable `maxmem` or abort `FeaturesRequest`

- **Trust boundary & call chain**:
  - `Compromised StandaloneVM or TemplateVM -> dom0 (qubesd) & stubdomain / AudioVM / child AppVMs & DispVMs`
  - Call chain:
    1. Default qrexec policy `qubes-core-admin/qubes-rpc-policy/90-default.policy:25,28` allows `@anyvm -> dom0` for both `qubes.FeaturesRequest` and `qubes.NotifyTools`.
    2. Inside any running StandaloneVM or TemplateVM (including a normal Linux or Whonix/anonymous StandaloneVM or TemplateVM), an attacker writes `/features-request/os = "Windows"` and `/features-request/qrexec = "1"` to the VM's own QubesDB (or `/qubes-tools/os` and `/qubes-tools/qrexec`) and invokes `qrexec-client-vm dom0 qubes.FeaturesRequest` (or `qubes.NotifyTools`).
    3. `QubesMiscAPI.qubes_features_request` (`qubes/api/misc.py:36-80`) or `qubes_notify_tools` (`misc.py:82-124`) reads those QubesDB keys and awaits `self.src.fire_event_async("features-request", untrusted_features=untrusted_features)`.
    4. `WindowsFeatures.qubes_features_request` (`qubes/ext/windows.py:27-64`) runs synchronously (before async `CoreFeatures.qubes_features_request` per `qubes/events.py:305-315`) because `getattr(vm, "template", None)` is `None` for both `StandaloneVM` and `TemplateVM`.

- **Attacker control, vulnerable code, and defect**:
  - Any compromised StandaloneVM or TemplateVM fully controls `untrusted_features["os"]` and `untrusted_features["qrexec"]`, and can invoke `qubes.FeaturesRequest` / `qubes.NotifyTools` at any time after boot, even when `vm.features["os"]` was already set to `"Linux"`.
  - Vulnerable code in `qubes-core-admin/qubes/ext/windows.py:27-64`:
    ```python
    @qubes.ext.handler("features-request")
    def qubes_features_request(self, vm, event, untrusted_features):
        """Handle features provided requested by Qubes Windows Tools"""
        # pylint: disable=unused-argument
        if getattr(vm, "template", None):
            vm.log.warning("Ignoring qubes.NotifyTools for template-based VM")
            return

        guest_os = None
        if "os" in untrusted_features:
            if untrusted_features["os"] in ["Windows", "Linux"]:
                guest_os = untrusted_features["os"]

        qrexec = None
        if "qrexec" in untrusted_features:
            if untrusted_features["qrexec"] == "1":
                # qrexec feature is set by CoreFeatures extension
                qrexec = True

        del untrusted_features

        if guest_os:
            vm.features["os"] = guest_os
        if guest_os == "Windows" and qrexec:
            vm.features["rpc-clipboard"] = True
            setattr(vm, "maxmem", 0)
            setattr(vm, "qrexec_timeout", 6000)
            if vm.features.check_with_template("stubdom-qrexec", None) is None:
                vm.features["stubdom-qrexec"] = True
            if vm.features.check_with_template("audio-model", None) is None:
                vm.features["audio-model"] = "ich6"
            if vm.features.check_with_template("timezone", None) is None:
                vm.features["timezone"] = "localtime"
            if (
                vm.features.check_with_template("no-monitor-layout", None)
                is None
            ):
                vm.features["no-monitor-layout"] = True
    ```
  - What goes wrong:
    1. **Unilateral expansion of guest -> stubdom -> AudioVM/dom0 attack surface (HVM StandaloneVM/TemplateVM)**: Setting `stubdom-qrexec=True` and `audio-model="ich6"` causes `templates/libvirt/xen.xml:221-229` on the next VM start to switch the HVM's device model from the minimal stubdomain to `qemu-stubdom-linux-full-kernel` / `qemu-stubdom-linux-full-rootfs`, which starts `qrexec-agent` inside stubdom, exposes emulated Intel HDA (`ich6`) audio hardware wired via PulseAudio + `module-vchan-sink` directly into `audiovm` (dom0 by default), and exposes a virtual xHCI USB controller (`nec-usb-xhci`) + `libusb` (`qubes-vmm-xen-stubdom-linux/rootfs/init:21-60`). A compromised HVM StandaloneVM (which by default has neither `audio-model` nor `stubdom-qrexec`) can self-enable all of these dom0/stubdom attack surfaces across a reboot without administrator approval.
    2. **Dom0 local timezone leak bypassing `anon-timezone`**: Setting `timezone="localtime"` causes `templates/libvirt/xen.xml:97-99` to configure `<clock offset="variable" adjustment="0" basis="localtime" />` on HVM boot, leaking dom0's local timezone offset directly through the emulated hardware RTC to the guest — even if the VM (e.g., an anonymous/Whonix HVM StandaloneVM) has `anon-timezone=1` (which only suppresses `/qubes-timezone` in QubesDB at `qubesvm.py:3318`, not the Xen RTC `basis="localtime"`).
    3. **Persistent cross-VM DoS / property tampering (`qrexec_timeout=6000`, `maxmem=0`, `rpc-clipboard=True`)**:
       - Note on execution order (`qubesvm.py:3335`): For a running VM where `vm.use_memory_hotplug` is `True` (default for PVH Linux VMs with dom0 kernel that ships `memory-hotplug-supported`, `qubesvm.py:2489-2492`), `setattr(vm, "maxmem", 0)` **succeeds while running** and lines 53–64 execute completely and are saved by `self.app.save()`. This permanently disables memory balancing (`maxmem=0`), forces `qrexec_timeout=6000` (100 minutes; inherited by all AppVMs/DispVMs based on a TemplateVM via `templatevm.py:171`, also stretching `DispVM.get_preload` timeout to `7200s` at `dispvm.py:1064` and `qrexec-daemon` startup hangs to `6000s` at `qubesvm.py:2623`), enables `rpc-clipboard=True` (causing `qvm-start-daemon` to pass `-Q` to `qubes-gui-daemon`, switching clipboard handling to qrexec and breaking image clipboard paste), and sets `stubdom-qrexec`, `audio-model`, `timezone`, and `no-monitor-layout`.
       - Conversely, for a running HVM or non-hotplug VM (`use_memory_hotplug == False`, e.g., HVM StandaloneVM with `maxmem != 0`), `setattr(vm, "maxmem", 0)` raises `QubesVMNotHaltedError` (`qubesvm.py:3335`) **after** lines 49 and 51 already mutated `vm.features["os"] = "Windows"` and `vm.features["rpc-clipboard"] = True` in memory (and note: on an HVM with `maxmem` already `0` — which is the default for HVMs without `meminfo-writer` per `qubesvm.py:2405` — `newvalue == oldvalue == 0`, so `on_property_pre_set_maxmem:3332` returns early without error and lines 53–64 ALL succeed!).
    4. **No one-shot / non-override guard**: Unlike `CoreFeatures.qubes_features_request` (`core_features.py:220-222`, comment: *"do not allow (Template)VM to override setting if already set some other way"*), `WindowsFeatures` unconditionally overwrites `vm.features["os"]`, `vm.features["rpc-clipboard"]`, `vm.maxmem`, and `vm.qrexec_timeout` even when the VM was already configured as `os=Linux` by initial install or dom0 admin.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Default Qubes OS policy (`90-default.policy:25,28`) allows `qubes.FeaturesRequest` and `qubes.NotifyTools` from `@anyvm` to `dom0`.
  - Attacker must have code execution inside a `StandaloneVM` (any user-created standalone qube, e.g., a developer/untrusted standalone VM or HVM) or a `TemplateVM`. AppVMs and DispVMs are blocked by the `getattr(vm, "template", None)` check at line 31.
  - Attack surface expansion via `audio-model=ich6` / `stubdom-qrexec=True` / `timezone=localtime` takes effect on next start of an HVM StandaloneVM (or HVM AppVMs inheriting from a TemplateVM); for HVMs without `meminfo-writer`, `vm.maxmem` is already `0` by default (`qubesvm.py:2405`), so line 52 succeeds without raising `QubesVMNotHaltedError`. For PVH StandaloneVMs/TemplateVMs using dom0's default kernel with `memory-hotplug-supported`, `use_memory_hotplug` is `True`, so line 52 also succeeds without error.
  - Note on `maxmem` check if `vm.maxmem != 0` and `use_memory_hotplug == False`: `setattr(vm, "maxmem", 0)` raises `QubesVMNotHaltedError`, stopping before lines 53–64 (leaving only `os="Windows"` and `rpc-clipboard=True` mutated in memory until next `app.save()`).

- **Decisive observation for verification**:
  - Inside a Linux HVM StandaloneVM (where `maxmem == 0` by default and `audio-model`/`stubdom-qrexec`/`timezone` are unset) or a default PVH Linux StandaloneVM/TemplateVM (where `use_memory_hotplug == True`), run `qvm-features-request os=Windows qrexec=1` (or write `/features-request/os` & `/features-request/qrexec` and call `qubes.FeaturesRequest`). Observe in dom0 (`qvm-features <vm>` and `qvm-prefs <vm>`) that `os=Windows`, `rpc-clipboard=1`, `maxmem=0`, `qrexec_timeout=6000`, `stubdom-qrexec=1`, `audio-model=ich6`, `timezone=localtime`, and `no-monitor-layout=1` are all persisted to `qubes.xml`, and on the next start of an HVM, libvirt XML contains `qemu-stubdom-linux-full-kernel`, `<sound model="ich6"/>`, and `<clock ... basis="localtime" />`.

- **Duplicate check (`history.tsv` & `ref/tracker/`)**:
  - Checked `history.tsv` and `ref/tracker/`: `QSB-066` covered XML injection in libvirt templates via features (values here are hardcoded constants). `QubesOS/qubes-core-admin#1023` limits feature count in `qubes.FeaturesRequest`. `ADV:40` covers Qubes Windows Tools inside Windows VMs. No prior advisory, issue, or PR covers untrusted StandaloneVM/TemplateVM abuse of `WindowsFeatures.qubes_features_request` to self-enable full stubdom/audio/qrexec, leak dom0 localtime, or tamper with `maxmem`/`qrexec_timeout`/`rpc-clipboard`. **New.**

- **`r43` status**:
  - Confirmed byte-identical in `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/ext/windows.py`.

- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/windows.py:WindowsFeatures.qubes_features_request` and `qubesidx.py query "features-request handler untrusted_features sets VM features properties stubdom audio maxmem"`:
    - Checked `qubes-core-admin/qubes/ext/core_features.py:31-235`: explicitly guards `qrexec`, `gui`, `gui-emulated` against overriding already-set features (`if feature in requested_features and feature not in vm.features:`), and guards `anon-timezone` to be one-way enable-only (`core_features.py:208-212`). `windows.py` lacks equivalent non-override guards.
    - Checked `qubes-core-admin/qubes/ext/supported_features.py:34-74,76-112`: only modifies `supported-feature.*` and `supported-rpc.*` prefixes (note: `supported_rpc` at line 76 does not even skip template-based VMs, which is outside this chunk).
    - Checked `qubes-core-admin/qubes/ext/services.py:224-260`: only modifies `supported-service.*`.

- **Confidence**: `high` — default policy, exact handler logic, `xen.xml` consumption of `audio-model`/`stubdom-qrexec`/`timezone`, and `qubesvm.py` `maxmem`/`qrexec_timeout` behavior are all directly verified in the `r44` and `r43` trees.

---

## LEAD Q44-G-0113-04 | qubes-core-admin/qubes/ext/windows.py:66 | Compromised TemplateVM can trigger silent cloning of its `private` volume into every newly created AppVM via `os=Windows` (persisting attacker data across future template changes and bypassing running-source volume checks)

- **Trust boundary & call chain**:
  - `Compromised TemplateVM -> newly created AppVMs (cross-template persistence) & dom0 storage`
  - Call chain:
    1. A compromised Linux TemplateVM writes `/features-request/os = "Windows"` (without needing `qrexec=1`, so `maxmem=0` is never triggered and no exception occurs) and calls default-allowed `qubes.FeaturesRequest` (or `qubes.NotifyTools`).
    2. `WindowsFeatures.qubes_features_request` (`qubes/ext/windows.py:48-49`) sets `template.features["os"] = "Windows"` and `QubesMiscAPI` saves `qubes.xml`.
    3. Later, when dom0 (or a management VM) creates a new AppVM based on that template (`QubesAdminAPI.vm_create` -> `vm.create_on_disk()`, `qubes/vm/qubesvm.py:2691`), `qubesd` fires `domain-create-on-disk`.
    4. `WindowsFeatures.on_domain_create_on_disk` (`qubes/ext/windows.py:66-84`) checks `template.features.check_with_template("os", None) != "Windows"` and `vm.volumes["private"].save_on_stop` (`True` for every `AppVM`, `qubes/vm/appvm.py:143`), and executes `await qubes.utils.coro_maybe(vm.volumes["private"].import_volume(template.volumes["private"]))`.

- **Attacker control, vulnerable code, and defect**:
  - A compromised TemplateVM controls both its own `features["os"]` (via `qubes.FeaturesRequest`) and the entire contents of its own `private` volume (`/rw`, `/home/user`).
  - Vulnerable code in `qubes-core-admin/qubes/ext/windows.py:66-84`:
    ```python
    @qubes.ext.handler("domain-create-on-disk")
    async def on_domain_create_on_disk(self, vm, _event, **kwargs):
        # pylint: disable=unused-argument
        if getattr(vm, "template", None) is None:
            # handle only template-based vms
            return

        template = vm.template
        if template.features.check_with_template("os", None) != "Windows":
            # ignore non-windows templates
            return

        if vm.volumes["private"].save_on_stop:
            # until windows tools get ability to prepare private.img on its own,
            # copy one from the template
            vm.log.info("Windows template - cloning private volume")
            await qubes.utils.coro_maybe(
                vm.volumes["private"].import_volume(template.volumes["private"])
            )
    ```
  - What goes wrong:
    1. **Silent backdooring of new AppVMs' persistent `private` volume (violating Linux template/AppVM storage model)**: Normally in Qubes OS, a Linux AppVM's `private` volume is created empty (formatted from `/etc/skel` on first boot); a template's `private` volume is never copied to AppVMs, and switching an AppVM to a fresh/trusted template is expected to remove template-side root compromises unless the AppVM already ran the compromised rootfs. By setting `os=Windows` in `qubes.FeaturesRequest`, a compromised TemplateVM causes dom0 itself to clone the template's `private` volume into every newly created AppVM *at creation time before the AppVM ever boots* — seeding `/rw/config/rc.local`, `/rw/bind-dirs`, `/home/user/.bashrc`, etc. into the AppVM's persistent `private` volume. Even if the user creates the AppVM and switches its template before starting it (or later replaces the compromised template with a clean one), the malicious `/rw` payload persists in the AppVM's `private` volume. (Note: if a compromised TemplateVM is booted by an AppVM, the compromised `root` volume already executes in the AppVM; this flaw additionally breaks the invariant that `private` is clean at creation time and causes cross-pool/file-pool creation DoS below.)
    2. **Bypass of `Storage.import_volume` running-volume safeguard (creation DoS / dirty volume copy)**: `on_domain_create_on_disk:83` calls `vm.volumes["private"].import_volume(template.volumes["private"])` directly on the `Volume` object instead of `vm.storage.import_volume(...)` (`qubes/storage/__init__.py:928-934`), bypassing the `if src_volume.is_running() and src_volume.snapshots_disabled:` check and `domain-import-volume` event. On `file` pool (`qubes/storage/file.py:391-397`), creating an AppVM while the template is running fails with `StoragePoolException("file pool cannot export running volumes")` and aborts VM creation (`admin.py:1738-1741`). On `lvm_thin` (`qubes/storage/lvm.py:591-597`), it snapshots `template.volumes["private"]._vid_current` live even while the template is actively writing to it (producing a crash-inconsistent filesystem in the new AppVM).

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Default Qubes OS configuration with default `qubes.FeaturesRequest` policy (`90-default.policy:25`).
  - Requires a compromised TemplateVM (note: a TemplateVM is already trusted for the `root` filesystem of AppVMs that boot from it; the additional cross-boundary impact is (a) dom0 silently copying the template's `private` volume into a new AppVM at creation time before it ever starts, (b) causing AppVM creation failures on `file` pool or dirty filesystem copies on `lvm_thin` while the template runs, and (c) chaining directly with `LEAD Q44-G-0113-03` because `windows.py` lets any Linux TemplateVM flip `os` to `Windows` at will).
  - Unverified assumption: On `reflink` pool, `src_volume.export()` behavior on a running volume was not checked line-by-line (verified `file.py:393` explicitly raises on running volume and `lvm.py:596` commits `_vid_current` directly).

- **Decisive observation for verification**:
  - In a Linux TemplateVM, place a marker file in `/rw/marker` (on `private`), run `qvm-features-request os=Windows` (with `qrexec=0` or omitted), then create a new AppVM from that template. Observe dom0 logging `"Windows template - cloning private volume"` and the new AppVM's `private` volume containing `/rw/marker` immediately after creation (or on a `file` pool while the template is running, `qvm-create` failing with `StoragePoolException`).

- **Duplicate check (`history.tsv` & `ref/tracker/`)**:
  - Searched `history.tsv` and `ref/tracker/` for `on_domain_create_on_disk`, `cloning private volume`, and `WindowsFeatures`: zero matches. **New.**

- **`r43` status**:
  - Confirmed byte-identical in `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/ext/windows.py`.

- **Cross-repo variant check (`qubesidx.py`)**:
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/windows.py:WindowsFeatures.on_domain_create_on_disk` and `qubesidx.py query "domain-create-on-disk import_volume clone private volume from template"`:
    - Checked `qubes-core-admin/qubes/storage/__init__.py:731-757` (`Storage.clone_volume` / `Storage.clone`), `qubes/vm/qubesvm.py:2764-2803` (`QubesVM.clone_disk_files`), and `qubes/api/admin.py:579-657` (`vm_volume_clone_from`/`to`): all are explicit admin clone operations, not triggered automatically from an untrusted guest-set feature. No other `domain-create-on-disk` handler copies template volumes based on guest-advertised features.

- **Confidence**: `medium` — the mechanism is 100% verified in source, but its standalone security impact is `medium` because a compromised TemplateVM is already trusted for the `root` volume of AppVMs that boot from it; the real threat-model delta is unexpected `private` volume seeding at creation time (surviving template reassignment before boot), unintended `file`/`lvm` creation errors/corruption, and the root cause being `windows.py:49` allowing a Linux TemplateVM to flip `os` to `Windows`.
