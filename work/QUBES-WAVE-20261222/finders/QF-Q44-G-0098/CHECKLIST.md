# Bug-Class Sweep Checklist: Q44-G-0098 (`qubes-core-admin/qubes/firewall.py:1-579`)

Target tree: `r44` (`/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/firewall.py`, 579 lines, 42 functions).
Comparison tree: `r43` (`/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/firewall.py`, 662 lines; diff is removal of `Rule.from_xml_v1` and `Firewall.load_v1` plus variable rename `tmp_io` -> `tmp_fh`).

## a. C memory & integer safety
- **Scope check:** `qubes/firewall.py` is pure Python; C boundary is only crossed indirectly via `lxml.etree` (`qubes/firewall.py:489,522-546`), `socket.inet_pton` (`qubes/firewall.py:109,120,149,156`), and downstream `qubesdb` C Python extension (`qubes-core-qubesdb/python/qubesdb.c:126-145` -> `qdb_write` -> `QDB_MAX_DATA = 3072`).
- **Integer parsing / range checks inspected:**
  - `DstHost.__init__` (`qubes/firewall.py:111-115,126-130,142-158`): Python `int()` on `untrusted_prefixlen` validates decimal `0 <= prefixlen <= 32/128`, but fails to canonicalize or reject leading zeros (see LEAD Q44-G-0098-01). Also `self.prefixlen = prefixlen or 128` / `prefixlen or 32` (`qubes/firewall.py:111,126`) silently converts explicit `prefixlen=0` to `128`/`32` (not reachable from `r44` callers since `Rule.from_xml_v1` was removed, though reachable via `Rule.from_xml_v1` in `r43` or direct library call).
  - `DstPorts.__init__` (`qubes/firewall.py:176-193`): parses `int`s, checks `0 <= port < 65536` and `lo <= hi`, canonicalizes to decimal strings without leading zeros. Clean.
  - `IcmpType.__init__` (`qubes/firewall.py:201-209`): enforces `len <= 3` and `.isdigit()` for strings, checks `0 <= val <= 255`, canonicalizes via `int()`. Clean.
  - `Expire.__init__` (`qubes/firewall.py:225-232`): validates ASCII digits via `RuleOption.__init__` + `.isdigit()`, then calls `datetime.datetime.fromtimestamp(int(untrusted_value))`. Extreme values raise `ValueError`/`OverflowError`, caught cleanly by `QubesDaemonProtocol.respond` (`qubes/api/__init__.py:471-505`).
- **C boundary data-length limit (`QDB_MAX_DATA = 3072`):** `DstHost.__init__` (`qubes/firewall.py:132-168`) enforces no length cap on `dsthost` or zero-padded CIDR strings, allowing rules `>= 3072` bytes to pass `admin.vm.firewall.Set` and fail `qdb_write` (see LEAD Q44-G-0098-02).
- **C binding `PyArg_ParseTuple("ss#")` type check:** `Firewall.qdb_entries` (`qubes/firewall.py:573-578`) can emit `None` on expiry TOCTOU, causing `qdbpy_write` to raise `TypeError` (see LEAD Q44-G-0098-05).

## b. Shared memory & double-fetch / TOCTOU
- **QubesDB publish sequence inspected:** `Firewall.qdb_entries` (`qubes/firewall.py:562-579`) called by `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:502-521`).
  - **Finding (LEAD Q44-G-0098-05):** `qdb_entries()` checks `rule.expire.expired` at `qubes/firewall.py:573` and then calls `rule.rule` at `qubes/firewall.py:578`, which checks `self.expire.expired` a second time (`qubes/firewall.py:372-373`) using live `datetime.datetime.now()`. Crossing the expiry timestamp between the two checks stores `None` in `entries[key]` and raises `TypeError` in `untrusted_qdb.write` after `untrusted_qdb.rm(base_dir)` wiped QubesDB and before the commit write `write(base_dir[:-1], "")`.
  - **Sibling observation outside chunk:** `QubesAdminAPI.vm_firewall_get` (`qubes/api/admin.py:2346-2348`) similarly evaluates `rule.api_rule` twice (`"{}\n".format(rule.api_rule) ... if rule.api_rule is not None`), which could emit `"None\n"` on the same microsecond race.
- **No direct Xen grant/vchan/SHM access** in this file.

## c. Path, filename & filesystem safety
- **`firewall.xml` path construction inspected:** `Firewall.load` (`qubes/firewall.py:486`) and `Firewall.save` (`qubes/firewall.py:519`) use `os.path.join(self.vm.dir_path, self.vm.firewall_conf)`, where `NetVMMixin.firewall_conf` (`qubes/vm/mix/net.py:168-169`) returns constant `"firewall.xml"` and `self.vm.dir_path` is dom0-owned (`/var/lib/qubes/...`). Clean.
- **Atomic write and permissions inspected:** `Firewall.save` (`qubes/firewall.py:543-546`) uses `qubes.utils.replace_file(firewall_conf, permissions=0o664)` (`qubes/utils.py:225-248`), which uses `tempfile.NamedTemporaryFile(dir=tmp_dir, delete=False)`, `fchmod`, `fsync`, atomic `os.rename`, and `fsync` of parent dir, matching dom0 `root:qubes` management permissions. Clean.
- **XML parser safety inspected:** `Firewall.load` (`qubes/firewall.py:489`) uses `lxml.etree.parse(firewall_conf)`. Verified locally that default `lxml.etree.XMLParser` does not resolve external entities (`XMLSyntaxError: Entity 'xxe' not defined`), and `firewall.xml` is only written by dom0 `Firewall.save` (`qubes/backup.py:428-430` reads it on backup; backup restore applies rules through `admin.vm.firewall.Set`, not raw file copy). Clean.

## d. Protocol framing & escaping
- **Character allow-lists inspected:**
  - `RuleOption.__init__` (`qubes/firewall.py:41-44`): ASCII `ascii_letters + digits + ":;,./-_[]"`. Blocks whitespace, `=`, quotes, braces, newlines, semicolons? Wait: `;` IS in `safe_set`, so subclasses MUST restrict further — verified: `RuleChoice` uses exact enum allow-list (`Action`/`Proto`/`SpecialTarget`), `DstHost` uses `inet_pton` or `ascii_lowercase + digits + "-._"`, `DstPorts` and `IcmpType` canonicalize integers, `Expire` checks `.isdigit()` and returns `None` from `.rule`, `Comment` returns `None` from `.rule` and blocks `=`, newlines, `<`, `>`, `&`, quotes. No subclass lets `;` or `{` `}` reach `nft`!
  - **Finding (LEAD Q44-G-0098-01):** `DstHost.__init__` (`qubes/firewall.py:141-168`) validates CIDR prefix length in decimal (`int(untrusted_prefixlen)`) but keeps raw `untrusted_value` verbatim (`lines 150, 164`). Leading zeros (`032`, `010`, `024`, `064`, `0100`) pass decimal checks and `ipaddress.ip_network` checks, yet are lexed as **octal** by `nftables` (`qubesagent/firewall.py:550-553`), silently widening allowed subnets (verified via `nft --debug=netlink -c`: `/032` -> `/26`, `/010` -> `/8`, `/020` -> `/16`, `/0100` -> `/64`, `/064` -> `/52`) or failing `nft` syntax on `/08` (fail-closed DoS).
  - **Empty `DstHost` & `partition("comment=")` quirk:** `DstHost.__init__` (`qubes/firewall.py:102,136-139`) checks `untrusted_value is None` but not `""`, and `Rule.from_api_string` (`qubes/firewall.py:406-412`) partitions on `"comment="` without requiring a preceding space. Thus `"action=accept dsthost="` and `"action=accept dsthost=comment=foo"` produce `dsthost=` in QubesDB, which raises `gaierror` -> `RuleParseError` in `qubesagent/firewall.py` (fails closed, dropping that VM's traffic; noted as non-bypass validation defect).
  - **`Rule.api_rule` framing (`qubes/firewall.py:385-400`):** places `comment` last so spaces in comments parse unambiguously; `Comment.__init__` excludes `=` and newlines. Clean.

## e. Command & option injection (Shell/C/Python)
- **No subprocess/shell/eval execution** in `qubes/firewall.py`.
- **Downstream `nft` command generation (`qubesagent/firewall.py:501-617`):** checked every serialized option (`action`, `proto`, `dst4`, `dst6`, `dsthost`, `dstports`, `specialtarget`, `icmptype`):
  - No token emitted by `Rule.rule` can contain spaces, newlines, semicolons, braces, or quotes; no `nft` command injection is possible.
  - Only `DstHost` leading-zero CIDR prefix length triggers octal misinterpretation or `nft` syntax error (LEAD Q44-G-0098-01), and `Rule.__init__` failing to reject `specialtarget=dns` + `proto=icmp` produces invalid `icmp dport 53` in `nft` (fails closed to `drop` for that VM only; not a cross-boundary bypass).

## f. Policy, authorization & state machine
- **Admin API authorization surface inspected:** `admin.vm.firewall.Get/Set/Reload` (`qubes/api/admin.py:2334-2388`); `85-admin-backup-restore.policy:19` allows `@tag:backup-restore-mgmt` -> `@tag:backup-restore-in-progress` to call `admin.vm.firewall.Set` under Qubes OS defaults.
- **State-machine persistence & expiry defects found:**
  - **LEAD Q44-G-0098-03 (`qubes/firewall.py:469-482,484-501`):** `Firewall.clone()` (called by `DispVM.__init__` at `qubes/vm/dispvm.py:441`) updates `self.rules` in memory without persisting `firewall.xml`. When `qubesd` restarts (or on reboot), `Firewall.load()` sees no `firewall.xml` on disk and calls `self.load_defaults()` -> `[Rule(None, action="accept")]`, silently failing open for named disposables (dup `ADV:04` / `#11318` / `#1000`, unfixed in `r44` and `r43`).
  - **LEAD Q44-G-0098-04 (`qubes/firewall.py:469-482,484-501,517-560`):**
    1. `Firewall.load()` and `Firewall.clone()` never schedule `_expire_rules()` timers, so temporary `expire=` rules survive `qubesd` restart or disposable creation indefinitely (dup `ADV:05` / `#11319` / `#999`, unfixed in `r44` and `r43`).
    2. `Firewall.save()` (`qubes/firewall.py:554-560`) uses `loop.call_later(expire_when.total_seconds(), self._expire_rules)` backed by monotonic `loop.time()`, which pauses during host S3 suspend, keeping expired temporary `accept` rules active after resume (dup `#1036`, unfixed in `r44` and `r43`).
    3. `Firewall.save()` calls `self.vm.fire_event("firewall-changed")` (`line 552`) BEFORE scheduling `loop.call_later(...)` (`line 560`), so any reload exception permanently prevents expiry scheduling.
    4. `Firewall._expire_rules()` (`qubes/firewall.py:510-515`) calls `self.load(); self.save()`, which is an important state-machine hazard if ever scheduled for an unsaved disposable without `firewall.xml` (`load()` would replace rules with `load_defaults()` `action=accept`).
- **Rule property state-machine invariants (`qubes/firewall.py:271-369`):** `on_set_dstports`, `on_set_icmptype`, `on_set_proto`, `on_reset_proto` keep `dstports`/`icmptype` consistent with `proto`. `specialtarget=dns` lacks mutual-exclusion checks against `proto=icmp`/`dstports != 53`/`dsthost` (fails closed or tightens in `qubesagent/firewall.py:567-595`).

## g. Network & firewall
- **Inbound/outbound & IPv4/IPv6 symmetry inspected:**
  - `Firewall.policy` (`qubes/firewall.py:455-458`): always returns `Action("drop")` (fail-closed default policy).
  - `Firewall.qdb_entries(addr_family=...)` (`qubes/firewall.py:562-579`): excludes `dst4` when `addr_family == 6` and `dst6` when `addr_family == 4`. Note: `dsthost` (DNS) and `proto=icmp icmptype=N` rules are emitted to both IPv4 and IPv6 families when IPv6 is enabled (IPv6 is opt-in; unresolved `dsthost` fails closed in `qubesagent/firewall.py`; `icmptype` numbering differs between ICMPv4 and ICMPv6 when no IPv4/IPv6 `dsthost` restricts the rule).
  - **Octal CIDR desync between `nft` and conntrack `is_blocked` (LEAD Q44-G-0098-01):** `DstHost` leading-zero CIDR (e.g. `<redacted-ip>/032`) is interpreted as octal `/26` by `nft` (`prepare_rules`) and decimal `/32` by `ipaddress.ip_network` (`is_blocked`), causing both silent widening on `accept` rules and failed conntrack teardown on `drop` rules.
  - **QubesDB rule numbering (`qubes/firewall.py:572-578`):** `"{:04}".format(ruleno)` leaves gaps when rules are skipped (handled safely by `sorted(entries.items())` in `qubesagent/firewall.py:129`); `ruleno >= 10000` would produce 5-digit keys rejected by `len(ruleno) != 4` (fail-closed), and is unreachable via a single `admin.vm.firewall.Set` call (`65536 / 12 = 5461` max rules).
  - **Fail-open on reload failure (`qubes/vm/mix/net.py:514-520` + LEAD Q44-G-0098-02 / LEAD Q44-G-0098-05):** if `untrusted_qdb.write` raises mid-loop (from `>= QDB_MAX_DATA` rule length or `None` value on expiry TOCTOU), `base_dir` was already deleted while the commit signal `write(base_dir[:-1], "")` never fires, leaving stale rules active in `sys-firewall`.

## h. Error paths & resource exhaustion
- **Payload bound:** `QubesDaemonProtocol.buffer_size = 65536` (`qubes/api/__init__.py:381`) caps each `admin.vm.firewall.Set` request at 64 KiB.
- **Oversized rule -> `sys-firewall` startup kill / QubesDB failure (LEAD Q44-G-0098-02):** `DstHost.__init__` allows a single rule up to ~64 KiB (`>= QDB_MAX_DATA = 3072`), causing `untrusted_qdb.write` to raise `qubesdb.Error`, which aborts `on_pre_spawn`, `on_firewall_changed`, and `on_domain_qdb_create` (`qubes/vm/mix/net.py:752-755` -> `qubesvm.py:1722-1734` kills `sys-firewall` during startup if the affected VM is already running).
- **Uncancelled expiry timers in `Firewall.save()` (LEAD Q44-G-0098-04):** `Firewall.save()` (`qubes/firewall.py:554-560`) never stores or cancels prior `TimerHandle`s. Repeated `admin.vm.firewall.Set` calls (e.g., `N` calls with `K` distinct future `expire=` timestamps) spawn `N` concurrent timer chains that execute `N * K` synchronous `load() + save() + 2*fsync() + firewall-changed` cycles on `qubesd`'s event loop even after the caller exits, and retain references to deleted `QubesVM` instances until expiry.
- **Exception handling in `Firewall.save()` (`qubes/firewall.py:542-550`):** `EnvironmentError` during `replace_file` cleans up the temp file (`qubes/utils.py:242-248`) and raises `QubesException` without firing `firewall-changed`. Clean on disk error; however, `fire_event("firewall-changed")` at line 552 runs before `loop.call_later` at line 560 (tracked in LEAD Q44-G-0098-04).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes/firewall.py`, `DstHost`, `prefixlen`, `octal`, `leading zero`, `QDB_MAX_DATA`, `call_later`, `qdb_entries`, and `specialtarget`.
- **Known/open issues still unfixed in `r44` and `r43`:**
  - `ADV:04-HIGH-named-disposable-loses-inherited-firewall` / `QubesOS/qubes-issues#11318` / open PR `QubesOS/qubes-core-admin#1000` -> matches **LEAD Q44-G-0098-03**.
  - `ADV:05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart` / `QubesOS/qubes-issues#11319` / open PR `QubesOS/qubes-core-admin#999` and open PR `QubesOS/qubes-core-admin#1036` (resume expiry) -> matches primary parts of **LEAD Q44-G-0098-04** (`fire_event`-before-`call_later` and uncancelled timer chain amplification are new secondary observations).
- **Related issues outside this chunk (verified not caused by `qubes/firewall.py`):**
  - `ADV:07-MEDIUM-firewall-runtime-tightening-port-and-icmp` / `qubes-core-agent-linux#704` (`qubesagent/firewall.py:251` string port-range comparison and portless conntrack).
  - `ADV:01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall` / `qubes-core-admin#1015` (preloaded disposable invalidation in `dispvm.py`).
  - `ADV:78-LOW-qubesd-net-qube-keeps-old-firewall-rules` (stale rules in `net.py`/`qubesagent`).
  - `QubesOS/qubes-core-admin#1019` (merged: `wants_payload=None` in `qubes/api/admin.py:2355`).
  - `mirage/qubes-mirage-firewall#238` / `#239` (Mirage firewall rule handling).
- **New leads not found in `history.tsv` or `ref/tracker/`:**
  - **LEAD Q44-G-0098-01** (`DstHost.__init__` leading-zero CIDR prefix length octal parsing mismatch in `nftables` and conntrack desync).
  - **LEAD Q44-G-0098-02** (`DstHost.__init__` unbounded rule length `>= QDB_MAX_DATA` breaking QubesDB reload and aborting `sys-firewall` `domain-qdb-create`).
  - **LEAD Q44-G-0098-05** (`Firewall.qdb_entries` double-evaluation expiry TOCTOU emitting `None` into `untrusted_qdb.write`).
