# Findings — Chunk Q44-G-0089

## LEAD Q44-G-0089-01 | qubes-core-admin/qubes/app.py:581 | Unbounded guest-controlled XenStore meminfo/swapinfo integers broadcast via admin.vm.Stats

- **Trust boundary & call chain:** `guest -> dom0` (`qubesd`) and `guest -> GuiVM / admin.vm.Stats subscribers`.
  1. On qube startup, `QubesVM.create_xs_entries()` (`qubes-core-admin/qubes/vm/qubesvm.py:3261-3270`) creates `/local/domain/{xid}/memory/meminfo` and `/local/domain/{xid}/memory/swapinfo` and calls `self.app.vmm.xs.set_permissions("", f"{xs_basedir}/memory/{key}", [{"dom": xid}])`, granting the untrusted guest domain write ownership of both XenStore keys.
  2. When any client queries `admin.vm.Stats` (`qubes-core-admin/qubes/api/admin.py:2667 -> 2693 -> 2617`) or `admin.vm.CurrentState` (`qubes-core-admin/qubes/api/admin.py:2708 -> qubes/vm/qubesvm.py:3133,3154` or `qubes/vm/adminvm.py:242,259`), `QubesHost.get_vm_stats()` (`qubes-core-admin/qubes/app.py:403-716`) calls `query_xs_memory(domid, "meminfo")` (`app.py:658`) and, if non-None, `query_xs_memory(domid, "swapinfo")` (`app.py:661`).
  3. `query_xs_memory()` (`qubes-core-admin/qubes/app.py:564-583`) parses the guest-controlled XenStore byte strings into unbounded Python `int` values at `app.py:581` and stores them in `current[domid]["memory_with_swap_used"]` (`app.py:660`) and `current[domid]["swap_used"]` (`app.py:663`).
  4. `QubesAdminAPI._send_stats_single()` (`qubes-core-admin/qubes/api/admin.py:2635,2642,2655`) passes both integers verbatim into `QubesDaemonProtocol.send_event()` (`qubes-core-admin/qubes/api/__init__.py:563-577`), broadcasting them to every dom0/GuiVM `admin.vm.Stats` subscriber every `stats_interval` seconds (default 3s).

- **Attacker control, vulnerable code, & impact:**
  Any compromised memory-balanced qube (the default for AppVMs, DispVMs, and TemplateVMs) can write arbitrary ASCII digit strings up to XenStore's per-entry quota (2,048 bytes under default `oxenstored`/`xenstored`, bounded at wire level by `XENSTORE_PAYLOAD_MAX = 4096`) to `memory/meminfo` and `memory/swapinfo`. A guest can keep `memory/meminfo` small (avoiding `qmemman` disruption) while writing 310 to 2,048 `'9'` digits to `memory/swapinfo`, or write huge digit strings to both.

  Vulnerable code (`qubes-core-admin/qubes/app.py:564-583`):
  ```python
        def query_xs_memory(domid, key) -> int | None:
            if (
                f"xs_{key}" in current[domid]
                and current[domid][f"xs_{key}"] is False
            ):
                return None
            untrusted_value = self.app.vmm.xs.read(
                "", f"/local/domain/{domid}/memory/{key}"
            )
            if untrusted_value is None:
                current[domid][f"xs_{key}"] = False
                del untrusted_value
                return None
            current[domid][f"xs_{key}"] = True
            if not untrusted_value.isascii() or not untrusted_value.isdigit():
                del untrusted_value
                return None
            value = int(untrusted_value)
            del untrusted_value
            return value
  ```
  Unlike `AbstractQubesAPI.validate_number()` (`qubes/api/__init__.py:375`, which enforces `len(untrusted_number) < 20`), `query_xs_memory()` applies no digit-length or numeric upper bound. As a result:
  1. `qubesd` parses and broadcasts ~2,000-digit integers (`~10^2048`) in `memory_with_swap_used` and `swap_used` on every `vm-stats` tick to every subscribed dom0/GuiVM client (`qui-domains`, `qubes-manager`, monitoring daemons).
  2. Any Python client converting those values to `float` (for example `/ 1024` to display MiB/GiB) hits `OverflowError: int too large to convert to float` once the guest writes >= 309 digits; any C/GTK/Qt consumer expecting a 64-bit integer hits overflow at >= 20 digits, causing client crashes or wedged stats updates for all qubes.
  3. If `PYTHONINTMAXSTRDIGITS` / `sys.set_int_max_str_digits()` is configured below the XenStore entry limit (or XenStore allows > 4,300 bytes), `int(untrusted_value)` at `app.py:581` raises an uncaught `ValueError`, aborting `get_vm_stats()` for all domains including `dom0` and breaking `admin.vm.Stats` and `admin.vm.CurrentState` system-wide.

- **Preconditions & unverified assumptions:**
  - Preconditions under Qubes OS defaults: attacker controls root (or XenStore write access) inside any default memory-balanced qube (`qmemman_present` and `maxmem > 0`).
  - Unverified assumption: this chunk audit does not contain the `qui-domains` or `qubes-manager` client repositories in `r44`, so whether specific dom0/GuiVM GUI clients convert `memory_with_swap_used`/`swap_used` to `float` or 64-bit `int` without catching `OverflowError` is not verified from client source in this session. Under default XenStore (`XENSTORE_PAYLOAD_MAX = 4096` and default 2,048-byte entry quota), `qubesd` itself will not hit Python's default 4,300-digit `ValueError` limit.

- **Decisive verification observation:**
  Call `QubesHost.get_vm_stats()` (and observe an `admin.vm.Stats` subscriber stream) after a running memory-balanced guest writes a small valid value to `memory/meminfo` (e.g., `"100000"`) and a 2,000-digit ASCII string to `memory/swapinfo` (and separately with 2,000 digits in both keys). Before fix: `get_vm_stats()` returns the 2,000-digit `int` in `swap_used` / `memory_with_swap_used` and `admin.vm.Stats` broadcasts it to subscribers (and any consumer dividing by `1024` or casting to `float`/`int64` raises `OverflowError`). After fix (bounding `len(untrusted_value) <= 19` or matching `AbstractQubesAPI.validate_number`): `query_xs_memory()` rejects the oversized string and returns `None`, omitting `swap_used` and falling back to `memory_assigned_usable` for `memory_with_swap_used`.

- **Duplicate check:**
  - `history.tsv`: `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` covers the sibling `memory/meminfo` `OverflowError` in `qmemman/algo.py:37-56`, not `qubes/app.py:query_xs_memory` or `memory/swapinfo`.
  - `ref/tracker/`: previously noted as an optional follow-up in `ref/tracker/work/EXP-U36/finding-05/patch/PATCH-SPEC.md:11` (and observed in live `qubesd-query Stats` output in `ref/tracker/work/FINDINGS-EXP-U36-A2/docs.patch:2413-2416`), still **unfixed in `r44`** and not yet reported separately upstream.

- **Presence in `r43`:**
  **Not present in `r43`.** In `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/app.py:367-440`, `QubesHost.get_vm_stats()` only reads `xc.domain_getinfo()` and does not have `query_xs_memory`, `memory_with_swap_used`, or `swap_used`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/app.py:QubesHost.get_vm_stats.query_xs_memory`:
    - `qubes-core-admin/qubes/qmemman/algo.py:37-44` (`sanitize_and_parse_meminfo`, rank 18, score 0.6880): **vulnerable sibling** — checks only `untrusted_meminfo.isdigit()` with no length cap, triggering `OverflowError` in `pref_mem` (`algo.py:56`); already tracked in `ADV:06`.
    - `qubes-core-admin/qubes/app.py:555-562` (`query_stubdom_xid`, rank 6, score 0.7965): checked, reads dom0-owned `/local/domain/{domid}/image/device-model-domid` (clean).
    - `qubes-core-admin/qubes/app.py:585-592` (`query_available_memory`, rank 3, score 0.8149): checked, reads dom0-owned `/var/run/qubes/qmemman-avail-mem` with `ValueError` catch (clean).
  - `qubesidx.py query --tree r44 "unbounded untrusted guest integer parsing isdigit without length limit"`:
    - `qubes-core-admin/qubes/api/__init__.py:357-379` (`AbstractQubesAPI.validate_number`, rank 1, score 0.7065): checked, safe (`len(untrusted_number) >= 20` rejected).
    - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:184-199` (`sanitize_int`, rank 2, score 0.6955): checked, safe (`1 <= length <= len(str(max_value))` enforced before `int()`).
    - `qubes-core-admin/qubes/qmemman/algo.py:37-44` (`sanitize_and_parse_meminfo`, rank 5, score 0.6326): vulnerable sibling (tracked in `ADV:06`).
    - `qubes-core-admin/qubes/firewall.py:201-209` (`IcmpType.__init__`, rank 13, score 0.5488): checked, safe (`len(untrusted_value) > 3` rejected).
    - Additional grep in `qubes-core-admin/qubes/` found `qubes/api/misc.py:140-146` (`qubes_notify_updates`, unbounded `.isdigit()` -> `int()`, already tracked in `EXP-U36/finding-05` and `audit/phase1/core-admin.md:95`) and `qubes/ext/block.py:164` (safe, `len(untrusted_size) > 20` rejected).

- **Confidence:** `medium`. The guest-writable XenStore entry and unbounded integer broadcast through `qubesd` are directly verified in source and already observed in tracker logs (`FINDINGS-EXP-U36-A2`), and the missing `< 20` digit cap contradicts Qubes' own `AbstractQubesAPI.validate_number` convention. Severity/confidence is `medium` (rather than `high`) because impact is downstream client DoS (`OverflowError` on float/64-bit consumers) and bandwidth amplification rather than `qubesd` memory corruption or RCE, and individual GUI client parsers are outside the `r44` repo set checked here.

---

## LEAD Q44-G-0089-02 | qubes-core-admin/qubes/app.py:604 | Stale domid-keyed identity cache in QubesHost.get_vm_stats persists across domid reuse and name lookup misses

- **Trust boundary & call chain:** `cross-qube / Admin API caller -> dom0` (`qubesd` stats isolation boundary) and `guest lifecycle -> dom0`.
  1. `QubesAdminAPI._send_stats_single()` (`qubes-core-admin/qubes/api/admin.py:2617-2627`) calls `self.app.host.get_vm_stats()` (`qubes-core-admin/qubes/app.py:403-716`) and authorizes per-qube stats delivery solely by evaluating `admin-permission:admin.vm.Stats` filters (`qubes-core-admin/qubes/ext/admin.py:177-190`) against `name = vm_info["name"]` (`api/admin.py:2619,2626`).
  2. `QubesVM.get_mem()` (`qubes-core-admin/qubes/vm/qubesvm.py:3133-3136`), `QubesVM.get_cputime()` (`qubesvm.py:3154-3157`), `AdminVM.get_mem()` (`qubes/vm/adminvm.py:242-243`), and `AdminVM.get_cputime()` (`adminvm.py:259-260`) also index `info[self.xid]["memory_assigned_usable"]` and `info[self.xid]["cpu_time"]` directly from the cached dict returned by `get_vm_stats()`.
  3. On every cache refresh (`qubes/app.py:604-615`), if an integer `domid` appears in `previous` (`self._stats_cache_data`), `get_vm_stats()` reuses `previous[domid]["name"]`, `is_stubdom`, `stubdom_xid`, `xs_meminfo`, and `xs_swapinfo` without verifying that the domain is the same VM instance (e.g., via domain UUID / start time or invalidating `_stats_cache_data` on `domain-shutdown`/`domain-stopped`).

- **Attacker control, vulnerable code, & impact:**
  Vulnerable code (`qubes-core-admin/qubes/app.py:604-623`):
  ```python
            if domid in previous:
                current[domid]["name"] = previous[domid]["name"]
                if current[domid]["name"] is None:
                    continue
                current[domid]["is_stubdom"] = previous[domid]["is_stubdom"]
                current[domid]["stubdom_xid"] = previous[domid]["stubdom_xid"]
                current[domid]["xs_meminfo"] = previous[domid].get(
                    "xs_meminfo", None
                )
                current[domid]["xs_swapinfo"] = previous[domid].get(
                    "xs_swapinfo", None
                )
                stubdom_xid = current[domid]["stubdom_xid"]
            elif "name" not in current[domid]:
                name = self.app.get_name_from_domid(domid)
                if name == "Domain-0":
                    name = "dom0"
                current[domid]["name"] = name
                if name is None:
                    continue
  ```
  Two failure modes arise from caching domain identity purely by integer `domid` across refreshes with no lifecycle invalidation:
  1. **Cross-qube stats policy misattribution on `domid` reuse:** If `get_vm_stats()` caches `domid = D` for qube A (e.g., `work`), stats polling is idle while qube A stops and `domid = D` is later allocated to a different qube B (e.g., `vault`), then the next `get_vm_stats()` call copies `previous[D]["name"] = "work"` onto qube B indefinitely for qube B's lifetime. `admin.vm.Stats` (`qubes/api/admin.py:2626`) then evaluates policy against `"work"` instead of `"vault"`, leaking qube B's CPU/memory/swap stats to a management/GUI qube authorized only for `"work"` (and if `previous[D]` was a stubdom with `is_stubdom=True`, qube B's `get_mem()` raises `KeyError` and its stats are omitted).
  2. **Sticky incomplete `{"name": None}` entry:** If `get_vm_stats()` observes a newly created `domid` while `get_name_from_domid(domid)` returns `None`, `current[domid] = {"name": None}` is cached and copied on every subsequent refresh (`app.py:606-607`), permanently hiding that domain from `admin.vm.Stats` and causing `QubesVM.get_mem()` / `get_cputime()` (`admin.vm.CurrentState`) to raise `KeyError` for the domain's lifetime.

- **Preconditions & unverified assumptions:**
  - Under Qubes OS Xen defaults, Xen allocates `domid` sequentially from `1` to `32751` before wrapping around, and `qui-domains` polls `admin.vm.Stats` every 3 seconds, which evicts stopped domids from `self._stats_cache_data` on the next poll. Triggering `domid` reuse therefore requires stats polling to be inactive (e.g., headless / custom GuiVM without `qui-domains` polling) across 32,751 domain starts (or non-Xen libvirt with faster ID reuse) so `domid = D` is present in both the old and new snapshots.
  - Additionally, an attacker would need either a restricted management/GUI qube with `admin.vm.Stats` permission for qube A (not granted to ordinary AppVMs by default) or the ability to force 32k domain starts without stats polling.
  - For the sticky `name=None` case, `libxl` normally writes `/local/domain/{domid}/name` before `createWithFlags` returns, so an unassisted trigger on live Xen is not verified here.

- **Decisive verification observation:**
  Populate `QubesHost._stats_cache_data` with a running domain at `domid = D` (`name = "work"`, `is_stubdom = False`), stop that domain without calling `get_vm_stats()`, start a different domain (`"vault"`) reusing `domid = D` (after `stats_interval` has elapsed), and call `get_vm_stats()`. Before fix: `info[D]["name"]` remains `"work"` (and `admin.vm.Stats` filtered for `"work"` emits `"vault"`'s stats). Similarly, if `get_name_from_domid(D)` returns `None` on call 1 and `"work"` on call 2, call 2 still returns `{"name": None}` and `vm.get_mem()` raises `KeyError`. After fix (invalidating `_stats_cache_data` entries on `domain-stopped`/lifecycle events or keying/verifying domain UUID/handle, and not preserving `name is None` entries in `previous`): call 2 re-resolves `"vault"` (and `"work"` after a transient `None`).

- **Duplicate check:**
  - `history.tsv`: `AUDIT:upstream-delta-2026-12-22` (`ref/tracker/docs/audits/upstream-delta-2026-12-22.md:78-95,154`) already documented the sticky `name=None` functional regression as R3 and noted the separate `domid`-wraparound lead as S1 ("remains unconfirmed and low-likelihood pending further review"). Still **unfixed in `r44`**.

- **Presence in `r43`:**
  **Not present in `r43`.** In `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/app.py:367-440`, `QubesHost.get_vm_stats()` did not cache domain names, `is_stubdom`, or `stubdom_xid` across calls, and did not maintain `self._stats_cache_data`.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/app.py:QubesHost.get_vm_stats`:
    - `qubes-core-admin/qubes/vm/qubesvm.py:3125-3157` (`QubesVM.get_mem`, `QubesVM.get_cputime`, ranks 2 & 5, scores 0.7841 & 0.7814) and `qubes/vm/adminvm.py:233-260` (`AdminVM.get_mem`, `AdminVM.get_cputime`, ranks 4 & 7, scores 0.7821 & 0.7593): direct consumers that crash with `KeyError` when `get_vm_stats()` returns incomplete (`name=None` or misclassified `is_stubdom=True`) entries.
    - `qubes-core-admin/qubes/api/admin.py:2608-2698` (`_send_stats_single`, `vm_stats`, ranks 15 & 6, scores 0.7059 & 0.7665): direct consumer applying `admin.vm.Stats` policy filters to the cached `vm_info["name"]`.
  - `qubesidx.py query --tree r44 "cache domain name metadata by xen domid across domain lifecycle reuse"`:
    - `qubes-core-admin/qubes/tools/qmemmand.py:84-144` (`XSWatcher.domain_list_changed`, rank 8, score 0.6544): checked, updates `dom_dict` via `@introduceDomain`/`@releaseDomain` watches rather than stale polling-only cache (clean).
    - `qubes-core-admin/qubes/api/internal.py:74-78` (`SystemInfoCache.on_domain_add`, rank 6, score 0.6651): checked, invalidated by `domain-add`/`domain-delete` events (clean for this pattern).
    - `qubes-core-admin/qubes/app.py:2156-2175` (`Qubes.get_name_from_domid`, rank 3, score 0.6796): checked, reads XenStore/libvirt directly without caching (clean).

- **Confidence:** `low`. The code defect in `get_vm_stats()`'s `domid`-only identity cache is clear in source, but exploiting it across a security boundary under Qubes OS defaults is low-likelihood because default desktop installations continuously poll `admin.vm.Stats` (evicting stopped domids every 3 seconds), Xen does not wrap `domid` until 32,751 creations, and ordinary AppVMs have no `admin.vm.Stats` permission by default.
