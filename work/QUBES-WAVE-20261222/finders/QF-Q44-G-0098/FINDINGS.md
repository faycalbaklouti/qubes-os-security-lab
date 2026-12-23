# Findings: Q44-G-0098 (`qubes-core-admin/qubes/firewall.py:1-579`)

## LEAD Q44-G-0098-01 | qubes-core-admin/qubes/firewall.py:150 | `DstHost.__init__` preserves leading zeros in CIDR prefix lengths, causing `nftables` octal subnet widening and conntrack desync

- **Trust boundary & call chain:**
  - Boundary 1 (`backup-restore-mgmt / delegated admin -> dom0 -> NetVM/sys-firewall`): `@tag:backup-restore-mgmt` (paranoid backup restore DispVM, permitted under default `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:19`) or a delegated management/GuiVM -> `QubesAdminAPI.vm_firewall_set` (`qubes/api/admin.py:2359-2375`) -> `Rule.from_api_string` (`qubes/firewall.py:421-430`) -> `DstHost.__init__` (`qubes/firewall.py:101-168`) -> `Firewall.save` (`qubes/firewall.py:517-560`) -> `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:516-520`) -> `Firewall.qdb_entries` (`qubes/firewall.py:578`) -> `DstHost.rule` (`qubes/firewall.py:170-172`) -> `sys-firewall` `NftablesWorker.prepare_rules` (`qubes-core-agent-linux/qubesagent/firewall.py:550-553`) -> `nft -f /dev/stdin` (`qubesagent/firewall.py:430-437`).
  - Boundary 2 (`guest AppVM -> NetVM/sys-firewall`): When a user, script, or restored backup configures a zero-padded CIDR rule (e.g. `<redacted-ip>/032`, `192.168.1.0/024`, `2001:db8::1/064`), a compromised AppVM behind `sys-firewall` reaches destinations outside the validated/displayed subnet (or keeps conntrack flows open when `drop` rules disagree between `nft` and `is_blocked`).

- **Attacker control, vulnerable code, and failure mode:**
  In `qubes-core-admin/qubes/firewall.py:140-168`:
  ```python
        else:
            untrusted_host, untrusted_prefixlen = untrusted_value.split("/", 1)
            if not untrusted_prefixlen.isdigit():
                raise ValueError("bad prefix length")
            prefixlen = int(untrusted_prefixlen)
            if prefixlen < 0:
                raise ValueError("netmask must be non-negative")
            self.prefixlen = prefixlen
            try:
                socket.inet_pton(socket.AF_INET6, untrusted_host)
                value = untrusted_value
                if prefixlen > 128:
                    raise ValueError("netmask for IPv6 must be <= 128")
                self.type = "dst6"
            except socket.error:
                try:
                    socket.inet_pton(socket.AF_INET, untrusted_host)
                    if prefixlen > 32:
                        raise ValueError("netmask for IPv4 must be <= 32")
                    self.type = "dst4"
                    if untrusted_host.count(".") != 3:
                        raise ValueError(
                            "Invalid number of dots in IPv4 address"
                        )
                    value = untrusted_value
                except socket.error:
                    raise ValueError("Invalid IP address: " + untrusted_host)

        super().__init__(value)
  ```
  Unlike `DstPorts.__init__` (`qubes/firewall.py:189-193`) and `IcmpType.__init__` (`qubes/firewall.py:209`), which canonicalize parsed integers back to decimal strings, `DstHost.__init__` parses `untrusted_prefixlen` in base 10 via `int(untrusted_prefixlen)` (`line 144`) but stores the raw `untrusted_value` verbatim (`lines 150, 164`).
  - Downstream, `NftablesWorker.prepare_rules()` (`qubes-core-agent-linux/qubesagent/firewall.py:550-553`) interpolates `rule['dst4']` / `rule['dst6']` verbatim into `nft` (`ip daddr ...` / `ip6 daddr ...`), and `nft`'s lexer parses leading-zero prefix lengths as **octal**:
    - Verified via `/usr/sbin/nft --debug=netlink -c`:
      - `<redacted-ip>/032` (validated by dom0 as decimal `/32` = 1 host, displayed as `<redacted-ip>/032` in `qvm-firewall`) compiles in `nft` to mask `0xc0ffffff` = **`/26`** (`<redacted-ip>/26`, 64 hosts).
      - `<redacted-ip>/024` (`/24`, 256 hosts) compiles to **`/20`** (4,096 hosts).
      - `<redacted-ip>/020` (`/20`, 4,096 hosts) compiles to **`/16`** (65,536 hosts).
      - `<redacted-ip>/010` (`/10`, 4M hosts) compiles to **`/8`** (16.7M hosts).
      - `2001:db8::1/0100` (`/100`) compiles to **`/64`** (`2^36` times wider); `2001:db8::1/064` (`/64`) compiles to **`/52`** (4,096 `/64` subnets).
      - Non-octal leading-zero prefixes (e.g., `10.0.0.0/08`, `2001:db8::1/0128`) fail `nft` syntax checking (`Error: syntax error, unexpected accept, expecting comma`), causing `RuleApplyError` in `sys-firewall` and dropping all traffic for that VM.
  - Furthermore, `FirewallWorker.is_blocked()` (`qubesagent/firewall.py:262-264`) uses Python `ipaddress.ip_network(rule['dst4'], False)`, which parses `032` as **decimal `/32`**. Thus on a `drop` rule like `action=drop dst4=<redacted-ip>/032` followed by `action=accept`, `nft` drops `<redacted-ip>` (`/26`) while `is_blocked()` treats the rule as `/32` and fails to drop an existing conntrack flow to `<redacted-ip>`.

- **Preconditions & unverified assumptions:**
  - Requires a firewall rule containing a leading-zero CIDR prefix length (`0[0-7]+` for silent widening/desync, or `0.*[89].*` for `nft` syntax failure), either from an untrusted backup restored in paranoid mode (`85-admin-backup-restore.policy:19`), a delegated management qube, or user/script input in dom0.
  - Netlink bytecode behavior was verified locally using `/usr/sbin/nft --debug=netlink -c` on this host; live Qubes `sys-firewall` runtime behavior with Fedora's shipped `nft` version should be confirmed during verification.

- **Decisive verification observation:**
  - Set `action=accept dst4=<redacted-ip>/032` via `qvm-firewall` or `admin.vm.firewall.Set` on a test qube behind `sys-firewall` (default policy `drop`). Observe that dom0 accepts the rule with `dsthost.prefixlen == 32` and `admin.vm.firewall.Get` outputs `action=accept dst4=<redacted-ip>/032`, while `nft list chain ip qubes-firewall qbs-<vm-ip>` in `sys-firewall` shows `ip daddr <redacted-ip>/26 accept` and packets from the qube to `<redacted-ip>` are forwarded instead of blocked. Repeat with `10.0.0.0/08` and observe `nft` syntax failure (`RuleApplyError`).

- **Duplicate check:**
  - **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. (Prior `octal` / `leading zero` entries in `tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md` concerned `qubes.ConnectTCP` ports, not `qubes/firewall.py` `DstHost` CIDR prefixes.)

- **`r43` tree status:**
  - **Present (identical code)** at `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/firewall.py:140-168` (lines 150 and 164 store `value = untrusted_value`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/firewall.py:DstHost.__init__`: checked `DstPorts.__init__` (`qubes/firewall.py:176-193`, clean — canonicalizes via `str(int)`), `IcmpType.__init__` (`qubes/firewall.py:201-209`, clean — canonicalizes via `int()`), `NetVMMixin.vmid_to_ipv4` (`qubes/vm/mix/net.py:109-118`, clean — integer arithmetic), `FirewallWorker.is_ip6` (`qubesagent/firewall.py:279-281`, clean).
  - `qubesidx.py query --tree r44 "CIDR IP prefix length validation leading zero octal nftables"` and `"inet_pton netmask prefixlen leading zero cidr validation"`: checked `NetVMMixin.on_feature_pre_set_net_fake_nm` (`qubes/vm/mix/net.py:702-711`, also uses `newvalue.isdigit()` without rejecting leading zeros, though consumed by guest `setup-ip` rather than `nft`), `NftablesWorker.prepare_rules` (`qubesagent/firewall.py:550-553`, passes `dst4`/`dst6` directly to `nft`), `qubes-core-agent-linux/init/functions:get_prefix_from_subnet` (`189-201`, subnet mask string conversion, clean).

- **Confidence:** `high` — verbatim source confirms missing canonicalization in `DstHost.__init__`, and `/usr/sbin/nft --debug=netlink -c` directly proved octal mask generation (`0xc0ffffff` for `/032`).

---

## LEAD Q44-G-0098-02 | qubes-core-admin/qubes/firewall.py:136 | `DstHost.__init__` lacks length bounds, allowing rules `>= QDB_MAX_DATA` (3072 B) to fail QubesDB reload and abort NetVM `domain-qdb-create`

- **Trust boundary & call chain:**
  - Boundary (`backup-restore-mgmt / delegated admin -> dom0 qubesd -> NetVM/sys-firewall`): `@tag:backup-restore-mgmt` (`85-admin-backup-restore.policy:19`, paranoid restore of an untrusted backup) or a delegated management/GuiVM -> `QubesDaemonProtocol` (`buffer_size = 65536`, `qubes/api/__init__.py:381`) -> `QubesAdminAPI.vm_firewall_set` (`qubes/api/admin.py:2359-2375`) -> `Rule.from_api_string` (`qubes/firewall.py:421-430`) -> `DstHost.__init__` (`qubes/firewall.py:132-168`) -> `Firewall.save` (`qubes/firewall.py:517-560`) -> `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:502-521`) -> `qdbpy_write` (`qubes-core-qubesdb/python/qubesdb.c:126-145`) -> `qdb_write` (`qubes-core-qubesdb/client/qdb-client.c:676`) / daemon (`qubes-core-qubesdb/daemon/db-cmds.c:127`).
  - Also triggered during `sys-firewall` startup via `QubesVM.start` (`qubes/vm/qubesvm.py:1705`) -> `create_qdb_entries` (`qubes/vm/qubesvm.py:3325`) -> `domain-qdb-create` -> `NetVMMixin.on_domain_qdb_create` (`qubes/vm/mix/net.py:745-755`) -> `self.reload_firewall_for_vm(vm)`.

- **Attacker control, vulnerable code, and failure mode:**
  In `qubes-core-admin/qubes/firewall.py:132-168`:
  ```python
                except socket.error:
                    self.type = "dsthost"
                    self.prefixlen = 0
                    safe_set = string.ascii_lowercase + string.digits + "-._"
                    if not all(c in safe_set for c in untrusted_value):
                        raise ValueError("Invalid hostname")
                    value = untrusted_value
        else:
            untrusted_host, untrusted_prefixlen = untrusted_value.split("/", 1)
            if not untrusted_prefixlen.isdigit():
                raise ValueError("bad prefix length")
            prefixlen = int(untrusted_prefixlen)
            ...
                value = untrusted_value
  ```
  Neither `RuleOption.__init__` (`qubes/firewall.py:39-45`) nor `DstHost.__init__` imposes any maximum length on `dsthost` (DNS FQDNs are at most 253 bytes) or zero-padded CIDR strings (Python `int()` allows up to 4,300 digits).
  - `QubesDaemonProtocol` allows up to 65,536 bytes per `admin.vm.firewall.Set` call, so a caller can save a single rule whose serialized `rule.rule` is `>= 3072` bytes (e.g., `action=accept dsthost=<3072 'a's>` or `action=accept dst4=<redacted-ip>/<3072 '0's>32`).
  - QubesDB enforces `QDB_MAX_DATA = 3072` (`qubes-core-qubesdb/include/qubesdb.h:93`; `client/qdb-client.c:676` rejects `value_len > 3072`; `daemon/db-cmds.c:127` rejects `data_len >= 3072`), raising `qubesdb.Error`.
  - Consequences across three callers of `reload_firewall_for_vm`:
    1. **Stale rules & dropped expiry timer on running VM (`on_firewall_changed`):** `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:514-520`) runs `self.untrusted_qdb.rm(base_dir)` first, then fails on `self.untrusted_qdb.write(base_dir + key, value)`, never reaching `self.untrusted_qdb.write(base_dir[:-1], "")`. `sys-firewall` never reloads (keeping old nftables rules while `firewall.xml` holds the new ones), and the uncaught exception aborts `Firewall.save()` at line `552` before line `560` (`loop.call_later`).
    2. **Cross-qube `sys-firewall` startup DoS (`on_domain_qdb_create`):** If the affected VM is running while its NetVM (`sys-firewall`) is restarted (e.g. started while NetVM was halted, where `reload_firewall_for_vm` returned early on `if not self.is_running(): return`), `NetVMMixin.on_domain_qdb_create` (`qubes/vm/mix/net.py:752-755`) calls `self.reload_firewall_for_vm(vm)` for every connected running VM with no error isolation. The uncaught `qubesdb.Error` aborts `create_qdb_entries()`, and `QubesVM.start` (`qubes/vm/qubesvm.py:1722-1734`) kills `sys-firewall`, denying network access to every other qube behind `sys-firewall`.
    3. **VM start failure (`on_pre_spawn`):** When `sys-firewall` is already running, `on_pre_spawn` (`qubes/vm/mix/net.py:772`) fails and prevents the restored VM from starting.
  - Related validation gap in the same function: `DstHost.__init__` (`qubes/firewall.py:102`) checks `if untrusted_value is None:` but not empty string `""` (so `DstHost("")` and `Rule.from_api_string("action=accept dsthost=comment=foo")` via `partition("comment=")` at `line 406` emit `dsthost=`, which fails closed via `gaierror` in `sys-firewall`).

- **Preconditions & unverified assumptions:**
  - Requires an attacker able to invoke `admin.vm.firewall.Set` (under default policies, `@tag:backup-restore-mgmt` during a user-initiated paranoid backup restore per `85-admin-backup-restore.policy:19`, or a delegated admin/GuiVM).
  - Cross-qube `sys-firewall` startup failure requires the restored VM to be running when `sys-firewall` starts (which occurs if the VM starts while `sys-firewall` is halted or if `sys-firewall` is restarted after an oversized rule is written while `sys-firewall` was down).

- **Decisive verification observation:**
  - Call `admin.vm.firewall.Set` with `action=accept dsthost=<3100 'a's>` on a halted qube (succeeds and writes `firewall.xml`). With `sys-firewall` running, attempt to start the qube and observe `qubesdb.Error` in `on_pre_spawn` -> `reload_firewall_for_vm`. With `sys-firewall` stopped, start the qube (or assign `netvm=sys-firewall` to a running qube) and then start `sys-firewall`; observe `domain-qdb-create` raising `qubesdb.Error` and `QubesVM.start` killing `sys-firewall`.

- **Duplicate check:**
  - **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. (Tracker `reproducers/H12-01-to-04-firewall-nftables/test_firewall_bugs.py` tested `QDB_MAX_DATA` inside `sys-firewall`'s `update_dns_info()` when DNS returns many IPs, not unbounded `DstHost` lengths accepted by dom0 `qubes/firewall.py` breaking `reload_firewall_for_vm` and `on_domain_qdb_create`.)

- **`r43` tree status:**
  - **Present (identical code)** at `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/firewall.py:132-168`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/firewall.py:DstHost.__init__` and `qubesidx.py query --tree r44 "QubesDB write value length limit QDB_MAX_DATA hostname firewall"`: checked `qdb_write` (`qubes-core-qubesdb/client/qdb-client.c:667-700`, checks `> QDB_MAX_DATA`), `qubesdb_write` (`daemon/db-core.c:132-155` and `daemon/db-cmds.c:127`, rejects `>= QDB_MAX_DATA`), `FirewallWorker.update_dns_info` (`qubesagent/firewall.py:157-182`, handles `len(path) > 64` error, not `>= QDB_MAX_DATA`), `Comment.__init__` (`qubes/firewall.py:249-259`, safe from QubesDB limit because `Comment.rule` returns `None`).

- **Confidence:** `medium` — the missing length bound in `DstHost.__init__`, `QDB_MAX_DATA = 3072` rejection in `qubes-core-qubesdb`, and `QubesVM.start` killing the NetVM on `domain-qdb-create` exception are directly confirmed in source; cross-qube impact depends on paranoid backup restore (or delegated admin) plus NetVM restart ordering.

---

## LEAD Q44-G-0098-03 | qubes-core-admin/qubes/firewall.py:469 | `Firewall.clone` does not save `firewall.xml`, causing named disposables to lose inherited firewall rules on `qubesd` restart

- **Trust boundary & call chain:**
  - Boundary (`guest named DispVM -> NetVM/sys-firewall`): `DispVM.__init__` (`qubes-core-admin/qubes/vm/dispvm.py:441`) -> `Firewall.clone` (`qubes/firewall.py:469-482`) -> (later `qubesd` restart or host reboot) -> `NetVMMixin.firewall` (`qubes/vm/mix/net.py:779`) -> `Firewall.__init__` (`qubes/firewall.py:446-453`) -> `Firewall.load` (`qubes/firewall.py:484-501`) -> `Firewall.load_defaults` (`qubes/firewall.py:465-467`) -> `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:516`).

- **Attacker control, vulnerable code, and failure mode:**
  In `qubes-core-admin/qubes/firewall.py:469-501`:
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

    def load(self):
        """Load firewall settings from a file"""
        firewall_conf = os.path.join(self.vm.dir_path, self.vm.firewall_conf)
        if os.path.exists(firewall_conf):
            ...
        else:
            self.load_defaults()
  ```
  `Firewall.clone()` only sets `self.rules` in memory and never writes `firewall.xml` (and `DispVM.__init__` at `qubes/vm/dispvm.py:441` never calls `self.firewall.save()`). For a named disposable inherited from a firewalled disposable template, no `firewall.xml` exists on disk. After any `qubesd` restart or reboot, `Firewall.load()` sees `os.path.exists(firewall_conf) == False` and calls `self.load_defaults()` (`[Rule(None, action="accept")]`), silently failing open to unrestricted outbound access. Additionally, `qubes/backup.py:428-430` skips backing up firewall rules when `firewall.xml` does not exist on disk.

- **Preconditions & unverified assumptions:**
  - Default Qubes OS configuration; user creates a named disposable based on a disposable template with restrictive firewall rules and restarts `qubesd` or reboots before starting the named disposable. Compromised software inside the named disposable needs no special privileges.

- **Decisive verification observation:**
  - Create a disposable template with a single `drop` rule, create a named disposable from it, confirm `firewall.xml` is absent in the named disposable's directory, restart `qubesd`, and inspect `qvm-firewall <named-dispvm>` and outbound connectivity in `sys-firewall`: rules revert to `action=accept` and previously blocked outbound packets succeed.

- **Duplicate check:**
  - **Already reported (open / unfixed in `r44` and `r43`):** `ADV:04-HIGH-named-disposable-loses-inherited-firewall` in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/01-in-qubes-threat-model-qsb/04-HIGH-named-disposable-loses-inherited-firewall.md`; upstream `QubesOS/qubes-issues#11318` and open PR `QubesOS/qubes-core-admin#1000`.

- **`r43` tree status:**
  - **Present (identical code)** at `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/firewall.py:516-550`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/firewall.py:Firewall.clone` and `qubesidx.py query --tree r44 "clone firewall rules disposable template save xml defaults"`: checked `PropertyHolder.clone_properties` (`qubes/__init__.py:764-789`), `DeviceAssignment.clone` (`qubes/device_protocol.py:1325-1336`), `VirtualDevice.clone` (`qubes/device_protocol.py:420-429`), `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:502-521`); `Firewall.clone` is the only firewall clone site and `DispVM.__init__` (`qubes/vm/dispvm.py:441`) is its only non-test caller.

- **Confidence:** `high` — directly confirmed in `r44` source and previously live-verified in tracker `ADV:04`.

---

## LEAD Q44-G-0098-04 | qubes-core-admin/qubes/firewall.py:484 | Expiring firewall rules survive `qubesd` restart, disposable clone, host suspend/resume, or reload error; `Firewall.save` leaks uncancelled expiry timers

- **Trust boundary & call chain:**
  - Boundary 1 (`guest AppVM / DispVM -> NetVM/sys-firewall`): `Expire.rule` (`qubes/firewall.py:234-236`) returns `None`, so `sys-firewall` never receives expiration timestamps; revocation depends exclusively on dom0 scheduling `self._expire_rules` via `loop.call_later(...)` (`qubes/firewall.py:560`), which is missing in `Firewall.load` (`qubes/firewall.py:484-501`) and `Firewall.clone` (`qubes/firewall.py:469-482`), pauses across S3 suspend (`loop.call_later`), and is skipped if `self.vm.fire_event("firewall-changed")` (`line 552`) raises.
  - Boundary 2 (`backup-restore-mgmt / delegated admin -> dom0 qubesd`): Repeated calls to `admin.vm.firewall.Set` (`qubes/api/admin.py:2375`) -> `Firewall.save` (`qubes/firewall.py:554-560`) with `expire=` rules accumulate uncancelled `TimerHandle` callbacks in `qubesd`'s event loop.

- **Attacker control, vulnerable code, and failure mode:**
  In `qubes-core-admin/qubes/firewall.py:484-501` and `552-560`:
  ```python
    def load(self):
        """Load firewall settings from a file"""
        firewall_conf = os.path.join(self.vm.dir_path, self.vm.firewall_conf)
        if os.path.exists(firewall_conf):
            self.rules = []
            tree = lxml.etree.parse(firewall_conf)
            root = tree.getroot()

            version = root.get("version", "1")
            if version == "2":
                self.load_v2(root)
            ...
        else:
            self.load_defaults()
  ```
  ```python
        self.vm.fire_event("firewall-changed")

        if nearest_expire and not self.vm.app.vmm.offline_mode:
            loop = asyncio.get_event_loop()
            # by documentation call_at use loop.time() clock, which not
            # necessary must be the same as time module; calculate delay and
            # use call_later instead
            expire_when = nearest_expire - datetime.datetime.now()
            loop.call_later(expire_when.total_seconds(), self._expire_rules)
  ```
  Four defects combine in this expiry lifecycle:
  1. **Missing timer on `load()` (`lines 484-501`) and `clone()` (`lines 469-482`):** `loop.call_later(..., self._expire_rules)` is called only in `Firewall.save()`. After a `qubesd` restart/reboot (or when a disposable is cloned from a template with an active `expire=` rule), `_expire_rules()` is never scheduled, so the temporary `accept` rule stays active in `sys-firewall` indefinitely even though `Rule.api_rule` (`lines 388-389`) hides it from `qvm-firewall` and Qube Settings.
  2. **Monotonic clock pause on suspend (`lines 555-560`):** `loop.call_later()` uses `CLOCK_MONOTONIC`, which stops during host S3 suspend, leaving expired temporary `accept` rules enforced in `sys-firewall` after resume until the remaining monotonic duration elapses.
  3. **Event-before-schedule ordering (`lines 552 vs 560`):** `self.vm.fire_event("firewall-changed")` runs before `loop.call_later(...)`; any exception during NetVM QubesDB reload prevents scheduling `_expire_rules()` altogether.
  4. **Uncancelled timer accumulation (`line 560`):** `Firewall.save()` discards the returned `TimerHandle` and never cancels prior timers. `N` calls to `admin.vm.firewall.Set` containing `K` distinct future `expire=` timestamps queue `N` concurrent timer chains; each timer firing executes `_expire_rules()` -> `load()` + `save()` (`2 * fsync()` + `firewall-changed`) and schedules another timer for the next timestamp (`N * K` synchronous disk sync cycles in `qubesd` after the caller exits), and pending `TimerHandle`s pin deleted `QubesVM` instances in memory. (Note also that `Firewall._expire_rules` at `lines 510-515` calls `self.load()`, which would revert an unsaved disposable lacking `firewall.xml` to `load_defaults()` `action=accept` if a fix scheduled `_expire_rules` without saving or keeping in-memory rules.)

- **Preconditions & unverified assumptions:**
  - Items 1-2 occur under Qubes OS defaults whenever a user grants temporary network access (`qvm-firewall ... expire=...` or Qube Settings "Allow full access for X min") and `qubesd` restarts, a disposable starts from that template, or the host suspends before expiry. The compromised guest needs only to keep sending traffic past expiry.
  - Item 4 requires a caller permitted `admin.vm.firewall.Set` (`@tag:backup-restore-mgmt` or delegated admin).

- **Decisive verification observation:**
  - Add a temporary `accept` rule with `expire=+20` on a restricted qube, restart `qubesd` (or clone a disposable from that template, or suspend the host past expiry), wait past the expiry timestamp, and observe `qvm-firewall` hiding the expired rule while `nft list chain` in `sys-firewall` still contains `accept` and the qube still reaches external hosts. For item 4, call `save()` `N` times with `K` staggered `expire=` rules and observe `N * K` `_expire_rules()` invocations in `qubesd`.

- **Duplicate check:**
  - **Partially already reported (open / unfixed in `r44` and `r43`):** Missing timer on `load()`/`clone()` is `ADV:05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart` (`QubesOS/qubes-issues#11319`, open PR `QubesOS/qubes-core-admin#999`). Suspend/resume expiry drift is open PR `QubesOS/qubes-core-admin#1036`.
  - **New secondary observations:** `fire_event("firewall-changed")` before `loop.call_later` (`lines 552-560`) and uncancelled `TimerHandle` chain multiplication in `Firewall.save()` (`line 560`) were not found in `history.tsv` or `ref/tracker/`.

- **`r43` tree status:**
  - **Present (identical code)** at `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/firewall.py:516-550` (`clone`/`load`) and `600-643` (`save`, `fire_event` at `line 635`, `call_later` at `line 643`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/firewall.py:Firewall.save`, `Firewall.load`, and `qubesidx.py query --tree r44 "asyncio call_later expire timer firewall reload clone save"`: checked `Qubes.save` (`qubes/app.py:1533-1574`, no timers), `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:502-521`), `GpgServer.request_timer` (`qubes-app-linux-split-gpg2/splitgpg2/__init__.py:615-641`, stores and cancels its timer properly), `systemd_extend_timeout` (`qubes/utils.py:198-211`, clean).

- **Confidence:** `high` — primary expiry bypasses on `load()`/`clone()`/`suspend` are directly visible in source and already live-verified in tracker `ADV:05`; ordering and uncancelled timer accumulation are directly confirmed from lines `552-560`.

---

## LEAD Q44-G-0098-05 | qubes-core-admin/qubes/firewall.py:578 | `Firewall.qdb_entries` double-evaluates `rule.expire.expired`, allowing a TOCTOU `None` write to abort `reload_firewall_for_vm` after wiping QubesDB

- **Trust boundary & call chain:**
  - Boundary (`guest AppVM -> NetVM/sys-firewall`): `Firewall._expire_rules` (`qubes/firewall.py:510-515`) or `QubesAdminAPI.vm_firewall_set/reload` (`qubes/api/admin.py:2375,2388`) -> `Firewall.save` (`qubes/firewall.py:552`) -> `NetVMMixin.on_firewall_changed` (`qubes/vm/mix/net.py:762`) -> `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:514-520`) -> `Firewall.qdb_entries` (`qubes/firewall.py:562-579`) -> `Rule.rule` (`qubes/firewall.py:371-373`) -> `qdbpy_write` (`qubes-core-qubesdb/python/qubesdb.c:126-145`).

- **Attacker control, vulnerable code, and failure mode:**
  In `qubes-core-admin/qubes/firewall.py:371-373` and `572-579`:
  ```python
    @property
    def rule(self):
        if self.expire and self.expire.expired:
            return None
  ```
  ```python
        for ruleno, rule in zip(itertools.count(), self.rules):
            if rule.expire and rule.expire.expired:
                continue
            # exclude rules for another address family
            if rule.dsthost and rule.dsthost.type == exclude_dsttype:
                continue
            entries["{:04}".format(ruleno)] = rule.rule
        return entries
  ```
  And in `qubes-core-admin/qubes/vm/mix/net.py:514-520`:
  ```python
            self.untrusted_qdb.rm(base_dir)
            # write new rules
            for key, value in vm.firewall.qdb_entries(
                addr_family=addr_family
            ).items():
                self.untrusted_qdb.write(base_dir + key, value)
            # signal its done
            self.untrusted_qdb.write(base_dir[:-1], "")
  ```
  `qdb_entries()` checks `rule.expire.expired` (`datetime.datetime.now()`) at line `573`, and then calls `rule.rule` at line `578`, which evaluates `self.expire.expired` a second time. If wall-clock time crosses `rule.expire.datetime` between line `573` and line `578` (most likely when `_expire_rules()` wakes slightly early right near `nearest_expire`), `rule.rule` returns `None` and `entries["{:04}".format(ruleno)]` is set to `None`.
  - `NetVMMixin.reload_firewall_for_vm` has already called `self.untrusted_qdb.rm(base_dir)`, and then passes `None` to `self.untrusted_qdb.write(base_dir + key, None)`. In `qubes-core-qubesdb/python/qubesdb.c:137`, `PyArg_ParseTuple(args, "ss#", ...)` raises `TypeError`.
  - That exception aborts `reload_firewall_for_vm` before `self.untrusted_qdb.write(base_dir[:-1], "")` notifies `sys-firewall` (leaving the expired `accept` rule active in `nftables`) and aborts `Firewall.save()` at line `552` before `loop.call_later(...)` at line `560` (so no follow-up expiry timer is scheduled, keeping the expired rule active indefinitely).

- **Preconditions & unverified assumptions:**
  - Requires a running VM with an expiring rule where `reload_firewall_for_vm` runs at the exact microsecond window when `datetime.datetime.now()` passes `rule.expire.datetime` between lines `573` and `578`. An unprivileged guest cannot directly control dom0's timing to reliably hit this narrow window; it occurs naturally only if `_expire_rules()` wakes microseconds early due to clock/timer jitter.

- **Decisive verification observation:**
  - Unit-test `Firewall.qdb_entries()` with a mock clock advancing across `rule.expire.datetime` between the first and second `Expire.expired` calls; observe `qdb_entries()` returning `{"policy": "drop", "0000": None}` instead of skipping the expired rule, and `reload_firewall_for_vm` raising `TypeError` inside `untrusted_qdb.write` after `rm(base_dir)` and before `write(base_dir[:-1], "")`.

- **Duplicate check:**
  - **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.

- **`r43` tree status:**
  - **Present (identical code)** at `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/firewall.py:645-662` (lines `656` and `661`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/firewall.py:Firewall.qdb_entries` and `qubesidx.py query --tree r44 "expired rule check twice TOCTOU returns None QubesDB write"`:
    - **Sibling variant found** in `QubesAdminAPI.vm_firewall_get` (`qubes-core-admin/qubes/api/admin.py:2346-2348`): `"{}\n".format(rule.api_rule) for rule in self.dest.firewall.rules if rule.api_rule is not None` evaluates `rule.api_rule` twice, which would emit literal `"None\n"` on the same microsecond race.
    - Checked `FirewallWorker.read_rules` (`qubesagent/firewall.py:115-135`, reads bytes from QubesDB, no expiry check), `Firewall._expire_rules` (`qubes/firewall.py:510-515`), `qdbpy_write` (`qubes-core-qubesdb/python/qubesdb.c:126-145`, enforces `"ss#"`).

- **Confidence:** `low` — the code bug and failure consequence are certain, but the microsecond race window cannot be directly steered by an untrusted guest under defaults, making real-world exploitation unlikely compared to LEADs 01-04.
