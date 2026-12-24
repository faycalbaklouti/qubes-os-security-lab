# Triage Summary - `QUBES-SKIP-LOW-NEON` (All 34 Rows of `skipped-low-nodup.tsv`)

**Scope & Caveat:** Intermediate **deduplication and live-queue triage** of all 34 data rows (1-indexed) of `<lanes>/qubeswave/skipped-low-nodup.tsv` against `<lanes>/qubeswave/trees/{r44,r43}` (read-only) and the full deduplication corpus (`live-qubes-queue.tsv`, `tracker-push/docs/submissions.md`, `history.tsv`, `ALL-LEADS.tsv`, `QUBES-HARNESS-BATCH1..12`, all 18 `QUBES-CLAIM-AUDIT-*` verdict tables, `QUBES-SKIP-HI-1/2-NEON`, and `tracker-push/{advisories,audit,docs,proofs}`). Because this pass runs in the same model family as the finder, **every surviving item (`queue-p2-sec` and `bug-note`) is marked `needs-second-family-or-live` and is NOT a final cross-family verdict**.

## Verdict Counts (34 / 34 Triaged)

| Verdict | Count | Row Indices (`skipped-low-nodup.tsv`) |
|---|---:|---|
| `queue-p1-sec` | **0** | - |
| `queue-p2-sec` | **9** | 4, 6, 7, 21, 27, 28, 29, 32, 34 |
| `bug-note` | **14** | 1, 3, 5, 9, 11, 12, 14, 16, 19, 23, 24, 26, 31, 33 |
| `duplicate` | **11** | 2, 8, 10, 13, 15, 17, 18, 20, 22, 25, 30 |
| `refuted` | **0** | - (Refuted sub-claims within `bug-note` rows: Row 9 GraphicsMagick `\|` pipe-coder RCE and shell injection refuted on GM 1.3.42; Row 11 64-bit `filelen + margin` overflow refuted for `filelen <= LLONG_MAX` and 500 MiB margin.) |
| **Total** | **34** | 1..34 |

---

## `queue-p1-sec` Leads (0 items)

None. Every surviving security candidate either causes availability/resource DoS, relies on tight timing, or requires opt-in configurations (`bare /dev/tcp` symlink service, custom multi-rule `ask` policy, delegated `admin-local-rwx` / GuiVM, StandaloneVM/TemplateVM or paranoid backup restore, or `service.custom-persist`).

---

## `queue-p2-sec` Leads (9 items - all `needs-second-family-or-live`)

### 1. Row 4 - `Q44-G-0013-03` (`qubes-gui-daemon/gui-daemon/xside.c:5210`) - `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`r44 xside.c:5210-5214,5290-5370,5397-5413`, `txrx-vchan.c:125-130`; `r43 xside.c:4921-4925,5108-5124`).
- **Attacker & control:** Any compromised default GUI AppVM or DispVM controlling vchan port 6000 EOF/reopen timing.
- **Boundary:** `guest -> dom0 / GuiVM` (CPU/process fork storm, Xorg/XenStore churn, and dom0 rootfs log growth).
- **Precondition:** Completely default Qubes OS 4.3 and 4.4; zero user interaction.
- **Source-verified mechanism:** On initial start, `main()` appends `-f` to `restart_argv` (`xside.c:5294-5302`) and redirects stdout/stderr to `/var/log/qubes/guid.<vmname>.log` (`:5318-5340`, without `O_CLOEXEC`). `main()` registers `vchan_register_at_eof(restart_guid)` (`:5413`). On guest vchan EOF (`txrx-vchan.c:125-130`), `restart_guid()` immediately calls `execv("/usr/bin/qubes-guid", restart_argv)` with zero delay, backoff, or retry cap. Because `/usr/bin/qubes-guid` is setuid-root (`4750 root:qubes`) and `-f` skips log rotation (`:5304`), every EOF re-acquires `EUID == 0` through `mkghandles()` and `libvchan_client_init()` (`:5352-5370`), runs `system("/usr/bin/qubesdb-write -d <vm> /qubes-keyboard \"`/usr/bin/setxkbmap -print`\"")` (`:5399-5405`, spawning 3 dom0 processes per cycle), and appends unrotated output to `/var/log/qubes/guid.<vm>.log`.
- **Dedup & consolidation:** Distinct from `Q44-G-0013-01` (vchan UAF), `ADV:18` (only mentioned `restart_guid` as a `qubesdb-write` trigger), and `audit/phase1/gui-daemon.md` (only noted failed `execv` return). Consolidate with `r43` sibling `Q43-D-0008-02` in `skipped-med-nodup.tsv` when merging queues.
- **Live verification needed:** Measure dom0 process fork rate, Xorg/XenStore load, and `/var/log/qubes/guid.<vm>.log` growth rate when a throwaway GUI qube cycles vchan port 6000 EOF in a tight loop.

### 2. Row 6 - `Q44-G-0025-01` (`qubes-core-qrexec/agent/qrexec-agent.c:1066`) - `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`r44 qrexec-agent.c:411,784-836,888-934,1066-1138` and `qrexec-daemon.c:668-683,1768-1805`; `r43 qrexec-agent.c:409,782-834,886-932,1064-1136` identical).
- **Attacker & control:** Compromised peer qube permitted by policy to call a qrexec service on a victim qube (e.g., `TemplateVM -> sys-net`/`sys-whonix` via default `qubes.UpdatesProxy`, or `AppVM -> VaultVM` via `qubes.Gpg2`), controlling concurrent `MSG_EXEC_CMDLINE` bursts and connection-close timing.
- **Boundary:** `cross-qube RPC -> victim qube qrexec-agent & dom0 qrexec-daemon` (persistent availability deadlock blocking all qrexec, including dom0 management calls, to the victim qube).
- **Precondition:** Policy allowing the attacker to invoke a service on the victim qube, plus concurrent saturation of both 4096-byte (4095 B usable) `ctrl_vchan` rings.
- **Source-verified mechanism:** Both `ctrl_vchan` rings are initialized blocking at 4096 bytes (`qrexec-agent.c:411`). On the victim agent side, `main()` runs `reap_children()` (`:1066-1067`), batched `handle_terminated_fork_client()` (`:1106-1118`, up to 256 x 16 B = 4096 B > 4095 B usable), and batched `handle_trigger_client_io()` (`:1120-1132`) with blocking `libvchan_send()`/`write_vchan_all()` without re-checking `libvchan_buffer_space(ctrl_vchan)` and **before** draining `handle_server_cmd()` at `:1137-1138`. On dom0's paired `qrexec-daemon`, `main()` checks `libvchan_buffer_space(vchan) > 8` once (`:1768`) and then loops over ready clients (`:1802-1805`) calling blocking `libvchan_send()` in `handle_cmdline_body_from_client()` (`:668-683`) without re-checking free space, preventing it from reaching `handle_message_from_agent()` at `:1799`. Filling both rings simultaneously produces a permanent AB-BA deadlock.
- **Dedup & consolidation:** Distinct from `QubesOS/qubes-core-qrexec#261` / `Q44-G-0024-03` / `Q44-G-0031-02` (single >4 KiB payload failure) and `Q44-G-0024-01`. Exact `r44`/`r43` twin of Row 20 (`Q43-D-0014-01`, marked `duplicate` of Row 6).
- **Live verification needed:** Reproduce on a throwaway client/victim pair to confirm whether 256 closing connections (or concurrent victim outbound trigger calls) + batched inbound exec requests reliably deadlock both `qrexec-agent` and dom0 `qrexec-daemon`.

### 3. Row 7 - `Q44-G-0035-01` (`qubes-core-qrexec/libqrexec/exec.c:723`) - `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`libqrexec/exec.c:723-774,856-896` identical in both trees).
- **Attacker & control:** Compromised source qube choosing the `<host>+<port>` qrexec argument using characters in `[A-Za-z0-9.-+]`.
- **Boundary:** `cross-qube RPC` (or `guest -> dom0` if dom0 hosts a bare `/dev/tcp` symlink service) qrexec policy enforcement.
- **Precondition:** Opt-in bare `/dev/tcp` symlink service (documented in `qubes-core-qrexec/doc/execution.rst:229-248`) guarded by exact-argument `deny` rules before a wildcard `allow` rule. Default shipped `/dev/tcp` symlinks (`qubes.ConnectTCP`, `qubes.UpdatesProxy`) hardcode `127.0.0.1` and are not affected.
- **Source-verified mechanism:** `find_qrexec_service()` (`exec.c:856-892`) splits `<host>+<port>`, rewrites `+` in `host` to `:`, and calls `qubes_tcp_connect(host, port)` (`:723-774`). While `validate_port()` strictly enforces canonical base-10 ports without leading zeros, `host` is passed directly to `getaddrinfo(host, port, &hints, &addrs)` with `AI_NUMERICHOST | AI_NUMERICSERV`. Verified directly against Linux glibc `getaddrinfo`: octal (`0177.0.0.1`), shorthand (`127.1`), 32-bit integer (`2130706433`), uncompressed IPv6 (`0:0:0:0:0:0:0:1`), and IPv4-mapped IPv6 (`::ffff:127.0.0.1`, `::ffff:7f00:1`) are all accepted and connect to the denied target, bypassing exact-string policy `deny` rules. (Minor secondary bug: `:864,871` mutates `cmd->service_descriptor` in place with `'\0'` and `':'` without updating `service_descriptor_len`.)
- **Dedup & consolidation:** New (distinct from `ADV:11-LOW` bash octal port in `qubes.ConnectTCP` and `#11187`). Note `r43` twin `Q43-D-0021-01` was bucketed into `skipped-duphint-yes.tsv`.
- **Live verification needed:** Configure a bare `/dev/tcp` test service with a policy denying `+127.0.0.1+8080` and allowing `*`; confirm `+0177.0.0.1+8080`, `+127.1+8080`, and `+++ffff+127.0.0.1+8080` connect through to `127.0.0.1:8080`.

### 4. Row 21 - `Q43-D-0026-03` (`qubes-core-qrexec/qrexec/policy/parser.py:1289`) - `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43 parser.py:1289-1340,907-939`; `r44 parser.py:1319-1371,940-972`).
- **Attacker & control:** Compromised source AppVM choosing `request.target` (e.g., `@default` or another target matching a looser `ask` rule), optionally assisted by a user selection (GTK prompt hides `user=`/`autostart=`) or a compromised opt-in GuiVM.
- **Boundary:** `compromised AppVM -> target qube` (qrexec policy `user=` privilege escalation and `autostart=no` bypass).
- **Precondition:** Custom/multi-rule policy where the same `(service, argument, source)` has an `ask` rule with looser `user=` or `autostart=yes` alongside another target whose rule specifies stricter `user=` (e.g., `user=nobody`) or `autostart=no`.
- **Source-verified mechanism:** When `self.target is None`, `Ask.evaluate()` (`r43:1289-1291`, `r44:1320-1322`) calls `collect_targets_for_ask(request)` across all rules matching `(service, argument, source)` and constructs `AskResolution` bound solely to the initially matched rule's `user=self.user` and `autostart=self.autostart` (`r43:1333-1340`). When the user (or GuiVM) picks the stricter target, `AskResolution.handle_user_response()` (`r43:934-939`) checks only `target in self.targets_for_ask` and calls `AllowResolution.from_ask_resolution(self, target=target)`, executing the RPC on the stricter target using the looser rule's `user=` and `autostart=` without re-evaluating the chosen target's policy rule.
- **Dedup & consolidation:** New (not in `live-qubes-queue.tsv`, `submissions.md`, `history.tsv`, `ADV:16`, or `ADV:20`). Consolidate with `skipped-med-nodup.tsv` sibling `Q43-D-0027-01` (`collect_targets_for_ask`).
- **Live verification needed:** Run `qrexec-policy-exec` with two rules (`svc * src other ask user=root` and `svc * src vault ask user=nobody autostart=no`), request `other`, approve `vault`, and verify `vault` executes `svc` as `root` with `autostart=True`.

### 5. Row 27 - `Q43-D-0045-03` (`qubes-core-admin/qubes/device_protocol.py:1434`) - `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43 device_protocol.py:1434-1444,1523-1549`, `admin.py:1562-1580`, `devices.py:233-266`; `r44 device_protocol.py:1444-1454,1534-1559`, `admin.py:2050-2069`).
- **Attacker & control:** Compromised opt-in scoped management qube or GuiVM granted `admin.vm.device.<devclass>.Attach` or `.Assign` (`scope="local", write=True`, `include/admin-local-rwx`), controlling `frontend_domain='...'` in `untrusted_payload`.
- **Boundary:** `scoped admin-local-rwx / GuiVM -> dom0 (qubesd)` (hidden-VM existence oracle across unscoped qubes such as `vault`, plus cross-VM `frontend_domain` state spoofing in `Assigned`).
- **Precondition:** Opt-in policy delegating `admin.vm.device.*.Attach` or `.Assign` to a scoped non-dom0 VM (e.g., `sys-gui` or a restricted management qube).
- **Source-verified mechanism:** `vm_device_assign` / `vm_device_attach` call `DeviceAssignment.deserialize(untrusted_payload, expected_device=dev)` **before** `fire_event_for_permission()`. `DeviceAssignment._deserialize` passes `frontend_domain` to `DeviceAssignment.__init__` -> `@frontend_domain.setter` (`r43:1434-1444`), which executes unscoped `self.backend_domain.app.domains[frontend_domain]` (raising `ProtocolError("'<name>'")` on missing VMs vs proceeding on existing hidden VMs, even under argument-pinned policies; contrast `DeviceInfo._deserialize` using `domains.get_blind`). Furthermore, `vm_device_assign` and `DeviceCollection.assign()` (`devices.py:233-266`) never overwrite `assignment.frontend_domain` with `self.dest`, allowing `frontend_domain='dom0'` spoofing in `admin.vm.device.<devclass>.Assigned` until reload.
- **Dedup & consolidation:** Distinct from `#11323` (`backend_domain` authorization / `mode='auto-attach'`). Consolidate with `skipped-med-nodup.tsv` `r44` siblings `Q44-G-0095-03` and `Q44-G-0105-03`.
- **Live verification needed:** With a scoped `admin.vm.device.usb.Attach`/`.Assign` policy pinning `+sys-usb+<port>+...` on target `work` (and no `admin.vm.List` on `vault`), test `frontend_domain='vault'` vs `'no-such-vm'` and `Assign` with `frontend_domain='dom0'`.

### 6. Row 28 - `Q43-D-0045-04` (`qubes-core-admin/qubes/device_protocol.py:1542`) - `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43 device_protocol.py:1537-1549`, `admin.py:1480-1489,1562-1597`; `r44 device_protocol.py:1547-1559`, `admin.py:2050-2102`).
- **Attacker & control:** Compromised opt-in scoped `admin-local-rwx` / GuiVM caller permitted `admin.vm.device.<devclass>.Assign` with wildcard `device_id` qarg (`+<backend>+<port>+_`), controlling `device_id='...'` in `untrusted_payload`.
- **Boundary:** `scoped admin-local-rwx / GuiVM -> dom0 (qubesd, qubes.xml, and dom0 admin clients)`.
- **Precondition:** Opt-in `admin.vm.device.<devclass>.Assign` permission with wildcard `_` `device_id`.
- **Source-verified mechanism:** When the qrexec argument uses `_` (`device_id="*"`), `load_device_info()` (`r43 admin.py:1596`) returns `_dev` immediately without validating `device_id`, `parse_basic_device_properties()` skips equality checks because `expected_devid == "*"`, and `DeviceAssignment._deserialize()` (`r43:1541-1543`) runs `expected_device.clone(device_id=properties["device_id"])` without calling `check_device_id_for_qarg()` or enforcing `DEVICE_ID_SAFE_CHARS`. Arbitrary `ALLOWED_CHARS_PARAM` strings (including spaces, quotes, `=`) are saved into `qubes.xml`, breaking the unquoted space-delimited `<backend>+<port>:<device_id> <serialized>` framing of `admin.vm.device.<devclass>.Assigned` across `qubesd` restarts and causing `assignment.repr_for_qarg` to raise `UnexpectedDeviceProperty` so standard clients cannot `Unassign` it.
- **Dedup & consolidation:** New (distinct from `phase1/core-admin.md L5` trailing `=` and `USBDevice.serial` in `Available`).
- **Live verification needed:** Invoke `admin.vm.device.usb.Assign+sys-usb+1-1+_` with `device_id='foo bar' mode='auto-attach'`, verify persistence in `qubes.xml`, malformed `Assigned` line breaking `qvm-usb ls` / `qvm-device`, and `Unassign` failure.

### 7. Row 29 - `Q43-D-0050-02` (`qubes-core-admin/qubes/utils.py:394`) - `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43 utils.py:373-395,513-532`, `vm/__init__.py:503-523`, `admin.py:1559-1597`; `r44 utils.py:394-416,534-553`, `vm/__init__.py:539-560`, `admin.py:2038-2062`).
- **Attacker & control:** Compromised opt-in scoped `admin-local-rwx` / GuiVM caller permitted `admin.vm.device.pci.Assign` (`scope="local", write=True`), controlling `<invalid_port_id>` in `+dom0+<invalid_port_id>+_` with `mode='required'` (also triggered non-adversarially on hardware removal when a saved multi-hop PCI device's root bus disappears).
- **Boundary:** `scoped admin-local-rwx / GuiVM -> dom0 (qubesd persistent startup-crash DoS)`.
- **Precondition:** Opt-in `admin.vm.device.pci.Assign` delegation (or non-adversarially, rebooting after removing a PCI root bus/eGPU for a saved multi-hop PCI path).
- **Source-verified mechanism:** `vm_device_assign` calls `load_device_info("pci", check_qarg=True)` (`r43 admin.py:1582-1597`), which returns `_dev` immediately on `_dev.device_id == "*"` (`_`), bypassing `PCIDevice` validation. `ext/pci.py` has no `device-pre-assign:pci` validator, so the invalid `port_id` is persisted to `/var/lib/qubes/qubes.xml`. On next `qubesd` restart, `LocalVM.load_extras()` (`r43 vm/__init__.py:503-523`, `r44:539-560`) sees `devclass == "pci" and port_id != "*" and not is_pci_path(port_id)` and calls `sbdf_to_path(port_id)`, which raises `ValueError` (`r43 utils.py:395`, `r44:416`). `load_extras()` catches only `KeyError`, persistently crashing `qubesd` on startup. Separately, `is_pci_path()` (`r43:513-532`) matches only currently present `/sys/devices/pci*` root buses, so a legitimate saved multi-hop PCI path whose root bus is later absent falls through to `sbdf_to_path()` and also crashes `qubesd` at boot.
- **Dedup & consolidation:** New (distinct from `Q43-D-0050-01` `path_to_sbdf`).
- **Live verification needed:** Test `admin.vm.device.pci.Assign+dom0+badid+_` (and a saved multi-hop PCI path with missing root bus) against an offline `qubes.Qubes()` load and confirm uncaught `ValueError` aborts `qubesd` startup.

### 8. Row 32 - `Q43-D-0082-01` (`qubes-core-admin/qubes/vm/qubesvm.py:1040`) - `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`r43 qubesvm.py:1040-1056`, `xen.xml:63-73`, `ext/core_features.py:36,123-186`; `r44 qubesvm.py:1154-1170` identical).
- **Attacker & control:** (1) Compromised StandaloneVM or TemplateVM via default-allowed `qubes.FeaturesRequest` (`90-default.policy:25`) controlling `boot-mode.kernelopts.<mode>` (up to 3,071 bytes) and `boot-mode.active`; OR (2) `@tag:backup-restore-mgmt` during default paranoid backup restore (`85-admin-backup-restore.policy:15`) setting unbounded `boot-mode.kernelopts.*` via `admin.vm.feature.Set`.
- **Boundary:** `StandaloneVM / TemplateVM / paranoid-restore backup-restore-mgmt -> dom0 (libvirt/libxl/Xen domain builder cmdline & dom0-configured guest kernelopts/LSM flags)`.
- **Precondition:** Default Qubes OS 4.3/4.4 (`vm.kernel` non-empty and `vm.bootmode` left at default), for a StandaloneVM/TemplateVM or a paranoid-restored qube.
- **Source-verified mechanism:** Unlike `QubesVM.kernelopts` (`_setter_kernelopts` at `qubesvm.py:84-98`, capping at 512 chars to respect Xen's 1,024-char boot ABI limit), `QubesVM.bootmode_kernelopts` (`r43:1040-1056`, `r44:1154-1170`) and `CoreFeatures.qubes_features_request` apply zero length cap and zero option filtering. `templates/libvirt/xen.xml:65-71` appends `{{ vm.bootmode_kernelopts }}` **after** `vm.kernelopts_common`, `vm.kernelopts`, and `apparmor=1 security=apparmor` / `selinux=1 security=selinux`, permitting oversized `<cmdline>` values (>1,024 B / >3 KB / arbitrary length on restore) and trailing `apparmor=0`/`selinux=0` overrides. (Jinja2 `autoescape=True` prevents QSB-066 XML injection.) Note also interaction with `skipped-med-nodup.tsv` `Q44-G-0086-02` (stubdom `rootfs/init:139` parsing `ifname=` from kernelopts).
- **Dedup & consolidation:** New (distinct from `ADV:11` `\x0b`/`\x0c`, `#1023` feature count, and QSB-066).
- **Live verification needed:** Boot a test StandaloneVM (PV and PVH) with >1,024-byte / 3,071-byte `boot-mode.kernelopts.*` containing `apparmor=0` on live Qubes OS 4.3/4.4 to check whether Xen/libxl/libvirt truncates safely, fails boot, or errors/crashes, and whether `apparmor=0` overrides dom0's `apparmor=1` in `/proc/cmdline`.

### 9. Row 34 - `Q43-D-0096-03` (`qubes-core-agent-linux/vm-systemd/bind-dirs.sh:159`) - `needs-second-family-or-live`
- **Trees affected:** `r43=yes`, `r44=yes` (`vm-systemd/bind-dirs.sh:158-174` and `filesystem/30_cron.conf` identical in both trees).
- **Attacker & control:** Compromised `custom-persist` AppVM in Session N writing files or a root crontab under `/var/spool/cron` (or `/rw/bind-dirs/var/spool/cron`).
- **Boundary:** `compromised custom-persist AppVM (session N) -> clean custom-persist AppVM (session N+1 after reboot)` (opt-in anti-persistence boundary).
- **Precondition:** Opt-in `service.custom-persist = 1` enabled without listing `/var/spool/cron` in `custom-persist.*` (plus opt-in `service.crond = 1` for automatic root code execution on reboot).
- **Source-verified mechanism:** When `/var/run/qubes-service/custom-persist` exists, `bind-dirs.sh:159-174` skips only `/rw/config/qubes-bind-dirs.d` and still sources every `*.conf` in `/usr/lib/qubes-bind-dirs.d` and `/etc/qubes-bind-dirs.d`. Every standard Linux template ships `/usr/lib/qubes-bind-dirs.d/30_cron.conf` (`binds+=( '/var/spool/cron' )`), so `bind-dirs.sh` unconditionally bind-mounts `/rw/bind-dirs/var/spool/cron` onto `/var/spool/cron` across reboots outside dom0's `/persist/*` allowlist.
- **Dedup & consolidation:** New (distinct from `Q43-D-0096-01`/`02` symlink bugs in `skipped-med-nodup.tsv`; note related `setup-ip`/`vif-route-qubes` missing `is_custom_persist_enabled` hooks).
- **Live verification needed:** Boot a throwaway AppVM with `service.custom-persist=1` (and `service.crond=1`), plant a test file/crontab in `/var/spool/cron`, reboot, and verify persistence/execution alongside checking maintainer design intent for `/usr/lib/qubes-bind-dirs.d` (Whonix vs `30_cron.conf`).

---

## `bug-note` Rows (14 items - all `needs-second-family-or-live`)

| Row | Lead ID | Tree | Other Tree | Location | Summary / Reason |
|---:|---|---|---|---|---|
| 1 | `Q44-G-0002-03` | `r44` | `no` | `qubes-core-vchan-xen/vchan/io.c:110` | PR #48 `libvchan__watch_peer_death()` conflates dead/dying peer (`0`) with unavailable domctl (`-1`); same single-guest own-helper hang scope judged `bug:low` in `48-blocking-toctou` (consolidate with `skipped-med-nodup.tsv` `Q44-G-0001-01`). |
| 3 | `Q44-G-0010-04` | `r44` | `yes` | `qubes-gui-daemon/gui-daemon/xside.c:3323` | `check_window_references()` deletes `XA_WM_TRANSIENT_FOR` on destroyed parent `vm_window->local_winid` instead of child `iter_window->local_winid`; functional X11 property bug, no UAF. |
| 5 | `Q44-G-0022-04` | `r44` | `yes` | `qubes-gui-daemon/window-icon-updater/icon-receiver:195` | Tuple+list `TypeError` when `_NET_CLIENT_LIST` shrinks across 512 (`handle_exception` ignores non-`ConnectionException`, no daemon crash) plus `WindowError` cookie leak (consolidate with `skipped-med-nodup.tsv` `Q43-D-0011-05`). |
| 9 | `Q44-G-0064-03` | `r44` | `yes` | `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:61` | `Image.save(dst)` passes peer filenames ending in GM delegate suffixes (`.show`/`.win`/`.launch`) to `gm convert` on re-encoded RGBA pixels and skips `p.wait()` on `BrokenPipeError`; pipe-coder RCE & shell injection refuted on GM 1.3.42 (partial overlap with `ADV:33` `IMG-03`/`Proof 17d`). |
| 11 | `Q44-G-0070-02` | `r44` | `yes` | `qubes-linux-utils/qrexec-lib/unpack.c:84` | `wait_for_space()` lacks timeout (`TODO`), uses `f_bsize` instead of `f_frsize`, and ignores return value; sender already controls stdin stall, and `filelen <= LLONG_MAX` + 500 MiB does not overflow 64-bit `unsigned long`. |
| 12 | `Q44-G-0086-04` | `r44` | `yes` | `qubes-vmm-xen-stubdom-linux/rootfs/init:27` | `qrexec-agent` runs without `--no-fork-server` while `/var` -> `/tmp`; post-QEMU-RCE defense-in-depth inside `-full` stubdom where QEMU already shares UID 0 and PID/mount namespaces. |
| 14 | `Q44-G-0098-05` | `r44` | `yes` | `qubes-core-admin/qubes/firewall.py:578` | Microsecond wall-clock TOCTOU double-checking `rule.expire.expired` in `qdb_entries()`/`Rule.rule`, raising `TypeError` in `qdbpy_write` after `rm(base_dir)`; admin-driven reliability bug. |
| 16 | `Q44-G-0107-05` | `r44` | `yes` | `qubes-core-admin/qubes/api/misc.py:59` | QubesDB `list()`/`read()` TOCTOU yields `None.decode()` `AttributeError` in `qubes.FeaturesRequest`, caught by `QubesDaemonProtocol.respond()` (log noise/request abort only; note bundled `Q43-D-0056-04`). |
| 19 | `Q43-D-0003-02` | `r43` | `yes` | `qubes-gui-daemon/gui-daemon/xside.c:640` | `qubes_get_all_atom_properties()` omits `act_type`/`act_fmt` checks and uses constant `10*4+bytesleft` retry length; `_NET_SUPPORTED`/`_NET_WM_STATE` are written by trusted local WM (`xfwm4`), not untrusted guests. |
| 23 | `Q43-D-0027-04` | `r43` | `yes` | `qubes-core-qrexec/qrexec/policy/parser.py:1965` | Unbounded `!include*` recursion (partially in `audit/phase1/qrexec.md:147`) and net-new acyclic DAG `ValidateParser`/`FilePolicy` memory asymmetry; requires `policy.Replace`/`policy.include.Replace` (`admin-policy-rwx`, empty by default and not delegated to `sys-gui*`; consolidate with `skipped-med-nodup.tsv` `Q44-G-0046-02`). |
| 24 | `Q43-D-0033-01` | `r43` | `yes` | `qubes-linux-utils/qrexec-lib/unpack.c:148` | `fix_times_and_perms()` masks `mode` with `07777` instead of `0777`, preserving setuid/setgid/sticky bits; mitigated under default Qubes OS (`nosuid,nodev` on `/home`/`/rw`/`/tmp`, `0700` dirs). |
| 26 | `Q43-D-0040-01` | `r43` | `yes` | `qubes-core-admin/qubes/app.py:1836` | `Qubes.default_kernel` lacks `'/'` check before `validate_kernel()` `os.path.join/exists`; `admin.property.Set` is `scope=global write=True` (`include/admin-global-rwx`, dom0-admin equivalent; consolidate with `skipped-med-nodup.tsv` `Q44-G-0090-02` & `Q43-D-0038-02`). |
| 31 | `Q43-D-0079-05` | `r43` | `yes` | `qubes-core-admin/qubes/vm/dispvm.py:836` | `DispVM.gen_disposable()` lacks rollback on `create_on_disk()` failure, leaving ghost `DispVM`s in `app.domains`/`qubes.xml` and stalling `get_preload()` for 72s; requires inducing storage creation failure first. |
| 33 | `Q43-D-0091-02` | `r43` | `yes` | `qubes-core-agent-linux/network/update-proxy-configs:127` | Unquoted `ALL_PROXY`/`NO_PROXY` in generated Arch `/run/qubes/bin/pacman` wrapper; intra-VM user->root only (requires Arch template without passwordless root + custom sudoers). |

---

## `duplicate` Rows (11 items)

| Row | Lead ID | Tree | Other Tree | Duplicate Of |
|---:|---|---|---|---|
| 2 | `Q44-G-0002-04` | `r44` | `no` | `proofs/QubesOS__qubes-core-vchan-xen__48-blocking-toctou` |
| 8 | `Q44-G-0050-03` | `r44` | `yes` | `QubesOS/qubes-core-qrexec#260`; `QubesOS/qubes-issues#11367`; `ADV:20` (`H02-02`) |
| 10 | `Q44-G-0070-01` | `r44` | `yes` | `ADV:50` (`unpack.c:272` / `P5-01`; twin of Row 25 `Q43-D-0033-02`) |
| 13 | `Q44-G-0089-02` | `r44` | `no` | `AUDIT:upstream-delta-2026-12-22` (`R3` + `S1`) |
| 15 | `Q44-G-0107-04` | `r44` | `yes` | `Q43-D-0056-02` (`live-qubes-queue.tsv` P2 / `BATCH9` / `QUBES-CLAIM-AUDIT-B9-ASTRA`) |
| 17 | `Q44-G-0124-01` | `r44` | `yes` | `AUDIT:exp-u49-2026-12-14`; `proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties` (twin of Row 30) |
| 18 | `Q44-G-0169-05` | `r44` | `unknown` | `ADV:50` (`P5-08`) / `ADV:14`; `patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-split-gpg2-main.patch` |
| 20 | `Q43-D-0014-01` | `r43` | `yes` | `Q44-G-0025-01` (Row 6 of `skipped-low-nodup.tsv`, queued P2) |
| 22 | `Q43-D-0026-04` | `r43` | `yes` | `Q44-G-0045-01` (`QUBES-HARNESS-BATCH8` / `QUBES-CLAIM-AUDIT-B8-ASTRA`) |
| 25 | `Q43-D-0033-02` | `r43` | `yes` | `ADV:50` (`unpack.c:272` / `P5-01`); Row 10 `Q44-G-0070-01` |
| 30 | `Q43-D-0071-01` | `r43` | `yes` | `AUDIT:exp-u49-2026-12-14`; `proofs/QubesOS__qubes-core-admin__zfs-pool-container-properties`; Row 17 `Q44-G-0124-01` |

---

## Parallel-Queue Consolidation Notes (`skipped-med-nodup.tsv` / `skipped-duphint-yes.tsv`)

The following surviving rows share a root cause with untriaged siblings in parallel `QUBES-SKIP-MED-*` lanes (not yet merged into `live-qubes-queue.tsv`) or `skipped-duphint-yes.tsv`; deduplicate/consolidate them when merging the wave outputs:
- Row 4 (`Q44-G-0013-03`, `queue-p2-sec`) <-> `Q43-D-0008-02` (`skipped-med-nodup.tsv`)
- Row 7 (`Q44-G-0035-01`, `queue-p2-sec`) <-> `Q43-D-0021-01` (`skipped-duphint-yes.tsv`)
- Row 21 (`Q43-D-0026-03`, `queue-p2-sec`) <-> `Q43-D-0027-01` (`skipped-med-nodup.tsv`)
- Row 27 (`Q43-D-0045-03`, `queue-p2-sec`) <-> `Q44-G-0095-03`, `Q44-G-0105-03` (`skipped-med-nodup.tsv`)
- Row 1 (`Q44-G-0002-03`, `bug-note`) <-> `Q44-G-0001-01` (`skipped-med-nodup.tsv`)
- Row 5 (`Q44-G-0022-04`, `bug-note`) <-> `Q43-D-0011-05` (`skipped-med-nodup.tsv`)
- Row 16 (`Q44-G-0107-05`, `bug-note`) <-> `Q43-D-0056-04` (`skipped-duphint-yes.tsv`)
- Row 23 (`Q43-D-0027-04`, `bug-note`) <-> `Q44-G-0046-02` (`skipped-med-nodup.tsv`)
- Row 26 (`Q43-D-0040-01`, `bug-note`) <-> `Q44-G-0090-02`, `Q43-D-0038-02` (`skipped-med-nodup.tsv`)
