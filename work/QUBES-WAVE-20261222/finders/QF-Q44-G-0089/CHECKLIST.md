# Bug-Class Sweep Checklist — Chunk Q44-G-0089

Target: `qubes-core-admin/qubes/app.py:1-889` (`r44`, class `G`, 49 functions).

## a. C memory & integer safety
- Chunk is pure Python interfacing with C extension bindings (`libvirt`, `xen.lowlevel.xs`, `xen.lowlevel.xc`), so direct C buffer/memory corruption does not occur in this file.
- Checked all integer conversions and arithmetic across the chunk:
  - `qubes/app.py:316,318,361,363,377`: `int(...)` on trusted dom0 Xen `physinfo`, libvirt `getInfo()`, and `/proc/cpuinfo`.
  - `qubes/app.py:541-542,544-553`: `100 / time_diff / 1_000_000_000` and `calculate_cpu_usage_raw` clamp negative deltas to `0`. If dom0 sets `stats_interval <= 0` and two calls land on the same monotonic tick (`time_diff == 0`), `ZeroDivisionError` occurs (functional bug R5 already recorded in `ref/tracker/docs/audits/upstream-delta-2026-12-22.md`; not guest-triggerable under defaults).
  - `qubes/app.py:560-561`: `query_stubdom_xid` reads dom0-owned `/local/domain/{domid}/image/device-model-domid` (`bytes | None`), checks `is not None and isdigit()`, returns `int(...)` or `-1`.
  - `qubes/app.py:564-583`: **LEAD Q44-G-0089-01** — `query_xs_memory` converts guest-writable XenStore `/local/domain/{domid}/memory/meminfo` and `memory/swapinfo` via `int(untrusted_value)` with no digit-length or value cap (unlike `qubes/api/__init__.py:375` which enforces `< 20` digits). Under XenStore's 2,048-byte default entry quota (`XENSTORE_PAYLOAD_MAX` 4,096 bytes), guests inject ~2,000-digit ints into `admin.vm.Stats` broadcasts, triggering `OverflowError` in downstream float (`/ 1024`) or 64-bit integer consumers and `ValueError` if `sys.set_int_max_str_digits` is lowered below the XenStore entry limit.
  - `qubes/app.py:585-592`: `query_available_memory` parses dom0-owned `/var/run/qubes/qmemman-avail-mem`, catches `(OSError, ValueError)`, clamps negative values with `max(0, ...) // 1024`.
  - `qubes/app.py:696-711`: `online_vcpus > 0` and `online_vcpus_internal > 0` guarded before `//` division.

## b. Shared memory & double-fetch
- No direct shared-memory ring or X11 SHM reads in this chunk.
- XenStore TOCTOU / stale-cache checks:
  - `qubes/app.py:556-562`: `/local/domain/{domid}/image/device-model-domid` is read once per `domid` and cached in `current[domid]["stubdom_xid"]`; written by dom0 `libxl` and read-only to guests/stubdoms.
  - `qubes/app.py:565-583`: `query_xs_memory` caches absence (`xs_meminfo=False`/`xs_swapinfo=False`) if `xs.read` ever returns `None`, and re-reads guest-owned keys on every cache refresh otherwise. Deleting the node only causes fallback to `memory_assigned_usable`.
  - `qubes/app.py:587-590`: `/var/run/qubes/qmemman-avail-mem` is replaced atomically via `.tmp` + `os.replace()` by dom0 `qmemmand` (`qubes/qmemman/systemstate.py:628-633`).
  - `qubes/app.py:604-631`: **LEAD Q44-G-0089-02** — `self._stats_cache_data` caches domain identity (`name`, `is_stubdom`, `stubdom_xid`, `xs_meminfo`, `xs_swapinfo`) keyed solely by integer `domid` without checking domain UUID or invalidating on domain teardown, risking identity confusion if `domid` is reused between refreshes, and permanently pinning `name=None` entries across refreshes while the `domid` stays live.

## c. Path, filename & filesystem safety
- `qubes/app.py:167`: `os.stat("/") != os.stat("/proc/1/root/.")` uses fixed root paths in dom0.
- `qubes/app.py:354`: `open("/proc/cpuinfo", encoding="ascii")` reads fixed procfs path in dom0.
- `qubes/app.py:587-590`: `open(qubes.config.qmemman_avail_mem_file, encoding="ascii")` reads root-owned `/var/run/qubes/qmemman-avail-mem`.
- `qubes/app.py:558,571`: XenStore paths interpolate `domid` (hypervisor-provided integer from `xc.domain_getinfo`) and constant `key` (`"meminfo"` or `"swapinfo"`), so path traversal is not possible.
- `VMCollection` (`qubes/app.py:719-889`) performs no filesystem operations directly; VM names are validated upstream by `qubes.vm.validate_name` (`qubes/vm/__init__.py:44-98`), which forbids `/`, `..`, leading dots/hyphens, `Domain-0`/`Dom0`, `none`/`default`, and `-dm` suffixes.

## d. Protocol framing & escaping
- `qubes/app.py:578-581`: `query_xs_memory` verifies `isascii()` and `isdigit()` before `int()`, preventing NUL bytes, whitespace, newlines, or non-ASCII characters from reaching `QubesDaemonProtocol.send_event` (`qubes/api/__init__.py:573`), but omits length bounding (**LEAD Q44-G-0089-01**).
- `qubes/app.py:618-624`: domain names come from dom0-owned XenStore `/local/domain/{domid}/name` or libvirt `dom.name()`. `qubes/vm/__init__.py:96-97` forbids `-dm` suffixes for user VMs, preventing confusion with `name.endswith("-dm")` stubdom detection (`app.py:624`).
- `qubes/app.py:741-744`: `VMCollection.__repr__` formats only sorted integer `qid` keys.

## e. Command & option injection (Shell/C/Python)
- No `subprocess`, `os.system`, `popen`, `eval`, `exec`, or shell invocations exist anywhere in `qubes/app.py:1-889`. Clean.

## f. Policy, authorization & state machine
- `qubes/app.py:604-631` + `qubes/api/admin.py:2626` + `qubes/ext/admin.py:177-190`: `admin.vm.Stats` evaluates per-qube permission filters against `vm_info["name"]` returned by `get_vm_stats()`. Because `get_vm_stats()` caches `name` by `domid` without domain-stop invalidation or UUID binding (**LEAD Q44-G-0089-02**), domid reuse while stats polling is idle would cause policy evaluation against the stale qube name.
- `qubes/app.py:780-813` (`VMCollection.add`): enforces `BaseVM` type and unique `qid` and `name`; VM creation callers validate `name` via `validate_name` before adding.
- `qubes/app.py:815-835,849-850` (`VMCollection.__getitem__`, `__contains__`): strict type dispatch (`int`, `str`, `BaseVM`, `uuid.UUID`); Admin API `decode_vm` (`qubes/api/__init__.py:142-163`) strictly validates `uuid:` regex/length or `validate_name` before lookup. (Note: `isinstance(bool, int)` means `False` matches `qid=0`, but no Admin API path passes `bool` keys.)
- `qubes/app.py:837-847` (`VMCollection.__delitem__`): requires halted state for `QubesVM`, invokes `domain-pre-delete` (`app.py:1945`, which enforces `get_qube_prop_deps` and device-assignment checks), undefines libvirt domain before removing from `_dict`, fires `domain-delete`, and records deleted `dispid` in `_recent_dispids`. `api/admin.py:1799` explicitly prevents removing `dom0`.
- `qubes/app.py:855-861` (`VMCollection.get_vms_based_on`): matches `qubes.vm.qubesvm.get_active_template(vm) == template`; used for halted-descendant storage updates on template changes (`qubes/vm/appvm.py:55`), while deletion protection uses `get_qube_prop_deps`.
- `qubes/app.py:884-889` (`VMCollection.get_new_unused_qid`): allocates lowest free `qid` in `1..max_qid-1`; single-threaded `asyncio` `Qubes.add_new_vm` (`app.py:1744-1763`) has no `await` between `get_new_unused_qid()` and `domains.add()`, so no coroutine interleaving race exists.

## g. Network & firewall
- `qubes/app.py:863-880` (`VMCollection.get_vms_connected_to`): traverses `cur_vm.connected_vms` with a `dependent_vms` visited set to prevent infinite loops on cyclic `netvm` graphs, used by `_setter_netvm` (`vm/mix/net.py:81`), `on_domain_load_netvm_loop_check` (`vm/mix/net.py:302`), and `_setter_default_netvm` (`app.py:981`).
- No firewall rules, nftables/iptables templates, DNS, or packet forwarding code reside in `qubes/app.py:1-889`. Clean.

## h. Error paths & resource exhaustion
- `qubes/app.py:115-124` (`VirConnectWrapper._reconnect_if_dead`): if `_reconnect_cb(old_conn)` raises, `old_conn.close()` is skipped until GC; dom0-only libvirtd reconnect path, not guest-triggerable.
- `qubes/app.py:292-330,369-377` (`QubesHost._fetch`, `get_free_xen_memory`): r44 regression where `get_free_xen_memory()` calls `_fetch()`, which returns early after first call, returning stale boot-time `free_memory`; only called from `_fetch` debug log (`app.py:328`), no untrusted input or security impact.
- `qubes/app.py:564-583,658-663`: **LEAD Q44-G-0089-01** — each guest can inject ~4 KB of digits (`meminfo` + `swapinfo`) into every `admin.vm.Stats` subscriber every `stats_interval` (3s) and cause downstream `OverflowError` / `ValueError`.
- `qubes/app.py:604-623`: **LEAD Q44-G-0089-02** — incomplete `{"name": None}` cache entry persists across refreshes while `domid` exists and causes `KeyError` in `QubesVM.get_mem()` / `get_cputime()` (functional regression R3 in `upstream-delta-2026-12-22.md`).
- `qubes/app.py:732,846-847` (`VMCollection._recent_dispids`): dictionary size is bounded by `qubes.config.max_dispid` (10,000), preventing unbounded memory growth.
- `qubes/app.py:775,819-833` (`VMCollection.__getitem__`): sorts `_dict.values()` on every string/UUID/BaseVM lookup (`O(N log N)`), bounded by `max_qid` (10,000) and typically <100 VMs; minor performance cost, not cross-boundary DoS.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-core-admin`, `app.py`, `get_vm_stats`, `query_xs_memory`, `swapinfo`, `meminfo`, `VMCollection`, `QubesHost`, `VMMConnection`, `OverflowError`, and `4300`:
  - `QSB-013`, `QSB-038`, `QSB-066`, `QSB-085`: historical advisories in `qubes-core-admin` / `xen` (clipboard/API consistency, qube name handling, XML injection, xenstored crash); none affect `app.py:1-889` directly, and `validate_name` enforces strict name rules.
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`: sibling unbounded `memory/meminfo` bug in `qubes/qmemman/algo.py:37-56` (`OverflowError` in `dom.mem_used * 1.3`). `query_xs_memory` in `qubes/app.py:564-583` is a separate r44-introduced sibling reading both `memory/meminfo` and `memory/swapinfo` inside `qubesd`.
  - `ref/tracker/work/EXP-U36/finding-05/patch/PATCH-SPEC.md:11` and `ref/tracker/work/FINDINGS-EXP-U36-A2/docs.patch:2413-2416`: previously noted the unbounded `query_xs_memory` broadcast of 2,000-digit `meminfo`/`swapinfo` values as an optional follow-up item; still unfixed in `r44`.
  - `ref/tracker/docs/audits/upstream-delta-2026-12-22.md`: previously documented `get_vm_stats` functional regressions R1-R5 (including R3 persistent `name=None` cache entry and R5 `ZeroDivisionError` with nonpositive `stats_interval`) and noted the separate `domid`-wraparound lead S1 as unconfirmed/low-likelihood; still unfixed in `r44`.
