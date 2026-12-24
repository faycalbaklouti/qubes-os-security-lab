# QUBES-SKIP-MED-2-NEON Triage Summary

Intermediate same-family deduplication and live-queue triage of rows `45..88` (44 medium-confidence Qubes OS per-file leads) from `<lanes>/qubeswave/skipped-med-nodup.tsv`.

**Verification status:** Same model family as the finder (`gemini-4-neon`). Every surviving row (`queue-p1-sec`, `queue-p2-sec`, and `bug-note`) is marked **`needs-second-family-or-live`**. No item here has a final cross-family verdict or live-environment verification yet.

## Counts

| Verdict | Count | Rows (`skipped-med-nodup.tsv`) |
|---|---:|---|
| `queue-p1-sec` | 2 | 54, 85 |
| `queue-p2-sec` | 19 | 45, 46, 50, 52, 55, 56, 59, 60, 62, 63, 65, 67, 70, 72, 73, 75, 76, 82, 83 |
| `bug-note` | 2 | 48, 71 |
| `duplicate` | 21 | 47, 49, 51, 53, 57, 58, 61, 64, 66, 68, 69, 74, 77, 78, 79, 80, 81, 84, 86, 87, 88 |
| `refuted` | 0 | (2 duplicates of leads previously audited as `refuted` in B4/B10: rows 79, 86) |
| **Total** | **44** | **45..88** |

**Parallel-slice consolidation notes (`QUBES-SKIP-MED-1-NEON` rows 1..44 and `QUBES-SKIP-MED-3-NEON` rows 89..131):**
Because slices `1..44`, `45..88`, and `89..131` run in parallel, `r43`/`r44` twins in the other slices are kept as surviving items here and tagged for consolidation at queue merge time rather than dropped blindly:
- Row 45 (`Q44-G-0126-01`) <-> MED Row 118 (`Q43-D-0073-01`)
- Row 46 (`Q44-G-0128-02`) <-> MED Row 119 (`Q43-D-0076-01`)
- Row 52 (`Q44-G-0140-02`) <-> MED Row 123 (`Q43-D-0087-02`)
- Row 63 (`Q44-G-0163-05`) <-> MED Row 130 (`Q43-D-0099-04`)
- Row 73 (`Q43-D-0012-01`) <-> MED Row 10 (`Q44-G-0023-01`)
- Row 75 (`Q43-D-0017-04`) <-> MED Row 13 (`Q44-G-0030-04`)
- Row 76 (`Q43-D-0019-02`) <-> MED Row 14 (`Q44-G-0032-01`)
- Row 83 (`Q43-D-0029-01`) <-> MED Row 21 (`Q44-G-0050-04`)

---

## `queue-p1-sec` (2 items — all `needs-second-family-or-live`)

### 1. Row 54 — `Q44-G-0141-05` (`qubes-core-admin/qubes/vm/mix/net.py:397`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`r44 net.py:370-405,613-652` and `qubesvm.py:2237-2247`; `r43 net.py:373-409,617-656` and `qubesvm.py:1823-1833`).
- **Boundary & Precondition:** `paused guest -> old NetVM / clearnet network isolation bypass`. Requires a running VM connected to an old NetVM (for example `sys-firewall`) to be paused, have its `netvm` removed (`None`) or changed (for example to `sys-whonix`), and then be unpaused.
- **Mechanism:** `on_property_pre_set_netvm()` defers `detach_network()` while `self.is_paused()`, leaving the old live `vif`, `vif-route-qubes` `@allowed` entry, and old NetVM `qubes-forward` chain intact. On unpause, `QubesVM.unpause()` calls `self.libvirt_domain.resume()` **before** firing `domain-unpaused` (`on_domain_unpaused_net()` -> `apply_deferred_netvm()` -> `detach_network()`), so guest vCPUs resume executing and transmitting on the old live `vif` before detach runs. Furthermore, if the new `netvm` is halted (`self.netvm and not self.netvm.is_running()` at `r44 net.py:370`, `r43:373`), `apply_deferred_netvm()` returns early before firing `property-pre-set:netvm` (`detach_network()`), leaving the unpaused VM attached to its old NetVM indefinitely until the new NetVM starts.
- **Dedup & Next Step:** Distinct from `Q43-D-0088-01` (`live-qubes-queue.tsv` P1 / B6, which triggers only when the guest stops `qrexec-agent` so `is_fully_usable()` is False) and from open PR `QubesOS/qubes-core-admin#1042` (stale rules after detach). Verify live packet leak on unpause (both running-new-NetVM race window and halted-new-NetVM persistent attachment) and pair with `Q43-D-0088-01`.

### 2. Row 85 — `Q43-D-0036-01` (`qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch:64`) — `needs-second-family-or-live`
- **Trees:** `r43=yes`, `r44=yes` (`power_mgmt.patch:21-76` identical in both trees; `suspend-s0ix` wired identically in `r43`/`r44` `qubes-core-admin/templates/libvirt/xen.xml:179-183` and `qubes/ext/pci.py:463-475`).
- **Boundary & Precondition:** `unprivileged PCI-passthrough HVM guest (e.g. sys-net or sys-usb, permissive=0, no stubdomain compromise) -> stubdom -> dom0/Xen MSI-X masking & PCI hardware isolation`. Requires dom0 feature `suspend-s0ix` enabled (used on modern S0ix laptops).
- **Mechanism:** When `suspend-s0ix` is enabled, dom0 passes `power_mgmt=true` for every PCI-passthrough HVM even with `permissive=False`. `power_mgmt.patch:64-76` replaces `PCI_PM_CTRL`'s `.emu_mask` (`0x810B` -> `0x0108`) while keeping `.init_val = 0x0008` (`No_Soft_Reset=1` hardcoded) and generic `xen_pt_word_reg_write`, passing guest `PowerState` (`D0..D3hot`) writes directly through `xen-pcifront` -> dom0 `xen-pciback` `pm_ctrl_write()` -> physical `pci_set_power_state()` with zero QEMU/Xen coordination. A guest can place hardware into `D3hot` (breaking Xen `msi_set_mask_bit()` MMIO writes while `PCI_COMMAND_MEMORY` stays 1) and on `NoSoftRst-` PCIe hardware trigger a `D3hot -> D0` hardware soft reset clearing physical `PCI_COMMAND_MEMORY` and BARs — bridging directly into the `XL-055` (`X44-0147R-04`) MSI-X masking defect from an unprivileged HVM guest under `permissive=0`.
- **Dedup & Next Step:** Distinct from `EXP-U71` (libxl QMP bool plumbing only), `QubesOS/qubes-issues#11403` (Qubes patch `0005` save-back bug), and `XL-055` (tested PV64 `xen-pcifront` -> `xen-pciback` directly without Qubes' `power_mgmt.patch`). Requires bare-metal PCIe/S0ix live verification and second-family review.

---

## `queue-p2-sec` (19 items — all `needs-second-family-or-live`)

### 1. Row 45 — `Q44-G-0126-01` (`qubes-core-admin/qubes/storage/zfs.py:2419`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`r44 zfs.py:2419-2446`, `r43:2425-2452`).
- **Boundary & Precondition:** `guest (prior session) -> guest (post-restart session)` breaking `snap_on_start` root immutability and named-DispVM disposability on opt-in ZFS storage pools after an unclean stop (host power loss/crash or `StoragePoolException` caught in `on_domain_stopped`).
- **Mechanism:** Unlike `lvm.py:808` (`if not self.save_on_stop or not self.is_dirty():`) and `file.py:311` (`is_dirty()` returns `False` for `snap_on_start`), `ZFSVolume.start()` skips `_wipe_and_clone_from(self.source)` whenever `org.qubes:dirty` remains `"on"`. Compromised AppVM root modifications or named DispVM (`sys-net`/`sys-usb`/`sys-firewall`) root+private modifications survive restart.
- **Notes:** Consolidate with parallel `r43` twin `skipped-med-nodup.tsv` Row 118 (`Q43-D-0073-01`).

### 2. Row 46 — `Q44-G-0128-02` (`qubes-core-admin/qubes/tools/qmemmand.py:171`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`r44 qmemmand.py:146-177`, `r43:144-175`).
- **Boundary & Precondition:** `guest -> dom0` (`qmemmand` availability DoS on default installs from any running qube with `maxmem > 0`).
- **Mechanism:** Single-threaded `XSWatcher.watch_loop()` reads XenStore watch events one by one without coalescing or per-domain rate limiting and invokes `meminfo_changed()` -> `GLOBAL_LOCK` -> `refresh_meminfo()` -> `do_balance()`. Rapid writes to guest-owned `/local/domain/<domid>/memory/meminfo` (or child keys) contend on `GLOBAL_LOCK` with `QMemmanReqHandler` (`qvm-start`) and backlog `@introduceDomain`/`@releaseDomain` handling.
- **Notes:** Distinct from `ADV:06`/`Q44-G-0128-01` (310-digit `OverflowError`), withdrawn `#1006` (`is_balance_req_significant` surplus term), and `Q44-G-0115-04/05` (balloon donor checks). Consolidate with parallel `r43` twin `skipped-med-nodup.tsv` Row 119 (`Q43-D-0076-01`).

### 3. Row 50 — `Q44-G-0136-03` (`qubes-core-admin/qubes/vm/qubesvm.py:1790`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=no` (`r43 qubesvm.py:1762` calls `pMSuspendForDuration` directly without `change_libvirt_state`).
- **Boundary & Precondition:** `guest (any HVM qube, including default sys-net/sys-usb) -> dom0` host-suspend availability DoS on R4.4.
- **Mechanism:** `QubesVM.suspend()` (`r44 qubesvm.py:2172`) enters `async with self.change_libvirt_state(event="PMSUSPENDED"):` with `timeout=None` inside `internal.SuspendPre`'s untimed `asyncio.wait(coros)` (`internal.py:371-373`). `_domain_stopped_coro()` (`qubesvm.py:1978-1980`) only resolves `"STOPPED"`, never `"PMSUSPENDED"`. An HVM guest that ignores ACPI S3 or powers off/crashes hangs host suspend indefinitely while all other qubes remain paused.
- **Notes:** Absorbs internal duplicate Row 51 (`Q44-G-0137-04`). Distinct from B9 `Q44-G-0137-02 + Q43-D-0056-02` (`qubes.SuspendPre` raising `QubesVMError` at `:2152`).

### 4. Row 52 — `Q44-G-0140-02` (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:181`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`r44 dvmtemplate.py:181-203,556-557,607-628`; `r43:181-203,516-517,567-588`).
- **Boundary & Precondition:** `paranoid-restore @tag:backup-restore-mgmt (default 85-admin-backup-restore.policy:18) or delegated Admin API -> dom0 qubesd` availability/coroutine leak.
- **Mechanism:** `on_feature_pre_set_preload_dispvm_delay()` only calls `float(value)`, accepting `"nan"`, `"inf"`, `"-inf"`, and `"1e308"`. In Python 3, `await asyncio.sleep(abs(delay))` (`r44:557`, `r43:517`) suspends indefinitely for `nan`, `inf`, and `1e308` without raising, wedging preload refill coroutines in `qubesd`.
- **Notes:** Distinct from `VAR-13` (`preload-dispvm-threshold`/`preload-dispvm-max`). Consolidate with parallel `r43` twin `skipped-med-nodup.tsv` Row 123 (`Q43-D-0087-02`).

### 5. Row 55 — `Q44-G-0142-02` (`qubes-core-admin/qvm-tools/qvm-sync-clock:69`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`qvm-sync-clock` identical in both trees; `qubes/firewall.py:242-245,510-561`).
- **Boundary & Precondition:** `compromised clockvm (default sys-net) -> dom0 hardware RTC & sys-firewall temporary-rule expiration`.
- **Mechanism:** `qvm-sync-clock:69-78` only rejects timestamps `<= 2022-07-10T17:08:31` with no backward-step or far-future cap and writes the jumped time to hardware RTC via `/sbin/hwclock --systohc`. Jumping dom0 back to July 2022 prevents `qubes/firewall.py:Expire.expired` (wall-clock `datetime.datetime.now()`) from expiring temporary allow rules for years across reloads/reboots.
- **Notes:** Partial overlap with `EXP-U73` (which noted missing jump bounds in the Whonix `sdwdate` context without filing a `qubes-core-admin` issue/PR); distinct from `#1016`/`#11373` hang. Second-family review needed on Qubes' threat-model boundary for `clockvm`.

### 6. Row 56 — `Q44-G-0147-03` (`qubes-core-agent-linux/network/vif-route-qubes:224`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`vif-route-qubes` and `qubes-antispoof.nft` identical in both trees).
- **Boundary & Precondition:** `compromised upstream NetVM (sys-net) -> downstream AppVM` across `sys-firewall` (QSB-056 anti-spoofing regression on overlapping VM restart / NetVM bounce).
- **Mechanism:** `vif-route-qubes:224-225` issues a non-refcounted `nft delete element $ipt qubes downstream { $addr }` on `offline`. When `vif<new>.0 online` and `vif<old>.0 offline` overlap for the same IP (anticipated by `vif-route-qubes:102-109`), `vif<old>.0 offline` deletes `$addr` from `@downstream`, disabling uplink anti-spoofing (`qubes-antispoof.nft:14,40`) for the active VM and causing the subsequent `vif<new>.0 offline` `nft delete` to abort under `set -e` before route cleanup.

### 7. Row 59 — `Q44-G-0159-06` (`qubes-core-agent-linux/qubesagent/firewall.py:569`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`firewall.py:562-598` identical in both trees; dom0 `qubes/firewall.py:341-370` permits both rule combinations).
- **Boundary & Precondition:** `AppVM -> NetVM/ProxyVM` firewall fail-open on custom rules combining `specialtarget=dns` with a port range covering 53 (e.g. `drop proto=udp dstports=1-1024 specialtarget=dns`) or `proto=icmp`.
- **Mechanism:** `NftablesWorker.prepare_rules()` (`firewall.py:569-574`) checks `if dstports not in ('53', None): continue`, silently skipping any port-range rule (such as `1-1024` or `53-54`) and failing open for `drop` rules; for `proto=icmp specialtarget=dns`, it sets `dstports = '53'` and emits invalid `icmp dport 53` nftables syntax, triggering `RuleApplyError`.
- **Notes:** Linux `qubes-core-agent-linux` counterpart distinct from `mirage/qubes-mirage-firewall#238/#242` and merged `qubes-core-agent-linux#704` (`conntrack_drop`).

### 8. Row 60 — `Q44-G-0159-07` (`qubes-core-agent-linux/qubesagent/firewall.py:354`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`firewall.py:145-154,354-362,400-402` identical in both trees).
- **Boundary & Precondition:** `upstream NetVM or remote authoritative DNS server (for any qube's dsthost= rule) -> sys-firewall` availability and stale-rule stall.
- **Mechanism:** Single-threaded `qubes-firewall` runs synchronous blocking `socket.getaddrinfo()` (`:146,556`), so a blackholed/stalled DNS query blocks firewall rule updates and temporary-rule expirations for all qubes sharing `sys-firewall` while leaving stale chains in place; `sd_notify('READY=1')` (`:354`) also runs before initial `handle_addr()` (`:359`) and `update_connected_ips()` (`:361-362`).
- **Notes:** Distinct from `forwarding-waits-for-firewall` (service startup failure) and `Q44-G-0159-02/03`.

### 9. Row 62 — `Q44-G-0162-03` (`qubes-desktop-linux-common/qubesappmenus/receive.py:140`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`receive.py:140-158` identical in both trees).
- **Boundary & Precondition:** `guest -> dom0/GuiVM` availability hang on `qvm-sync-appmenus <vm>` pull path (invoked manually or automatically by untimed `on_template_postinstall` at `qubesappmenusext/__init__.py:275`).
- **Mechanism:** `get_appmenus()` reads up to `appmenus_line_count` (`100000`) lines from `p.stdout` and then calls `p.wait()` (`:152`) **before** `p.stdout.close()` (`:153`), while never draining `p.stderr`. An untrusted VM emitting `100000` lines plus >64 KiB (or writing >64 KiB to `stderr`) deadlocks `qrexec-client` and `qvm-sync-appmenus` indefinitely.
- **Notes:** Distinct from B3 `Q44-G-0162-01` (ReDoS/RAM) and `entry-points-2026-12-17` `Q44-G-0162-02` (icon disk DoS).

### 10. Row 63 — `Q44-G-0163-05` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:163`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (`r44 qubesappmenusext/__init__.py:158-242`, `r43:158-228`).
- **Boundary & Precondition:** `paranoid-restore @tag:backup-restore-mgmt (default 85-admin-backup-restore.policy:18,20) or opt-in GuiVM -> dom0` process/RAM exhaustion.
- **Mechanism:** Handlers for `label`, `provides_network`, `template_for_dispvms`, `guivm`, `appmenus-dispvm`, `menu-items`, and `internal` unconditionally call `asyncio.ensure_future(self.update_appmenus(vm))` (spawning dom0 `qvm-appmenus` subprocesses) even on no-op writes with no deduplication or concurrency limit.
- **Notes:** Distinct from HI-1 Row 32 `Q44-G-0163-02` (`guivm` self-assignment stdio OOM/deadlock) and `Q44-G-0163-01/03/04`. Consolidate with parallel `r43` twin `skipped-med-nodup.tsv` Row 130 (`Q43-D-0099-04`).

### 11. Row 65 — `Q44-G-0169-02` (`qubes-app-linux-split-gpg2/splitgpg2/__init__.py:424`) — `needs-second-family-or-live`
- **Trees:** `r44=yes`, `r43=yes` (single `main` branch shared by R4.3 and R4.4; `splitgpg2/__init__.py:328-357,416-432`).
- **Boundary & Precondition:** `Split-GPG2 client guest -> VaultVM` key-revocation/passphrase isolation and concurrent keyring rebuild race (default `qubes-auto-keyring` mode).
- **Mechanism:** `load_config()` (`:424-431`) checks only `os.stat(self.source_keyring_dir).st_mtime <= os.stat(self.gnupghome).st_mtime` (top-level `~/.gnupg`). Deleting a secret subkey or changing its passphrase modifies `~/.gnupg/private-keys-v1.d/` without updating `~/.gnupg`'s `st_mtime`, leaving the deleted/old-passphrase secret subkey active in `qubes-auto-keyring` for untrusted clients. When a rebuild does run, `setup_subkey_keyring()` (`:328-357`) executes `shutil.rmtree(self.gnupghome)` without locking or stopping `gpg-agent` and ignores `exporter`/`importer` return codes.

### 12. Row 67 — `Q43-D-0006-03` (`qubes-gui-daemon/gui-daemon/xside.c:3500`) — `needs-second-family-or-live`
- **Trees:** `r43=yes`, `r44=yes` (`r43 xside.c:250-279,3492-3521`, `r44:250-279,3746-3775`; `xside.h:63 #define MAKE_X11_ERRORS_FATAL`).
- **Boundary & Precondition:** `guest (AppVM A) -> peer qube GUI (AppVM B qubes-guid crash)` on default GUI installs.
- **Mechanism:** `should_keep_on_top()` calls `XGetWindowAttributes()`, which pipelines `X_GetWindowAttributes` + `X_GetGeometry`. While libX11 swallows the paired `X_GetGeometry` `BadDrawable` when the window was destroyed *before* `X_GetWindowAttributes`, destroying an attacker root-child window *between* `X_GetWindowAttributes` (succeeds, leaving `state->attr != NULL`) and `X_GetGeometry` (across an Xorg smart-scheduler quantum during a large `restack_windows()` scan) delivers `X_GetGeometry` `BadDrawable` to `x11_error_handler()`, which only exempts `X_GetWindowAttributes`/`BadWindow` and executes `exit(1)` under `MAKE_X11_ERRORS_FATAL`.
- **Notes:** Needs live Xorg preemption probability test; trivial fix (`xcb_get_window_attributes()` or also exempting `X_GetGeometry`/`BadDrawable`).

### 13. Row 70 — `Q43-D-0008-02` (`qubes-gui-daemon/gui-daemon/xside.c:5067`) — `needs-second-family-or-live`
- **Trees:** `r43=yes`, `r44=yes` (`r43 xside.c:4921-4925,5067-5117`, `r44:5210-5214,5356-5406`).
- **Boundary & Precondition:** `guest -> dom0/GuiVM` privilege-boundary hardening and process/log DoS on default GUI installs.
- **Mechanism:** Setuid-root `/usr/bin/qubes-guid` (`4750 root:qubes`) invokes guest-facing `libvchan_client_init(ghandles.domid, 6000)` under `EUID == 0` before calling `setgid()`/`setuid()` (`r43:5074-5081`, `r44:5363-5370`), and `restart_guid()` re-execs `/usr/bin/qubes-guid` with no backoff/limit on every guest vchan EOF, repeatedly re-entering `EUID == 0` startup, forking `system("/usr/bin/qubesdb-write ... setxkbmap -print")`, and churning Xorg/XenStore/logs.
- **Notes:** Distinct from `ADV:27` (local `-p` cardinal overflow) and PILOT `Q44-G-0013-01` (vchan UAF).

### 14. Row 72 — `Q43-D-0011-06` (`qubes-gui-daemon/window-icon-updater/icon-receiver:122`) — `needs-second-family-or-live`
- **Trees:** `r43=yes`, `r44=yes` (`r43 icon-receiver:120-128,291-377`, `r44:132-140,303-404`).
- **Boundary & Precondition:** `guest -> dom0/GuiVM` availability DoS under default `90-default-gui-daemon.policy:14` (`qubes.WindowIconUpdater * @anyvm dom0 allow`), persisting in `r44` even with `MAX_CONNECTIONS_PER_DOMAIN = 2`.
- **Mechanism:** Every reconnect runs synchronous `get_color()` -> `self.app.domains.refresh_cache(force=True)` (`admin.vm.List`) + `vm.label.color` on the single asyncio event loop plus unthrottled `log.info()` writes to `~/.xsession-errors`, and continuous `2048x2047` icon streams block the event loop in synchronous numpy `icon.tint()` (~160-200 MiB transient allocations per icon).
- **Notes:** Distinct from HI-2 Row 40 (`Q43-D-0011-02`, `r43`-only missing connection cap) and `Q43-D-0011-01/03/04`.

### 15. Row 73 — `Q43-D-0012-01` (`qubes-core-qrexec/agent/qrexec-agent-data.c:91`) — `needs-second-family-or-live`
- **Trees:** `r43=yes`, `r44=yes` (`qrexec-agent-data.c:91-136` identical in both trees).
- **Boundary & Precondition:** `cross-qube RPC` availability DoS (`compromised peer qube -> victim qube & victim's dom0 qrexec-daemon`) on any allowed peer RPC.
- **Mechanism:** After `qubes_wait_for_vchan_connection_with_timeout(..., 120)` completes when the peer connects, `handle_handshake()` calls blocking `libvchan_send()`/`libvchan_recv()` with no timeout. A peer that connects and withholds `MSG_HELLO` pins an agent child process, `connection_info` slot, and dom0 `used_vchan_ports` slot indefinitely.
- **Notes:** Distinct from B5 `Q44-G-0030-01` (dom0 `handle_agent_hello`) and B9 `Q43-D-0012-03` (timeout close leak). Consolidate with parallel `r44` twin `skipped-med-nodup.tsv` Row 10 (`Q44-G-0023-01`).

### 16. Row 75 — `Q43-D-0017-04` (`qubes-core-qrexec/daemon/qrexec-daemon.c:501`) — `needs-second-family-or-live`
- **Trees:** `r43=yes`, `r44=yes` (`qrexec-daemon.c:479-516` identical in both trees).
- **Boundary & Precondition:** `cross-qube RPC` availability DoS (`compromised AppVM/TemplateVM -> shared target qube such as sys-net, sys-whonix, vault, or sys-gui`).
- **Mechanism:** `allocate_vchan_port()` shares a single 128-slot parity-scoped half-table (`MAX_CLIENTS = 256`, `step = 2`) across all peer qubes with no per-source quota. One compromised qube holding 128 allowed RPC connections (e.g. `qubes.UpdatesProxy`, `qubes.Gpg2`, or parked handshakes via Row 73) blocks all other qubes from calling that target.
- **Notes:** Consolidate with parallel `r44` twin `skipped-med-nodup.tsv` Row 13 (`Q44-G-0030-04`).

### 17. Row 76 — `Q43-D-0019-02` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1806`) — `needs-second-family-or-live`
- **Trees:** `r43=yes`, `r44=yes` (`r43 qrexec-daemon.c:1806-1807`, `r44:1799-1800`).
- **Boundary & Precondition:** `guest -> dom0` (`qrexec-daemon` availability DoS on default installs from any running qube).
- **Mechanism:** `main()` loops unconditionally in `while (libvchan_data_ready(vchan)) handle_message_from_agent();`, allowing a guest streaming control-vchan messages to permanently starve `SIGTERM`, `reap_children()`, and local dom0/peer `qrexec-client` sockets.
- **Notes:** Distinct from HI-2 Row 47 (`Q43-D-0019-01`, `ppoll` `SIGCHLD` starvation at `:1753`), though closely related; mirrors HI-1 Row 11 (`Q44-G-0057-01` in `qubesdb-daemon`). Consolidate with parallel `r44` twin `skipped-med-nodup.tsv` Row 14 (`Q44-G-0032-01`).

### 18. Row 82 — `Q43-D-0027-01` (`qubes-core-qrexec/qrexec/policy/parser.py:1875`) — `needs-second-family-or-live`
- **Trees:** `r43=yes`, `r44=yes` (`r43 parser.py:1873-1896`, `r44:1906-1929`).
- **Boundary & Precondition:** `guest -> target qube` qrexec policy bypass when custom policy places a higher-precedence `target=` redirect or `user=`/`autostart=no`/`notify=` constraint above a fallback `ask` rule (and the user picks that target in the prompt).
- **Mechanism:** `AbstractPolicy.collect_targets_for_ask()` iterates rules in reverse order and unions allowed/asked targets without subtracting targets redirected away by a higher-precedence `target=` rule or tracking per-target `user=`/`autostart=`/`notify=` constraints. Selecting the target in `AskResolution.handle_user_response()` applies the fallback `ask` rule's parameters instead, bypassing both `target=` redirection and `user=`/`autostart=no` restrictions.
- **Dedup Note:** Matches the net-new `SUB3a/3b` sub-claim reproduced on both `r43` and `r44` in `QUBES-HARNESS-BATCH8/work/h04_q44_g_0046_03.log` (which `QUBES-CLAIM-AUDIT-B8-ASTRA` skipped because `Q44-G-0046-03` parts 1-2 duplicated `ADV:20`, so this net-new policy bypass never entered `live-qubes-queue.tsv`).

### 19. Row 83 — `Q43-D-0029-01` (`qubes-core-qrexec/qrexec/tools/qubes_policy_admin.py:49`) — `needs-second-family-or-live`
- **Trees:** `r43=yes`, `r44=yes` (`r43 qubes_policy_admin.py:49`, `r44:56`).
- **Boundary & Precondition:** `opt-in read-only/restricted policy-admin qube (include/admin-policy-ro) -> dom0` OOM DoS.
- **Mechanism:** `qubes_policy_admin.py` executes unbounded `payload = sys.stdin.buffer.read()` as root in dom0 before `PolicyAdmin.handle_request()` checks whether the invoked read-only method (`policy.List`, `policy.Get`, `policy.GetFiles`, etc.) enforces `no_payload=True`.
- **Notes:** Consolidate with parallel `r44` twin `skipped-med-nodup.tsv` Row 21 (`Q44-G-0050-04`).

---

## `bug-note` (2 items — all `needs-second-family-or-live`)

| Row | Lead ID | Tree | Location | Other tree | Summary |
|---:|---|---|---|---|---|
| 48 | `Q44-G-0133-03` | `r44` | `qubes-core-admin/qubes/vm/dispvm.py:1174` | `no` | `needs-second-family-or-live`: R4.4-only race between `DispVM.cleanup()` and `DispVM.start()` awaiting `_update_ephemeral_storage()` before `startup_lock`, plus `dispvm.py:1206-1212` silently returning `None` instead of re-raising when domain was removed (no isolation break; distinct from `#1045` and HI-1 Row 23 `Q44-G-0133-01`). |
| 71 | `Q43-D-0011-05` | `r43` | `qubes-gui-daemon/window-icon-updater/icon-receiver:184` | `yes` | `needs-second-family-or-live`: `_unpack_int32_array()` returns `list` on empty reply vs `tuple` otherwise, raising `TypeError` (`tuple += list`) if `_NET_CLIENT_LIST` shrinks across 512 windows between split `GetProperty` calls, plus uncollected XCB cookies on `WindowError`/`watch_window` (low impact reliability/leak bug). |

---

## `duplicate` (21 items)

| Row | Lead ID | Location | Other tree | Duplicate of |
|---:|---|---|---|---|
| 47 | `Q44-G-0132-07` | `qubes-core-admin/qubes/vm/dispvm.py:664` | `no` | `Q44-G-0137-01` (`live-qubes-queue.tsv` P1 / B5) |
| 49 | `Q44-G-0134-02` | `qubes-core-admin/qubes/vm/qubesvm.py:84` | `yes` | `ADV:11` / `phase1/core-admin.md M3` / HI-2 Rows 50, 72 (`Q43-D-0037-01`, `Q44-S-0018-01`) |
| 51 | `Q44-G-0137-04` | `qubes-core-admin/qubes/vm/qubesvm.py:2172` | `no` | Row 50 (`Q44-G-0136-03`) — internal duplicate |
| 53 | `Q44-G-0140-03` | `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:357` | `no` | `Q44-G-0132-06` (`live-qubes-queue.tsv` P2 / HI-1 Row 22) |
| 57 | `Q44-G-0156-03` | `qubes-core-agent-linux/qubes-rpc/vm-log.c:255` | `no` | `AUDIT:exp-u36-2026-12-14` / `Q44-G-0156-01` / `EXP-U63` (B6) |
| 58 | `Q44-G-0159-05` | `qubes-core-agent-linux/qubesagent/firewall.py:333` | `yes` | `ADV:41` (IPv6 RDNSS `%iface` fail-open in `dns_addresses()`) |
| 61 | `Q44-G-0161-02` | `qubes-desktop-linux-common/qubesappmenus/__init__.py:847` | `yes` | `Q44-G-0163-01 + Q43-D-0099-01` (`live-qubes-queue.tsv` P1 / B6); HI-2 Row 70 (`Q43-D-0098-03`) |
| 64 | `Q44-G-0166-02` | `qubes-app-linux-split-gpg/src/gpg-common.h:208` | `yes` | `ADV:07` (`--trust-model tofu/classic/pgp` VaultVM `tofu.db`/`trustdb.gpg` poisoning) |
| 66 | `Q43-D-0005-02` | `qubes-gui-daemon/gui-daemon/xside.c:2297` | `yes` | `GUID-01` (`G1D`/`G1E` in `input-diversion-2026-12-18.md`); `Q44-G-0009-02` |
| 68 | `Q43-D-0007-02` | `qubes-gui-daemon/gui-daemon/xside.c:3750` | `yes` | `U10-01` (`window-dump-grant-cap`); HI-1 Row 2 (`Q44-G-0011-01`) |
| 69 | `Q43-D-0008-01` | `qubes-gui-daemon/gui-daemon/xside.c:4886` | `yes` | `Q44-G-0013-01` (BATCH1 / PILOT `code-note`); `audit/phase1/gui-daemon.md:134` |
| 74 | `Q43-D-0013-02` | `qubes-core-qrexec/agent/qrexec-agent.c:706` | `yes` | `Q44-G-0024-01` (`live-qubes-queue.tsv` P2 / B7) |
| 77 | `Q43-D-0023-01` | `qubes-core-qrexec/qrexec/client.py:90` | `yes` | `Q44-G-0050-01` (`live-qubes-queue.tsv` P2 / B5 #11a) |
| 78 | `Q43-D-0025-03` | `qubes-core-qrexec/qrexec/policy/parser.py:441` | `yes` | `Q44-G-0044-01` (B8 duplicate of `ADV:04` / `history.tsv:236`) |
| 79 | `Q43-D-0025-04` | `qubes-core-qrexec/qrexec/policy/parser.py:554` | `yes` | `Q44-G-0044-03` (B10, verdict `refuted` — expected by `test_100_match_single`) |
| 80 | `Q43-D-0026-01` | `qubes-core-qrexec/qrexec/policy/parser.py:1406` | `yes` | `Q44-G-0045-02` (`live-qubes-queue.tsv` P2 / B5) |
| 81 | `Q43-D-0026-02` | `qubes-core-qrexec/qrexec/policy/parser.py:1634` | `yes` | `Q44-G-0046-01` (B10 / `EXP-U17-02`) + `Q44-G-0046-02` (B12 #6 / `phase1/qrexec.md:147`) |
| 84 | `Q43-D-0030-02` | `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument:130` | `yes` | `Q44-G-0052-01` (`live-qubes-queue.tsv` P2 / B5 #11b) |
| 86 | `Q43-D-0038-01` | `qubes-core-admin/qubes/app.py:614` | `yes` | `Q44-G-0090-01` (B4, verdict `refuted`); preload/restore variant `Q44-G-0140-01` (`live-qubes-queue.tsv` P1) |
| 87 | `Q43-D-0038-02` | `qubes-core-admin/qubes/app.py:711` | `yes` | `Q44-G-0090-02` (B10, `confirmed-source [bug:low]`) |
| 88 | `Q43-D-0039-01` | `qubes-core-admin/qubes/app.py:1198` | `yes` | `Q43-D-0056-05` (HI-2 Row 54 `queue-p2-sec`); MED Row 37 (`Q44-G-0107-02`) |
