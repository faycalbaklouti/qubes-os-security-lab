# Security Audit Findings: Q43-D-0049 (`qubes-core-admin/qubes/firewall.py`)

## LEAD Q43-D-0049-01 | qubes-core-admin/qubes/firewall.py:516 | `Firewall.clone()` does not persist cloned rules to `firewall.xml`, causing named disposables to revert to allow-all after `qubesd` restart

- **Trust boundary & call chain**:
  - Boundary: `AppVM/DispVM -> NetVM/ProxyVM` (untrusted software in a named disposable bypasses inherited firewall restrictions enforced by `sys-firewall`).
  - Call chain:
    1. User creates a named disposable (`auto_cleanup=False`) based on a firewalled disposable template (`DispVM.__init__`, `qubes-core-admin/qubes/vm/dispvm.py:397`), which calls `self.firewall.clone(template.firewall)`.
    2. `Firewall.clone()` (`qubes-core-admin/qubes/firewall.py:516-529`) assigns `self.rules = rules` in memory only and never calls `self.save()`.
    3. `qubesd` restarts (on reboot or `qubes-core-dom0` package update).
    4. When the named disposable next starts, `NetVMMixin.on_domain_started_net` (`qubes-core-admin/qubes/vm/mix/net.py:341`) -> `reload_firewall_for_vm` (`net.py:520`) accesses `vm.firewall` (`net.py:783`) -> `Firewall.__init__` (`firewall.py:500`) -> `Firewall.load()` (`firewall.py:534,550`).
    5. Because `/var/lib/qubes/appvms/<disp>/firewall.xml` was never created, `os.path.exists(firewall_conf)` is `False`, so `Firewall.load_defaults()` (`firewall.py:512-514`) loads `[Rule(None, action="accept")]` and pushes `0000 = action=accept` to `sys-firewall`.

- **Attacker control, vulnerable code, and impact**:
  - The attacker controls code running inside a named disposable that the user intended to restrict via its disposable template's firewall rules.
  - Vulnerable code (`qubes-core-admin/qubes/firewall.py:516-529`):
    ```python
        def clone(self, other):
            """Clone firewall settings from other instance.
            This method discards pre-existing firewall settings.

            :param other: other :py:class:`Firewall` instance
            """
            rules = []
            for rule in other.rules:
                # Rule constructor require some action, will be overwritten by
                # clone_properties below
                new_rule = Rule(action="drop")
                new_rule.clone_properties(rule)
                rules.append(new_rule)
            self.rules = rules
    ```
  - Because `firewall.xml` is never saved to disk (neither in `Firewall.clone()` nor in `DispVM.__init__`), any `qubesd` restart or host reboot silently replaces the named disposable's inherited restrictive firewall rules with `action=accept`, allowing the compromised disposable to make arbitrary outbound network connections. (In addition, if `other.rules` contains any `expire=` rule, `clone()` copies it without scheduling `_expire_rules`; see Lead 02.)

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires a named disposable (`auto_cleanup=False`, a standard Qubes OS feature) created from a disposable template with custom firewall rules, plus a subsequent `qubesd` restart or host reboot without the user having manually edited and saved the named disposable's firewall rules afterward.
  - No unverified assumptions: verified directly in `dispvm.py:397`, `firewall.py:516-550`, and `net.py:506-525,780-784`.

- **Decisive verification observation**:
  - Create a disposable template with a drop-all firewall (`qvm-firewall <dvm-tpl> del --rule-no 0`), create a named disposable from it, verify `/var/lib/qubes/appvms/<named-disp>/firewall.xml` does not exist while `qvm-firewall <named-disp> list` initially shows no accept rule, restart `qubesd`, and observe that `qvm-firewall <named-disp> list` and `sys-firewall`'s QubesDB `/qubes-firewall/<ip>/0000` now show `action=accept` instead of `drop`.

- **Duplicate check**:
  - **Already reported** (not yet fixed in `r43` or `r44`):
    - `/srv/lanes/qubeswave/history.tsv`: `ADV:04-HIGH-named-disposable-loses-inherited-firewall`, `QubesOS/qubes-issues#11318`, open PR `QubesOS/qubes-core-admin#1000`.
    - `/srv/lanes/qubeswave/ref/tracker/advisories/01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md`.

- **Status in `r44`**:
  - **Same vulnerable code present in `r44`** at `qubes-core-admin/qubes/firewall.py:469-482` (`Firewall.clone` is identical).

- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/firewall.py:Firewall.clone`: checked top hits including `qubes/device_protocol.py:DeviceAssignment.clone` (`:1317-1328`), `qubes/device_protocol.py:VirtualDevice.clone` (`:420-429`), `qubes/__init__.py:PropertyHolder.clone_properties` (`:793-818`), and `qubes/vm/mix/net.py:NetVMMixin.reload_firewall_for_vm` (`:506-525`).
  - `qubesidx.py query "clone firewall rules or properties without saving to disk persistence"`: checked `qubes/vm/qubesvm.py:QubesVM.clone_disk_files` (`r43:2287`), `qubesappmenusext/__init__.py:AppmenusExtension.clone_disk_files`, and `qubes/api/admin.py:QubesAdminAPI.vm_firewall_set`. Unlike `DispVM.__init__` (`dispvm.py:397`), `vm_firewall_set` (`admin.py:1841`) explicitly calls `save()`. No separate unpersisted firewall clone path was found in other repos in the index.

- **Confidence**:
  - **high** — direct, unconditional omission of persistence in `Firewall.clone()` and `DispVM.__init__()`, verified line by line and already confirmed in live Qubes OS 4.3.2 tests (`ADV:04-HIGH`).

---

## LEAD Q43-D-0049-02 | qubes-core-admin/qubes/firewall.py:531 | `Firewall.load()` (and `Firewall.clone()`) never schedules expiry timers, so temporary allow rules remain enforced in `sys-firewall` indefinitely after `qubesd` restart or cloning

- **Trust boundary & call chain**:
  - Boundary: `AppVM -> NetVM/ProxyVM` (compromised qube granted temporary outbound access retains network access indefinitely past expiration).
  - Call chain:
    1. User configures a temporary firewall rule with `expire=<epoch>` (e.g., Qube Settings "Allow full access for X min" or `qvm-firewall <vm> add accept expire=+300`), which calls `admin.vm.firewall.Set` (`qubes/api/admin.py:1841`) -> `Firewall.save()` (`qubes/firewall.py:600-643`). `save()` writes `firewall.xml` and schedules `loop.call_later(..., self._expire_rules)` in the running `qubesd` process.
    2. Before expiration, `qubesd` restarts (or host reboots, or a `DispVM` clones the disposable template via `Firewall.clone()` at `qubes/firewall.py:516-529`).
    3. On restart/load, `NetVMMixin.firewall` (`qubes/vm/mix/net.py:783`) invokes `Firewall.__init__` -> `Firewall.load()` (`qubes/firewall.py:531-550`), which reads `firewall.xml` via `load_v2()` (`:586-591`) without scheduling any `_expire_rules` timer (and `vm.firewall` is lazy, so if the qube was already running before `qubesd` restarted, `load()` is not even called automatically at startup).
    4. `sys-firewall` retains the temporary `action=accept` rule in `/qubes-firewall/<ip>/` and nftables indefinitely after the expiration timestamp passes, while `admin.vm.firewall.Get` (`Rule.api_rule`, `:387`) hides the expired rule from `qvm-firewall` and Qube Settings.

- **Attacker control, vulnerable code, and impact**:
  - The attacker controls code inside a qube that was granted temporary network access (`expire=`). Once `qubesd` restarts before the rule expires (or if the rule was inherited via `Firewall.clone()`), the expiration timer never fires and the attacker retains permanent network access in `sys-firewall` while administrative tools show the rule as gone.
  - Vulnerable code (`qubes-core-admin/qubes/firewall.py:531-550`):
    ```python
        def load(self):
            """Load firewall settings from a file"""
            firewall_conf = os.path.join(self.vm.dir_path, self.vm.firewall_conf)
            if os.path.exists(firewall_conf):
                self.rules = []
                tree = lxml.etree.parse(firewall_conf)
                root = tree.getroot()

                version = root.get("version", "1")
                if version == "1":
                    self.load_v1(root)
                elif version == "2":
                    self.load_v2(root)
                else:
                    raise qubes.exc.QubesVMError(
                        self.vm,
                        "Unsupported firewall.xml version: {}".format(version),
                    )
            else:
                self.load_defaults()
    ```
  - Only `Firewall.save()` (`:637-643`) schedules `self._expire_rules`; neither `Firewall.load()` nor `Firewall.clone()` inspects `rule.expire` or schedules the timer.

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires a qube with a temporary `expire=` firewall rule (standard Qube Settings / `qvm-firewall` feature) and either a `qubesd` restart/reboot before expiry or a disposable cloned from a template with an active temporary rule.
  - No unverified assumptions: verified directly across `firewall.py:516-550,600-643`, `net.py:506-525,780-784`, and `admin.py:1820-1841`.

- **Decisive verification observation**:
  - Add a temporary `accept expire=+30` rule to a running restricted qube, restart `qubesd` before the 30s elapse, wait until >30s have passed, and observe that `qvm-firewall <vm> list` omits the expired rule while `sys-firewall`'s QubesDB `/qubes-firewall/<ip>/0000` still contains `action=accept` and the qube can still reach external hosts.

- **Duplicate check**:
  - **Already reported** (not yet fixed in `r43` or `r44`):
    - `/srv/lanes/qubeswave/history.tsv`: `ADV:05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart`, `QubesOS/qubes-issues#11319`, open PR `QubesOS/qubes-core-admin#999` ("firewall: schedule rule expiry on load and clone").
    - `/srv/lanes/qubeswave/ref/tracker/advisories/01-in-qubes-threat-model-qsb/05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart.md`.

- **Status in `r44`**:
  - **Same vulnerable code present in `r44`** at `qubes-core-admin/qubes/firewall.py:484-501` (`Firewall.load`) and `:469-482` (`Firewall.clone`).

- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/firewall.py:Firewall.load`: checked `qubes/app.py:Qubes.load` (`:1104-1171`), `qubes/vm/mix/net.py:NetVMMixin.firewall` (`:780-784`, lazy initialization compounds this bug because `Firewall.load()` is not invoked on `domain-load`), and `qubes/vm/mix/net.py:NetVMMixin.reload_firewall_for_vm` (`:506-525`).
  - `qubesidx.py query "asyncio call_later timer expiration firewall rule restart suspend"`: checked `qubes/firewall.py:Firewall._expire_rules`, `qubes/api/internal.py:QubesInternalAPI.suspend_post`, `qrexec/tools/qrexec_policy_agent.py:GtkOneTimerHelper._timer_schedule` (interactive prompt timer only), and `splitgpg2/__init__.py:GpgServer.request_timer` (short-lived in-memory approval timer). No other persistent expiry timer in `qubes-core-admin` loses state across `qubesd` restarts.

- **Confidence**:
  - **high** — verified directly in `Firewall.load()` and `Firewall.clone()`, with existing live confirmation in `ADV:05-MEDIUM`.

---

## LEAD Q43-D-0049-03 | qubes-core-admin/qubes/firewall.py:637 | `Firewall.save()` schedules rule expiry with monotonic `loop.call_later()`, leaving expired temporary allow rules active in `sys-firewall` after host suspend/resume

- **Trust boundary & call chain**:
  - Boundary: `AppVM -> NetVM/ProxyVM` (compromised qube with a temporary `expire=` allow rule keeps network access after host resume even though the wall-clock expiration time passed while suspended).
  - Call chain:
    1. User sets a temporary `accept expire=<epoch>` rule via `admin.vm.firewall.Set` (`qubes/api/admin.py:1841`) -> `Firewall.save()` (`qubes/firewall.py:600-643`).
    2. `Firewall.save()` computes `expire_when = nearest_expire - datetime.datetime.now()` (wall-clock delta) and calls `loop.call_later(expire_when.total_seconds(), self._expire_rules)` (`firewall.py:642-643`).
    3. Host suspends to RAM (S3) for longer than `expire_when`. Python's `asyncio` event loop uses `CLOCK_MONOTONIC`, which stops advancing during suspend.
    4. Host wakes up; `QubesInternalAPI.suspend_post` (`qubes-core-admin/qubes/api/internal.py:362-387`) resumes VMs without triggering `_expire_rules` or reloading expired firewall rules.
    5. The resumed qube retains its expired `action=accept` rule in `sys-firewall` for the full remaining pre-suspend monotonic delay even though `datetime.datetime.now() > rule.expire.datetime` and `qvm-firewall` hides the rule.

- **Attacker control, vulnerable code, and impact**:
  - The attacker controls code inside a qube granted temporary outbound network access (`expire=`). After the host suspends and later resumes past the rule's expiration timestamp, the qube can still send outbound traffic through `sys-firewall` until the paused monotonic timer finishes counting down. (Additionally, `save()` never cancels prior `TimerHandle` callbacks on overwrite, and naive local-time `fromtimestamp`/`datetime.now` can drift by 1 hour on DST fallback.)
  - Vulnerable code (`qubes-core-admin/qubes/firewall.py:637-643`):
    ```python
            if nearest_expire and not self.vm.app.vmm.offline_mode:
                loop = asyncio.get_event_loop()
                # by documentation call_at use loop.time() clock, which not
                # necessary must be the same as time module; calculate delay and
                # use call_later instead
                expire_when = nearest_expire - datetime.datetime.now()
                loop.call_later(expire_when.total_seconds(), self._expire_rules)
    ```

- **Preconditions under Qubes OS defaults & unverified assumptions**:
  - Requires a running qube with an active temporary `expire=` firewall rule and a host suspend/resume cycle spanning past the expiration timestamp.
  - Confirmed in `qubes-core-admin/qubes/api/internal.py:362-387` that `suspend_post` does not check or reload firewall rules on resume.

- **Decisive verification observation**:
  - Set a temporary `accept expire=+300` rule on a restricted running qube, suspend the host for >5 minutes, resume the host, and immediately observe that `qvm-firewall <vm> list` no longer shows the expired rule while `sys-firewall`'s QubesDB `/qubes-firewall/<ip>/0000` still enforces `action=accept` and allows outbound traffic for the remaining ~5 minutes of monotonic time.

- **Duplicate check**:
  - **Already reported** (not yet fixed in `r43` or `r44`):
    - `/srv/lanes/qubeswave/history.tsv`: open PR `QubesOS/qubes-core-admin#1036` (`[open/sec:low] Drop expired firewall rules on resume`).

- **Status in `r44`**:
  - **Same vulnerable code present in `r44`** at `qubes-core-admin/qubes/firewall.py:554-560`.

- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/firewall.py:Firewall.save`: checked `qubes/app.py:Qubes.save`, `qubes/firewall.py:Firewall._expire_rules`, `qubes/vm/mix/net.py:NetVMMixin.reload_firewall_for_vm`, and `qubes/ext/r3compatibility.py:R3Compatibility.write_iptables_qubesdb_entry`.
  - `qubesidx.py query "asyncio call_later timer expiration firewall rule restart suspend"`: checked `qubes/api/internal.py:QubesInternalAPI.suspend_post` (`r43:362`), `qubes/vm/qubesvm.py:QubesVM.resume` (`r44:2200`), and `splitgpg2/__init__.py:GpgServer.request_timer` (`r44:615`). `splitgpg2` uses an in-memory approval timer inside VaultVM rather than persistent wall-clock expiration timestamps; `suspend_post` in `qubes-core-admin` has no firewall expiration reconciliation hook.

- **Confidence**:
  - **high** — direct consequence of `asyncio` `CLOCK_MONOTONIC` behavior in `loop.call_later` (`firewall.py:643`) combined with no firewall expiry check in `suspend_post` (`internal.py:362-387`).
