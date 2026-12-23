# Bug-Class Checklist — Chunk Q43-D-0061 (`qubes-core-admin/qubes/ext/r3compatibility.py:1-185`, tree `r43`)

Scope audited: all 185 lines of `qubes-core-admin/qubes/ext/r3compatibility.py` (module-level lines 1-45 and all 5 methods of `R3Compatibility`), plus callers/callees in `qubes/vm/qubesvm.py`, `qubes/vm/mix/net.py`, `qubes/firewall.py`, `qubes/events.py`, `qubes/ext/core_features.py`, `qubes/ext/services.py`, `qubes/api/misc.py`, `qubes/api/admin.py`, `qubes-rpc-policy/`, `qubes-core-qubesdb/`, and `qubes-core-agent-linux/`.

## a. C memory & integer safety
- **Checked:** `qubes-core-admin/qubes/ext/r3compatibility.py:1-185` (pure Python), plus the C boundary in `qubes-core-qubesdb/python/qubesdb.c:126-145` (`qdbpy_write`), `client/qdb-client.c:667-700` (`qdb_write`), and `include/qubesdb.h:93-94` (`QDB_MAX_DATA = 3072`, `QDB_MAX_PATH = 64`).
- **Findings:** No C memory corruption in this Python module. However, `write_iptables_qubesdb_entry` (`r3compatibility.py:165-167`) concatenates all firewall rules for a VM into one QubesDB value written to `/qubes-iptables-domainrules/<xid>` without checking `len(iptables) <= QDB_MAX_DATA` (3072 bytes); `qdb_write` rejects oversized values and raises `qubesdb.Error` (see **LEAD Q43-D-0061-02**). QubesDB keys written at lines 61, 63, 84, 109, 166, 170, 178, 183 are all fixed or bounded by `str(xid)` and well under `QDB_MAX_PATH` (64).

## b. Shared memory & double-fetch
- **Checked:** `r3compatibility.py:46-185`; all QubesDB interactions (`vm.untrusted_qdb.write` / `.rm`) are write-only/delete-only from `dom0` into the guest's `qubesdb-daemon` (no reads from `untrusted_qdb` inside this file).
- **Findings:** Clean for double-fetch/TOCTOU on QubesDB reads. One lifecycle race/state gap exists on `vm.netvm.untrusted_qdb` becoming `None` after `vm.netvm` halts/crashes (`qubesvm.py:1089-1096`) because `on_domain_started` (`r3compatibility.py:71-72`), `on_firewall_changed` (`77-78`), and `write_iptables_qubesdb_entry` (`84`) omit `firewallvm.is_running()` (see **LEAD Q43-D-0061-02**).

## c. Path, filename & filesystem safety
- **Checked:** `r3compatibility.py:1-185`. No filesystem paths, temp files, or OS file opens exist in this file. QubesDB paths are static strings (`/qubes-vm-type`, `/qubes-iptables-error`, `/qubes-iptables-domainrules/`, `/qubes-iptables-header`, `/qubes-iptables`, `/qubes-service/ntpd`, `/qubes-service/qubes-update-check`, `/qubes-service/qubes-dvm`, `/qubes-service/yum-proxy-setup`) or `"/qubes-iptables-domainrules/" + str(xid)` where `xid` is a non-negative `int` from libvirt (`r3compatibility.py:115-116`, `qubesvm.py:985`).
- **Findings:** Clean.

## d. Protocol framing & escaping
- **Checked:** `r3compatibility.py:85-167` (generated `iptables-restore` text in `/qubes-iptables-header` and `/qubes-iptables-domainrules/<xid>`) and `qubes/firewall.py:40-260` (`RuleOption`, `DstHost`, `Proto`, `DstPorts`, `Action`, `SpecialTarget`).
- **Findings:**
  - `RuleOption.__init__` (`qubes/firewall.py:43-46`) restricts rule fields to ASCII alphanumerics plus `:;,./-_[]` (no newlines, spaces, or shell metacharacters), preventing `iptables-restore` line injection.
  - **Privacy leak in header comment (`r3compatibility.py:85-87, 109`):** `datetime.datetime.now().ctime()` embeds dom0's local wall-clock time (in dom0's timezone, not UTC) into `/qubes-iptables-header`, bypassing `anon-timezone=1` (see **LEAD Q43-D-0061-01**).
  - **Legacy formatting bugs (no consumer in R4.3 defaults):** `write_iptables_qubesdb_entry` emits IPv6 `dst6` addresses (`qubes/firewall.py:117,151`) and DNS hostnames verbatim into IPv4 `iptables` rules (`r3compatibility.py:151-152`), and ignores `rule.icmptype` (`150-159`). Neither `qubes-core-agent-linux` nor `qubes-mirage-firewall` reads `/qubes-iptables-*` in R4.3 (they read `/qubes-firewall/<ip>/*`).

## e. Command & option injection (Shell/C/Python)
- **Checked:** `r3compatibility.py:1-185` (no subprocess, shell, `eval`, or `exec` calls). Downstream shell consumers in `qubes-core-agent-linux/vm-systemd/qubes-sysinit.sh:31-65` and `network/update-proxy-configs:79` were checked for values written by `R3Compatibility`: `/qubes-vm-type` is one of four literals (`TemplateVM`, `ProxyVM`, `NetVM`, `AppVM`), and `/qubes-service/*` values are `"0"` or `"1"` (`str(int(bool(...)))`).
- **Findings:** Clean.

## f. Policy, authorization & state machine
- **Checked:**
  - `r3compatibility.py:46-66` (`on_domain_qdb_create`): runs on `LocalVM` for every VM boot via `qubesvm.py:2846`. Does **not** check `vm.provides_network` before calling `write_iptables_qubesdb_entry(vm)` at line 64 (unlike `NetVMMixin.on_domain_qdb_create` at `qubes/vm/mix/net.py:751`), causing `/qubes-iptables-header` (with dom0 local `ctime()`) to be written even to non-NetVM qubes lacking `qubes-firewall=1` (**LEAD Q43-D-0061-01**).
  - `qubes/ext/core_features.py:208-228` + `qubes-rpc-policy/90-default.policy:25`: `anon-timezone` is enforced as a one-way latch (guests cannot unset it), yet `qubes-firewall` can be freely set to `0` by any StandaloneVM or TemplateVM via `qubes.FeaturesRequest`, activating `write_iptables_qubesdb_entry()` (**LEAD Q43-D-0061-01** and **LEAD Q43-D-0061-02**).
  - `r3compatibility.py:172-185` (`write_services`) vs `qubes/ext/services.py:83-109` (`ServicesExtension.on_domain_qdb_create`): both hook `domain-qdb-create` with undefined extension dispatch order (`qubes/events.py:165`), so legacy `check-updates` can override `service.qubes-update-check`. Non-security config bug (dom0-only features; fixed in `r44` via `on_domain_load` migration and guard in `write_services`).
  - `r3compatibility.py:30-31`: `yum_proxy_ip` and `yum_proxy_port` are unused module constants.
- **Findings:** Two leads (**LEAD Q43-D-0061-01**, **LEAD Q43-D-0061-02**) and one non-security config ordering bug (`write_services`).

## g. Network & firewall
- **Checked:** `r3compatibility.py:80-170` (both header and per-VM rules, both directions of traffic, IPv4/IPv6, DNS, ICMP, expiry) and cross-checked against `qubes/firewall.py:501-662`, `qubes/vm/mix/net.py:506-564, 747-776`, and `qubes-core-agent-linux/network/qubes-iptables` / `qubesagent/firewall.py`.
- **Findings:**
  - **Active in R4.3 (`dom0` side):** In `Firewall.save()` (`qubes/firewall.py:626-643`), `fire_event("firewall-changed")` runs after saving `firewall.xml` and after `NetVMMixin.on_firewall_changed` pushes rules to `/qubes-firewall/<ip>/*`, but **before** `loop.call_later(..., self._expire_rules)`. Unhandled `AttributeError` (line 84, stopped `netvm`) or `qubesdb.Error` (line 165, >3072B serialized rules) in `R3Compatibility.on_firewall_changed` aborts `Firewall.save()` before `_expire_rules()` is scheduled, leaving expiring allow rules active indefinitely (**LEAD Q43-D-0061-02**).
  - **Dead-in-R4.3 legacy R3 iptables rule-generation bugs (recorded for completeness; no consumer reads `/qubes-iptables-*` in Qubes OS 4.3 defaults):**
    1. `r3compatibility.py:126`: does not skip expired rules (`rule.expire and rule.expire.expired`), unlike `Firewall.qdb_entries` (`qubes/firewall.py:648`).
    2. `r3compatibility.py:131`: `{"tcp", "udp"}.intersection(str(rule.proto))` passes a string instead of a 1-element sequence, iterating individual characters (`'t','c','p'`) and always returning `set()` — silently dropping every `specialtarget=dns` rule that specifies `proto=tcp` or `proto=udp` (including `drop` rules).
    3. `r3compatibility.py:136-138`: `[str(rule.dsthost).replace("/24", "")]` strips `/24`, whereas `DstHost` appends `/32` for single IPv4 addresses (`qubes/firewall.py:130`) and `vm.dns` holds bare IPs — so single-IP `specialtarget=dns` rules always produce an empty intersection.
    4. `r3compatibility.py:150-159`: `rule.icmptype` is ignored (broadening `accept`/`drop` to all ICMP types) and IPv6 `dst6` rules are emitted into an IPv4 `iptables` table.
    5. `r3compatibility.py:102-108, 142, 150, 161`: per-VM `FORWARD` rules omit `-i vif+`, and the header lacks upstream anti-spoofing (`! -i vif+ -s <vm_ip>`) before `FORWARD -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT`.

## h. Error paths & resource exhaustion
- **Checked:** `r3compatibility.py:46-185`, `qubes/vm/qubesvm.py:1547-1586`, `qubes/firewall.py:626-643`, `qubes-core-qubesdb/client/qdb-client.c:667-700`.
- **Findings:**
  - `write_iptables_qubesdb_entry` (`r3compatibility.py:84`) dereferences `firewallvm.untrusted_qdb` without verifying `firewallvm.is_running()`, throwing `AttributeError` when `firewallvm` is stopped/crashed.
  - `write_iptables_qubesdb_entry` (`r3compatibility.py:165-167`) writes an unbounded rule blob to `/qubes-iptables-domainrules/<xid>`, throwing `qubesdb.Error` above `QDB_MAX_DATA` (3072 bytes). Because line 111 loops over **all** `firewallvm.connected_vms`, a single running VM exceeding 3072 bytes breaks `on_domain_started` (`r3compatibility.py:72`) for every subsequent VM starting behind that NetVM (killing them in `qubesvm.py:1572-1586`) and breaks `on_domain_qdb_create` (`r3compatibility.py:64`) if `firewallvm` itself restarts (**LEAD Q43-D-0061-02**).

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` (635 rows) and `/srv/lanes/qubeswave/ref/tracker/` for `r3compatibility`, `qubes-iptables`, `write_iptables`, `anon-timezone`, `ctime`, `Generated by Qubes Core`, `QDB_MAX_DATA`, and firewall expiry advisories (`QSB-004`, `QSB-047`, `QSB-056`, `ADV:04-HIGH`, `ADV:05-MEDIUM` / `#11319` / `#999`, `ADV:07-MEDIUM`, `qubes-core-admin#1036`, `qubes-core-admin-addon-whonix#32` / `#11308`, `docs/audits/entry-points-2026-12-17.md:162`).
- **Findings:** Neither **LEAD Q43-D-0061-01** nor **LEAD Q43-D-0061-02** appears in `history.tsv` or `ref/tracker/`. Both are `r43`-only (upstream `r44` removed `write_iptables_qubesdb_entry`, `on_domain_started`, and `on_firewall_changed` from `qubes/ext/r3compatibility.py`).
