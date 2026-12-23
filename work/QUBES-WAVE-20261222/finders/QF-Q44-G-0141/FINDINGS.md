# Security Findings — Chunk Q44-G-0141 (`qubes-core-admin/qubes/vm/mix/net.py:1-780`)

All leads are derived purely from defensive source review of tree `r44` and compared against tree `r43`, `/srv/lanes/qubeswave/history.tsv`, and `/srv/lanes/qubeswave/ref/tracker/`.

---

## LEAD Q44-G-0141-01 | qubes-core-admin/qubes/vm/mix/net.py:349 | Uncaught CalledProcessError/TimeoutError from guest qubes.WaitForNetworkUplink kills starting NetVM

- **Trust boundary & call chain:**
  - Boundary: `guest (downstream AppVM/DispVM) -> dom0 (qubesd) -> NetVM (sys-firewall / sys-net) and peer downstream qubes`.
  - Call chain:
    1. Downstream qube `G` acquires feature `deferred-netvm-original` via `NetVMMixin.detach_network` (`qubes-core-admin/qubes/vm/mix/net.py:470-483`, when `G` is paused during NetVM shutdown), via `NetVMMixin.on_property_pre_set_netvm` (`net.py:614-619`, when `G`'s `netvm` changes while paused), or via `DispVM.use_preload` (`qubes-core-admin/qubes/vm/dispvm.py:1113,1123`) when `G`'s NetVM was stopped so `apply_deferred_netvm` returned early at `net.py:371`.
    2. When the NetVM starts, `QubesVM.start` (`qubes-core-admin/qubes/vm/qubesvm.py:1723-1725`) awaits `self.fire_event_async("domain-start")` -> `Emitter._get_async_effects` (`qubes-core-admin/qubes/events.py:162-165`) -> `NetVMMixin.on_domain_started_net` (`net.py:328-353`).
    3. `on_domain_started_net` iterates `self.connected_vms` (`net.py:341-353`); for running, unpaused `G` with `deferred-netvm-original`, line 349 awaits `vm.apply_deferred_netvm()`.
    4. `NetVMMixin.apply_deferred_netvm` (`net.py:389-395`) awaits `asyncio.wait_for(self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root"), timeout=10)`.
    5. `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:2351-2354`) raises `subprocess.CalledProcessError` if the guest RPC exits non-zero; `asyncio.wait_for` raises `asyncio.TimeoutError` (`TimeoutError`) if the guest stalls for 10 seconds.
    6. `on_domain_started_net` (`net.py:352`) catches only `(qubes.exc.QubesException, libvirt.libvirtError)`. Neither `subprocess.CalledProcessError` nor `TimeoutError` inherits from either class.
    7. The unhandled exception escapes `domain-start` into `QubesVM.start` (`qubesvm.py:1727-1738`), whose `except Exception` block notifies startup failure and executes `await qubes.utils.async_shield(self.kill())` (`qubesvm.py:1735`), killing the newly started NetVM and aborting network attachment for all remaining connected qubes.
    8. Secondary impact: in `DispVM.use_preload` (`dispvm.py:1113,1123`), an uncaught `CalledProcessError` or `TimeoutError` aborts before deleting `preload-dispvm-in-progress` (`dispvm.py:1114`), calling `self.app.save()` (`dispvm.py:1125`), and firing `domain-preload-dispvm-used` (`dispvm.py:1130`).

- **Attacker-controlled input, vulnerable code, and failure mode:**
  - The untrusted guest `G` runs `/etc/qubes-rpc/qubes.WaitForNetworkUplink` inside the guest and has complete control over its exit status (even stock `qubes.WaitForNetworkUplink` exits `3` if the guest stops `qubes-network-uplink@eth0` or brings `eth0` down) and execution time (exceeding 10 seconds).
  - Vulnerable code in `qubes-core-admin/qubes/vm/mix/net.py:341-353`:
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
  - Vulnerable code in `qubes-core-admin/qubes/vm/mix/net.py:388-395`:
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
  - Because `apply_deferred_netvm` does not catch `subprocess.CalledProcessError` or `asyncio.TimeoutError` (or wrap them in `QubesException` as `DispVM` does at `dispvm.py:671-690`), the guest's failure kills the starting NetVM (`sys-firewall` or `sys-net`) in `QubesVM.start` (`qubesvm.py:1735`) and prevents remaining downstream qubes from getting their network attached.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: a downstream qube must have `deferred-netvm-original` set and be running/unpaused when its NetVM starts (occurs under Qubes defaults when a paused qube's NetVM restarts, when a paused qube's `netvm` is changed while the new NetVM is stopped, or when a preloaded DispVM is used while its NetVM is stopped).
  - Limitation: because line 388 deletes `deferred-netvm-original` immediately before running `qubes.WaitForNetworkUplink`, a single deferred transition kills the NetVM once; a subsequent NetVM restart requires `deferred-netvm-original` to be set again.
  - Unverified assumption: live timing between `on_domain_started_net` and `QubesVM.kill()` was traced statically from `qubesvm.py:1722-1738` and `events.py:154-168`, not executed on a live host.

- **Decisive verification observation:**
  - Prepare a running NetVM and two connected AppVMs (`vm-a` with `deferred-netvm-original` set and `qubes.WaitForNetworkUplink` returning exit code 3 or timing out past 10s, plus benign `vm-b`). Start the NetVM while `vm-a` and `vm-b` are running/unpaused.
  - Pre-fix: `NetVM.start()` raises `subprocess.CalledProcessError` or `TimeoutError`, dom0 kills the NetVM (`Halted`), and `vm-b` never receives `attach_network()`.
  - Post-fix: `apply_deferred_netvm` catches `(asyncio.TimeoutError, subprocess.CalledProcessError)` (logging or raising `QubesException` caught by `on_domain_started_net`), the NetVM stays `Running`, and `vm-b` attaches normally.

- **Duplicate check:**
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `WaitForNetworkUplink`, `apply_deferred_netvm`, and `on_domain_started_net`: **new** (not previously reported or fixed).

- **Other tree (`r43`) check:**
  - Vulnerable identically in `r43`: `qubes-core-admin/qubes/vm/mix/net.py:346-357` and `392-399`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.apply_deferred_netvm -k 6` hits checked: `on_domain_unpaused_net` (`net.py:397-405`, also calls `apply_deferred_netvm` without catching `CalledProcessError`/`TimeoutError`), `on_property_pre_set_netvm` (`net.py:596-628`, sync), `on_domain_started_net` (`net.py:328-353`, this lead), `on_property_set_netvm` (`net.py:630-652`, sync), `_setter_netvm` (`net.py:69-85`, sync).
  - `qubesidx.py query --tree r44 -k 6 "run_service_for_stdio timeout CalledProcessError uncaught domain-start event handler"` + tree-wide grep for `run_service_for_stdio` checked: `qubes/vm/dispvm.py:663-690` (catches both `asyncio.TimeoutError` and `subprocess.CalledProcessError`, converts to `QubesException`), `qubes/ext/audio.py:108-118` (catches `CalledProcessError`, logs; note it has no `wait_for` timeout), `qubes/storage/__init__.py:713-723` (catches `CalledProcessError`), `qubes/ext/pci.py:515-535` (catches `CalledProcessError`). Only `apply_deferred_netvm` leaves both exceptions unhandled in `domain-start`.

- **Confidence:** `high` — complete exception propagation path and class hierarchy are verified directly in `net.py`, `events.py`, and `qubesvm.py`.

---

## LEAD Q44-G-0141-02 | qubes-core-admin/qubes/vm/mix/net.py:686 | Dead net.fake-ip/gateway/netmask validators allow halted-VM sys-firewall crash-loop and nftables injection

- **Trust boundary & call chain:**
  - Boundary: `untrusted backup / paranoid backup-restore-mgmt DispVM (or delegated Admin API caller with scoped admin.vm.feature.Set + admin.vm.property.Set) -> dom0 (qubesd) -> sys-firewall (NetVM) -> all other qubes behind sys-firewall`.
  - Call chain:
    1. Under default `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:18,20`, `@tag:backup-restore-mgmt` (the untrusted paranoid backup restore DispVM) is allowed `admin.vm.feature.Set *` and `admin.vm.property.Set *` on `@tag:backup-restore-in-progress` (qubes it creates via `admin.vm.Create.*`), and can discover network-providing qubes via `admin.vm.List` and `admin.vm.property.Get +provides_network` (`lines 12-14`). Any delegated MgmtVM/GuiVM with scoped `admin.vm.feature.Set` and `admin.vm.property.Set` has the same path.
    2. `QubesAdminAPI.vm_feature_set` (`qubes-core-admin/qubes/api/admin.py:1542-1561`) accepts any printable ASCII string matching `\A[\x20-\x7E]*\Z` (including `{`, `}`, `;`, `"`, `#`, spaces), and `net.fake-ip` / `net.fake-gateway` / `net.fake-netmask` are not in `PROHIBITED_FEATURES` (`qubes-core-admin/qubes/ext/admin.py:30-35`).
    3. `Features.__setitem__` (`qubes-core-admin/qubes/features.py:70-94`) fires `"domain-feature-pre-set:" + key` with keyword arguments `(feature=key, value=value, [oldvalue=oldvalue])`.
    4. `NetVMMixin.on_feature_pre_set_net_fake_ip` (`net.py:686-692`), `on_feature_pre_set_net_fake_gw` (`net.py:694-700`), and `on_feature_pre_set_net_fake_nm` (`net.py:702-711`) subscribe to `"feature-pre-set:..."` (missing the `"domain-"` prefix) and accept `(event, name, newvalue)` instead of `(event, feature, value)`. Thus none of the three validators ever executes.
    5. When `admin.vm.property.Set +netvm` assigns `sys-firewall` to the newly created/restored VM — **even while the VM is halted and never started (regardless of `prohibit-start`)** — `NetVMMixin.on_property_set_netvm` (`net.py:642-643`) immediately calls `newvalue.reload_connected_ips()`. On subsequent NetVM boots, `on_domain_qdb_create` (`net.py:751`) also calls `self.reload_connected_ips()`.
    6. `NetVMMixin.reload_connected_ips` (`net.py:544-561`) reads `vm.visible_ip` (`net.py:178`, returning the unvalidated `net.fake-ip` feature) for every connected VM (halted or running) and writes it into `sys-firewall`'s QubesDB `/connected-ips`.
    7. `qubes-firewall` in `sys-firewall` (`qubes-core-agent-linux/qubesagent/firewall.py:361,392-393,466-499`) reads `/connected-ips`, splits on whitespace (`line 88`), joins tokens with `", "` inside `{...}` (`line 477`), and feeds the resulting script directly to `nft -f /dev/stdin` (`run_nft`, `line 499`) without any `try/except` in `main()`.
    8. Additionally, when a VM with `net.fake-ip` / `net.fake-gateway` starts or attaches, `on_pre_spawn` (`net.py:771`) / `attach_network` (`net.py:444`) -> `set_mapped_ip_info_for_vm` (`net.py:523-542`) writes unvalidated `vm.visible_ip` and `vm.visible_gateway` verbatim (preserving spaces) to `sys-firewall`'s QubesDB `/mapped-ip/<vm.ip>/visible-ip` and `/visible-gateway`, where root script `qubes-core-agent-linux/network/vif-route-qubes:80-81,162-164` -> `network/vif-qubes-nat.sh:73-87` interpolates `$appvm_ip` directly into `netns nft "..."`.

- **Attacker-controlled input, vulnerable code, and failure mode:**
  - Attacker controls the full printable ASCII string value of `net.fake-ip` and `net.fake-gateway` (and `net.fake-netmask`).
  - Vulnerable code in `qubes-core-admin/qubes/vm/mix/net.py:686-711`:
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
  - Vulnerable code in `qubes-core-admin/qubes/vm/mix/net.py:523-561`:
    ```python
    def set_mapped_ip_info_for_vm(self, vm):
        mapped_ip_base = "/mapped-ip/{}".format(vm.ip)
        if vm.visible_ip:
            self.untrusted_qdb.write(
                mapped_ip_base + "/visible-ip", str(vm.visible_ip)
            )
    ...
    def reload_connected_ips(self):
        connected_ips = [
            str(vm.visible_ip)
            for vm in self.connected_vms
            if vm.visible_ip is not None
        ]
        ...
        self.untrusted_qdb.write("/connected-ips", " ".join(connected_ips))
    ```
  - Two severe cross-boundary effects occur in `sys-firewall` immediately upon `admin.vm.property.Set +netvm` (even for a halted VM):
    1. **Persistent `qubes-firewall` crash-loop and anti-spoofing failure for all qubes:** Any invalid nftables token in `net.fake-ip` causes `update_connected_ips(4)` to raise an unhandled `RuleApplyError` (`qubesagent/firewall.py:361,393,499`). `qubes-firewall` crashes before entering its QubesDB watch loop (`line 363`) and before calling `update_connected_ips(6)` (`line 362`), repeatedly restarting every 5 seconds (`qubes-firewall.service:10-11`). Both IPv4 and IPv6 `prerouting`/`postrouting` anti-spoofing chains remain empty, and live firewall updates / expirations for all qubes behind `sys-firewall` stop being processed cleanly in the watch loop.
    2. **Direct nftables rule manipulation inside `table ip qubes-firewall`:** Because `admin.vm.feature.Set` permits nftables syntax delimiters (`}`, `;`, `{`, `"`, `#`) without whitespace, a space-free value passes through `ips.decode().split()` as a single token and can terminate the set inside `prerouting`/`postrouting`, alter the anti-spoofing verdict from `drop` to `accept`, or append rules into existing chains (such as `forward`) within `table ip qubes-firewall` while `nft` exits 0. If the VM is also started, `set_mapped_ip_info_for_vm` passes whitespace-bearing values straight into `netns nft "..."` in `vif-qubes-nat.sh:73-87` as root in `sys-firewall`.
  - Note: `on_feature_pre_set_net_fake_nm` (`net.py:702-711`) has the same dead decorator/kwargs plus an off-range CIDR check (`<= 24` rejects `/25`–`/32`), though `visible_netmask` only reaches the guest's own `/qubes-netmask` (`network/setup-ip`). Also, fixing the three validators must permit empty string `""` (used by `Features.__setitem__` when setting `False`/`None` to clear a feature) and raise `QubesValueError` rather than raw `AddressValueError`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: either a user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup (default `85-admin-backup-restore.policy`), or a compromised delegated Admin API / MgmtVM / GuiVM has `admin.vm.feature.Set` and `admin.vm.property.Set` on at least one qube (even without permission to start it).
  - Unverified assumption: exact nftables grammar acceptance of space-free `chain"forward"{...}` / `}` + `#` comment injection in `qubesagent/firewall.py:477-498` was analyzed from nftables syntax rules without running `nft` on a live Qubes lab; the unhandled `RuleApplyError` crash-loop on any non-IPv4 token is guaranteed regardless of nftables grammar details.

- **Decisive verification observation:**
  - On a test Qubes setup with running `sys-firewall`, create a halted AppVM (never started), set `net.fake-ip` to a non-IPv4 printable ASCII string via `admin.vm.feature.Set` (or `qvm-features`), and set its `netvm` to `sys-firewall` via `admin.vm.property.Set`.
  - Pre-fix: `admin.vm.feature.Set` succeeds; `sys-firewall` QubesDB `/connected-ips` contains the unvalidated string; `qubes-firewall.service` in `sys-firewall` crashes with `RuleApplyError` in `update_connected_ips` and enters a restart loop with empty `prerouting`/`postrouting` chains (or, with nftables punctuation, alters `table ip qubes-firewall` rules).
  - Post-fix: `domain-feature-pre-set:net.fake-ip` rejects non-IPv4 values with `QubesValueError`, `reload_connected_ips` uses `vm.ip`, and `sys-firewall` `qubes-firewall` remains healthy.

- **Duplicate check:**
  - **Partially known, previously misclassified, and unfixed in `r43`/`r44`.** `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md` noted that dom0 does not validate `net.fake-ip`, **but explicitly rated it non-security** ("not a security vulnerability under the Qubes threat model, because a bad value reaches only that qube's own network rules"). It missed: (1) that `reload_connected_ips()` pushes unvalidated `net.fake-ip` of **halted** VMs straight into shared `sys-firewall`'s `/connected-ips` under default `85-admin-backup-restore.policy`, causing cross-qube `qubes-firewall` crash-loop and nftables injection in `table ip qubes-firewall` without starting the restored VM; (2) `set_mapped_ip_info_for_vm()` feeding `vif-qubes-nat.sh` `netns nft "..."`; and (3) the root cause of all five dead handlers (`net.py:686-733`) using `"feature-*"` instead of `"domain-feature-*"` with wrong parameter names.

- **Other tree (`r43`) check:**
  - Vulnerable identically in `r43`: `qubes-core-admin/qubes/vm/mix/net.py:527-565` and `690-738`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.on_feature_pre_set_net_fake_ip -k 6` hits checked: all five sibling handlers in `net.py` (`on_feature_pre_set_net_fake_gw:694`, `on_feature_set_net_fake_ip:713`, `on_feature_pre_set_net_fake_nm:702`, `on_feature_set_ipv6:724`, all broken identically; plus `on_property_set_ip:660`, clean).
  - `qubesidx.py query --tree r44 -k 6 "events handler feature-pre-set feature-set missing domain prefix validation"` + whole-tree grep across all 14 `r44` repos for `['"]feature-(pre-)?(set|delete):` checked: every other production handler in `qubes-core-admin` (`adminvm.py`, `templatevm.py`, `dvmtemplate.py`, `dispvm.py`, `qubesvm.py`, `ext/services.py`, `ext/custom_persist.py`, `ext/vm_config.py`) correctly uses `"domain-feature-*"`. Only `qubes/vm/mix/net.py:686,694,702,713,724` omit `"domain-"`. (Note: unit tests `tests/ext_services.py`, `tests/ext_vm_config.py`, `tests/ext_custom_persist.py` pass mock `"feature-set:*"` event names directly to the handler methods, which is why unit tests did not catch the prefix convention.)

- **Confidence:** `high` — every step from `85-admin-backup-restore.policy` and `qubes/features.py` through `net.py` to `qubesagent/firewall.py` and `vif-qubes-nat.sh` is verified verbatim in source.

---

## LEAD Q44-G-0141-03 | qubes-core-admin/qubes/vm/mix/net.py:544 | reload_connected_ips writes vm.visible_ip instead of vm.ip, breaking anti-spoofing and enabling cross-qube IP blackholing even with valid IPv4 net.fake-ip

- **Trust boundary & call chain:**
  - Boundary: `upstream NetVM (sys-net) -> sys-firewall / downstream qubes` (anti-spoofing gap), AND `untrusted paranoid backup restore (@tag:backup-restore-mgmt) or scoped Admin API caller -> dom0 -> sys-firewall -> all other qubes behind sys-firewall` (cross-qube IP blackholing / DoS).
  - Call chain:
    1. `NetVMMixin.reload_connected_ips` (`qubes-core-admin/qubes/vm/mix/net.py:544-561`), invoked by `on_property_set_netvm` (`net.py:637,643`), `on_domain_qdb_create` (`net.py:751`), and `on_pre_spawn` (`net.py:770`).
    2. `reload_connected_ips` populates `/connected-ips` from `vm.visible_ip` (`net.py:178`, which returns `net.fake-ip` when set) instead of `vm.ip`.
    3. `qubes-core-agent-linux/qubesagent/firewall.py:466-499` (`NftablesWorker.update_connected_ips`) compiles `/connected-ips` into two rules in `sys-firewall`'s main network namespace:
       - `prerouting`: `iifname != "vif*" ip saddr { <connected_ips> } drop`
       - `postrouting`: `oifname != "vif*" ip daddr { <connected_ips> } drop`
    4. Meanwhile, `qubes-core-agent-linux/network/vif-qubes-nat.sh:13-26,73-87` performs `visible_ip <-> vm.ip` NAT inside an isolated `$vif-nat` network namespace; inside `sys-firewall`'s main network namespace, the downstream VM ALWAYS uses `vm.ip`, never `vm.visible_ip`.

- **Attacker-controlled input, vulnerable code, and failure mode:**
  - Even if `on_feature_pre_set_net_fake_ip` (`Q44-G-0141-02`) is fixed to enforce strict `ipaddress.IPv4Address` validation, an attacker who can set `net.fake-ip` to any valid IPv4 address on a halted VM connected to `sys-firewall` (e.g., `@tag:backup-restore-mgmt` under default `85-admin-backup-restore.policy`, or a scoped Admin API caller) controls an entry in `sys-firewall`'s `/connected-ips`.
  - Vulnerable code in `qubes-core-admin/qubes/vm/mix/net.py:544-561`:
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
  - Two distinct defects follow even with valid IPv4 addresses:
    1. **Cross-qube blackholing / network DoS:** Setting `net.fake-ip` on a halted VM to `sys-firewall`'s upstream gateway/DNS IP (e.g., `sys-net`'s IP) or any LAN/external IP causes `sys-firewall` to drop all non-`vif*` packets from (`prerouting`) and to (`postrouting`) that IP for **every** qube behind `sys-firewall` (e.g., cutting DNS/uplink or blocking access to critical servers/updates). Even legitimate `net.fake-ip` usage (such as `192.168.1.128` in `qubes/tests/integ/network.py:1113`) blocks all other qubes on `sys-firewall` from reaching real LAN host `192.168.1.128`.
    2. **Missing real `vm.ip` in anti-spoofing/anti-leak sets:** For any VM using `net.fake-ip`, its real `vm.ip` is omitted from `/connected-ips`. While running, `qubes-antispoof.nft` (`@downstream`) still drops incoming spoofed `vm.ip`, but `qubes-firewall`'s `postrouting` rule omits `vm.ip`; when the VM is stopped (so `vif-route-qubes offline` removes `vm.ip` from `@downstream`), neither `prerouting` nor `postrouting` drops `vm.ip`, allowing packets destined to `vm.ip` to leak out `eth0` and upstream spoofed packets with source `vm.ip` to bypass `qubes-firewall prerouting`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Blackholing attack precondition: `@tag:backup-restore-mgmt` during `qvm-backup-restore --paranoid-mode` (default `85-admin-backup-restore.policy`), or any delegated Admin API client with `admin.vm.feature.Set` + `admin.vm.property.Set` on a qube connected to `sys-firewall`.
  - Anti-spoofing omission precondition: any qube configured with `net.fake-ip` (opt-in feature, e.g. for IP-hiding setups).
  - No unverified assumptions; rule semantics in `qubesagent/firewall.py:466-499` and `vif-qubes-nat.sh:13-87` are verified directly in source.

- **Decisive verification observation:**
  - Create a halted VM connected to `sys-firewall` with `net.fake-ip` set to a valid external/gateway IPv4 address (e.g., an upstream test server IP or `sys-net`'s IP) while its real `vm.ip` is `10.137.0.X`.
  - Pre-fix: `sys-firewall` `/connected-ips` and `nft list table ip qubes-firewall` contain the fake IP instead of `10.137.0.X`, and a second benign qube behind `sys-firewall` has all traffic to that external/gateway IP dropped in `postrouting`/`prerouting`.
  - Post-fix: `reload_connected_ips()` uses `vm.ip` (`10.137.0.X`), real `vm.ip` is always protected in `prerouting`/`postrouting`, and `net.fake-ip` never enters `/connected-ips` or affects other qubes.

- **Duplicate check:**
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `reload_connected_ips` and `connected-ips`: **new** (not previously reported or fixed).

- **Other tree (`r43`) check:**
  - Vulnerable identically in `r43`: `qubes-core-admin/qubes/vm/mix/net.py:548-566`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.reload_connected_ips -k 6` hits checked: `qubesagent/firewall.py:FirewallWorker.get_connected_ips:84-88` and `update_connected_ips:81-82` (downstream consumers of `/connected-ips`), `set_mapped_ip_info_for_vm:523-542` (writes `visible_ip` intentionally for NAT mapping, covered by `Q44-G-0141-02`), `reload_firewall_for_vm:502-521` (correctly uses `vm.ip`/`vm.ip6`, not `visible_ip`).
  - `qubesidx.py query --tree r44 -k 6 "connected-ips visible_ip nftables anti-spoofing qubes-firewall"` hits checked: `NftablesWorker.update_connected_ips` (`firewall.py:466-499`, consumes `/connected-ips` without validating IP syntax or catching `RuleApplyError`), `qubes-antispoof.nft` (correctly populated by `vif-route-qubes` using real XenStore `ip` = `vm.ip`), `qubes-ipv4.nft` (clean).

- **Confidence:** `high` — `vif-qubes-nat.sh` architecture and `qubesagent/firewall.py:478-481` prove directly that `sys-firewall`'s main netns uses `vm.ip`, not `vm.visible_ip`.

---

## LEAD Q44-G-0141-04 | qubes-core-admin/qubes/vm/mix/net.py:650 | Stale NetVM firewall rules retained on stop/disconnect and attach_network runs before net-domain-connect firewall reload

- **Trust boundary & call chain:**
  - Boundary: `guest (AppVM / DispVM) -> sys-firewall (NetVM firewall boundary)`.
  - Call chain:
    1. VM `V` (IP `X`) runs behind `sys-firewall` with permissive firewall rules; `sys-firewall` QubesDB holds `/qubes-firewall/X/` (`policy=accept`) and nftables chain `qbs-<X>` allows traffic.
    2. `V` shuts down (`NetVMMixin.on_domain_shutdown_net`, `net.py:309-326`) or disconnects/moves away from `sys-firewall` (`NetVMMixin.on_property_set_netvm`, `net.py:630-639`). Neither path clears or replaces `/qubes-firewall/X/` in `sys-firewall`.
    3. While `V` is halted or disconnected, its firewall is tightened (or `V` is removed and a new VM/DispVM reuses IP `X` with restrictive rules). `on_firewall_changed` (`net.py:757-762`) does nothing while `V` is halted or has `netvm=None`.
    4. When a running VM `V` attaches dynamically to `sys-firewall` (`qvm-prefs V netvm sys-firewall`, or via `apply_deferred_netvm`), `on_property_set_netvm` (`net.py:645-652`) calls `self.attach_network()` at line 650 **before** firing `newvalue.fire_event("net-domain-connect", vm=self)` (`reload_firewall_for_vm`) at line 652 — reversing the safe pre-spawn order in `on_pre_spawn` (`net.py:769-772`).

- **Attacker-controlled input, vulnerable code, and failure mode:**
  - Software inside `V` controls its own outbound packets and can immediately transmit traffic as soon as `attach_network()` brings `vif` online, before `net-domain-connect` writes QubesDB and `qubes-firewall` updates `qbs-<X>` (which can take seconds if `qubes-firewall` is resolving `dsthost=` rules or processing other qubes).
  - Vulnerable code in `qubes-core-admin/qubes/vm/mix/net.py:645-652`:
    ```python
        if self.is_running():
            # refresh only network-related entries to avoid resetting
            # unrelated QubesDB entries such as keyboard layout
            self.update_qdb_netvm_entries()
            if not self.is_paused():
                self.attach_network()

            newvalue.fire_event("net-domain-connect", vm=self)
    ```
  - Also `NetVMMixin.reload_firewall_for_vm` (`net.py:502-521`) has no departure-blocking counterpart called from `on_domain_shutdown_net` (`net.py:309-326`) or `on_property_set_netvm` (`net.py:635-639`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Precondition: running `sys-firewall` previously served IP `X` under less restrictive rules (e.g., firewall tightened while `V` was halted or disconnected, or IP reused by a new qube/DispVM).
  - Already live-verified on stock Qubes OS 4.3.2 in `ADV:78`.

- **Decisive verification observation:**
  - Run a VM on `sys-firewall` with permissive rules, disconnect it (`netvm=None`), tighten its firewall to drop all (optionally with a slow `dsthost=` rule in `sys-firewall` or concurrent traffic), and reconnect it to `sys-firewall` while the VM sends probes.
  - Pre-fix: `attach_network()` brings the vif up while `qbs-<X>` still permits traffic until `net-domain-connect` runs and `qubes-firewall` reloads.
  - Post-fix: old NetVM rules are replaced with drop-all on stop/disconnect, AND `on_property_set_netvm` fires `net-domain-connect` (reloading firewall rules) before calling `self.attach_network()`.

- **Duplicate check:**
  - **Already reported (unfixed in `r43`/`r44`), with an ordering gap remaining in the open PR.** Stale-rule retention on stop/disconnect is tracked in `QubesOS/qubes-issues#6733`, `ADV:78-LOW-qubesd-net-qube-keeps-old-firewall-rules.md`, and open PR `QubesOS/qubes-core-admin#1042`. However, inspecting `#1042`'s patch (`ref/tracker/proofs/QubesOS__qubes-core-admin__1042-rule1044/patch/0001-Block-a-qube-s-address-in-the-netvm-it-leaves.patch`) shows it did **not** reorder `self.attach_network()` (line 650) after `newvalue.fire_event("net-domain-connect", vm=self)` (line 652), so dynamic re-attach still connects the vif before triggering firewall reload if a block write was skipped (e.g. shared IP / transient error) or raced.

- **Other tree (`r43`) check:**
  - Vulnerable identically in `r43`: `qubes-core-admin/qubes/vm/mix/net.py:506-525` and `649-656`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.on_property_set_netvm -k 6` hits checked: `on_property_reset_netvm` (`net.py:581-594`), `on_property_pre_set_netvm` (`net.py:596-628`), `on_property_pre_reset_netvm` (`net.py:563-579`), `_setter_netvm` (`net.py:69-85`), `Qubes.on_property_set_default_netvm` (`qubes/app.py:2036-2049`, delegates to `property-reset:netvm` -> `on_property_set_netvm`).
  - `qubesidx.py query --tree r44 -k 6 "attach_network reload_firewall_for_vm net-domain-connect stale firewall rules"` hits checked: `on_pre_spawn` (`net.py:764-772`, correctly reloads firewall before spawn), `on_domain_qdb_create` (`net.py:743-755`, reloads firewall on NetVM QDB init before `on_domain_started_net` attaches vifs), `on_domain_started_net` (`net.py:328-353`, attaches after `on_domain_qdb_create` already ran).

- **Confidence:** `high` — stale-rule retention is already confirmed live in `ADV:78`, and the `attach_network()`-before-`net-domain-connect` ordering is visible directly at `net.py:650-652`.

---

## LEAD Q44-G-0141-05 | qubes-core-admin/qubes/vm/mix/net.py:397 | Paused VM whose netvm was removed or changed resumes execution on its old live vif before deferred detach runs

- **Trust boundary & call chain:**
  - Boundary: `guest (paused AppVM/DispVM) -> old NetVM (sys-firewall / sys-net) network isolation / Tor-routing boundary`.
  - Call chain:
    1. Running VM `V` connected to `old_netvm` (e.g., clearnet `sys-firewall` or `sys-net`) is paused (`V.is_paused() == True`).
    2. User/dom0 disconnects `V` (`V.netvm = None`) or switches `V` to an anonymizing/isolated NetVM (`V.netvm = sys-whonix`).
    3. `NetVMMixin.on_property_pre_set_netvm` (`net.py:614-619`) detects `self.is_paused()`, records `deferred-netvm-original = old_netvm.name`, and returns without calling `detach_network()`.
    4. `NetVMMixin.on_property_set_netvm` (`net.py:635-652`) updates `old_netvm.reload_connected_ips()` only, leaving `V`'s live `vif` attached to `old_netvm`, `vif-route-qubes`'s `@allowed` entry intact, and `old_netvm`'s firewall chain (`qbs-<V.ip>`) permissive.
    5. When `V` is unpaused, `QubesVM.unpause` (`qubes-core-admin/qubes/vm/qubesvm.py:2242-2246`) calls `self.libvirt_domain.resume()` (`line 2245`) and awaits the libvirt `RESUMED` event **before** firing `domain-unpaused` (`line 2246`).
    6. Only after `V`'s vCPUs have already resumed executing on the old live `vif` does `NetVMMixin.on_domain_unpaused_net` (`net.py:397-405`) -> `apply_deferred_netvm` (`net.py:373-379`) -> `detach_network` (`net.py:487`) call `self.libvirt_domain.detachDevice(...)`.

- **Attacker-controlled input, vulnerable code, and failure mode:**
  - Software inside `V` controls outbound network traffic immediately upon `libvirt_domain.resume()`, before `domain-unpaused` triggers `detachDevice()` (and if `V`'s kernel delays or fails cooperative xenbus `xen-netfront` release, `detachDevice()` can stall or raise `libvirtError`, aborting `apply_deferred_netvm()` before detachment completes).
  - Vulnerable code in `qubes-core-admin/qubes/vm/mix/net.py:397-405` and `613-619`:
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
    ```python
        deferred_from = self.features.get("deferred-netvm-original", None)
        if self.is_paused():
            if deferred_from is None:
                self.features["deferred-netvm-original"] = getattr(
                    oldvalue, "name", ""
                )
            return
    ```
  - Result: a compromised guest whose `netvm` was removed (`None`) or switched from clearnet (`sys-firewall`/`sys-net`) to `sys-whonix` while paused can transmit clearnet packets through `old_netvm` immediately upon unpause before `detach_network()` completes. Even with `ADV:78`'s `#1042` patch blocking `qbs-<ip>` on `sys-firewall`, a VM previously attached to a NetVM without `qubes-firewall` (such as `sys-net` or a custom ProxyVM) remains completely unfiltered across the resume-to-detach window, and `domain-pre-unpaused` (`qubesvm.py:2242`) has no handler blocking/downing the backend vif before resume.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Precondition: user pauses a running networked qube, sets `netvm` to `None` or another NetVM (`sys-whonix`), and later unpauses it (or unpauses a preloaded DispVM whose `netvm` was deferred while paused).
  - Unverified assumptions: exact window duration between `libvirt_domain.resume()` and `detachDevice()` completing, and whether Xen `libxl` force-destroys a non-cooperating guest's `vif` on timeout vs raising `libvirtError` (libvirt C implementation is outside this chunk).

- **Decisive verification observation:**
  - Pause a running AppVM connected to `sys-firewall` (or `sys-net`) that is continuously emitting UDP probes, set its `netvm` to `None` while paused, capture packets on the old NetVM's `vif`, and unpause the AppVM.
  - Pre-fix: packets from the AppVM traverse `old_netvm` after `unpause` begins and before `detachDevice` tears down the `vif`.
  - Post-fix: `old_netvm` blocks the VM's address (and/or tears down backend forwarding on `domain-pre-unpaused`) before `libvirt_domain.resume()` executes.

- **Duplicate check:**
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `on_domain_unpaused_net`, `deferred-netvm`, and `domain-pre-unpaused`: **new** (distinct from `ADV:78`/`#1042`, which targets stale rules on reconnect, and from draft PR `QubesOS/qubes-core-admin#1044`, which moves non-paused detach to `property-set:netvm` without closing the paused-VM resume-before-detach window).

- **Other tree (`r43`) check:**
  - Vulnerable identically in `r43`: `qubes-core-admin/qubes/vm/mix/net.py:401-409` and `617-623`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/vm/mix/net.py:NetVMMixin.on_domain_unpaused_net -k 6` hits checked: `apply_deferred_netvm` (`net.py:355-395`), `on_domain_shutdown_net` (`net.py:309-326`), `on_domain_started_net` (`net.py:328-353`), `QubesVM.unpause` (`qubesvm.py:2237-2248`, confirms `libvirt_domain.resume()` runs before `domain-unpaused`), `on_property_pre_set_netvm` (`net.py:596-628`).
  - `qubesidx.py query --tree r44 -k 6 "domain-unpaused deferred netvm detach_network libvirt resume"` + repo-wide grep for `domain-pre-unpaused` checked: zero handlers register on `domain-pre-unpaused` across `qubes-core-admin`.

- **Confidence:** `medium` — the resume-before-detach ordering is verified directly in `qubesvm.py:2242-2246` and `net.py:397-405,614-619`, while the live window length and non-cooperating guest `detachDevice` timeout behavior in `libxl` were not tested dynamically.
