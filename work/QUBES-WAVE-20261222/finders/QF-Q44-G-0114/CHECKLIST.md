# Bug-Class Sweep Checklist — Chunk Q44-G-0114

Scope: `r44` (`qubes-core-admin/qubes/qmemman/__init__.py:1-19`, `algo.py:1-295`, `client.py:1-55`, `domainstate.py:1-50`; 419 lines, 19 functions).

## a. C memory & integer safety
- **Checked:** All four files are pure Python with no C extensions, FFI, or `ctypes`. Audited every numeric parse, cast, division, float conversion, and signedness/floor check across `algo.py:25-295` and `client.py:25-55`:
  - `algo.py:37-44` (`sanitize_and_parse_meminfo`) and `algo.py:54-60` (`pref_mem`): guest-controlled XenStore `memory/meminfo` bytes are parsed with `int(untrusted_meminfo) * 1024` with no length or value upper bound, stored in `dom.mem_used` (`algo.py:51`), and multiplied by float `CACHE_FACTOR` (`1.3`) at `algo.py:56` *before* clamping with `min(mem_used, dom.mem_max)` at `algo.py:59-60`. Any `>= 306`-digit ASCII decimal value (e.g., `b"9" * 306`, well inside XenStore's default 2048-byte entry quota) exceeds `sys.float_info.max` and raises `OverflowError: int too large to convert to float`. **Found: LEAD Q44-G-0114-01.**
  - `algo.py:54-60` (`pref_mem`): `int(max(min(mem_used, dom.mem_max), MIN_PREFMEM))` returns `MIN_PREFMEM` even when `dom.mem_max < MIN_PREFMEM` (order of `min`/`max`); minor non-security logic quirk because `balance_when_enough_mem` (`algo.py:134`) and `balance_when_low_on_mem` (`algo.py:213`) still clamp targets at `dom.mem_max`.
  - `algo.py:95-105` (`balloon`): division `1.0 * mem_size / available` (`algo.py:97`) is safe because `algo.py:95` returns `[]` if `available < mem_size` and sole caller `SystemState.do_balloon` (`systemstate.py:325`) always passes `mem_size + XEN_FREE_MEM_LEFT - xenfree > 25 MiB > 0`. However, `mem_borrowed = mem * scale * REQ_SAFETY_NET_FACTOR` (`algo.py:101`, factor `1.05`) followed by `mem_target = int(dom_dict[domid].mem_actual - mem_borrowed)` (`algo.py:104`) has no lower bound (`MIN_PREFMEM`, `pref_mem`, or `0`). When `scale` approaches `1.0` on a large idle donor (`mem_actual = 4000 MiB`, `pref_mem = 200 MiB`), `mem_target` drops to `10 MiB` (yielding `-6144` KiB in `SystemState.mem_set` after subtracting 16 MiB), and for `mem_actual > 21 * pref_mem` (e.g., `5000 MiB`) `mem_target` itself goes negative (`-40 MiB`). **Found: LEAD Q44-G-0114-03.**
  - `algo.py:129` (`balance_when_enough_mem`): division by `total_mem_pref` executes only inside the loop over non-skipped domains, where `pref_mem(dom) > 0` guarantees `total_mem_pref > 0`. `algo.py:150` (`mem_left / acceptors_count`) is guarded by `while mem_left > 0 and acceptors_count > 0` (`algo.py:140`).
  - `algo.py:197-215` (`balance_when_low_on_mem`): `avail = -needed_mem(dom)` (`algo.py:199`) is strictly positive (`>= 10 MiB` via `algo.py:200`), yet `algo.py:204` executes `squeezed_mem -= avail` instead of `squeezed_mem += avail`. Every donor reduces `squeezed_mem` and forces `squeezed_mem < 0` (`algo.py:207`) whenever donor surplus exceeds `xen_free_mem`, dropping all `acceptors_rq`. Division by `total_mem_pref_acceptors` (`algo.py:211`) is safe because every acceptor in `mem_info` (`algo.py:249-253`) has `pref_mem(dom) > 0`. **Found: LEAD Q44-G-0114-02.**
  - `client.py:34-35`: `send()` / `recv(1024)` over local dom0 `AF_UNIX` stream socket handles tiny ASCII requests (`request_mem`, `save_mem`, `claim_mem`, `set_mem({xid: 0})`) and short replies (`b"OK"`, `b"FAIL"`, `b"INVALID_ARG"`). No cross-boundary untrusted data reaches `client.py`.

## b. Shared memory & double-fetch
- **Checked:** No Xen grant rings, shared pages, or X11 SHM exist in this chunk.
- `qmemmand.py:148` reads `/local/domain/<domid>/memory/meminfo` once per watch event into an immutable `bytes` object before passing it under `GLOBAL_LOCK` to `SystemState.refresh_meminfo` -> `algo.refresh_meminfo_for_domain` -> `algo.sanitize_and_parse_meminfo` (`algo.py:37-51`). No TOCTOU double-fetch exists in the chunk.
- `DomainState` fields (`domainstate.py:25-47`) are accessed in `qmemmand` under `GLOBAL_LOCK` (`qmemmand.py:100,155,213`).
- **Result:** Clean.

## c. Path, filename & filesystem safety
- **Checked:** Only path referenced in the chunk is the hardcoded dom0 Unix domain socket `"/var/run/qubes/qmemman.sock"` in `client.py:33`. No guest-controlled path, filename, temp file, symlink, or filesystem permission logic appears in `__init__.py`, `algo.py`, `client.py`, or `domainstate.py`.
- **Result:** Clean.

## d. Protocol framing & escaping
- **Checked:**
  - `algo.py:37-44` (`sanitize_and_parse_meminfo`): parses guest XenStore `memory/meminfo`. Because `xen.lowlevel.xs.xs().read()` returns `bytes` (confirmed by `qmemmand.py:151` and `qubes/tests/qmemman.py:51`), `bytes.isdigit()` accepts only ASCII digits `0x30..0x39`, rejecting whitespace, newlines, signs, NULs, and non-ASCII bytes (including UTF-8 encodings of Unicode superscripts such as `b"\xc2\xb2"`). However, it imposes no length/range bound (**LEAD Q44-G-0114-01**). Defense-in-depth note: if a caller ever passed `str`, `str.isdigit()` would accept Unicode superscripts (`"\u00b2"`) that fail `int()` with `ValueError`.
  - `client.py:28-51` (`_send`, `request_mem`, `set_mem`, `save_mem`, `claim_mem`): constructs whitespace- and newline-delimited ASCII protocol frames for `qmemmand`. `set_mem` (`client.py:41-45`) does not validate `key`/`value` for whitespace, `:`, or `\n` and does not coerce `float` values to `int`, and `save_mem`/`claim_mem` do not enforce `int(domid)`. Traced all callers across `r44` (`qubesvm.py:1754,1785,2542-2550`, `dispvm.py:789-795`): all inputs are dom0-internal libvirt integer `xid`s and dom0-computed `int` memory sizes (or literal `0`). No untrusted input reaches `QMemmanClient`.
- **Result:** One lead (`algo.py:37-44` missing length/range cap, tracked as **LEAD Q44-G-0114-01**); `client.py` clean under cross-boundary threat model.

## e. Command & option injection (Shell/C/Python)
- **Checked:** All 419 lines across `__init__.py`, `algo.py`, `client.py`, and `domainstate.py`. Zero calls to `subprocess`, `os.system`, `popen`, `eval`, `exec`, shell expansion, or environment variable reads.
- **Result:** Clean.

## f. Policy, authorization & state machine
- **Checked:**
  - Confirmed trust boundary at `qubesvm.py:3264-3270`: for every VM with `maxmem > 0` (Qubes OS default), dom0 sets XenStore ownership `[{"dom": xid}]` on `/local/domain/<xid>/memory/meminfo` and `memory/swapinfo`, making `memory/meminfo` writable by any compromised guest. Other memory keys (`static-max`, `hotplug-max`, `target`) remain dom0-owned.
  - **Persistent state poisoning (`algo.py:47-60`):** `refresh_meminfo_for_domain` writes the unbounded parsed integer into `dom.mem_used` before `pref_mem` runs. When `pref_mem` throws `OverflowError`, `dom.mem_used` remains poisoned in `dom_dict`, causing every subsequent `do_balance()`, `do_balloon()` (which even clears `no_progress` at `systemstate.py:292`), `do_balloon_dom(memset=0)`, `is_balance_req_significant()`, `print_stats()`, and `mem_info()` to abort. **Found: LEAD Q44-G-0114-01.**
  - **Stuck-donor state machine bypass (`algo.py:181-216`):** Because `balance_when_low_on_mem` subtracts `avail` from `squeezed_mem` (`algo.py:204`), whenever donor surplus exceeds `xen_free_mem` it returns only `donors_rq` and zero `acceptors_rq`. In `SystemState.do_balance` (`systemstate.py:581-619`), `debug_stuck_balance()` (the sole place `dom.no_progress = True` is set during balancing) is reached only when waiting for free memory before an acceptor request. A non-cooperating compromised guest can report `meminfo` yielding `xen_free_mem - D_honest < avail <= A_need - D_honest - xen_free_mem`, evade `no_progress` permanently, and starve dom0 and peer acceptors of free Xen memory under memory pressure. **Found: LEAD Q44-G-0114-02.**
  - Checked invalid `meminfo` (`dom.mem_used = None`) and max-inflated `meminfo` (`dom.mem_used >= dom.mem_max`): neither allows a guest to exceed its dom0-configured `maxmem` cap (within cooperative ballooning design), except that inflating `meminfo` to `mem_max` removes the guest from `balloon()` donors and can push `scale -> 1.0` onto an idle victim donor (**LEAD Q44-G-0114-03**).

## g. Network & firewall
- **Checked:** No network interfaces, `vif+`, nftables/iptables, routing, conntrack, DNS, or proxy logic exists in chunk `Q44-G-0114`.
- **Result:** Not applicable / clean.

## h. Error paths & resource exhaustion
- **Checked:**
  - Unhandled `OverflowError` DoS in `qmemmand`: `qmemmand.py:167` and `qmemmand.py:246` catch exceptions and keep running, but because `dom.mem_used` stays poisoned, every future balancing cycle and every `do_balloon()` request for a new VM fails persistently (socket closed without `OK`/`FAIL`, `QubesVM.request_mem` raises `QubesMemoryError`, `/var/run/qubes/qmemman-avail-mem` freezes). **Found: LEAD Q44-G-0114-01.**
  - Termination of `while mem_left > 0 and acceptors_count > 0` in `balance_when_enough_mem` (`algo.py:140-160`): `new_mem_left` can only become `> 0` inside `if target + mem_bonus >= dom.mem_max`, which simultaneously sets `target = dom.mem_max` and decrements `new_acceptors_count -= 1`, guaranteeing termination in at most `len(dom_dict)` iterations.
  - `DomainState.__repr__` (`domainstate.py:49-50`): formats `self.__dict__`; guest-controlled `mem_used` has at most ~2052 decimal digits under XenStore's 2048-byte `quota-maxsize`, safely below Python's 4300-digit `int_max_str_digits` limit.
  - `QMemmanClient._send` (`client.py:28-36`): creates a new socket on each call without closing a prior `self.sock` or closing on `connect()`/`send()`/`recv()` error (leaving cleanup to GC in `QubesVM.request_mem`'s `except IOError` path at `qubesvm.py:2552`). Dom0-only reliability detail, not a guest-triggerable FD exhaustion.

## i. Historical QSB & duplicate check
- **Checked:** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qmemman`, `algo.py`, `sanitize_and_parse_meminfo`, `pref_mem`, `balance_when_low_on_mem`, `squeezed_mem`, `REQ_SAFETY_NET_FACTOR`, `QMemmanClient`, and `DomainState`.
  - **LEAD Q44-G-0114-01** matches prior tracker advisory `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` (Part 1, `qubes/qmemman/algo.py`), which has a local tracker patch (`patches/qubes-core-admin.patch` commit `1dd5be1`) but remains **unfixed upstream** in both `r43` and `r44`.
  - **LEAD Q44-G-0114-02** (`balance_when_low_on_mem` `squeezed_mem -= avail`) has **no prior record** in `history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` and is present identically in both `r43` and `r44`.
  - **LEAD Q44-G-0114-03** (`balloon` missing floor under `REQ_SAFETY_NET_FACTOR = 1.05`) has **no prior record** in `history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` and is present identically in both `r43` and `r44`.
  - Other `qmemman` entries in `history.tsv` (`QubesOS/qubes-core-admin#1006`, `QubesOS/qubes-linux-utils#155`, `AUDIT:upstream-delta-2026-12-14`) address unrelated performance/save_mem changes.
