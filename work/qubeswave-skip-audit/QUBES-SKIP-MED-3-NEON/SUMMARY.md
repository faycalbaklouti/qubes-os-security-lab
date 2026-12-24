# Triage Summary — `QUBES-SKIP-MED-3-NEON` (Rows 89..131 of `skipped-med-nodup.tsv`)

**Status:** Intermediate **deduplication and live-queue triage** (`needs-second-family-or-live`).
**Important Caveat:** This triage pass runs in the same model family as the finder. Every surviving item below (`queue-p1-sec`, `queue-p2-sec`, and `bug-note`) is marked **`needs-second-family-or-live`** and is **NOT** a final cross-family verdict; each requires independent second-family review and/or live Qubes OS verification before any upstream submission or claim.

## Verdict Counts (43 / 43 Triaged)

| Verdict | Count | Row Indices (`skipped-med-nodup.tsv`, 1-indexed data rows) |
|---|---:|---|
| `queue-p1-sec` | **3** | 120, 127, 128 |
| `queue-p2-sec` | **12** | 96, 97, 99, 100, 102, 103, 108, 109, 116, 117, 124, 125 |
| `bug-note` | **2** | 95, 112 |
| `duplicate` | **26** | 89, 90, 91, 92, 93, 94, 98, 101, 104, 105, 106, 107, 110, 111, 113, 114, 115, 118, 119, 121, 122, 123, 126, 129, 130, 131 |
| `refuted` | **0** | *(Note: `r44` parity claims on Rows 96 and 97 were refuted against source — `r44/qubes-core-admin/qubes/device_protocol.py:1430` returns `UnknownDevice` instead of raising `ProtocolError` — so both are recorded as `other_tree_affected=no` (`r43`-only) while their `r43` defects survive.)* |
| **Total** | **43** | **89..131** |

**Sources verified for every row:**
- Read-only source trees: `<lanes>/qubeswave/trees/r43/` and `<lanes>/qubeswave/trees/r44/`
- Deduplication corpora: `<lanes>/qubeswave/live-qubes-queue.tsv`, `<lanes>/tracker-push/docs/submissions.md`, `<lanes>/qubeswave/history.tsv`, all 12 `QUBES-HARNESS-BATCH1..12` directories, all 18 `QUBES-CLAIM-AUDIT-*` directories, `QUBES-SKIP-HI-{1,2}-NEON/TRIAGE.tsv`, `<lanes>/tracker-push/{advisories,audit,docs,work,proofs}`, and rows 1..88 of `<lanes>/qubeswave/skipped-med-nodup.tsv` (triaged in parallel by `QUBES-SKIP-MED-1-NEON` and `QUBES-SKIP-MED-2-NEON`).

---

## `queue-p1-sec` Leads (3 items — all `needs-second-family-or-live`)

### 1. Row 120 — `Q43-D-0079-04` (`qubes-core-admin/qubes/vm/dispvm.py:786`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43` `dispvm.py:786-791`, `api/admin.py:1349-1352`, `ext/gui.py:238-247`; `r44` `dispvm.py:988-993`, `api/admin.py:1780-1783`, `ext/gui.py:210-218`, `vm/qubesvm.py:824-830`).
- **Trust boundary:** `GuiVM (sys-gui / set-created-guivm caller) / created disposable -> dom0` (GUI isolation bypass).
- **Precondition:** Opt-in `sys-gui` (or any creator VM carrying `set-created-guivm=<guivm>`) calls `admin.vm.CreateDisposable` against a preloaded disposable template whose own `guivm` differs (e.g., `dom0`).
- **Source-verified mechanism:** `QubesAdminAPI.vm_create_disposable` (`r43` `admin.py:1349-1352`, `r44:1780-1783`) calls `dispvm = await DispVM.from_appvm(appvm)` **before** adding `created-by-<src>`. `DispVM.from_appvm` (`r43:786-791`, `r44:988-993`) unpauses and returns an already-booted preloaded disposable whose `/qubes-gui-domain-xid` is already `0` (`dom0`) and whose live `qubes-guid` is attached to `dom0` Xorg. Only afterwards does `dispvm.tags.add("created-by-" + str(self.src))` fire `GUI.set_guivm_on_created_by` (`r43` `ext/gui.py:238-247`, `r44:210-218`), executing `vm.guivm = guivm`. Verified that `QubesVM.guivm` (`qubesvm.py:824-830`) and `GUI.on_property_pre_set` (`ext/gui.py:84-90`) do **not** check `is_halted()`, so `vm.guivm = guivm` succeeds silently on the running disposable — updating `guivm-*` tags (granting `sys-gui` admin control over the disposable) while the live disposable continues rendering directly into `dom0`'s GUI daemon and X11 server.
- **Dedup check:** New. Zero hits combining `DispVM.from_appvm` preload handout ordering with `set-created-guivm` (distinct from `Q44-G-0108-01` / `#11317` / `#1010` `PROHIBITED_FEATURES` and distinct from `qubes-core-admin#1025` removed-creator crash; subsumes the preloaded-disposable sub-claim of Row 105 `Q43-D-0059-03`).
- **Live verification needed:** Live R4.3/R4.4 test with a preloaded `default-dvm` (`guivm=dom0`) and a caller carrying `set-created-guivm=sys-gui` calling `admin.vm.CreateDisposable`; verify the returned disposable has `guivm=sys-gui` and tag `guivm-sys-gui` while its `/qubes-gui-domain-xid` remains `0` and windows open in `dom0` Xorg.

### 2. Row 127 — `Q43-D-0096-01` (`qubes-core-agent-linux/vm-systemd/bind-dirs.sh:198`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`bind-dirs.sh:138-149,177-227` byte-identical in both trees).
- **Trust boundary:** `compromised custom-persist AppVM (session N, even as unprivileged user) -> clean custom-persist AppVM rootfs (session N+1)` and `unprivileged user -> root` inside a `custom-persist` AppVM without `qubes-core-agent-passwordless-root`.
- **Precondition:** Opt-in Qubes 4.3 `custom-persist` feature enabled with at least one metadata-form `/persist/*` entry (`file:user:user:<mode>:<home>/...` or `dir:...`).
- **Source-verified mechanism:** Qubes 4.3 `custom-persist` explicitly disables `/rw/config/rc.local` (`misc-post.sh:15`), `/rw/config/qubes-bind-dirs.d` (`bind-dirs.sh:160`), and default `/home` / `/usr/local` mounts (`mount-dirs.sh:13-36`) so a compromised session cannot persist code or rootfs changes across reboot. However, on Boot 1 `mk_parent_dirs()` (`bind-dirs.sh:138-149`) recurses up to `/rw` and runs `mkdir` + `chown "$owner":"$group"` on every missing ancestor — including `/rw/home` and `/rw/home/user` (giving `user` ownership of parent directories under `/rw`). On Boot 2, lines `198-221` check `! [ -e "${path}" ] && ! [ -e "$rw_path" ]` and execute `mk_parent_dirs`, `touch "${rw_path}"`, `chown "$owner":"$group" "${rw_path}"`, and `chmod "$mode" "${rw_path}"` as `root` with zero symlink (`-L`/`O_NOFOLLOW`) checks. Replacing a persisted parent directory under `/rw` with a symlink pointing to `/etc/cron.d` or `/etc/profile.d` causes Boot 2 to create and `chown` a user-owned file or directory directly on the clean rootfs as `root`.
- **Dedup check:** New. Zero matches in `live-qubes-queue.tsv`, `submissions.md`, `history.tsv`, `QUBES-HARNESS-BATCH*`, `QUBES-CLAIM-AUDIT-*`, or `tracker-push/`.
- **Live verification needed:** Live R4.3/R4.4 `custom-persist` AppVM test planting a `/rw<home>/...` symlink to `/etc/profile.d` (or `/etc/cron.d`) as `user` in session 1, rebooting, and confirming creation and `user:user` ownership of the target file on the clean rootfs in session 2.

### 3. Row 128 — `Q43-D-0096-02` (`qubes-core-agent-linux/vm-systemd/bind-dirs.sh:85`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`bind-dirs.sh:75-135` identically vulnerable; only `stat --printf "%U %G"` -> `"%u %g"` changed in `r44`).
- **Trust boundary:** `compromised custom-persist AppVM (session N) -> clean custom-persist AppVM root execution (session N+1)` (plus `unprivileged user -> root` bypass of `0700` parent directories on single-entry `$fso_rw` symlinks).
- **Precondition:** Opt-in Qubes 4.3 `custom-persist` AppVM with nested persisted paths (or `/home` / `/usr/local` plus a child path in `/persist/*`) for the `misc-post.sh` root-RCE path; any single persisted entry for the `$fso_rw` symlink `mount --bind` disclosure path.
- **Source-verified mechanism:** In `bind_dirs()` (`bind-dirs.sh:79-97,134`), for each `fso_ro` in `binds[]`, lines `80-86` check `[ -h "$fso_ro" ]`, resolve it with `fso_ro="$(realpath "$fso_ro")"`, recompute `fso_rw="$(rw_from_ro "$fso_ro")"` (line 97 -> `/rw/bind-dirs/...`), and run `mount --bind -o x-gvfs-hide "$fso_rw" "$fso_ro"` (line 134) without preventing symlink traversal on either `$fso_ro` or `$fso_rw`. Because `qubes-bind-dirs.service` runs before `qubes-misc-post.service`, an attacker with nested binds replaces the child path in session N with a symlink to `/usr/lib/qubes/init/misc-post.sh` and plants a script at `/rw/bind-dirs/usr/lib/qubes/init/misc-post.sh`; on Boot 2, iteration 1 mounts the parent dir, iteration 2 follows the symlink via `realpath`, overmounts `/usr/lib/qubes/init/misc-post.sh` from `/rw/bind-dirs/...`, and `qubes-misc-post.service` immediately executes it as `root` — achieving persistent root code execution across reboot despite `custom-persist` explicitly disabling `rc.local` and `/rw/config/qubes-bind-dirs.d`. Independently, replacing a single persisted `$fso_rw` with a symlink causes `mount --bind "$fso_rw" "$fso_ro"` to follow the symlink and bind-mount a target inside a `0700` root-only directory onto a user-accessible path.
- **Dedup check:** New. Zero matches across all dedup corpora.
- **Live verification needed:** Live R4.3/R4.4 `custom-persist` AppVM test with nested `/persist/*` entries planting the symlink and `/rw/bind-dirs/usr/lib/qubes/init/misc-post.sh` payload in session 1, rebooting, and confirming root execution in session 2.

---

## `queue-p2-sec` Leads (12 items — all `needs-second-family-or-live`)

### 1. Row 96 — `Q43-D-0046-01` (`qubes-core-admin/qubes/devices.py:351`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, **`r44=no`** *(finder's `r44` parity claim refuted by source check)*.
- **Trust boundary:** `USBVM (sys-usb) or block-backend AppVM -> dom0 (qubesd)` device-detachment containment DoS.
- **Source-verified mechanism:** `DeviceCollection.detach` (`r43` `devices.py:325-356`) snapshots `attached` via `get_attached_devices()` (Read #1 of backend `untrusted_qdb` for `device_id`), then evaluates `attached.device` at lines `342` and `351` (`port = attached.device.port`), triggering a second/third uncached read of backend `untrusted_qdb` (`USBDevice.device_id` at `core3ext.py:393-407` or `BlockDevice.device_id` at `ext/block.py:265-285`). In `r43`, `DeviceAssignment.device` (`r43` `device_protocol.py:1415-1421`) raises `ProtocolError("No devices matches to assignment")` if the backend mutated `/desc` or `/parent` between reads, aborting before `device-pre-detach:<bus>` and blocking dom0 from detaching the attacker's device. In `r44`, `DeviceAssignment.device` (`r44` `device_protocol.py:1430`) returns `UnknownDevice(port=self.port, device_id=self.device_id)` instead of raising `ProtocolError`, so `detach()` completes cleanly.
- **Dedup check:** New.
- **Live verification needed:** Live R4.3 race-window test mutating backend QubesDB identity keys during `qvm-device {usb,block} detach`.

### 2. Row 97 — `Q43-D-0046-02` (`qubes-core-admin/qubes/devices.py:213`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, **`r44=no`** *(finder's `r44` parity claim refuted by source check)*.
- **Trust boundary:** `USBVM (sys-usb) or block-backend AppVM -> dom0 (qubesd)` availability DoS blocking unrelated device attachments on the same victim VM.
- **Source-verified mechanism:** `DeviceCollection.attach` (`r43` `devices.py:213`) evaluates `if device in [ass.device for ass in self.get_attached_devices()]:` outside the `try ... except ProtocolError` block (`:199-205`). When an untrusted backend with one device already attached to victim VM `V` mutates its QubesDB identity key between Read #1 and Read #2/#3, `ass.device` raises uncaught `ProtocolError` (`r43` `device_protocol.py:1420`) and aborts attaching any *other* trusted device of the same bus to `V`. In `r44`, `device_protocol.py:1430` returns `UnknownDevice` instead of raising `ProtocolError`.
- **Dedup check:** New (pairs with Row 96).
- **Live verification needed:** Live R4.3 race test alongside Row 96.

### 3. Row 99 — `Q43-D-0050-01` (`qubes-core-admin/qubes/utils.py:454`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43` `utils.py:454-532`, `r44` `utils.py:475-540` identical).
- **Trust boundary:** `delegated Admin API / GuiVM -> dom0` (qrexec per-device PCI deny-rule bypass) and `dom0 -> untrusted PCI VM` (wrong-device passthrough after PCIe hotplug / bus renumbering).
- **Source-verified mechanism:** `path_to_sbdf()` computes `bus_num = int(part_match["bus"], 16) + bus_offset` and checks only `os.path.lexists(f"{SYSFS_BASE}/bus/pci/devices/{current_dev}")`, never verifying sysfs parent-child bridge topology, `subordinate_bus_number`, root-bus membership on hop 0, or canonical round-trip equality with `sbdf_to_path()`. Valid `is_pci_path()` strings such as `00_08.1-c4_00.0` (exceeding bridge `0000:00:08.1`'s `subordinate_bus_number=2`) resolve across root complexes to `0000:c6:00.0`, bypassing literal qrexec per-device `deny` rules and `DeviceAlreadyAttached` exact-`port_id` checks, and allowing persistent multi-hop PCI assignments to alias unrelated PCI devices after bus renumbering.
- **Dedup check:** Distinct from `Q44-G-0111-02` (`QUBES-HARNESS-BATCH11` #12B-2, which tested raw-BDF fallback when `is_pci_path` is `False`; cross-bridge `subordinate_bus_number`/parentage bypass in `path_to_sbdf` on `is_pci_path()==True` inputs and hotplug wrong-device passthrough are net-new).
- **Live verification needed:** Test `path_to_sbdf` against `tests-data/sysfs/sys` and live dom0 `/sys/bus/pci/devices` with a per-device qrexec deny rule on a canonical PCI path.

### 4. Row 100 — `Q43-D-0052-03` (`qubes-core-admin/qubes/api/__init__.py:296`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43` `api/__init__.py:282-304,436-443`; `r44:401-423,554-561` identical).
- **Trust boundary:** `@tag:backup-restore-mgmt` (default `85-admin-backup-restore.policy`) or opt-in GuiVM / MgmtVM -> `dom0 (qubesd)` FD exhaustion DoS.
- **Source-verified mechanism:** Direct-socket `admin.*` services (`Makefile:207` -> symlink to `/var/run/qubesd.sock`) connect straight into `QubesDaemonProtocol`, which sets neither a pre-EOF idle read timeout nor a per-domain connection limit; post-EOF streaming calls additionally allocate a second FD (`select.epoll()`) in `watch_hangup()`. Note: source verification of `qubes-rpc/qubes.{FeaturesRequest,NotifyTools,NotifyUpdates}` and `qubes/tools/qubesd_query.py:130-165` confirms `qubesd-query` buffers stdin before calling `open_unix_connection`, so ordinary default AppVMs cannot hold pre-EOF sockets open against `qubesd.misc.sock`.
- **Dedup check:** Distinct from `Q43-D-0052-01` (`live-qubes-queue.tsv` #81 / `QUBES-SKIP-HI-2-NEON`) and `Q44-G-0102-01` (row 34), which cover unbounded post-EOF write buffers in `write()`/`send_event()`.
- **Live verification needed:** Check live dom0 `qubesd.service` `RLIMIT_NOFILE` against 256 (`MAX_FDS`) concurrent idle pre-EOF and streaming `admin.*` connections from a permitted VM.

### 5. Row 102 — `Q43-D-0055-01` (`qubes-core-admin/qubes/api/admin.py:1826`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43` `admin.py:1826-1841`, `firewall.py:134-139,637-643`; `r44` `admin.py:2359-2376`, `firewall.py:134-139,554-560` identical).
- **Trust boundary:** `@tag:backup-restore-mgmt` (default `85-admin-backup-restore.policy:16`) or opt-in `admin-local-rwx` -> `dom0 (qubesd)` & NetVM (`sys-firewall`).
- **Source-verified mechanism:** (1) **Net-new:** `Firewall.save()` (`r43` `firewall.py:643`, `r44:560`) calls `loop.call_later(expire_when.total_seconds(), self._expire_rules)` without tracking or cancelling prior `TimerHandle`s; repeated `admin.vm.firewall.Set` calls with future `expire=` timestamps accumulate unbounded timers in `qubesd`'s asyncio event loop (and trigger cascading `load()`/`save()` bursts when they fire). (2) `DstHost.__init__` (`firewall.py:134-139`) enforces no hostname length limit, so a `>3072`-byte `dsthost=` rule saves cleanly and raises `qubesdb.Error` (`QDB_MAX_DATA`) in `reload_firewall_for_vm()`.
- **Dedup check:** Uncancelled `call_later` timer accumulation is net-new (distinct from `ADV:05` / `qubes-core-admin#999`, which fixed missing timer scheduling on `load()`/`clone()`); the `>3072`-byte `dsthost` half overlaps `Q44-G-0098-02` (`skipped-med-nodup.tsv` row 31).
- **Live verification needed:** Live R4.3/R4.4 check of repeated `admin.vm.firewall.Set` calls measuring `qubesd` event-loop timer count and firing storm behavior.

### 6. Row 103 — `Q43-D-0056-03` (`qubes-core-admin/qubes/api/internal.py:339`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43` `internal.py:339-359`, `qubesvm.py:1732-1774`; `r44` `internal.py:361-383`, `qubesvm.py:2142-2186`).
- **Trust boundary:** `guest (any running AppVM/DispVM under default config) -> dom0` host-suspend availability DoS affecting sibling qubes.
- **Source-verified mechanism:** `QubesInternalAPI.suspend_pre` removes preloaded disposables (`remove_preload_excess(0)`), notifies every running guest via `qubes.SuspendPreAll`, snapshots `if vm.is_running():`, and concurrently runs `vm.suspend()`. If any untrusted guest shuts itself down during `qubes.SuspendPre` or triggers a `pMSuspendForDuration` `libvirtError` (other than `VIR_ERR_OPERATION_UNSUPPORTED`), `vm.suspend()` re-raises (`r43:1772`, `r44:2184`), causing `suspend_pre` (`r43:356-359`, `r44:380-383`) to raise `QubesException("Failed to suspend some qubes: ...")` **after** sibling qubes have already been paused/suspended, with no rollback.
- **Dedup check:** Distinct from `Q44-G-0137-02 + Q43-D-0056-02` (`QUBES-HARNESS-BATCH9` #7 / `live-qubes-queue.tsv` #49, which covers missing qrexec socket before `SuspendPre`) and distinct from `Q44-G-0136-03` / `Q44-G-0137-04` (rows 50–51, `r44`-only `PMSUSPENDED` wait hang).
- **Live verification needed:** Live R4.3/R4.4 suspend test with a guest halting itself inside `qubes.SuspendPre` to observe dom0 systemd-sleep abort and paused state of sibling qubes.

### 7. Row 108 — `Q43-D-0061-01` (`qubes-core-admin/qubes/ext/r3compatibility.py:85`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, **`r44=no`** (`r44/qubes-core-admin/qubes/ext/r3compatibility.py:1-96` removed `write_iptables_qubesdb_entry`).
- **Trust boundary:** `guest (StandaloneVM, TemplateVM, or non-qubes-firewall AppVM/DispVM) -> dom0` confidentiality / `anon-timezone=1` bypass.
- **Source-verified mechanism:** On `domain-qdb-create`, `R3Compatibility.on_domain_qdb_create` (`r43` `r3compatibility.py:64`) unconditionally invokes `write_iptables_qubesdb_entry(vm)` without checking `vm.provides_network` or `anon-timezone`. Whenever `qubes-firewall` is unset/falsy, lines `85-87,109` format `datetime.datetime.now().ctime()` (dom0's local wall-clock timezone) into `/qubes-iptables-header` right after `create_qdb_entries()` suppressed `/qubes-timezone` for `anon-timezone=1`. In addition to passively leaking dom0's UTC offset/DST to minimal, Mirage, BSD, or Windows VMs lacking `qubes-firewall=1`, any StandaloneVM or TemplateVM can actively clear `qubes-firewall` via default-allowed `qubes.FeaturesRequest` (`core_features.py:228-230`), even though lines `208-212` explicitly forbid clearing `anon-timezone`.
- **Dedup check:** New.
- **Live verification needed:** Live R4.3 test with non-UTC dom0 `/etc/localtime` and an `anon-timezone=1` VM lacking `qubes-firewall=1` (or StandaloneVM clearing it via `qubes.FeaturesRequest`), comparing `qubesdb-read /qubes-timezone` (absent) against `qubesdb-read /qubes-iptables-header` (dom0 local time).

### 8. Row 109 — `Q43-D-0061-02` (`qubes-core-admin/qubes/ext/r3compatibility.py:84`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, **`r44=no`** (`r44/qubes-core-admin/qubes/ext/r3compatibility.py:1-96` removed `on_domain_started`, `on_firewall_changed`, and `write_iptables_qubesdb_entry`).
- **Trust boundary:** `non-qubes-firewall NetVM (e.g., qubes-mirage-firewall, minimal NetVM, or StandaloneVM NetVM clearing qubes-firewall=0) -> dom0 (qubesd) -> downstream AppVMs` (temporary firewall rule-expiry bypass & VM-start DoS).
- **Source-verified mechanism:** `R3Compatibility.write_iptables_qubesdb_entry` (`r43` `r3compatibility.py:68-84,165-167`) neither checks `firewallvm.is_running()` (raising `AttributeError` on `None.rm` at `:84` when `netvm` is halted/crashed) nor bounds `/qubes-iptables-domainrules/<xid>` against `QDB_MAX_DATA` (3072 bytes, raising `qubesdb.Error` at `:165` at ~50–65 rules). Because `Firewall.save()` (`r43` `firewall.py:626-643`) writes `firewall.xml` (`:629`) and fires bound `NetVMMixin.on_firewall_changed` (pushing `/qubes-firewall/<ip>/*`) before extension handler `R3Compatibility.on_firewall_changed` aborts at `:635`, execution never reaches `loop.call_later(..., self._expire_rules)` at `:643` — leaving temporary expiring allow rules active indefinitely — and `on_domain_started` (`:68-72`) fails `QubesVM.start()` for every subsequent downstream VM behind that NetVM.
- **Dedup check:** New (distinct from `ADV:05` / `#999` restart/clone and `#1036` suspend/resume).
- **Live verification needed:** Live R4.3 test with a non-`qubes-firewall` NetVM (halted and running with ~65 rules + expiring allow rule) verifying `Firewall.save()` aborts before scheduling `_expire_rules` and `domain-spawn` kills starting downstream VMs.

### 9. Row 116 — `Q43-D-0072-01` (`qubes-core-admin/qubes/storage/zfs.py:1266`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43` `zfs.py:1245-1282,2249-2282,2845-2878`; `r44` `zfs.py:1245-1282,2243-2276,2818-2851` identical).
- **Trust boundary:** `delegated admin on clone VM B -> deleted source VM A confidentiality` and violation of dom0 data-erasure guarantees on `qvm-remove` / `admin.vm.volume.Clear` / `admin.vm.volume.Import`.
- **Precondition:** Opt-in ZFS pool driver; clone VM `B` created from source VM `A` while `A` holds earlier pre-clone `@qubes:*` revisions; `A` is later removed, cleared, or overwritten.
- **Source-verified mechanism:** `ZFSAccessor.remove_volume_retried_async._remove_with_promote_async` (`zfs.py:1245-1282`) resolves dependent clones via `await zfs_async("promote", clone, log=log)` (`:1266`) without first destroying `A`'s uncloned historical `@qubes:*` snapshots. ZFS transfers ownership of all snapshots preceding the clone point onto `clone` (`B`), where `ZFSVolume.revisions` (`r43:2249-2282`, `r44:2243-2276`) immediately lists every transferred `@qubes:*` snapshot (not marked `defer_destroy`) and `ZFSVolume.revert` (`r43:2845-2878`, `r44:2818-2851`) rolls `B` directly back to `A`'s deleted historical state.
- **Dedup check:** New.
- **Live verification needed:** Live ZFS-pool test cloning VM `A` (with pre-clone `@qubes:*` revisions) to `B`, running `qvm-remove A` (or `admin.vm.volume.Clear`), and verifying `B.revisions` lists and reverts to `A`'s pre-clone data.

### 10. Row 117 — `Q43-D-0072-02` (`qubes-core-admin/qubes/storage/zfs.py:1664`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43` `zfs.py:1551,1663-1691`; `r44:1549,1661-1689` identical).
- **Trust boundary:** `guest (any AppVM under default policy triggering @dispvm launches) / GuiVM / backup-restore-mgmt -> dom0 (qubesd)` ZFS snapshot cache poisoning & DispVM launch DoS.
- **Precondition:** Opt-in ZFS pool driver.
- **Source-verified mechanism:** `ZFSAccessor.snapshot_volume_async` (`r43:1663-1668`, `r44:1661-1667`) and `rollback_to_snapshot_async` (`r43:1684-1691`, `r44:1682-1689`) invalidate `ZFSPropertyCache` **before** `await zfs_async(...)` while holding `self._cache.locked()`. Meanwhile, synchronous getters such as `get_volume_snapshots` (`r43:1537-1586`, `r44:1535-1584`) use `with contextlib.nullcontext():` (assuming sync code cannot interleave with async code, ignoring `await` yield points!). Any sync getter invoked during the `await zfs_async` window repopulates `ZFSPropertyCache` with stale pre-mutation state that is never invalidated after `zfs_async` completes.
- **Dedup check:** New — explicitly deferred as the sole tracked record by `QUBES-VARIANT-SWEEP-4/VARIANTS.md:18,86` (never harnessed in `BATCH1..12` or `live-qubes-queue.tsv`).
- **Live verification needed:** Live ZFS-pool concurrency test interleaving `get_volume_snapshots` during `snapshot_volume_async` / `rollback_to_snapshot_async` and confirming permanent stale cache retention.

### 11. Row 124 — `Q43-D-0091-01` (`qubes-core-agent-linux/network/update-proxy-configs:122`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`qubes-sysinit.sh:22-24`; `r43` `update-proxy-configs:120-164`, `r44:120-173`).
- **Trust boundary:** `unprivileged VM user (member of group qubes) -> root` inside opt-in hardened Arch Linux or Alpine Linux templates where `qubes-core-agent-passwordless-root` is removed.
- **Source-verified mechanism:** `qubes-sysinit.sh:22-24` creates `/run/qubes` with `chgrp qubes` and `chmod 0775` (no sticky bit). On Arch and Alpine templates, `update-proxy-configs` creates `/run/qubes/bin/{pacman,apk}` as `root` and writes `export PATH=/run/qubes/bin:$PATH` into `/etc/profile.d/qubes-proxy.sh`. Because `/run/qubes` is group-writable without the sticky bit, any `user` in group `qubes` can `mv /run/qubes/bin /run/qubes/bin.old && mkdir /run/qubes/bin` to hijack `root`'s `PATH` on every `qvm-run -u root` / login shell (and plant a symlink at `/run/qubes/bin/{pacman,apk}` for arbitrary file overwrite when `update-proxy-configs` re-runs during package upgrades).
- **Dedup check:** New (not in `QSC-08`, `history.tsv`, `submissions.md`, or `tracker-push/`).
- **Live verification needed:** Test in an Arch or Alpine VM without passwordless root confirming `mv /run/qubes/bin` as `user` and execution of trojanized binary on `qvm-run -u root`.

### 12. Row 125 — `Q43-D-0093-01` (`qubes-core-agent-linux/qubes-rpc/qvm-template-repo-query:95`) — `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`qvm-template-repo-query:91-95` byte-identical).
- **Trust boundary:** `untrusted repository metalink/mirrorlist/metadata or compromised upstream NetVM (sys-net on HTTP repos) -> UpdateVM (sys-firewall / sys-whonix)` arbitrary file overwrite -> root RCE (via default passwordless root in UpdateVM).
- **Source-verified mechanism:** On Fedora 41+ DNF5 UpdateVMs supporting `--allmirrors`, `qvm-template-repo-query:93-95` splits `space_separated_urls` on `' '` (`readarray -d ' ' -t urls`) and executes `urls=( $(shuf -e "${urls[@]}") )` without `--` and without quoting/`set -f`. Any element beginning with `-` (e.g., `-o<home>/.bashrc` or `--output=...`) is interpreted by GNU `shuf` as a command-line option overwriting an arbitrary user-writable file in the UpdateVM.
- **Dedup check:** Partial overlap with unmerged tracker note `audit/phase1/core-agent.md:173` (`F10`) and `patches/qubes-core-agent-linux.patch` Patch 08/13, which addressed only glob expansion via `set -f` and missed both `shuf -e` missing `--` option injection and unquoted word splitting.
- **Live verification needed:** Crucial live check against shipped Fedora 41/42 `dnf5` / `librepo` in a real Qubes 4.3 UpdateVM to confirm whether metalink `<url>`, plain-text `mirrorlist=`, or unsigned `primary.xml` `<location href>` allows spaces or leading `-` tokens to reach `shuf -e`.

---

## `bug-note` Leads (2 items — both `needs-second-family-or-live`)

- **Row 95 — `Q43-D-0045-02` (`qubes-core-admin/qubes/device_protocol.py:1137`, `r43=yes`, `r44=yes`):** Real double-fetch TOCTOU on uncached `self.attachment` (`r43:1137-1139`, `r44:1156-1159`) causing transient single-call `AttributeError` in `admin.vm.device.*.Available` when `sys-usb` clears `/connected-to` between the two reads; second sub-claim (>7-char `interfaces` framing) overlaps `Q44-G-0094-01` & `Q44-G-0076-03` (`BATCH1` #1/#11).
- **Row 112 — `Q43-D-0063-06` (`qubes-core-admin/qubes/qmemman/systemstate.py:312`, `r43=yes`, `r44=yes`):** Real `TypeError` (`getattr(dom, "mem_actual", 0)` returns `None` when `mem_actual` exists as `None` prior to `refresh_mem_actual` at `:335`/`:400`, plus `r44:378` `{:,}` format error) and `KeyError` (`dom_dict[domid]`) in `do_balloon_dom`. Distinct from `Q44-G-0115-05` (`live-qubes-queue.tsv` #68); impact bounded to preloaded DispVM pause/shrink failure because `QMemmanReqHandler.handle` (`qmemmand.py:235-242`) catches `BaseException` and releases `GLOBAL_LOCK`.

---

## `duplicate` Leads Breakdown (26 items)

### A. Duplicates of Prior Batches, Audits, Queue, or Tracker Records (18 items)
- **89** (`Q43-D-0041-03`): `audit/phase1/core-admin.md` L3 (`:99-106`) & row 29 `Q44-G-0092-04`
- **90** (`Q43-D-0041-04`): `Q44-G-0092-03` (`BATCH12` #11, dup of `PR-1024/TRACKER-NOTE.md:25-60`)
- **91** (`Q43-D-0044-01`): `Q44-G-0094-02` (`BATCH1` #2 / `PILOT-ASTRA`), `Q43-D-0058-03` (`BATCH7` #7), `audit/phase1/core-admin.md` L5
- **92** (`Q43-D-0044-02`): `Q44-G-0094-01` (`BATCH1` #1 / `PILOT-ASTRA`), `Q44-G-0095-01` (`BATCH10` #7b), `Q44-G-0076-03` (`BATCH1` #11)
- **93** (`Q43-D-0044-03`): `Q44-G-0094-03` (`BATCH10` #7a / `B10-ASTRA`, `confirmed-source [bug:low]`)
- **94** (`Q43-D-0045-01`): `Q44-G-0095-01` (`BATCH10` #7b) / `Q44-G-0094-01` (`BATCH1` #1 / `PILOT-ASTRA`)
- **98** (`Q43-D-0046-03`): `ADV:42-MEDIUM` (`42-MEDIUM-...md:22`, `qubes-core-admin-s5b-{r43,main}.patch`)
- **101** (`Q43-D-0053-04`): `Q44-G-0103-02` (`BATCH12` #12, dup of `work/EXP-U23/covered-clean.md:63` & `dom0-core-and-xen-notes-2026-12-13.md:75`)
- **104** (`Q43-D-0058-05`): `Q44-G-0109-04` (`live-qubes-queue.tsv` #67 / `QUBES-SKIP-HI-1-NEON` row 16)
- **105** (`Q43-D-0059-03`): `Q44-G-0108-01` (`BATCH5` #2, dup of `#11317`/`#1010`/`ADV:02`), row 35 `Q44-G-0104-04`, and Row 120 `Q43-D-0079-04`
- **106** (`Q43-D-0060-02`): `Q44-G-0111-02` (`BATCH11` #12B-1/#12B-3 / `B11-ASTRA`)
- **113** (`Q43-D-0068-01`) & **115** (`Q43-D-0069-02`): `Q44-G-0121-01 + Q44-G-0122-02` (`live-qubes-queue.tsv` #14 / `BATCH12` #8 / `B12-ASTRA`)
- **121** (`Q43-D-0080-01`): `Q44-G-0133-02` (`live-qubes-queue.tsv` #22 / `BATCH5` #12a / `B5-ASTRA`)
- **122** (`Q43-D-0084-01`): `Q44-G-0110-04 + Q44-G-0137-03` (`BATCH11` #2, dup of `entry-points-2026-12-17.md:225`) & `Q44-G-0027-01` (`live-qubes-queue.tsv` #34)
- **126** (`Q43-D-0093-02`): `Q44-G-0148-01` (`BATCH11` #3 / `B11-ASTRA` / `QUBES-VER-B11-SOL`) & `audit/phase1/core-agent.md` F10 (`:172`)
- **129** (`Q43-D-0099-03`): `Q44-G-0163-04` (`BATCH11` #8 / `B11-ASTRA`)
- **131** (`Q44-S-0033-01`): Exact same `lead_id` already processed as `duplicate` of `EXP-U12-04` in `QUBES-HARNESS-BATCH11` #10

### B. Exact `r43` Twins of `r44` Rows in `skipped-med-nodup.tsv` Rows 1..88 (8 items — all source-verified in both trees)
Each item below was independently verified present identically in both `r43` and `r44`, and deduplicated against its primary `r44` row triaged in `QUBES-SKIP-MED-1-NEON` (rows 1..44) or `QUBES-SKIP-MED-2-NEON` (rows 45..88) to prevent duplicate entries in `live-qubes-queue.tsv`:
- **107** (`Q43-D-0060-03`, `ext/pci.py:577`) -> `Q44-G-0111-03` (row 39, `SKIP-MED-1`)
- **110** (`Q43-D-0062-03`, `qmemman/algo.py:99`) -> `Q44-G-0114-03` (row 42, `SKIP-MED-1`; same root cause as row 43 & row 111)
- **111** (`Q43-D-0063-05`, `qmemman/systemstate.py:195`) -> `Q44-G-0115-03` (row 43, `SKIP-MED-1`; same root cause as row 42 & row 110)
- **114** (`Q43-D-0069-01`, `storage/lvm.py:992`) -> `Q44-G-0122-01` (row 44, `SKIP-MED-1`)
- **118** (`Q43-D-0073-01`, `storage/zfs.py:2427`) -> `Q44-G-0126-01` (row 45, `SKIP-MED-2`)
- **119** (`Q43-D-0076-01`, `tools/qmemmand.py:144`) -> `Q44-G-0128-02` (row 46, `SKIP-MED-2`)
- **123** (`Q43-D-0087-02`, `vm/mix/dvmtemplate.py:181`) -> `Q44-G-0140-02` (row 52, `SKIP-MED-2`)
- **130** (`Q43-D-0099-04`, `qubesappmenusext/__init__.py:174`) -> `Q44-G-0163-05` (row 63, `SKIP-MED-2`; `guivm=self` pivot also in `live-qubes-queue.tsv` #75,#85)
