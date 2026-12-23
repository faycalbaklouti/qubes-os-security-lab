# Security Audit Findings: Q43-D-0088

Chunk: `Q43-D-0088` (`qubes-core-admin/qubes/vm/mix/net.py:1-788`, tree `r43`, 51 functions).

---

## LEAD Q43-D-0088-01 | qubes-core-admin/qubes/vm/mix/net.py:407 | Compromised guest bypasses deferred NetVM detach/reassignment on unpause by stopping qrexec-agent

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0` (isolation / network-disconnection bypass across VM pause/unpause).
  - Call chain:
    1. Guest disconnects or stops `qrexec-agent` (e.g., `systemctl stop qubes-qrexec-agent` or closing the vchan), causing dom0's `qrexec-daemon` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1793-1798` -> `handle_agent_restart` at `qrexec-daemon.c:1601-1606`) to unlink `/var/run/qubes/qrexec.<name>` and wait in `libvchan_client_init` (`qrexec-daemon.c:1648`).
    2. User/admin pauses the qube (`QubesVM.pause`, `qubes/vm/qubesvm.py:1776-1785`), then disconnects it from the network (`qvm-prefs <vm> netvm ""`) or switches it to a Tor/restricted NetVM (`sys-whonix`).
    3. `NetVMMixin.on_property_pre_set_netvm` (`qubes/vm/mix/net.py:617-623`) sees `self.is_paused() == True`, stores the old NetVM name in `self.features["deferred-netvm-original"]`, and returns without calling `self.detach_network()`.
    4. `NetVMMixin.on_property_set_netvm` (`qubes/vm/mix/net.py:640-656`) updates `oldvalue.reload_connected_ips()`, skips `attach_network()` because `self.is_paused()` is true (or returns early at `net.py:644` when `newvalue is None`), leaving the live Xen `vif` still attached to the old NetVM.
    5. User/admin unpauses the qube (`QubesVM.unpause`, `qubes/vm/qubesvm.py:1823-1833` -> `self.libvirt_domain.resume()` at `qubesvm.py:1830` -> `await self.fire_event_async("domain-unpaused")` at `qubesvm.py:1831`; or external libvirt resume via `qubes/app.py:1628-1635`).
    6. `NetVMMixin.on_domain_unpaused_net` (`qubes/vm/mix/net.py:401-409`) checks `if not self.is_fully_usable(): return`. `QubesVM.is_fully_usable()` (`qubes/vm/qubesvm.py:2561-2575`) calls `self.is_qrexec_running()` (`qubesvm.py:2549-2559`), which checks `os.path.exists("/var/run/qubes/qrexec.%s" % name)`. Because the guest closed qrexec, this returns `False`.
    7. `on_domain_unpaused_net` returns silently without calling `apply_deferred_netvm()`, leaving the guest permanently attached to its old NetVM while `qvm-prefs` reports `netvm=None` (or the new NetVM).

- **Attacker control, vulnerable code, and failure mode**:
  - The compromised guest controls its own `qrexec-agent` process and vchan connection, as well as when it stops/restarts `qrexec-agent`.
  - Vulnerable code (`qubes-core-admin/qubes/vm/mix/net.py:401-409`):
    ```python
    @qubes.events.handler("domain-unpaused")
    async def on_domain_unpaused_net(
        self, event, **kwargs
    ):  # pylint: disable=unused-argument
        """Check for deferred netvm changes in case qube was paused while
        changes happened."""
        if not self.is_fully_usable():
            return
        await self.apply_deferred_netvm()
    ```
  - What goes wrong:
    1. **Permanent bypass of NetVM disconnect/change**: Because `is_fully_usable()` depends on guest-controlled qrexec liveness (intended only to ignore the initial `domain-unpaused` fired during `QubesVM.start()` at `qubesvm.py:1567` before `start_qrexec_daemon()` at `qubesvm.py:1576`), any compromised guest that disconnects `qrexec-agent` causes `on_domain_unpaused_net` to bail out permanently. Even if the guest reconnects `qrexec-agent` later, no second `domain-unpaused` event fires, so `detach_network()` is never invoked, `deferred-netvm-original` remains stale, and the guest keeps its old `vif` and full network access through its old NetVM despite `qvm-prefs <vm> netvm` showing `None` or `sys-whonix`.
    2. **Post-resume leak window even with qrexec running**: `QubesVM.unpause()` (`qubesvm.py:1830-1831`) resumes guest vCPUs (`libvirt_domain.resume()`) *before* `domain-unpaused` calls `apply_deferred_netvm()` -> `detach_network()`. Because `detachDevice()` on Xen requires cooperative `xen-netfront` release (or waits until guest unplug), a compromised guest gets live execution time on the old NetVM before detachment takes effect, and can refuse or delay cooperative `xen-netfront` detach.
    3. **Secondary variant (`qubes/vm/dispvm.py:671-683`)**: `DispVM.on_domain_unpaused` uses the same `if self.is_preload and self.is_fully_usable():` guard; stopping `qrexec-agent` in a preloaded disposable before unpause would likewise skip `use_preload()` and its `apply_deferred_netvm()` call.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: Default Qubes OS 4.3 installation (`qrexec` feature enabled on normal Linux AppVMs/DispVMs). A compromised guest has stopped/disconnected `qrexec-agent` prior to being paused (or the guest detects pause/suspend/idle or runs without qrexec), and the user/admin changes its `netvm` (e.g., to `None` to isolate a suspected qube or to `sys-whonix`) while paused and then unpauses it. Also applies whenever a paused qube's NetVM shuts down (`on_domain_shutdown_net` -> `detach_network` at `net.py:473-487` sets `deferred-netvm-original`) and later restarts or the qube unpauses.
  - Note on `oldvalue` cleanup: When `netvm` was changed to `None`, `on_property_set_netvm` (`net.py:640-641`) calls `oldvalue.reload_connected_ips()`, which removes the VM from `/connected-ips` in `oldvalue`, but `vif-route-qubes offline` never ran, so `vifX.0`, its `qubes allowed` anti-spoofing entry, its route, and its `/qubes-firewall/<ip>/` rules all remain live in the old NetVM! Thus packets continue flowing out of the "disconnected" qube through the old NetVM.
  - Unverified assumption: Live Xen/libvirt behavior when `qrexec-agent` is stopped prior to `qvm-pause` / `qvm-prefs netvm ""` / `qvm-unpause` has not been executed in this source-only review.

- **Decisive observation for verification test**:
  - Start a networked Linux AppVM `vm1` connected to `sys-firewall`. Inside `vm1`, stop `qubes-qrexec-agent` and confirm `/var/run/qubes/qrexec.vm1` disappears in dom0 while `vm1` remains active. Pause `vm1` (`qvm-pause vm1`), set `qvm-prefs vm1 netvm ""`, confirm `deferred-netvm-original` is set to `sys-firewall`, then run `qvm-unpause vm1`. Observe that: (a) `qvm-prefs vm1 netvm` reports `None` and `deferred-netvm-original` is still `sys-firewall`; (b) `virsh domiflist vm1` still shows the Xen `vif` attached to `sys-firewall`; and (c) `vm1` can still send/receive network traffic (e.g., ping/TCP) through `sys-firewall` after unpausing.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `on_domain_unpaused_net`, `deferred-netvm-original`, `is_fully_usable`, and `apply_deferred_netvm`: **NEW** (no prior QSB, advisory, issue, or PR covers this).

- **Comparison with `r44`**:
  - Identical vulnerable code exists in `r44` at `qubes-core-admin/qubes/vm/mix/net.py:397-405` (`on_domain_unpaused_net`).

- **Cross-repo variant check (`qubesidx.py`)**:
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.on_domain_unpaused_net` and `qubesidx.py query 'domain-unpaused is_fully_usable deferred preload'`.
  - Checked top hits:
    - `r44:qubes-core-admin/qubes/vm/dispvm.py:846-858` (`DispVM.on_domain_unpaused`, `r43` lines 671-683): **Confirmed sibling variant** — gates `await self.use_preload()` (which calls `apply_deferred_netvm()`) on `if self.is_preload and self.is_fully_usable():`.
    - `r44:qubes-core-admin/qubes/vm/qubesvm.py:2237-2248` (`QubesVM.unpause`, `r43` lines 1823-1833): fires `domain-unpaused` after `libvirt_domain.resume()`.
    - `r44:qubes-core-admin/qubes/vm/qubesvm.py:3107-3121` (`QubesVM.is_fully_usable` / `on_domain_is_fully_usable`, `r43` lines 2561-2575): confirms `is_fully_usable()` solely checks `is_qrexec_running()`.

- **Confidence**: `high` — every step of the call chain (`qrexec-daemon.c:1605` socket unlink -> `qubesvm.py:2559` `os.path.exists` -> `net.py:407` early return -> `vif` never detached) is directly verified in source with zero ambiguous branches.

---

## LEAD Q43-D-0088-02 | qubes-core-admin/qubes/vm/mix/net.py:353,394 | Untrusted guest's `qubes.WaitForNetworkUplink` kills restarting NetVM, aborts sibling attachments, and can OOM dom0 `qubesd`

- **Trust boundary & call chain**:
  - Boundary: `guest -> dom0` and `guest -> peer qubes` (cross-boundary DoS: killing a shared NetVM during startup, leaving sibling downstream qubes disconnected, and exhausting dom0 `qubesd` memory).
  - Call chain A (NetVM startup crash & sibling DoS):
    1. A running guest `evil` has `deferred-netvm-original` set (for example, `evil` was paused while its NetVM `sys-firewall` shut down so `on_domain_shutdown_net` -> `detach_network` at `net.py:473-487` set `deferred-netvm-original`, or its `netvm` was changed while paused and `evil` was unpaused before `sys-firewall` started so `apply_deferred_netvm` returned early at `net.py:373-376`).
    2. `sys-firewall` starts (`QubesVM.start()`, `qubes/vm/qubesvm.py:1578-1580` -> `await self.fire_event_async("domain-start", ...)`).
    3. `NetVMMixin.on_domain_started_net` (`qubes/vm/mix/net.py:332-357`) iterates over `self.connected_vms` (`net.py:346`). When it reaches `evil`, `deferred_from` is not `None`, so it calls `await vm.apply_deferred_netvm()` (`net.py:353`) inside `try: ... except (qubes.exc.QubesException, libvirt.libvirtError):`.
    4. `NetVMMixin.apply_deferred_netvm` (`qubes/vm/mix/net.py:394-398`) runs `await asyncio.wait_for(self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root"), timeout=10)`.
    5. Inside `evil`, the compromised guest controls `/etc/qubes-rpc/qubes.WaitForNetworkUplink` (runs inside the guest as root). `evil` simply exits with a non-zero exit code (e.g., `exit 1`, raising `subprocess.CalledProcessError` in `run_service_for_stdio` at `qubesvm.py:1936-1939`) OR sleeps >10 seconds (raising `asyncio.TimeoutError`).
    6. Neither `subprocess.CalledProcessError` nor `asyncio.TimeoutError` inherits from `qubes.exc.QubesException` or `libvirt.libvirtError`. The exception escapes `on_domain_started_net` (`net.py:355`), aborts the `for vm in self.connected_vms:` loop (leaving all later downstream qubes unattached), propagates through `fire_event_async("domain-start")` (`qubes/events.py:244`) into `QubesVM.start()`'s `except Exception:` block (`qubes/vm/qubesvm.py:1582-1598`), which logs `"Start failed"`, emits `domain-start-failed`, and executes `await self.kill()` (`qubesvm.py:1595`) — **killing `sys-firewall`**.
  - Call chain B (dom0 `qubesd` OOM & leaked subprocess from any `apply_deferred_netvm` caller):
    1. Triggered via `on_domain_started_net` (`net.py:353`), `on_domain_unpaused_net` (`net.py:409`), or `DispVM.use_preload` (`qubes/vm/dispvm.py:911,921`).
    2. `apply_deferred_netvm` calls `self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root")` (`net.py:395-397`) without passing `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL`.
    3. `run_service_for_stdio` (`qubes/vm/qubesvm.py:1925-1935`) defaults to `stdout=PIPE, stderr=PIPE` and calls `await p.communicate()`, which reads unbounded bytes from stdout and stderr into Python `bytes` objects inside the single dom0 `qubesd` daemon process.
    4. The guest's `qubes.WaitForNetworkUplink` writes high-throughput data to stdout/stderr over vchan for up to 10 seconds before exiting (or timing out). On `asyncio.TimeoutError`, `asyncio.wait_for` cancels `p.communicate()` without calling `p.kill()`/`await p.wait()`, leaking the `qrexec-client` child process in dom0. (Note also that `on_domain_started_net` sequentially awaits `apply_deferred_netvm` for each connected VM, so a guest sleeping 10s also stalls NetVM startup.)
  - Call chain C (`DispVM.use_preload` broken state):
    - In `qubes/vm/dispvm.py:911,921`, `await self.apply_deferred_netvm()` is also unguarded against `TimeoutError`/`CalledProcessError`; a failure aborts before `del self.features["preload-dispvm-in-progress"]`, `self.app.save()`, and `domain-preload-dispvm-used`.

- **Attacker control, vulnerable code, and failure mode**:
  - A compromised guest has full root control inside its own VM and can modify `/etc/qubes-rpc/qubes.WaitForNetworkUplink` (or block the network uplink so the stock script exits `3`, which already raises `CalledProcessError` even without tampering!).
  - Vulnerable code (`qubes-core-admin/qubes/vm/mix/net.py:346-357` and `392-398`):
    ```python
        for vm in self.connected_vms:
            if not vm.is_running() or vm.is_paused():
                continue
            vm.log.info("Attaching network")
            try:
                deferred_from = vm.features.get("deferred-netvm-original", None)
                if deferred_from is not None:
                    await vm.apply_deferred_netvm()
                else:
                    vm.attach_network()
            except (qubes.exc.QubesException, libvirt.libvirtError):
                vm.log.warning("Cannot attach network", exc_info=1)
    ```
    ```python
        del self.features["deferred-netvm-original"]
        # Guarantee that uplink has been concluded (established or absent).
        await asyncio.wait_for(
            self.run_service_for_stdio(
                "qubes.WaitForNetworkUplink", user="root"
            ),
            timeout=10,
        )
    ```
  - Note the contrast with `qubes/ext/audio.py:109-116` (which passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL` and catches `subprocess.CalledProcessError`) and `qubes/vm/qubesvm.py:1744-1760` (`qubes.SuspendPre`, which explicitly catches both `subprocess.CalledProcessError` and `asyncio.TimeoutError`).
  - Even on a non-malicious guest whose uplink fails to come up within 3 seconds, the stock `/etc/qubes-rpc/qubes.WaitForNetworkUplink` exits `3`, raising `CalledProcessError` and **killing the NetVM that just started**! On a malicious guest, it is a deterministic trigger to kill `sys-firewall`/`sys-net` on restart or flood dom0 `qubesd` RAM via stdout/stderr.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: Default Qubes OS 4.3 installation. A running guest must have `deferred-netvm-original` set when its NetVM starts (for instance: user pauses the guest, shuts down or restarts the NetVM, unpauses the guest while NetVM is down, then starts the NetVM; or changes the paused guest's NetVM, unpauses it while the new NetVM is stopped, and then starts the new NetVM). For the dom0 `qubesd` stdout/stderr memory-exhaustion trigger (Call chain B), *any* deferred NetVM application (`qvm-pause` -> change netvm -> `qvm-unpause`, or `NetVM` restart) suffices.
  - Note: Even a legitimate guest that has `qrexec` disabled/unavailable raises `QubesVMError` (caught in `on_domain_started_net`, uncaught in `on_domain_unpaused_net`), whereas a guest with `qrexec` running that exits non-zero or times out raises `CalledProcessError`/`TimeoutError`, which kills the NetVM.
  - Unverified assumption: Exact vchan throughput into `qubesd` during the 10-second `wait_for` window (to quantify peak dom0 RAM growth before timeout) has not been measured live in this source-only review.

- **Decisive observation for verification test**:
  - Start `sys-firewall`, `vm-evil`, and `vm-victim` (both using `sys-firewall`). Inside `vm-evil`, replace `/etc/qubes-rpc/qubes.WaitForNetworkUplink` with `#!/bin/sh\nexit 1` (or `sleep 15`). Pause `vm-evil`, force-shutdown `sys-firewall` (`qvm-shutdown --force sys-firewall` so `vm-evil` gets `deferred-netvm-original=sys-firewall`), unpause `vm-evil` (so `apply_deferred_netvm` returns early at line 376 because `sys-firewall` is halted), and run `qvm-start sys-firewall`. Observe that `qvm-start sys-firewall` fails with `CalledProcessError` (or `TimeoutError`), `QubesVM.start()` kills `sys-firewall`, and `vm-victim` never gets its network attached. For memory exhaustion, have `qubes.WaitForNetworkUplink` stream data to stdout (e.g. `dd if=/dev/zero bs=1M count=1024`) and observe `qubesd` RSS spiking by ~1 GB in dom0 during `qvm-unpause vm-evil`.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `WaitForNetworkUplink`, `apply_deferred_netvm`, and `on_domain_started_net`: **NEW** (not reported in any QSB, advisory, issue, or PR).

- **Comparison with `r44`**:
  - Identical vulnerable code exists in `r44` at `qubes-core-admin/qubes/vm/mix/net.py:328-353` (`on_domain_started_net`) and `355-395` (`apply_deferred_netvm`).

- **Cross-repo variant check (`qubesidx.py`)**:
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.apply_deferred_netvm` and `qubesidx.py query 'asyncio.wait_for run_service_for_stdio CalledProcessError TimeoutError'`.
  - Checked top hits:
    - `r44:qubes-core-admin/qubes/vm/dispvm.py:648-694` (`DispVM.wait_operational_preload`): wraps `run_service_for_stdio` in `asyncio.wait_for`, catches `TimeoutError` and `CalledProcessError` (converting to `QubesException`), but also buffers unbounded guest stdout/stderr into `qubesd` memory without cap.
    - `r43:qubes-core-admin/qubes/vm/qubesvm.py:1744-1760` (`suspend`) and `1798-1816` (`resume`): catch `CalledProcessError` and `TimeoutError`, but also omit `DEVNULL`/size cap on guest `stdout`/`stderr` in `run_service_for_stdio` (and `qubes/ext/pci.py:506-510`, `qubes/storage/__init__.py:709-712` similarly lack caps).
    - `r43:qubes-core-admin/qubes/ext/audio.py:109-116`: correctly passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL` and catches `CalledProcessError`.

- **Confidence**: `high` — exception inheritance (`CalledProcessError` / `TimeoutError` not subclasses of `QubesException`/`libvirtError`), `QubesVM.start()`'s kill-on-exception handler (`qubesvm.py:1582-1598`), and `run_service_for_stdio`'s unbounded `PIPE` buffering (`qubesvm.py:1925-1934`) are directly confirmed in source.

---

## LEAD Q43-D-0088-03 | qubes-core-admin/qubes/vm/mix/net.py:690 | Dead `feature-pre-set:net.fake-*` validators enable cross-qube `qubes-firewall` nftables crash/injection, `vif-qubes-nat.sh` nft injection, and HVM stubdom cmdline injection

- **Trust boundary & call chain**:
  - Boundary: `backup-restore-mgmt / delegated admin qube -> NetVM/FirewallVM (all downstream qubes) and stubdom/dom0 XML`.
  - Call chain:
    1. A paranoid backup restore DisposableVM (tagged `backup-restore-mgmt` parsing an untrusted backup, authorized by default policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:15`: `admin.vm.feature.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`) or any delegated admin/management qube calls `admin.vm.feature.Set+net.fake-ip` (or `net.fake-gateway` / `net.fake-netmask`) with a crafted printable ASCII payload (accepted by `qubes/api/admin.py:1184`, regex `\A[\x20-\x7E]*\Z`).
    2. `qubes/features.py:71,79` fires `"domain-feature-pre-set:net.fake-ip"` (with kwargs `feature=key, value=value`) and `features.py:87,94` fires `"domain-feature-set:net.fake-ip"`.
    3. `NetVMMixin.on_feature_pre_set_net_fake_ip` (`net.py:690-696`), `on_feature_pre_set_net_fake_gw` (`net.py:698-704`), and `on_feature_pre_set_net_fake_nm` (`net.py:706-715`) are registered on nonexistent event names `"feature-pre-set:net.fake-*"` with wrong parameter names `(self, event, name, newvalue, oldvalue=None)`. None of the three validators ever executes, so arbitrary printable ASCII is stored verbatim in `vm.features["net.fake-ip"]` (and `-gateway`, `-netmask`) and saved to `qubes.xml`.
    4. **Sink 1 — Cross-qube `sys-firewall` crash / nftables rule injection (even when the restored VM stays halted!)**: `NetVMMixin.reload_connected_ips()` (`net.py:548-565`) iterates *all* `self.connected_vms` (including halted VMs) and writes `" ".join(str(vm.visible_ip) ...)` to `/connected-ips` in the NetVM (`sys-firewall`). In `qubes-core-agent-linux/qubesagent/firewall.py:475-499`, `NftablesWorker.update_connected_ips` splits `/connected-ips` on whitespace and interpolates the raw tokens directly into an nftables script:
       `iifname != "vif*" ip saddr {<tokens>} drop` and `oifname != "vif*" ip daddr {<tokens>} drop`, then runs `nft -f /dev/stdin` (`firewall.py:446`, `499`) **without** a `try/except RuleApplyError` in `FirewallWorker.main()` (`firewall.py:392-393`).
       - A syntax-breaking token raises unhandled `RuleApplyError` in `qubes-firewall`'s main loop, **crashing `qubes-firewall` in `sys-firewall`** so `sys-firewall` stops updating rules for *all* downstream qubes (and on systemd stop/cleanup or restart failure can drop/stale firewall rules across the system).
       - A space-free nftables injection token such as `<redacted-ip>}accept;#` produces valid nftables syntax (`iifname != "vif*" ip saddr {10.137.0.5, <redacted-ip>}accept;#} drop`, verified locally with `nft -c` exit 0), silently neutering the QSB-056 `prerouting` and `postrouting` anti-spoofing/leak-drop rules for **every qube behind `sys-firewall`**, or injecting arbitrary nftables statements/chains/tables into `sys-firewall`!
    5. **Sink 2 — `vif-qubes-nat.sh` nftables injection in NetVM**: When a restored/configured VM starts, `set_mapped_ip_info_for_vm` (`net.py:534-546`) writes unvalidated `vm.visible_ip` and `vm.visible_gateway` to `/mapped-ip/<vm.ip>/visible-ip` and `visible-gateway`. `vif-route-qubes:80-81,162-164` sources `vif-qubes-nat.sh`, which directly interpolates `$appvm_ip` inside `netns nft "..."` (`vif-qubes-nat.sh:74-86`, verified locally with `nft -c` exit 0), allowing arbitrary nftables injection inside the NetVM's NAT namespace.
    6. **Sink 3 — HVM stubdom `cmdline` / `udhcpd` injection**: If a qube with `provides_network=True` has `net.fake-ip` set, `NetVMMixin.gateway` (`net.py:248`) returns `self.visible_ip`, which `templates/libvirt/xen.xml:204,210` interpolates into `<emulator cmdline="... -qubes-net:client_ip={{ vm.ip }},...,gw={{ vm.netvm.gateway }},netmask={{ vm.netmask }}" />`. Jinja2 `autoescape=True` (`app.py:1036`) escapes `<>&"'`, but spaces and commas pass through unescaped, injecting arbitrary QEMU stubdom command-line flags (e.g., extra `-device`/`-chardev` options parsed by `qubes-vmm-xen-stubdom-linux/rootfs/init`) and unquoted `$net_gw` arguments to `udhcpd` (`rootfs/init:82`).

- **Attacker control, vulnerable code, and failure mode**:
  - Attacker controls any printable ASCII (`[\x20-\x7E]*`) in `net.fake-ip`, `net.fake-gateway`, and `net.fake-netmask` via an untrusted backup restored in paranoid mode (`85-admin-backup-restore.policy:15`) or any delegated admin qube permitted `admin.vm.feature.Set`.
  - Vulnerable code (`qubes-core-admin/qubes/vm/mix/net.py:690-715`):
    ```python
    @qubes.events.handler("feature-pre-set:net.fake-ip")
    def on_feature_pre_set_net_fake_ip(
        self, event, name, newvalue, oldvalue=None
    ):
        # pylint: disable=unused-argument
        # format validation
        ipaddress.IPv4Address(newvalue)

    @qubes.events.handler("feature-pre-set:net.fake-gateway")
    def on_feature_pre_set_net_fake_gw(
        self, event, name, newvalue, oldvalue=None
    ):
        # pylint: disable=unused-argument
        # format validation
        ipaddress.IPv4Address(newvalue)

    @qubes.events.handler("feature-pre-set:net.fake-netmask")
    def on_feature_pre_set_net_fake_nm(
        self, event, name, newvalue, oldvalue=None
    ):
        # pylint: disable=unused-argument
        # format validation
        if not newvalue.isdigit():
            ipaddress.IPv4Address(newvalue)
        elif not 0 <= int(newvalue) <= 24:
            raise qubes.exc.QubesValueError("Invalid netmask value")
    ```
  - Note also that even after fixing the event name and kwargs (`domain-feature-pre-set:*`, `(self, event, feature, value, oldvalue=None)`):
    - `on_feature_pre_set_net_fake_nm` uses `newvalue.isdigit()` (which accepts Unicode digits; though `admin.py:1184` restricts to ASCII, internal callers do not) and rejects `/25`..`/32` prefixes (`<= 24`), whereas Qubes' default netmask is `/32`.
    - Setting a feature to `""` (empty string, representing unset/disabled in `Features.__setitem__`) would raise `AddressValueError` unless empty values are explicitly allowed.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: Default Qubes OS 4.3 policy (`85-admin-backup-restore.policy:15`) during paranoid backup restore of an untrusted backup (where the restored VM's `netvm` is set to `sys-firewall` or default netvm — note the restored VM does **not** even have to be started to poison `sys-firewall`'s `/connected-ips` as soon as `reload_connected_ips()` runs on `netvm` assignment or `sys-firewall` start/other-VM start!), OR any delegated management qube with `admin.vm.feature.Set` permission.
  - Note: For normal unprivileged AppVMs without `admin.vm.feature.Set`, `qubes.FeaturesRequest` (`qubes/ext/core_features.py`, `supported_features.py`) does **not** accept `net.fake-*`, so ordinary AppVMs cannot reach this directly.

- **Decisive observation for verification test**:
  - Create or restore (in paranoid mode) a halted AppVM `restored-vm` with `netvm=sys-firewall` and set `net.fake-ip` via `admin.vm.feature.Set` to `<redacted-ip>}accept;#` (or an invalid token `bad!token`). Verify `admin.vm.feature.Set` returns success (exit 0) instead of `QubesValueError`. Trigger `reload_connected_ips()` on `sys-firewall` (e.g., by assigning `restored-vm`'s `netvm` or starting any unrelated VM behind `sys-firewall`). Observe in `sys-firewall`: (a) for `bad!token`, `qubes-firewall.service` crashes with `RuleApplyError: nft failed` and stops processing firewall updates for all other VMs; (b) for `<redacted-ip>}accept;#`, `nft list chain ip qubes-firewall prerouting` shows `accept` injected instead of `drop`, defeating QSB-056 anti-spoofing for all VMs on `sys-firewall`.

- **Duplicate check**:
  - **Partial duplicate of `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation`** in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`.
  - **Critical new impact not in `ADV:02`**: `ADV:02` explicitly dismissed `net.fake-ip` as non-security ("not a security vulnerability under the Qubes threat model, because a bad value reaches only that qube's own network rules") and filed **no upstream issue or PR** for it. This audit proves that `ADV:02`'s scoping was wrong: via `reload_connected_ips()` (`net.py:553-565`) -> `/connected-ips` -> `qubesagent/firewall.py:475-499`, an unvalidated `net.fake-ip` on a single (even halted) restored qube crashes `qubes-firewall` or injects arbitrary nftables rules into `sys-firewall`, affecting **all other qubes** behind `sys-firewall`, and also reaches `vif-qubes-nat.sh` and HVM stubdom `cmdline`.

- **Comparison with `r44`**:
  - Identical dead handlers exist in `r44` at `qubes-core-admin/qubes/vm/mix/net.py:686-733`.

- **Cross-repo variant check (`qubesidx.py`)**:
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.on_feature_pre_set_net_fake_ip` and `qubesidx.py query 'events handler feature-pre-set feature-set validation'`.
  - Checked top hits:
    - All five dead handlers in `net.py:690-737` (`on_feature_pre_set_net_fake_ip`, `on_feature_pre_set_net_fake_gw`, `on_feature_pre_set_net_fake_nm`, `on_feature_set_net_fake_ip`, `on_feature_set_ipv6`) share the exact missing `domain-` prefix bug.
    - Checked `r44:qubes-core-admin/qubes/vm/adminvm.py`, `dvmtemplate.py`, `dispvm.py`, `qubesvm.py`, `ext/services.py`, `ext/vm_config.py`, `ext/custom_persist.py`: all other feature handlers in `qubes-core-admin` correctly use `"domain-feature-pre-set:*"` / `"domain-feature-set:*"`. Only `qubes/vm/mix/net.py` has the broken `"feature-pre-set:*"` / `"feature-set:*"` event names.

- **Confidence**: `high` — dead event names verified against `qubes/features.py:71-95`, default policy verified in `85-admin-backup-restore.policy:15`, and both `qubes-firewall` and `vif-qubes-nat.sh` nftables injections syntax-verified with local `nft -c` (exit 0).

---

## LEAD Q43-D-0088-04 | qubes-core-admin/qubes/vm/mix/net.py:554 | `reload_connected_ips` publishes `vm.visible_ip` instead of `vm.ip`, breaking QSB-056 upstream anti-spoofing/outbound-leak drop for `net.fake-ip` qubes and allowing cross-qube IP blackholing

- **Trust boundary & call chain**:
  - Boundary: `upstream NetVM -> downstream AppVM` (QSB-056 / CVE-2019-14899 protection gap in `qubes-firewall`) and `restored/delegated qube -> peer qubes` (cross-qube IP blackholing on `sys-firewall`).
  - Call chain:
    1. A downstream qube `vm1` has `net.fake-ip` configured (e.g., `192.168.1.128` or a LAN/public IP, legitimately by an admin or via paranoid backup restore / delegated `admin.vm.feature.Set`). Its real backend IP (`vm1.ip`) is `10.137.0.x`, while `vm1.visible_ip` returns `net.fake-ip`.
    2. `NetVMMixin.reload_connected_ips()` (`qubes/vm/mix/net.py:548-565`) is called on `sys-firewall` (from `on_domain_qdb_create`, `on_pre_spawn`, or `on_property_set_netvm`) and writes `vm.visible_ip` (not `vm.ip`) into `sys-firewall`'s QubesDB `/connected-ips`.
    3. When `vm1` attaches to `sys-firewall`, `vif-route-qubes:162-164` invokes `vif-qubes-nat.sh`, which places `vifX.0` in a separate network namespace `${vif}-nat` and NATs `appvm_ip` (`vm.visible_ip`) <-> `netvm_ip` (`vm.ip`) before packets reach `sys-firewall`'s root network namespace.
    4. Therefore, in `sys-firewall`'s root network namespace (where `qubesagent/firewall.py:466-499` installs `table ip qubes-firewall` `prerouting` and `postrouting` chains from `/connected-ips`), traffic belonging to `vm1` carries `vm1.ip` (`10.137.0.x`), **not** `vm1.visible_ip`.

- **Attacker control, vulnerable code, and failure mode**:
  - Vulnerable code (`qubes-core-admin/qubes/vm/mix/net.py:548-565`):
    ```python
    def reload_connected_ips(self):
        """
        Update list of IPs possibly connected to this machine.
        This is used by qubes-firewall to implement anti-spoofing.
        """
        connected_ips = [
            str(vm.visible_ip)
            for vm in self.connected_vms
            if vm.visible_ip is not None
        ]
        connected_ips6 = [
            str(vm.visible_ip6)
            for vm in self.connected_vms
            if vm.visible_ip6 is not None
        ]

        self.untrusted_qdb.write("/connected-ips", " ".join(connected_ips))
        self.untrusted_qdb.write("/connected-ips6", " ".join(connected_ips6))
    ```
  - What goes wrong:
    1. **Missing `postrouting` leak drop and QSB-056 gap for `vm.ip`**: `qubesagent/firewall.py:478-481` builds `iifname != "vif*" ip saddr {<connected-ips>} drop` and `oifname != "vif*" ip daddr {<connected-ips>} drop`. Because `/connected-ips` contains `vm1.visible_ip` instead of `vm1.ip`, `vm1.ip` is absent from `qubes-firewall`'s `prerouting` and `postrouting` drop sets. Although `qubes-antispoof.nft` independently blocks `iifgroup != 2` `ip saddr @downstream` in `prerouting` while `vifX.0` is online on Linux `sys-firewall`, (a) `qubes-antispoof.nft` has **no** `postrouting` `oifname != "vif*" ip daddr` rule, so packets addressed to `vm1.ip` can leak upstream when `vm1` is offline/reconnecting, and (b) non-Linux firewalls such as `qubes-mirage-firewall` (and `qubes-firewall` itself when `vm1` is starting/stopping) rely directly on `/connected-ips` for QSB-056 protection.
    2. **Cross-qube blackholing (even if `net.fake-ip` were strictly IPv4-validated!)**: Even with `IPv4Address` validation fixed in `LEAD Q43-D-0088-03`, placing a legitimate IPv4 address (e.g., the user's LAN router, DNS resolver, VPN endpoint, or `<redacted-ip>`) in `net.fake-ip` of a single qube (including a halted qube restored in paranoid mode) causes `reload_connected_ips` to insert that IP into `sys-firewall`'s `/connected-ips`, making `qubes-firewall` drop all packets with `saddr` or `daddr` equal to that IP on non-`vif*` interfaces for **every qube behind `sys-firewall`**.
    3. **Consistency contrast**: Every other firewall/routing lookup in `net.py` (`reload_firewall_for_vm` at `net.py:512`, `set_mapped_ip_info_for_vm` at `net.py:534`, `templates/libvirt/devices/net.xml:3`) correctly keys on `vm.ip`, not `vm.visible_ip`.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: Any qube behind `sys-firewall` (or another FirewallVM) with `net.fake-ip` set (either legitimately configured by the user or restored via paranoid backup restore under `85-admin-backup-restore.policy:15`).
  - Unverified assumption: Behavior of `qubes-mirage-firewall` with `net.fake-ip` / `/connected-ips` was not inspected beyond tracker logs confirming it reads `/connected-ips`.

- **Decisive observation for verification test**:
  - On a Qubes OS 4.3 system, configure a halted AppVM `vm-fake` with `netvm=sys-firewall` and `qvm-features vm-fake net.fake-ip <redacted-ip>` (a valid IPv4). Trigger `reload_connected_ips` on `sys-firewall`. Observe that: (a) `qubesdb-read -d sys-firewall /connected-ips` contains `<redacted-ip>` instead of `vm-fake`'s `10.137.x.y` address; (b) `nft list table ip qubes-firewall` in `sys-firewall` drops `iifname != "vif*" ip saddr { ..., <redacted-ip> }` and `oifname != "vif*" ip daddr { ..., <redacted-ip> }`, blocking all other qubes behind `sys-firewall` from reaching `<redacted-ip>`; and (c) `vm-fake`'s real `vm.ip` is missing from `qubes-firewall`'s `prerouting`/`postrouting` sets.

- **Duplicate check**:
  - Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `reload_connected_ips` and `visible_ip` in `/connected-ips`: **NEW** (neither `QSB-056` nor `ADV:02` reported that `reload_connected_ips` uses `vm.visible_ip` instead of `vm.ip`).

- **Comparison with `r44`**:
  - Identical vulnerable code exists in `r44` at `qubes-core-admin/qubes/vm/mix/net.py:544-561`.

- **Cross-repo variant check (`qubesidx.py`)**:
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.reload_connected_ips` and `qubesidx.py query 'connected-ips visible_ip antispoof qubes-firewall'`.
  - Checked top hits:
    - `r44:qubes-core-agent-linux/qubesagent/firewall.py:466-499` (`NftablesWorker.update_connected_ips`): confirms it inserts `/connected-ips` directly into `iifname != "vif*" ip saddr` and `oifname != "vif*" ip daddr` drop rules in the NetVM root namespace.
    - `r44:qubes-core-agent-linux/network/vif-qubes-nat.sh`: confirms NAT between `visible_ip` and `vm.ip` happens in the isolated `${vif}-nat` namespace before packets reach the root namespace.
    - `r44:qubes-core-admin/qubes/vm/mix/net.py:506-546` (`reload_firewall_for_vm`, `set_mapped_ip_info_for_vm`): both correctly use `vm.ip`, confirming `reload_connected_ips`'s use of `vm.visible_ip` is an isolated mismatch.

- **Confidence**: `high` — directly proven from `net.py:554`, `vif-qubes-nat.sh:74-86`, and `qubesagent/firewall.py:475-499`.

---

## LEAD Q43-D-0088-05 | qubes-core-admin/qubes/vm/mix/net.py:654 | `on_property_set_netvm` attaches network before reloading firewall rules and leaves stale rules on old NetVM (KNOWN DUPLICATE of ADV:78 / PR #1042)

- **Trust boundary & call chain**:
  - Boundary: `AppVM -> NetVM/FirewallVM` (temporary firewall enforcement bypass during NetVM switch or IP reuse).
  - Call chain:
    1. A running VM `vm1` with tightened firewall rules switches to a NetVM `sys-firewall` that previously served `vm1.ip` under more permissive rules (left behind because neither `on_domain_shutdown_net` at `net.py:313-330` nor `on_property_set_netvm` at `net.py:634-656` clears `/qubes-firewall/<ip>/` in the previous NetVM).
    2. `NetVMMixin.on_property_set_netvm` (`qubes/vm/mix/net.py:649-656`) calls `self.attach_network()` (`net.py:654`) **before** `newvalue.fire_event("net-domain-connect", vm=self)` (`net.py:656` -> `on_net_domain_connect` -> `reload_firewall_for_vm`).
    3. `vm1`'s interface comes online against `sys-firewall` while the stale permissive chain is still active; blocked packets pass until `qubes-firewall` finishes resolving any `dsthost=` rules and replaces the chain.

- **Attacker control, vulnerable code, and failure mode**:
  - Software (malicious or benign) inside `vm1` sends packets immediately as the interface comes up.
  - Vulnerable code (`qubes-core-admin/qubes/vm/mix/net.py:649-656`):
    ```python
        if self.is_running():
            # refresh only network-related entries to avoid resetting
            # unrelated QubesDB entries such as keyboard layout
            self.update_qdb_netvm_entries()
            if not self.is_paused():
                self.attach_network()

            newvalue.fire_event("net-domain-connect", vm=self)
    ```
  - Also affects `on_domain_shutdown_net` (`net.py:313-330`), which never clears `/qubes-firewall/<ip>/` in `self.netvm` when a VM stops.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Preconditions: Running NetVM (`sys-firewall`) previously served the same IP under looser firewall rules, and either the user tightened rules while halted/on another NetVM or a new VM reused a deleted VM's lowest free `qid`/`ip`, with a `dsthost=` rule or busy `qubes-firewall` creating a multi-second reload window.

- **Decisive observation for verification test**:
  - Already verified live in tracker `ADV:78` (`QubesOS/qubes-core-admin#1042`): tighten firewall rules on a qube behind another NetVM (with a slow-resolving `dsthost=` rule), switch `netvm` back to `sys-firewall` while the qube sends blocked UDP/TCP packets, and observe blocked packets escaping upstream before `qubes-firewall` replaces the stale chain.

- **Duplicate check**:
  - **KNOWN DUPLICATE**: Already reported in `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/78-LOW-qubesd-net-qube-keeps-old-firewall-rules.md`, upstream issue `QubesOS/qubes-issues#6733`, and open PR `QubesOS/qubes-core-admin#1042`. Still unmerged in both `r43` and `r44` snapshots.

- **Comparison with `r44`**:
  - Identical vulnerable code exists in `r44` at `qubes-core-admin/qubes/vm/mix/net.py:630-652`.

- **Cross-repo variant check (`qubesidx.py`)**:
  - Ran `qubesidx.py similar r43:qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.on_property_set_netvm` and `qubesidx.py query 'attach_network before firewall reload'`.
  - Checked top hits: `on_pre_spawn` (`net.py:768-776`) correctly calls `reload_firewall_for_vm` before spawning; `on_domain_started_net` (`net.py:332-357`) calls `reload_firewall_for_vm` for `self` at line 341, and `on_domain_qdb_create` (`net.py:747-759`) populates rules for running `connected_vms` before `on_domain_started_net` attaches them. Only `on_property_set_netvm` attaches before reloading rules (and neither `on_property_set_netvm` nor `on_domain_shutdown_net` clears old rules).

- **Confidence**: `high` — confirmed in source and already proven live in `ADV:78` / `PR #1042`.
