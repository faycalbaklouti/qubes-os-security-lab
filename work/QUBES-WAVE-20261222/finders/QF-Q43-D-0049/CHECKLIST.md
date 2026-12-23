# Bug-Class Audit Checklist: Q43-D-0049 (`qubes-core-admin/qubes/firewall.py:1-662`)

## a. C Memory & Integer Safety
- Not applicable to C memory safety (pure Python module).
- Checked Python integer parsing and bounds across all numeric option parsers:
  - `DstHost.__init__` (`qubes/firewall.py:112-117,126-131,141-161`): validates IPv4 prefix length `0..32` and IPv6 prefix length `0..128`. Found non-security legacy bug: `prefixlen or 128` (`:112`) and `prefixlen or 32` (`:126`) coerce explicit `prefixlen=0` to `128`/`32` when called from legacy `Rule.from_xml_v1` (`:410`); CIDR strings (`"0.0.0.0/0"`) take the `else:` branch (`:140-165`) and preserve `0`.
  - `DstPorts.__init__` (`qubes/firewall.py:176-193`): converts to `int`, checks `0 <= port < 65536` and `range[0] <= range[1]`, canonicalizes via `super().__init__`.
  - `IcmpType.__init__` (`qubes/firewall.py:201-209`): checks `len <= 3` and `isdigit()`, converts via `int`, enforces `0 <= val <= 255`.
  - `Expire.__init__` (`qubes/firewall.py:225-232`): checks `isdigit()` or `(int, float)` and passes `int(untrusted_value)` to `datetime.datetime.fromtimestamp()`. Out-of-range epoch integers raise `ValueError`/`OverflowError`, caught per-request by `qubes/api/__init__.py:399`.

## b. Shared Memory & Double-Fetch / TOCTOU
- No shared memory or Xen grant ring access in `qubes/firewall.py`.
- Checked QubesDB/timer TOCTOU paths:
  - `Firewall.qdb_entries` (`qubes/firewall.py:656-661`): checks `rule.expire.expired` at `:656` and then invokes `rule.rule` at `:661` (which re-checks `self.expire.expired` at `:372` and can return `None`). If wall-clock passes `expire` between `:656` and `:661`, `entries["{:04}"]` becomes `None` and `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:523`) raises `TypeError` partway through QubesDB update. Microsecond race not triggerable by an untrusted guest; noted as code-hygiene finding only.
  - `Firewall.save` (`qubes/firewall.py:626-629`): uses atomic `qubes.utils.replace_file(firewall_conf, permissions=0o664)`.

## c. Path, Filename & Filesystem Safety
- `Firewall.load` (`qubes/firewall.py:533`) and `Firewall.save` (`qubes/firewall.py:602`): construct `os.path.join(self.vm.dir_path, self.vm.firewall_conf)`. `self.vm.firewall_conf` is fixed to `"firewall.xml"` (`qubes/vm/mix/net.py:172-173`) and `dir_path` is dom0-controlled. No untrusted path components.
- `DstHost.__init__` (`qubes/firewall.py:136`): hostname allowlist (`ascii_lowercase + digits + "-._"`) excludes `/`, preventing QubesDB path traversal when `qubesagent/firewall.py:164` writes `/dns/{source}/{host}`.
- `Firewall.load` (`qubes/firewall.py:536`): calls `lxml.etree.parse(firewall_conf)` with default parser (`resolve_entities=True`, `no_network=True`). `firewall_conf` is dom0-owned (`0o664`) and not written by untrusted qubes (backup restore in Qubes 4.x goes through `admin.vm.firewall.Set`), so no cross-boundary XXE under defaults; disabling entity resolution remains good defense-in-depth.

## d. Protocol Framing & Escaping
- `RuleOption.__init__` (`qubes/firewall.py:41-44`): enforces strict ASCII allowlist `ascii_letters + digits + ":;,./-_[]"` (forbids whitespace, `\r`, `\n`, `=`, quotes, shell/nft metacharacters).
- `Comment.__init__` (`qubes/firewall.py:253-259`): adds only ASCII space (`" "`), still forbidding `\r`, `\n`, `=`, quotes, and XML/shell metacharacters. `Comment.rule` (`:261-263`) returns `None`, so comments never reach QubesDB. `Rule.api_rule` (`:390-392`) places `comment` last so spaces in comments cannot split options.
- `Rule.from_api_string` (`qubes/firewall.py:453-481`): partitions on `"comment="`, validates every key against `cls.property_list()` or `("dst4", "dst6", "dstname")`, rejects duplicate options (including `dsthost` aliases at `:465,472`), and validates every value via its option class. Edge case: `partition("comment=")` without requiring a preceding space lets `dsthost=comment=foo` produce `DstHost("")` (`dsthost=`), which `qubesagent/firewall.py:143,299,544` rejects with `RuleParseError` (fail-closed to drop-all).
- `Firewall.load_v1` (`qubes/firewall.py:580-582`, r43-only, removed in r44): iterates `for element in xml_root:` including `lxml.etree._Comment` nodes (whose `.get()` returns `None`), so a hand-commented legacy Qubes <4.0 v1 `firewall.xml` with `policy="deny"` turns an XML comment into an unrestricted `Rule(action="accept")`. Dom0-only legacy migration quirk (not reachable from untrusted qubes).

## e. Command & Option Injection (Shell/C/Python)
- No subprocess, shell, `eval`, or `exec` calls in `qubes/firewall.py`.
- Downstream `qubesagent/firewall.py:535-584` interpolates `proto`, `dst4`, `dst6`, `dstports`, `icmptype` into `nft -f /dev/stdin` and passes `dsthost` only to `socket.getaddrinfo()`. All interpolated tokens are strictly validated by `RuleChoice`, `socket.inet_pton` + integer prefixlen, integer port ranges, and integer ICMP types (`0..255`), preventing nftables syntax injection.

## f. Policy, Authorization & State Machine
- **LEAD Q43-D-0049-01 (`Firewall.clone`, `qubes/firewall.py:516-529`)**: `DispVM.__init__` (`qubes/vm/dispvm.py:397`) calls `self.firewall.clone(template.firewall)`, which copies rules only in memory without calling `self.save()`. Named disposables (`auto_cleanup=False`) therefore have no `firewall.xml` on disk and silently revert to `load_defaults()` (`action=accept`) after a `qubesd` restart or reboot. In addition, `clone()` copies `expire=` rules without scheduling `_expire_rules`.
- **LEAD Q43-D-0049-02 (`Firewall.load`, `qubes/firewall.py:531-550`, and `Firewall.clone`, `:516-529`)**: neither `load()` nor `clone()` schedules the `asyncio` `_expire_rules` callback for rules with `expire=`. After a `qubesd` restart or reboot (or when a disposable clones a template with an active temporary rule), the temporary `accept` rule stays active indefinitely in `sys-firewall`.
- **LEAD Q43-D-0049-03 (`Firewall.save`, `qubes/firewall.py:637-643`)**: schedules rule expiration with `loop.call_later(expire_when.total_seconds(), self._expire_rules)`. Because `asyncio` timers run on `CLOCK_MONOTONIC` (which pauses during host S3 suspend), temporary `accept` rules remain active in `sys-firewall` after host resume even after their wall-clock expiration passed (`qubes/api/internal.py:362` `suspend_post` does not reconcile firewall timers). Also uses naive local time (`fromtimestamp`/`datetime.now`) affected by DST fallback and never cancels previously scheduled timer handles.
- Checked `Rule` option invariants (`qubes/firewall.py:278-289,341-369`): mandatory `action`, `dstports` only with `tcp`/`udp`, `icmptype` only with `icmp`, and automatic reset of `dstports`/`icmptype` on `proto` change/reset.

## g. Network & Firewall
- `Firewall.policy` (`qubes/firewall.py:502-505`) always returns `Action("drop")` (fail-closed default at end of rule list).
- `Firewall.qdb_entries` (`qubes/firewall.py:645-662`) correctly separates IPv4 (`dst4`) and IPv6 (`dst6`) rules per `addr_family` and omits expired rules. Note: `Rule.from_xml_v1` (`:404-410`, r43-only) defaults `netmask` to `32` even for IPv6 addresses and coerces `netmask=0` to `32` via `DstHost.__init__:112,126` (`prefixlen or 32/128`), which is a legacy dom0-only migration defect.
- Verified downstream `qubesagent/firewall.py:466-496` anti-spoofing and `NetVMMixin.reload_firewall_for_vm` (`qubes/vm/mix/net.py:506-525`) interaction; firewall policy bypass defects in this chunk are all persistence/timer state-machine defects (Leads 01–03).

## h. Error Paths & Resource Exhaustion
- `Firewall.save` (`qubes/firewall.py:625-633`): wraps file write in `try/except EnvironmentError`, logs and raises `QubesException` without firing `firewall-changed` on write failure.
- `Firewall.save` (`qubes/firewall.py:637-643`): does not store or cancel previous `TimerHandle` objects when `save()` is called repeatedly with an `expire=` rule; repeated `admin.vm.firewall.Set` calls accumulate redundant `_expire_rules` callbacks (only reachable by policy-authorized AdminVM/dom0 callers, not ordinary AppVMs).
- `Firewall.qdb_entries` (`qubes/firewall.py:661`): if >= 10,000 rules exist, `"{:04}".format(ruleno)` yields a 5-digit key which `qubesagent/firewall.py:127` rejects with `RuleParseError` (fails closed to drop-all).

## i. Historical QSB & Duplicate Check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/` for `firewall`, `firewall.py`, `load_v1`, `from_xml_v1`, `lxml`, `expire`, `clone`, and QSBs (`QSB-004`, `QSB-047`, `QSB-056`, `QSB-051`).
- All three security leads in `qubes-core-admin/qubes/firewall.py` match already-reported issues/open PRs in `history.tsv` and `ref/tracker/` (still unfixed in both `r43` and `r44` trees):
  - Lead 01 (`Firewall.clone` missing save): `ADV:04-HIGH-named-disposable-loses-inherited-firewall`, `QubesOS/qubes-issues#11318`, `QubesOS/qubes-core-admin#1000`.
  - Lead 02 (`Firewall.load` / `Firewall.clone` missing expiry timer scheduling): `ADV:05-MEDIUM-expiring-firewall-rule-survives-qubesd-restart`, `QubesOS/qubes-issues#11319`, `QubesOS/qubes-core-admin#999`.
  - Lead 03 (`Firewall.save` monotonic timer pausing across suspend/resume): `QubesOS/qubes-core-admin#1036`.
- Checked the `r43` vs `r44` diff (`+59/-3` lines): the only functional difference is the removal of legacy Qubes <4.0 `Rule.from_xml_v1` and `Firewall.load_v1` in `r44`. No new cross-boundary security vulnerability exists in the `r43`-only delta.
