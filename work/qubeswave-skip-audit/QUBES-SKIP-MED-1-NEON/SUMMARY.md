# Triage Summary — `QUBES-SKIP-MED-1-NEON` (Rows 1..44 of `skipped-med-nodup.tsv`)

**Scope & Caveat:** Intermediate **deduplication and live-queue triage** of rows 1..44 (1-indexed data rows, excluding header) of `<lanes>/qubeswave/skipped-med-nodup.tsv` against `<lanes>/qubeswave/trees/{r44,r43}` and all deduplication corpora (`live-qubes-queue.tsv`, `tracker-push/docs/submissions.md`, `history.tsv`, `QUBES-HARNESS-BATCH1..12`, `QUBES-CLAIM-AUDIT-*`, `QUBES-SKIP-HI-1/2-NEON`, and `tracker-push/{advisories,audit,docs,proofs}`). Because this pass runs in the same model family as the finder, **every surviving item is marked `needs-second-family-or-live` and is NOT a final cross-family verdict**.

## Verdict Counts (44 / 44 Triaged)

| Verdict | Count | Row Indices |
|---|---:|---|
| `queue-p1-sec` | **1** | 42 |
| `queue-p2-sec` | **11** | 6, 13, 14, 18, 20, 21, 27, 31, 33, 39, 44 |
| `bug-note` | **9** | 1, 10, 16, 19, 23, 25, 26, 38, 41 |
| `duplicate` | **23** | 2, 3, 4, 5, 7, 8, 9, 11, 12, 15, 17, 22, 24, 28, 29, 30, 32, 34, 35, 36, 37, 40, 43 |
| `refuted` | **0** | (Note: Row 19's single-caller `policy.EvalGUI` FD-exhaustion sub-claim is bounded by `MAX_CLIENTS=256 < RLIMIT_NOFILE=1024`, while the missing read timeout is real -> `bug-note`; Row 23's non-UTF-8 trigger is blocked by `verify_path` ASCII enforcement, while unchecked `PyList_New`/`PyUnicode_FromString` OOM NULL-deref is real -> `bug-note`.) |
| **Total** | **44** | 1..44 |

---

## `queue-p1-sec` Leads (1 item — `needs-second-family-or-live`)

### 1. Row 42 — `Q44-G-0114-03` (`qubes-core-admin/qubes/qmemman/algo.py:104`, consolidating Row 43 `Q44-G-0115-03` at `systemstate.py:247`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`r44` `algo.py:27,32,54-60,97-106`, `systemstate.py:239-266`; `r43` `algo.py:27,32,54-60,95-104`, `systemstate.py:178-205`).
- **Attacker & control:** Any unprivileged running qube controlling its own XenStore `memory/meminfo` (reporting `mem_used >= mem_max` to opt out of donating memory during memory pressure, forcing `scale = mem_size / available` toward `1.0` across remaining honest peer donors).
- **Trust boundary:** `guest -> dom0 (qmemmand) -> honest peer qubes`.
- **Precondition:** Default Qubes OS 4.3 and 4.4 with memory balancing enabled (`maxmem=4000 MiB` default on AppVMs) under host memory pressure where starting a new VM requires ballooning donors.
- **Source-verified mechanism:**
  - `algo.balloon()` (`r44:99-106`, `r43:97-104`) computes `mem_borrowed = mem * scale * REQ_SAFETY_NET_FACTOR` (`1.05`) and `mem_target = int(dom_dict[domid].mem_actual - mem_borrowed)` with no lower bound (`pref_mem`, `MIN_PREFMEM`, or `0`).
  - `SystemState.mem_set()` (`r44:239-266`, `r43:178-205`) passes `int(val / 1024) + 1024` straight to `xc.domain_setmaxmem()` (catching `Exception: pass`) and writes `str(int(val / 1024 - 16 * 1024))` directly to the donor's XenStore `memory/target` with no lower-bound clamp.
  - On a default idle `4000 MiB` honest AppVM (`pref_mem = MIN_PREFMEM = 200 MiB`, `mem = 3800 MiB`) at `scale -> 1.0`, `mem_borrowed = 3990 MiB`, `mem_target = 10 MiB`, and XenStore `memory/target` is written as **`-6144` KiB (`-6 MiB`)**. For an idle `~3500 MiB` donor, `mem_target = 35 MiB` yields a positive `19 MiB` target and `36 MiB` `maxmem`, driving the honest donor's balloon driver to OOM-kill processes in peer qubes (e.g., `vault`/`work`).
- **Dedup check:** Distinct from `Q44-G-0114-02` (`BATCH1` / `live-qubes-queue.tsv` P1: inverted sign `squeezed_mem -= avail` in `algo.balance():204`), `Q44-G-0115-02` (`do_balance` maxmem fallback), and `Q44-G-0115-05` (`SKIP-HI-1`: 4 KiB trickle in `do_balloon`). Consolidates Row 43 (`Q44-G-0115-03`) as the downstream `mem_set()` half of the same defect.
- **Live verification needed (`needs-second-family-or-live`):** Reproduce on live Qubes 4.3/4.4 `qmemmand` with an idle `4000 MiB` throwaway donor qube and a second qube reporting inflated `meminfo` during a VM start; record `qmemmand` logs, XenStore `memory/target`, `xl list` maxmem, and whether the honest donor hits OOM or ignores negative `memory/target`.

---

## `queue-p2-sec` Leads (11 items — all `needs-second-family-or-live`)

### 1. Row 6 — `Q44-G-0013-02` (`qubes-gui-daemon/gui-daemon/xside.c:5420`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`r44` `xside.c:801-811,2187-2201,2465-2477,3232,3302-3306,3870-3879,5418-5444`; `r43` `xside.c:1933-1947,2995-3053,5129-5155`).
- **Attacker & control:** Any compromised GUI-enabled AppVM/DispVM streaming minimal no-op vchan frames (`MSG_SHMIMAGE` on an unmapped window returning at `xside.c:3232` with zero X11 calls) plus `MSG_CREATE`/`MSG_CONFIGURE`/`MSG_MAP` for an `override_redirect` window.
- **Trust boundary:** `guest -> dom0 / GuiVM` (Qubes GUI colored-border / work-area enforcement).
- **Precondition:** User expands display layout (e.g., connects/enables a second monitor) while the compromised qube is running.
- **Source-verified mechanism:** `main()` checks `if (ghandles.reload_requested)` only outside `do { ... } while (busy);`. Keeping `libvchan_data_ready(ghandles.vchan) >= sizeof(struct msg_hdr)` continuously true keeps `busy = 1` forever so `reload()` never runs after `SIGHUP` from `watch-screen-layout-changes`. While `update_work_area()` refreshes `work_width`/`work_height` via `PropertyNotify`, `g->root_width` and `g->root_height` stay frozen at the old smaller screen dimensions. Any `override_redirect` popup placed on the newly added monitor (`x >= old root_width` or `y >= old root_height`) triggers `force_on_screen()`'s early `return 0` ("entirely off-screen"), bypassing all colored-border-on-screen and panel clamping (`handle_create:3304`, `handle_configure_from_vm:2470`, `handle_map:3876`).
- **Dedup check:** Distinct from `Q44-G-0013-01` (cleanup UAF) and `input-diversion-2026-12-18.md:67` (`w + h` typo in `force_on_screen`).
- **Live verification needed (`needs-second-family-or-live`):** On live dom0 Xorg with a running throwaway GUI qube flooding `MSG_SHMIMAGE`, expand display via `xrandr` + `SIGHUP`, map an `override_redirect` popup on the expanded area with border pushed off-edge (`y = -border_width` or past right edge), and capture full-screen visual verification.

### 2. Row 13 — `Q44-G-0030-04` (`qubes-core-qrexec/daemon/qrexec-daemon.c:479`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (identical `allocate_vchan_port()` at `daemon/qrexec-daemon.c:479-516` in both trees).
- **Attacker & control:** Any compromised peer qube allowed to call a qrexec service on a shared target VM (default: any TemplateVM calling `qubes.UpdatesProxy` on `sys-net`/`sys-whonix`; opt-in: AppVM calling `qubes.Gpg2` on `vault`), holding concurrent connections open (pairs with Row 10 `handle_handshake` stalling).
- **Trust boundary:** `peer qube -> target VM's dom0 qrexec-daemon -> unrelated peer qubes`.
- **Precondition:** Default Qubes OS for TemplateVMs sharing `sys-net`/`sys-whonix` `qubes.UpdatesProxy` (`90-default.policy:74,78`), or opt-in shared service VM (`vault` Split GPG) where victim peers share the same domid parity relative to target.
- **Source-verified mechanism:** `allocate_vchan_port(connect_domain)` allocates from `used_vchan_ports[MAX_CLIENTS=256]` with `step = 2` for non-dom0 peers (128 odd slots for all `connect_domain > target`, 128 even slots for all `connect_domain < target`) and zero per-source quota. Because `qrexec_execute_vm(..., wait_connection_end=false)` immediately frees the attacker's `policy_pending` slot, one attacker qube can hold all 128 same-parity slots on the target VM's dom0 `qrexec-daemon`, causing `allocate_vchan_port()` to return `0` and denying all unrelated same-parity peers any qrexec call to that target.
- **Dedup check:** Distinct from `Q44-G-0167-01` (Split GPG `multiplex.c` deadlock in `BATCH3`).
- **Live verification needed (`needs-second-family-or-live`):** Open 128 concurrent `qubes.UpdatesProxy` connections from one throwaway qube to a shared target qube, then test whether an unrelated same-parity qube's qrexec call to that target is refused.

### 3. Row 14 — `Q44-G-0032-01` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1799`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`r44` `qrexec-daemon.c:1494-1584,1746-1806`; `r43` `qrexec-daemon.c:1753-1812`).
- **Attacker & control:** Any compromised running qube — **even completely isolated with zero allowed qrexec services** — controlling bytes written to its port-512 control vchan.
- **Trust boundary:** `guest -> dom0` (`qrexec-daemon` CPU, `/` rootfs `/var/log/qubes/qrexec.<vm>.log`, and `qrexec.<vm>` control plane).
- **Precondition:** Completely default Qubes OS 4.3 and 4.4; zero qrexec allow policies needed.
- **Source-verified mechanism:** `main()` loops `while (libvchan_data_ready(vchan)) handle_message_from_agent();` with no iteration limit, no `terminate_requested` check, and no `>= sizeof(struct msg_header)` check (`SIGCHLD` is blocked outside `ppoll_vchan()`). Consequently:
  1. Streaming malformed `MSG_TRIGGER_SERVICE3`/`4` frames (`:1494-1584`, e.g. missing NUL or invalid request_id/service_name) invokes `LOG(ERROR, ...)` -> `qrexec_logv()` -> `/var/log/qubes/qrexec.<vm>.log` (on dom0 `/` with no `RLIMIT_FSIZE`), sends `MSG_SERVICE_REFUSED`, and returns without disconnecting or throttling — exhausting dom0 `/` disk space while spinning at 100% CPU and starving `ppoll_vchan`/`SIGCHLD`/client sockets.
  2. Writing a 1-byte partial header causes `libvchan_data_ready(vchan) == 1` to enter `handle_message_from_agent()` -> blocking `libvchan_recv(vchan, &untrusted_hdr, sizeof(untrusted_hdr))`, permanently wedging `qrexec-daemon` (ignoring `SIGTERM` and stalling dom0 `qrexec-client` calls to that VM).
- **Dedup check:** Distinct from `Q44-G-0040-02` (`SKIP-HI-1` Row 4: requires an allowed dom0 service data vchan in `libqrexec/remote.c:109`) and `Q43-D-0019-01` (`SKIP-HI-2` Row 47: `ppoll_vchan` `SIGCHLD` zombie/`TasksMax` exhaustion). Consolidates Row 15 (`Q44-G-0038-01` Trigger Path 1).
- **Live verification needed (`needs-second-family-or-live`):** From a throwaway policy-denied qube, measure (a) dom0 `/var/log/qubes/qrexec.<vm>.log` growth rate and CPU/client starvation under malformed `MSG_TRIGGER_SERVICE3` burst (bounded test), and (b) `qrexec-daemon` responsiveness and `SIGTERM` handling after a 1-byte partial header.

### 4. Row 18 — `Q44-G-0048-01` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_agent.py:484`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (byte-identical `qrexec_policy_agent.py:454-513` [markup set at `:491-493`] and `RPCConfirmationWindow.glade:266-272`).
- **Attacker & control:** Any unprivileged AppVM sending a single `MSG_TRIGGER_SERVICE3` for a default `ask` wildcard-argument service (`qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.GetImageRGBA` in `90-default.policy`) with an unbroken ~64,900-byte `[a-zA-Z0-9_.-+]` argument.
- **Trust boundary:** `guest -> dom0 / GuiVM` (`qrexec-policy-agent` GUI session).
- **Precondition:** Completely default Qubes OS 4.3 and 4.4; single RPC call, zero user interaction.
- **Source-verified mechanism:** `RPCConfirmationWindow.__init__` sets `self._rpc_label.set_markup(escape_and_format_rpc_text(service, argument))` on `rpcLabel`, which in `RPCConfirmationWindow.glade:266-272` has no `wrap`, `ellipsize`, or `max-width-chars`. A ~64,900-char unbroken label requests a window far exceeding X11's 32767px drawable limit, either pushing OK/Cancel/Target off-screen or crashing `qrexec-policy-agent` with fatal X11 `BadAlloc`, breaking all subsequent qrexec `ask` prompts across all qubes until restarted.
- **Dedup check:** Distinct from `Q44-G-0048-02` (`SKIP-HI-1` Row 5: 256 concurrent ask dialogs) and `Q44-G-0048-03` (`SKIP-HI-1` Row 6: deny notifications).
- **Live verification needed (`needs-second-family-or-live`):** Trigger a single `qubes.Filecopy+<64000 'a's>` call from a throwaway qube on live dom0 Xorg, capture full-screen screenshot and `qrexec-policy-agent` exit/error log (confirming off-screen clipping or fatal `BadAlloc` and whether `qrexec-policy-agent` auto-restarts).

### 5. Row 20 — `Q44-G-0049-02` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:129`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (byte-identical `qrexec_policy_daemon.py:84-139` and `systemd/qubes-qrexec-policy-daemon.service`).
- **Attacker & control:** Unprivileged AppVM(s) initiating concurrent default `ask` qrexec requests (`qubes.Filecopy`, `qubes.OpenURL`, `qubes.OpenInVM`, `qubes.StartApp`, `qubes.GetImageRGBA`).
- **Trust boundary:** `guest -> dom0` (`qrexec-policy-daemon`, system-wide qrexec policy evaluation).
- **Precondition:** Default Qubes OS 4.3 and 4.4; 2 compromised AppVMs (up to `MAX_CLIENTS=256` calls each * 2 FDs/call = 1024 FDs) or 1 AppVM plus host background FDs against systemd's default soft `RLIMIT_NOFILE=1024` (`qubes-qrexec-policy-daemon.service` sets no `LimitNOFILE`).
- **Source-verified mechanism:** `handle_client_connection()` (`:84-139`) holds the accepted `policy.sock` FD open while awaiting `handle_request()` -> `AgentAskResolution.execute()` -> `call_socket_service_local()`, which opens a second Unix socket FD to `/etc/qubes-rpc/policy.Ask`, with no per-source or global concurrency cap. Exhausting `RLIMIT_NOFILE` causes `EMFILE` on `policy.sock`, breaking ALL qrexec policy evaluations system-wide (including `allow` calls and admin operations).
- **Dedup check:** Daemon-side companion to `Q44-G-0048-02` (`SKIP-HI-1` Row 5, `qrexec-policy-agent` GTK dialog storm); distinct impact because `EMFILE` in `qrexec-policy-daemon` breaks non-GUI `allow` RPCs even if `qrexec-policy-agent` runs in a separate GuiVM or survives.
- **Live verification needed (`needs-second-family-or-live`):** Check live `qrexec-policy-daemon` `/proc/<pid>/limits` (`Max open files`), open concurrent pending `ask` calls from 1-2 throwaway qubes, and verify FD count and whether unrelated `allow` qrexec calls fail with `EMFILE` (consolidate live run with `Q44-G-0048-02`).

### 6. Row 21 — `Q44-G-0050-04` (`qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:56`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`r44` `qubes_policy_admin.py:56`; `r43` `qubes_policy_admin.py:49`).
- **Attacker & control:** A qube granted opt-in `admin-policy-ro` (e.g., limited GuiVM or policy viewer) calling `policy.List`, `policy.Get`, `policy.include.List`, `policy.include.Get`, or `policy.GetFiles` with an unbounded stdin byte stream.
- **Trust boundary:** `opt-in admin-policy-ro qube -> dom0`.
- **Precondition:** Opt-in `admin-policy-ro` policy grant (empty by default; used in GuiVM/management setups).
- **Source-verified mechanism:** `main()` executes `payload = sys.stdin.buffer.read()` to EOF with no size limit BEFORE calling `admin.handle_request(service_name, argument, payload)` where `api_no_payload=True` rejects non-empty payloads. Concurrent calls (up to `MAX_CLIENTS`) can stream gigabytes into dom0 Python memory to OOM-kill dom0 processes.
- **Dedup check:** Distinct from `Q44-G-0050-01` (`call_async`), `Q44-G-0050-02` (`qrexec_policy_exec`), and `audit/phase1/qrexec.md` #1 (`PolicyAdmin.replace`).
- **Live verification needed (`needs-second-family-or-live`):** With a throwaway qube granted `policy.List` via `admin-policy-ro`, stream a bounded large payload (e.g. 256 MiB) and confirm dom0 `qubes-policy-admin` buffers the entire payload in RSS before `PolicyAdminProtocolException` is raised.

### 7. Row 27 — `Q44-G-0086-03` (`qubes-vmm-xen-stubdom-linux/rootfs/init:151`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (byte-identical `rootfs/init:151-161`, `linux/config/05-base` with `CONFIG_RANDOMIZE_BASE=y`, `CONFIG_RANDOMIZE_MEMORY=y`, `# CONFIG_MULTIUSER is not set`, and `qemu/patches/0011-Additional-seccomp-filters.patch`).
- **Attacker & control:** Compromised QEMU process running as UID 0 inside an HVM stubdomain (post-QEMU-RCE containment boundary), calling `openat("/dev/kmsg", O_RDONLY)` or `syslog(SYSLOG_ACTION_READ_ALL, ...)`.
- **Trust boundary:** `guest -> QEMU -> stubdom Linux kernel` (defense-in-depth stubdom kernel KASLR containment).
- **Precondition:** Default HVM stubdomain (`sys-net`, `sys-usb`, Windows/HVM qubes) after a guest->QEMU code execution vulnerability.
- **Source-verified mechanism:** `rootfs/init:151-161` attempts `# Clear kernel log buffer to avoid leaking kaslr layout information` by reading `/proc/kmsg` in a background subshell `( ... ) &`. On Linux, reading `/proc/kmsg` (`SYSLOG_ACTION_READ`) advances only `syslog_seq` and does NOT clear the kernel printk ring buffer (`SYSLOG_ACTION_CLEAR`), AND running it asynchronously races QEMU launch. Neither upstream QEMU seccomp nor `0011-Additional-seccomp-filters.patch` blocks `syslog` or `openat("/dev/kmsg")`, so compromised UID-0 QEMU can still read all stubdom boot logs from record 0.
- **Dedup check:** Distinct from `Q44-G-0086-02` (`BATCH10` / `AUDIT-B10`).
- **Live verification needed (`needs-second-family-or-live`):** Inside a live HVM stubdomain (or booted stubdom initramfs), verify after `init:151-161` completes whether `/dev/kmsg` and `dmesg` (`SYSLOG_ACTION_READ_ALL`) still return early boot lines and whether any kernel virtual/physical addresses (KASLR leak) appear in those lines under default stubdom boot args.

### 8. Row 31 — `Q44-G-0098-02` (`qubes-core-admin/qubes/firewall.py:136`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (identical `DstHost.__init__` at `qubes/firewall.py:134-139` and `NetVMMixin.reload_firewall_for_vm` / `on_domain_qdb_create` / `on_pre_spawn` at `qubes/vm/mix/net.py:502-521,744-773`).
- **Attacker & control:** Untrusted backup via paranoid-mode restore (`@tag:backup-restore-mgmt`, default `85-admin-backup-restore.policy:19` allows `admin.vm.firewall.Set *`) or delegated admin caller supplying a `dsthost=<>=3072-byte ASCII hostname>` rule.
- **Trust boundary:** `paranoid-restore DispVM / delegated admin -> dom0 (qubesd) -> NetVM (sys-firewall)`.
- **Precondition:** Paranoid restore of an untrusted backup (once a NetVM is assigned to the restored VM) or delegated admin with `admin.vm.firewall.Set` on an already-networked VM.
- **Source-verified mechanism:** `DstHost.__init__` validates only `safe_set = string.ascii_lowercase + string.digits + "-._"` with no length cap, allowing a rule whose QubesDB value reaches or exceeds `QDB_MAX_DATA` (3072 bytes) to be saved in `firewall.xml`. When `reload_firewall_for_vm()` writes rules during `on_firewall_changed`, `on_pre_spawn`, or NetVM startup `on_domain_qdb_create` (`net.py:514-521,752-755`), `untrusted_qdb.write()` raises `qubesdb.Error`, leaving `/qubes-firewall/<ip>/` deleted without writing the completion sentinel and aborting NetVM `domain-qdb-create` before subsequent VMs' firewall entries are populated.
- **Dedup check:** Distinct from `Q44-G-0098-01` (`BATCH8`: leading-zero CIDR prefix) and `Q44-G-0159-02` (`BATCH6`: `>=3072`-byte DNS RRset inside NetVM `qubesagent/firewall.py`).
- **Live verification needed (`needs-second-family-or-live`):** On live Qubes 4.3/4.4, save a 3100-byte `dsthost=` rule via `admin.vm.firewall.Set` on a halted throwaway VM, attach a throwaway NetVM, and verify `qubesdb.Error` during `on_pre_spawn` and during NetVM restart `domain-qdb-create`.

### 9. Row 33 — `Q44-G-0101-03` (`qubes-core-admin/qubes-rpc/qubes.GetDate:49`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (byte-identical `qubes-rpc/qubes.GetDate:48-50`).
- **Attacker & control:** Compromised `clockvm` (`sys-net` by default) controlling arbitrary raw bytes on stdout/stderr of its `qubes.GetDate` RPC, communicating with a compromised offline qube (`netvm=None`, e.g. `vault`) that invokes `qubes.GetDate` on dom0.
- **Trust boundary:** `NetVM / clockvm (sys-net) -> air-gapped offline qube (vault)` via dom0.
- **Precondition:** Default Qubes OS 4.3 and 4.4 (`90-default.policy:35` allows `qubes.GetDate * @anyvm @anyvm allow target=dom0` for all non-`anon-vm` qubes); requires collusion/compromise of both `sys-net` and the offline qube (honest guest `/usr/lib/qubes/qubes-sync-clock` bounds its own read to 36 bytes).
- **Source-verified mechanism:** Unlike dom0's `qvm-sync-clock` (`:45-68`), which reads at most 36 bytes and enforces `\A\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2},[0-9]{9}\+00:00\n\Z`, dom0's `/etc/qubes-rpc/qubes.GetDate:49-50` runs `clockvm.run_service("qubes.GetDate" + arg, stdout=None, stdin=subprocess.DEVNULL)` with zero output validation or length limit, giving `sys-net` an unbounded full-vchan-speed raw binary one-way data channel into air-gapped offline qubes.
- **Dedup check:** Distinct from `ADV:61` / `qubes-issues#11373` / open PR `QubesOS/qubes-core-admin#1016`, which only add a 20-second timeout for a stalled `clockvm` without validating or bounding the response stream.
- **Live verification needed (`needs-second-family-or-live`):** On live Qubes 4.3/4.4 with a throwaway `clockvm` and offline (`netvm=None`) client qube, transfer a multi-MiB arbitrary binary payload from `clockvm` to the offline qube over `qubes.GetDate` through dom0.

### 10. Row 39 — `Q44-G-0111-03` (`qubes-core-admin/qubes/ext/pci.py:587`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`r44` `ext/pci.py:150-206,394-398,580-594`, `api/admin.py:2070-2102`; `r43` `ext/pci.py:570-584`).
- **Attacker & control:** A compromised GuiVM or delegated management qube allowed `admin.vm.device.pci.{Assign,Attach,Detach}` sending arbitrary unique `(vm, port_id)` qrexec arguments (matching `PCIDevice.regex` fake BDFs or nonexistent `is_pci_path` strings).
- **Trust boundary:** `opt-in GuiVM / delegated mgmtvm -> dom0 (qubesd)`.
- **Precondition:** Opt-in policy allowing `admin.vm.device.pci.{Assign,Attach,Detach}` (e.g., GuiVM/management qube); note `load_device_info()` (`admin.py:2088`) triggers `_cache_get()` BEFORE `fire_event_for_permission()`.
- **Source-verified mechanism:** `_cache_get(vm, port_id)` is decorated with `@functools.lru_cache(maxsize=None)` and cleared only on `qubes-close` (`qubesd` shutdown). Both valid-regex nonexistent BDFs (`PCIDevice` created lazily without checking sysfs) and nonexistent PCI paths (catching `DeviceNotFound` and returning `UnknownDevice`) are cached permanently in `qubesd` RAM, also pinning strong references to deleted `QubesVM` instances used as cache keys.
- **Dedup check:** Distinct from `Q44-G-0111-01` (`BATCH8`: PV PCI detach hang) and `Q44-G-0111-02` (`BATCH11`: missing `vm.qid != 0` and BDF aliasing).
- **Live verification needed (`needs-second-family-or-live`):** Call `admin.vm.device.pci.Detach` with thousands of distinct fake BDFs from a scoped test caller on live `qubesd`, and verify unbounded `_cache_get` RSS growth and retention of removed `QubesVM` objects.

### 11. Row 44 — `Q44-G-0122-01` (`qubes-core-admin/qubes/storage/lvm.py:975`) — `needs-second-family-or-live`
- **Trees affected:** `r44=yes`, `r43=yes` (`r44` `lvm.py:644-682,915-995`, `internal.py:198-274`, `admin.vm.volume.Import`, `85-admin-backup-restore.policy:23`; `r43` `lvm.py:644-680,932-995`, `internal.py:192-236` + `api/__init__.py:249-263` `validate_size` 19-digit limit, identical `admin.vm.volume.Import` and policy).
- **Attacker & control:** Compromised `@tag:backup-restore-mgmt` DispVM during `qvm-backup-restore --paranoid-mode` (default `85-admin-backup-restore.policy:23`) or any opt-in `admin-local-rwx` caller sending an arbitrary huge 19-digit virtual size on `admin.vm.volume.ImportWithSize` and immediately closing stdin (0 bytes written).
- **Trust boundary:** `paranoid-restore DispVM / admin-local-rwx qube -> dom0 (qubesd & shared dm-thin LVM pool)`.
- **Precondition:** Default Qubes OS 4.3 and 4.4 with LVM thin pool during `qvm-backup-restore --paranoid-mode` of an untrusted backup (or opt-in `admin-local-rwx`).
- **Source-verified mechanism:** `internal.vm.volume.ImportBegin` accepts any 19-digit unsigned integer (`validate_number` in `r44`, `validate_size` in `r43`) with no upper bound. `ThinVolume.import_data()` runs `lvcreate --thin --virtualsize=<size>B`, which succeeds instantaneously with zero physical space allocated up to LVM's multi-TiB/PiB thin-volume limit. Closing stdin causes `admin.vm.volume.Import` to call `ImportEnd` with `fail` -> `ThinVolume.import_data_end(False)` -> `qubes_lvm_coro(["remove", self._vid_import])` -> `blkdiscard -p 1G /dev/<vg>/<lv>` (`r44 lvm.py:975`, `r43:992`), issuing millions of sequential 1 GiB `BLKDISCARD` ioctls across the entire virtual size on dom0's shared `dm-thin` pool while holding `Volume.locked` before `lvremove` ever runs.
- **Dedup check:** Distinct from `Q44-G-0121-01 + Q44-G-0122-02` (`BATCH12`: LVM size-cache race) and `U1b` (exact copied byte count enforcement).
- **Live verification needed (`needs-second-family-or-live`):** On a throwaway LVM thin volume in live Qubes 4.3/4.4, test the maximum `lvcreate --thin --virtualsize` accepted (e.g. 100 TiB–1 PiB) and measure `blkdiscard -p 1G` runtime, CPU load, and dm-thin pool latency on failed `ImportWithSize` cleanup.

---

## `bug-note` Rows (9 items — all `needs-second-family-or-live`)

| Row | `lead_id` | Location | `r43` | Summary / Reason |
|---:|---|---|---:|---|
| 1 | `Q44-G-0001-01` | `qubes-core-vchan-xen/vchan/init.c:241` | `no` | R4.4-only PR #48 race (`io.c:110` conflates dead `0` with `EPERM` `-1`), hanging only the already-dying VM's per-VM `qrexec-daemon`. |
| 10 | `Q44-G-0023-01` | `qubes-core-qrexec/agent/qrexec-agent-data.c:102` | `yes` | Blocking `handle_handshake()` & spawn-failure replies lack timeout past 120s connect timeout (pairs with Row 13; reliability bug similar to `Q44-G-0030-01`). |
| 16 | `Q44-G-0039-03` | `qubes-core-qrexec/libqrexec/process_io.c:349` | `yes` | Early `MSG_DATA_EXIT_CODE` with `-p` `prefix_data` calls `handle_input_v2` on `fd=-1`, failing closed on `EBADF` -> `exit(1)`. |
| 19 | `Q44-G-0049-01` | `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:207` | `yes` | Missing read timeout on opt-in `policy.EvalGUI`/`EvalSimple`, but single permitted GuiVM caps at `MAX_CLIENTS=256 < RLIMIT_NOFILE=1024`. |
| 23 | `Q44-G-0061-01` | `qubes-core-qubesdb/python/qubesdb.c:174` | `yes` | Unchecked `PyList_New`/`PyUnicode_FromString` NULL return; `verify_path` blocks non-UTF-8 so only reachable on dom0 OOM (QubesDB growth in PR `#88`). |
| 25 | `Q44-G-0078-03` | `qubes-app-linux-usb-proxy/src/usb-export:164` | `yes` | `<1s` detach-reattach QubesDB `connected-to` clobber race (`# FIXME this is racy as hell!`); `usbip_status` check (`:124-128`) blocks actual device hijack. |
| 26 | `Q44-G-0080-04` | `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:286` | `yes` | Unbounded `discard_buffers()` loop on disconnect; in this repo peer is trusted dom0 (untrusted-peer copy is upstream Xen `tools/vchan/vchan-socket-proxy.c`). |
| 38 | `Q44-G-0109-03` | `qubes-core-admin/qubes/ext/block.py:277` | `yes` | Unhandled `KeyError('usb')` in `BlockDevice.device_id` only on non-default installs without `qubes-usb-proxy-dom0`. |
| 41 | `Q44-G-0113-04` | `qubes-core-admin/qubes/ext/windows.py:66` | `yes` | Compromised TemplateVM requesting `os=Windows` clones template `private` volume (without checking `src_volume.is_dirty()`) into new AppVMs; under Qubes threat model a TemplateVM already owns its AppVMs once booted (`AUDIT-B5` `Q44-G-0113-03` overlap). |

---

## `duplicate` Rows (23 items)

| Row | `lead_id` | Location | `r43` | Duplicate Of |
|---:|---|---|---:|---|
| 2 | `Q44-G-0002-02` | `qubes-core-vchan-xen/vchan/io.c:155` | `yes` | `Q44-G-0002-01 + Q43-D-0001-01` (`BATCH4` #3 / `AUDIT-B4`); `XF43-0081` |
| 3 | `Q44-G-0004-01` | `qubes-gui-daemon/common/list.c:37` | `yes` | `Q43-D-0006-02` (`QUBES-SKIP-HI-2-NEON` Row 37 / `live-qubes-queue.tsv` P1) |
| 4 | `Q44-G-0010-03` | `qubes-gui-daemon/gui-daemon/xside.c:3249` | `yes` | `Q43-D-0006-02` (`QUBES-SKIP-HI-2-NEON` Row 37 / `live-qubes-queue.tsv` P1) |
| 5 | `Q44-G-0012-01` | `qubes-gui-daemon/gui-daemon/xside.c:4294` | `yes` | `Q43-D-0006-02` (`SKIP-HI-2` Row 37); `U10-01` / `Q44-G-0011-01` (`SKIP-HI-1` Row 2) |
| 7 | `Q44-G-0020-03` | `qubes-gui-daemon/qubesguidaemon/mic.py:250` | `no` | `tracker/docs/audits/entry-points-2026-12-17.md:140-145`; `Q44-G-0017-02` (`SKIP-HI-1` Row 3 / `ADV:05`) |
| 8 | `Q44-G-0021-01` | `qubes-gui-daemon/shmoverride/shmoverride.c:91` | `yes` | `Q44-G-0011-02` (`BATCH7` #10 / `AUDIT-B7`); `U10-01` / `Q44-G-0011-01` (`SKIP-HI-1` Row 2); `Q43-D-0006-02` |
| 9 | `Q44-G-0022-03` | `qubes-gui-daemon/window-icon-updater/icon-receiver:281` | `yes` | `Q43-D-0011-04` (`BATCH4` #11 / `AUDIT-B4` / `live-qubes-queue.tsv` P2); `qubes-gui-daemon#192` |
| 11 | `Q44-G-0023-03` | `qubes-core-qrexec/agent/qrexec-agent-data.c:373` | `yes` | `Q43-D-0012-03` (`BATCH9` #8 / `AUDIT-B9`) |
| 12 | `Q44-G-0024-02` | `qubes-core-qrexec/agent/qrexec-agent.c:527` | `yes` | `Q43-D-0013-03` (`BATCH12` #3 / `AUDIT-B12`); overlaps `Q44-G-0024-01` (`BATCH7` #11) |
| 15 | `Q44-G-0038-01` | `qubes-core-qrexec/libqrexec/log.c:54` | `yes` | `Q44-G-0040-02` (`SKIP-HI-1` Row 4 / `live-qubes-queue.tsv` P2); Row 14 `Q44-G-0032-01` |
| 17 | `Q44-G-0042-01` | `qubes-core-qrexec/qrexec/client.py:77` | `yes` | `Q44-G-0050-01` (`BATCH5` #11 / `AUDIT-B5` / `live-qubes-queue.tsv` P2) |
| 22 | `Q44-G-0053-03` | `qubes-core-qubesdb/client/qdb-client.c:410` | `yes` | `audit/phase1/qubesdb.md:112-138` (§6); overlaps `Q44-G-0053-01/-02/-04` |
| 24 | `Q44-G-0076-04` | `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714` | `yes` | `Q43-D-0034-01` (`BATCH7` #3 / `AUDIT-B7` / `live-qubes-queue.tsv` P2); `Q44-G-0076-01` (`BATCH1` #11); overlaps `Q44-G-0137-01` |
| 28 | `Q44-G-0087-02` | `qubes-core-admin/linux/aux-tools/preload-dispvm:30` | `yes` | `ADV:20:270` (`v05b-backup-restore`); `Q44-G-0140-01` (`SKIP-HI-1` Row 27); `Q43-D-0087-01` (`SKIP-HI-2` Row 67) |
| 29 | `Q44-G-0092-04` | `qubes-core-admin/qubes/backup.py:199` | `yes` | `audit/phase1/core-admin.md:99-107` (`L3`); `Q43-D-0055-02 + Q43-D-0042-02` (`BATCH7` #9 / `AUDIT-B7` / `live-qubes-queue.tsv` P2) |
| 30 | `Q44-G-0092-05` | `qubes-core-admin/qubes/backup.py:400` | `yes` | `QubesOS/qubes-core-admin#1030` (`submissions.md:41` / `history.tsv:313` / `proofs/QubesOS__qubes-core-admin__dom0-home-chown`) |
| 32 | `Q44-G-0100-01` | `qubes-core-admin/qubes/utils.py:604` | `no` | `Q44-G-0136-01` (`SKIP-HI-1` Row 24 / `live-qubes-queue.tsv` P1); `proofs/...release4.3-startup-cancellation-backport/README.md:96-98` |
| 34 | `Q44-G-0102-01` | `qubes-core-admin/qubes/api/__init__.py:543` | `yes` | `Q43-D-0052-01` (`QUBES-SKIP-HI-2-NEON` Row 53 / `live-qubes-queue.tsv` P2) |
| 35 | `Q44-G-0104-04` | `qubes-core-admin/qubes/api/admin.py:1534` | `yes` | `Q43-D-0054-01` (`BATCH6` #5 / `AUDIT-B6`); `Q44-G-0108-01` (`BATCH5` #2 / `#11317` / `#1010` / `ADV:02`); `Q44-G-0140-01` / `Q43-D-0087-01` |
| 36 | `Q44-G-0105-02` | `qubes-core-admin/qubes/api/admin.py:2448` | `yes` | `Q43-D-0055-02` (`BATCH7` #9 / `AUDIT-B7` / `live-qubes-queue.tsv` P2); `audit/phase1/core-admin.md` `L3` |
| 37 | `Q44-G-0107-02` | `qubes-core-admin/qubes/api/misc.py:79` | `yes` | `Q43-D-0056-05` (`QUBES-SKIP-HI-2-NEON` Row 54 / `live-qubes-queue.tsv` P2) |
| 40 | `Q44-G-0113-02` | `qubes-core-admin/qubes/ext/utils.py:49` | `yes` | `Q43-D-0034-02` (`BATCH7` #1 / `AUDIT-B7` / `live-qubes-queue.tsv` P2) |
| 43 | `Q44-G-0115-03` | `qubes-core-admin/qubes/qmemman/systemstate.py:247` | `yes` | Row 42 `Q44-G-0114-03` (this batch — same unfloored `algo.balloon()` -> `mem_set()` negative/sub-`MIN_PREFMEM` bug) |
