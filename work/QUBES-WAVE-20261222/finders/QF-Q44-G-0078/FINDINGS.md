# Security Findings — Chunk Q44-G-0078

## LEAD Q44-G-0078-01 | qubes-app-linux-usb-proxy/src/usb-import:120 | Unbounded and untimed `read` of untrusted USBVM handshake causes frontend/stubdom OOM and indefinite dom0 startup/auto-attach deadlock and policy leak

- **Trust boundary & call chain:**
  - `USBVM (sys-usb) -> AppVM / VaultVM / HVM Linux stubdom (<vm>-dm)` AND `USBVM (sys-usb) -> dom0 (qubesd)`.
  - Call chain (auto-attach on VM start):
    1. `qubes-core-admin/qubes/vm/qubesvm.py:1548` (`QubesVM.start` acquires `async with self.startup_lock:`)
    2. `qubes-core-admin/qubes/vm/qubesvm.py:1723` (`await self.fire_event_async("domain-start", start_guid=start_guid)`)
    3. `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:772` (`USBDeviceExtension.on_domain_start`) -> `core3ext.py:529` (`_auto_attach_devices` acquires `async with self.autoattach_locks[vm.uuid]:`) -> `core3ext.py:554` -> `core3ext.py:589` (`attach_and_notify`)
    4. `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:709-720` (`on_device_attach_usb` updates `self.devices_cache[backend][port_id] = vm`, enters `with allow_usb_service(device.port_id, name, device.backend_domain.name):` creating `/run/qubes/policy.d/50-usb-proxy-<port_id>-<uuid>.policy` at `core3ext.py:503-513`, and awaits `vm.run_service_for_stdio("qubes.USBAttach", user="root", ...)` with no timeout).
    5. Also reachable via manual `qvm-usb attach` (`admin.vm.device.usb.Attach` -> `on_device_attach_usb`), `domain-resumed` (`core3ext.py:786-789`), or `sys-usb` QubesDB announcement triggering `device_list_change` -> `resolve_conflicts_and_attach` (`qubesusbproxy/utils.py:114`).
    6. Inside the victim frontend VM (or `<vm>-dm` HVM Linux stubdomain when `stubdom-qrexec` is enabled, `qubes-vmm-xen-stubdom-linux/rootfs/gen:137-140`): `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBAttach:12-16` runs `qrexec-client-vm "$domain" "qubes.USB+$busid" /usr/lib/qubes/usb-import "$statefile" &` and `wait "$!"`.
    7. `qubes-app-linux-usb-proxy/src/usb-import:120` reads directly from `stdin` (fd 0), which is connected via qrexec vchan to `qubes.USB+$busid` executing inside the untrusted USBVM (`sys-usb`).

- **Attacker control, vulnerable code, and failure mechanism:**
  - A compromised `sys-usb` controls all bytes and timing sent on stdout of `qubes.USB+$busid` (stdin of `usb-import`).
  - Vulnerable code (`qubes-app-linux-usb-proxy/src/usb-import:119-126`):
    ```sh
    # negotiate parameters (field 'extra' reserved for future use)
    read untrusted_devid untrusted_speed untrusted_extra

    # check for unexpected EOF
    if [ -z "$untrusted_devid" ] && [ -z "$untrusted_speed" ]; then
        echo "No device info received, connection failed, check backend side for details" >&2
        exit 1
    fi
    ```
  - Two distinct cross-boundary failures occur on line 120:
    1. **Indefinite hang (`USBVM -> dom0` persistent DoS / lock & policy hold):** Unlike `wait_for_attached()` (`src/usb-import:84-96`), which explicitly enforces a 5-second timeout (`timeout=25`, `sleep 0.2`) so a non-responsive backend cannot wedge `qubes.USBAttach`, line 120 performs a blocking `read` with **no timeout**. If a compromised `sys-usb` accepts `qubes.USB+$busid` and leaves stdout open without sending `\n`, `usb-import` blocks indefinitely, `qubes.USBAttach` blocks indefinitely on `wait "$!"`, and dom0's `on_device_attach_usb` blocks indefinitely on `await vm.run_service_for_stdio(...)`. Consequently:
       - `allow_usb_service()`'s `finally: os.unlink(path)` (`core3ext.py:513`) never runs, leaving `/run/qubes/policy.d/50-usb-proxy-<port_id>-<uuid>.policy` active indefinitely in dom0.
       - When triggered by auto-attach on `domain-start`, dom0 holds both `vm.startup_lock` (`qubesvm.py:1548`) and `self.autoattach_locks[vm.uuid]` (`core3ext.py:529`) forever, stalling `qvm-start` / VM startup completion and permanently deadlocking further USB auto-attach for that VM (even from other healthy USB backends) until `sys-usb` or the target VM is forcibly killed or `qubesd` is restarted.
       - Note also that `sys-usb` can trigger auto-attach without user action if any running VM has an auto-attach rule for a device on `sys-usb`, by re-advertising that device in `sys-usb`'s `untrusted_qdb`.
    2. **Unbounded memory allocation (`USBVM -> AppVM / VaultVM / HVM stubdom` OOM DoS):** `read` has **no byte limit** and executes as `root` in the victim frontend VM or HVM Linux stubdomain (`busybox ash`, ~144 MiB total RAM hosting `qemu`). Streaming arbitrary bytes without `\n` causes `/bin/sh` (`dash`/`bash`/`busybox ash`) to buffer the line without bound until the Linux OOM killer triggers in the victim qube or kills `qemu`/`qrexec-agent` inside the stubdomain (crashing the HVM).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Default Qubes OS 4.3/4.4 installation with `sys-usb` compromised, and either (a) a user attaches any USB device from `sys-usb` to a target VM, or (b) a target VM has a USB auto-attach assignment from `sys-usb`.
  - Unverified assumption: Exact OOM killer victim selection in a live AppVM vs HVM stubdomain was not exercised live (source-only audit); the unbounded allocation in `dash`/`bash`/`busybox ash` `read` and the unbounded `await` chain in `qubesd` are confirmed directly from source.

- **Decisive verification observation:**
  - (a) Hang test: With a backend `qubes.USB` handler that sleeps without writing `\n`, observe `usb-import` stuck in `read`, `qvm-usb attach` / `qvm-start` (with auto-attach) hanging past 60s, `/run/qubes/policy.d/50-usb-proxy-*.policy` remaining on disk, and `vm.startup_lock` / `autoattach_locks[vm.uuid]` staying held in `qubesd` (versus failing cleanly within a bounded timeout after a fix).
  - (b) Memory test: With a backend `qubes.USB` handler streaming non-newline bytes (e.g. `yes A | tr -d '\n'`), observe `usb-import` RSS growing monotonically to hundreds of MiB / OOM in the frontend VM or stubdomain (versus capping line length to e.g. 128 bytes and rejecting oversized handshakes immediately after a fix).

- **Duplicate check:**
  - **New.** Not listed in `/srv/lanes/qubeswave/history.tsv` and not present in `/srv/lanes/qubeswave/ref/tracker/{advisories,docs,patches}` (prior `ADV:13-LOW` / `ADV:50-LOW` and `p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch` addressed only `wait_for_attached`/`wait_for_detached` `grep` error handling, `usb-export` `cleanup()`, and path/busid validation).

- **Other tree (`r43`) status:**
  - **Identical vulnerable code in `r43`** (`diff -u trees/r43/qubes-app-linux-usb-proxy/src/usb-import trees/r44/qubes-app-linux-usb-proxy/src/usb-import` is empty).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-app-linux-usb-proxy/src/usb-import:<script-main>` top hits checked: `qubes.USBAttach` (reads from dom0), `qubes.USBDetach` (reads from dom0), `usb-export` (reads local sysfs only), `core3ext.py:on_device_attach_usb` (lacks timeout on `run_service_for_stdio("qubes.USBAttach", ...)` — the dom0 half of this exact chain).
  - `qubesidx.py query "shell read untrusted stdin from qrexec without timeout or length limit"` and repo-wide grep of `qubes-rpc/*`: checked `qubes-core-admin/qubes-rpc/admin.vm.Console` (uses `qubesd-query`, no shell `read`), `qubes-core-agent-linux/qubes-rpc/qubes.{DetachPciDevice,Backup,Restore,ResizeDisk,SetDateTime}` (dom0-only callers), and `qubes-core-agent-linux/qubes-rpc/qubes.OpenURL:3` (`read -r url`, unprivileged `user` peer-qube RPC, not holding dom0 `startup_lock` or running in an HVM stubdom).

- **Confidence:** `high` — Direct, deterministic, race-free defect confirmed across the full `qubesvm.py` -> `core3ext.py` -> `qubes.USBAttach` -> `usb-import` call chain, with the script's own `untrusted_*` variable naming and 5-second `wait_for_attached` timeout confirming the untrusted-backend boundary.

---

## LEAD Q44-G-0078-02 | qubes-app-linux-usb-proxy/src/usb-export:150 | Stray backslash in `cleanup()` deletes `/qubes-usb-devices` instead of writing it, suppressing subsequent QubesDB detach notifications to dom0

- **Trust boundary & call chain:**
  - `guest (frontend VM) -> sys-usb -> dom0 (qubesd)`.
  - Call chain:
    1. Frontend VM is attached to a USB device exported by `sys-usb` via `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USB:12` -> `qubes-app-linux-usb-proxy/src/usb-export:157` (`trap "cleanup" EXIT TERM`) and `src/usb-export:164-168` (`while sleep 1` polling `$devpath/usbip_status`).
    2. When the frontend VM closes the USBIP connection (or detaches via `vhci_hcd/detach`), `usbip_status` leaves `SDEV_ST_USED` (`2`), `usb-export` exits the loop and runs `cleanup()` (`src/usb-export:150-156`).
    3. Dom0 watches the exact QubesDB key `/qubes-usb-devices` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:564`: `vm.watch_qdb_path("/qubes-usb-devices")`; `qubes-core-qubesdb/daemon/db-core.c:207-209` sets `cmp_len = strlen("/qubes-usb-devices") + 1` for paths not ending in `/`).

- **Attacker control, vulnerable code, and failure mechanism:**
  - A frontend VM holding USB devices controls when it disconnects its USBIP sockets (triggering `cleanup()` in `sys-usb`).
  - Vulnerable code (`qubes-app-linux-usb-proxy/src/usb-export:150-156`):
    ```bash
    cleanup() {
        qubesdb-rm \
            /qubes-usb-devices/${safe_busid}/connected-to \
            /qubes-usb-devices/${safe_busid}/x-pid \
            qubesdb-write /qubes-usb-devices ''
        exit
    }
    ```
  - Because line 153 ends with a stray line-continuation backslash `\`, bash passes all five tokens to a single `qubesdb-rm` invocation (`qubes-core-qubesdb/client/qubesdb-cmd.c:186-197`):
    1. `/qubes-usb-devices/${safe_busid}/connected-to` — removed (does not match dom0's exact watch on `/qubes-usb-devices`).
    2. `/qubes-usb-devices/${safe_busid}/x-pid` — removed (does not match dom0's exact watch on `/qubes-usb-devices`).
    3. `qubesdb-write` — fails `verify_path` (missing leading `/`).
    4. `/qubes-usb-devices` — **removes** the `/qubes-usb-devices` sentinel key itself (`qubes-core-qubesdb/daemon/db-cmds.c:481-499`) instead of writing it.
    5. `''` — fails `verify_path`.
  - On the first detach after a write, removing `/qubes-usb-devices` succeeds and incidentally fires dom0's watch once, while leaving `/qubes-usb-devices` deleted. On any subsequent detach before another attach or udev event recreates `/qubes-usb-devices` (for example, a frontend VM detaching a second attached USB device, or two VMs detaching devices in sequence), `qubesdb_remove(d->db, "/qubes-usb-devices")` returns `0` (`QDB_RESP_ERROR_NOENT`) at `qubes-core-qubesdb/daemon/db-cmds.c:481-487` and **skips `qubesdb_fire_watches()`**. Dom0's `USBDeviceExtension.on_qdb_change` (`core3ext.py:601`) never runs, leaving dom0's `devices_cache` and Qubes Devices GUI widget stale (reporting the detached device as still attached).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Default Qubes OS 4.3/4.4 with `sys-usb` exporting two USB devices (or any detach occurring while `/qubes-usb-devices` is absent after a prior `usb-export` exit).
  - Unverified assumptions: None — verified line-by-line against `qubesdb-cmd.c`, `db-cmds.c`, `db-core.c`, and `core3ext.py`.

- **Decisive verification observation:**
  - Attach two USB devices A and B from `sys-usb` to frontend VM(s); disconnect device A from the frontend side and observe `qubesdb-read /qubes-usb-devices` in `sys-usb` returning ENOENT (deleted) and `usb-export` stderr logging `Failed to remove qubesdb-write`; then disconnect device B from the frontend side and observe `domain-qdb-change:/qubes-usb-devices` / `device-detach:usb` failing to fire in dom0 until an unrelated event writes `/qubes-usb-devices` (versus firing immediately after removing the trailing `\` on line 153).

- **Duplicate check:**
  - **Already known in tracker (unfixed upstream).** Not yet reported/merged upstream in `QubesOS/qubes-app-linux-usb-proxy`; already patched in `/srv/lanes/qubeswave/ref/tracker/patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch` (commit 2/2) and `qubes-app-linux-usb-proxy-r43-v438.patch`.

- **Other tree (`r43`) status:**
  - **Identical vulnerable code in `r43`** (`src/usb-export` is byte-for-byte identical between `r43` and `r44`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-app-linux-usb-proxy/src/usb-export:cleanup` and `qubesidx.py query "qubesdb-rm qubesdb-write cleanup watch notification polling sleep race"` plus repo-wide `grep qubesdb-rm` checked `qubes-linux-utils/udev/udev-usb-remove:9-11`, `qubes-linux-utils/udev/udev-block-remove:7-9`, and `qubes-linux-utils/udev/udev-block-add-change:19-20`. All three udev scripts correctly separate `qubesdb-rm` and `qubesdb-write` onto distinct commands without a trailing backslash; no sibling variant found.

- **Confidence:** `high` — Unambiguous shell syntax bug directly confirmed against `qubesdb-rm` and `qubesdb-daemon` source code.

---

## LEAD Q44-G-0078-03 | qubes-app-linux-usb-proxy/src/usb-export:164 | Unsynchronized 1-second polling loop and unchecked `cleanup()` clobber a subsequent VM's QubesDB `connected-to` state on detach-reattach

- **Trust boundary & call chain:**
  - `guest (prior frontend VM) / detach-reattach transition -> sys-usb -> dom0 (qubesd)`.
  - Call chain:
    1. USB device `<busid>` is attached to VM1 (`untrusted`), leaving `usb-export` instance #1 (PID `P1`) looping in `while sleep 1` (`src/usb-export:164-168`).
    2. Dom0 detaches `<busid>` via `core3ext.py:751-756` (`backend.run_service_for_stdio("qubes.USBDetach", user="root", input=f"{attached.port_id}\n")`). `qubes-rpc/qubes.USBDetach:7-45` writes `-1` to `usbip_sockfd`, waits for `usbip_status != 2`, unbinds `usbip-host`, runs `usb-reset`, writes `drivers_probe`, and returns — **without terminating or waiting for PID `P1`** (`$pidfile` written at `src/usb-export:146` is never read anywhere in the repository).
    3. Within the remaining `<1s` of `P1`'s `sleep 1`, dom0 attaches `<busid>` to VM2 (e.g., `vault`, via scripted `qvm-usb detach ... && qvm-usb attach ...`, rapid UI reassign, or auto-attach), starting `usb-export` instance #2 (PID `P2`).
    4. `P2` rebinds `<busid>` to `usbip-host`, passes fd 0 to `usbip_sockfd`, and writes `/qubes-usb-devices/${safe_busid}/connected-to = vault` and `/qubes-usb-devices/${safe_busid}/x-pid = P2` (`src/usb-export:158-161`).
    5. `P1` wakes from `sleep 1` (`src/usb-export:164-168`) and enters `cleanup()` (`src/usb-export:150-156`).

- **Attacker control, vulnerable code, and failure mechanism:**
  - Vulnerable code (`qubes-app-linux-usb-proxy/src/usb-export:146-169`):
    ```bash
    echo "$$" > "$pidfile"
    safe_busid=${busid//:/_}
    safe_busid=${safe_busid//./_}

    cleanup() {
        qubesdb-rm \
            /qubes-usb-devices/${safe_busid}/connected-to \
            /qubes-usb-devices/${safe_busid}/x-pid \
            qubesdb-write /qubes-usb-devices ''
        exit
    }
    trap "cleanup" EXIT TERM
    qubesdb-write \
        "/qubes-usb-devices/${safe_busid}/connected-to" "${QREXEC_REMOTE_DOMAIN%-dm}" \
        "/qubes-usb-devices/${safe_busid}/x-pid" "$$" \
        /qubes-usb-devices ''

    # FIXME this is racy as hell!
    while sleep 1; do
        # wait while device is "used"
        read -r status < "$devpath/usbip_status"
        if [ "$status" -ne "$SDEV_ST_USED" ]; then break; fi
    done
    # cleanup will be called automatically
    ```
  - Two race outcomes occur when `P1` wakes during or after `P2`'s attach:
    1. **Clobbered attachment state in dom0:** If `P1` executes line 166 while `usbip-host` is unbound (`usbip_status` ENOENT triggers `set -e` -> `EXIT` trap) or while `usbip_status == SDEV_ST_AVAILABLE` (`1`, breaking the loop -> `EXIT` trap), and `P1`'s `cleanup()` runs after `P2`'s `qubesdb-write` (lines 158-161), `P1` **unconditionally removes `/qubes-usb-devices/${safe_busid}/connected-to` and `x-pid`** without checking whether `x-pid` still equals `$$`. Once the watch fires (especially after `Q44-G-0078-02` is fixed, or on the first delete), dom0 (`core3ext.py:on_qdb_change`) sees `connected-to` removed, emits `device-detach:usb` for VM2 (`vault`), and shows `<busid>` as **unattached** in `qvm-usb list` and the Devices widget even though `<busid>` remains actively attached to VM2. Subsequent `qvm-usb detach vault sys-usb:<busid>` then fails with `Device ... not connected to VM vault` (`core3ext.py:741-743`), preventing normal dom0 detach of a live USB attachment.
    2. **Duplicate zombie watcher:** If `P1` wakes after `P2` has already transitioned `usbip_status` back to `SDEV_ST_USED` (`2`), `P1` does not exit and continues polling alongside `P2`, multiplying cleanup races on the next detach.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Default Qubes OS 4.3/4.4 with a USB device detached from one VM and attached to another VM within 1 second (e.g., scripted reassign or fast user detach/reattach). Note that a compromised prior VM cannot initiate the reattach to VM2 on its own, though it owns the prior session during detach and can drop its USBIP connection right before a reattach.
  - Unverified assumption: Exact sub-second interleaving probability between `qubes.USBDetach`, `P2`'s `qubesdb-write`, and `P1`'s `cleanup()` depends on scheduler/USB-reset timing and has not been timed on live hardware (source-only audit).

- **Decisive verification observation:**
  - Run a back-to-back detach from VM1 and attach to VM2 (`qvm-usb detach vm1 sys-usb:<busid> && qvm-usb attach vm2 sys-usb:<busid>`) while `usb-export` #1 is mid-`sleep 1` (or induce a brief delay before `P1`'s `cleanup()`): observe `/qubes-usb-devices/<busid>/connected-to` being deleted after VM2 attaches, `qvm-usb list` reporting `<busid>` unattached while VM2 still sees the live USB device, and `qvm-usb detach vm2 sys-usb:<busid>` failing (versus `P1` skipping `qubesdb-rm` when `x-pid != $$` and `qubes.USBDetach` terminating/waiting on `$pidfile` after a fix).

- **Duplicate check:**
  - **New.** Not listed in `/srv/lanes/qubeswave/history.tsv` and not addressed in `/srv/lanes/qubeswave/ref/tracker/patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch` (whose commit 2/2 fixes the stray backslash and adds `rm -f -- "$pidfile"`, but does not check `x-pid == $$` before removing `connected-to`/`x-pid` and does not stop the prior `usb-export` process on detach).

- **Other tree (`r43`) status:**
  - **Identical vulnerable code in `r43`** (`src/usb-export` is byte-for-byte identical between `r43` and `r44`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-app-linux-usb-proxy/src/usb-export:<script-main>` and `qubesidx.py query "qubesdb-rm qubesdb-write cleanup watch notification polling sleep race"` checked `qubes-app-linux-usb-proxy/qubes-rpc/qubes.USBDetach` (confirms single-arg backend detach never reads or signals `/var/run/qubes/usb-export-$busid.pid`), `qubes-linux-utils/udev/udev-usb-remove` (removes whole device directory on physical hot-unplug, no polling PID race), and `qubes-linux-utils/udev/udev-block-remove` (no background watcher process).

- **Confidence:** `medium` — The race and missing ownership check are directly verified in code (and acknowledged by `# FIXME this is racy as hell!` at line 163), while practical exploitation requires a detach-to-reattach transition within the 1-second polling window and yields dom0 attachment-state misrepresentation / detach failure rather than direct code execution.
