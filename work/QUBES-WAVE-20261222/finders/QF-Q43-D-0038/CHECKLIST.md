# Chunk Q43-D-0038 Bug-Class Sweep (`qubes-core-admin/qubes/app.py:1-735`)

## a. C memory & integer safety
- Scope: pure Python module (`qubes/app.py:1-735`), invoking C bindings (`libvirt`, `xen.lowlevel.xs`, `xen.lowlevel.xc`).
- Checked integer/arithmetic paths: `QubesHost._fetch` (`289`), `QubesHost.memory_total` (`310`), `QubesHost.cpu_family_model` (`337,339`), `QubesHost.get_free_xen_memory` (`354`), `QubesHost.get_vm_stats` (`418-437`), `VMCollection.get_new_unused_qid` (`609`), `VMCollection.get_new_unused_dispid` (`615-621`).
- Findings: No C memory corruption or integer overflow. Minor r43-only reliability quirks in `QubesHost.get_vm_stats`: uses wall-clock `time.time()` (`402`) as denominator `(current_time - previous_time)` (`428`, theoretical `ZeroDivisionError` on exact clock step, refactored to `time.monotonic()` in `r44`) and indexes `info[0]["domid"]` (`410`) without checking empty `info` (possible `IndexError` if `only_vm` halts with highest domid); neither crosses a trust boundary under default empty `admin-global-ro` policy.

## b. Shared memory & double-fetch
- Checked libvirt/XenStore/libxc interactions (`VirDomainWrapper` `73-115`, `VirConnectWrapper` `118-159`, `VMMConnection` `162-264`, `QubesHost` `267-439`).
- Findings: No shared-memory ring or guest-writable XenStore double-fetch in this chunk (`QubesHost` only calls `libvirt_conn.getInfo()`, `xc.physinfo()`, `xc.domain_getinfo()`, and reads dom0 `/proc/cpuinfo` at `329`).

## c. Path, filename & filesystem safety
- Checked all filesystem paths: `VMMConnection.__init__` (`176`: static `os.stat("/") != os.stat("/proc/1/root/.")`), `QubesHost.cpu_family_model` (`329`: static `/proc/cpuinfo`), `_default_pool` (`660`: static `DirectoryThinPool.thin_pool("/")`), `validate_kernel` (`711-735`).
- Findings: **LEAD Q43-D-0038-02** in `validate_kernel` (`qubes/app.py:711-735`): passes `kernel` directly to `os.path.join(qubes_base_dir, qubes_kernels_base_dir, kernel)` without rejecting `/`, `.`, `..`, verifying `realpath` containment under `/var/lib/qubes/vm-kernels`, or using `os.path.isfile`. Combined with `Qubes.default_kernel` (`qubes/app.py:884`) lacking `_setter_kernel`, a delegated Admin API caller with `admin.property.Set+default_kernel` gets an arbitrary dom0 path-existence oracle and can escape `/var/lib/qubes/vm-kernels`; for `vm.kernel` (`admin.vm.property.Set+kernel`, allowed by default for `@tag:backup-restore-mgmt`), `_setter_kernel` blocks `/` but still lets `.` and `..` reach `validate_kernel`.

## d. Protocol framing & escaping
- Checked formatting/serialization: `VMCollection.__repr__` (`465-467`), error messages in `VMCollection.add` (`523-529`), `_setter_default_netvm` (`706`), `validate_kernel` (`723,733`).
- Checked downstream XML rendering of `kernel`: `qubes/app.py:1036` enables Jinja2 `autoescape=True` for `templates/libvirt/xen.xml`, preventing XML tag injection via `vm.kernel_path`.
- Findings: No protocol framing or XML escaping defects in this chunk.

## e. Command & option injection (Shell/C/Python)
- Checked all imports and calls across lines `1-735`: no `subprocess`, `os.system`, `popen`, `eval`, or `exec`.
- Checked environment reads: `_default_pool` (`650-651`) reads dom0 `DEFAULT_LVM_POOL` only to match an already-registered `lvm_thin` pool's `thin_pool` config string.
- Findings: Clean.

## f. Policy, authorization & state machine
- Checked `VMCollection` lookup, addition, deletion, netvm loop checks, and ID allocation (`442-635`, `690-708`).
- `VMCollection.__getitem__` (`538-558`) and `__contains__` (`572-573`): note Python `bool` subclasses `int` (`False == 0` matches `dom0`), but Admin API callers always pass validated `str` or `uuid.UUID` via `decode_vm` (`qubes/api/__init__.py:104-125`).
- `VMCollection.add` (`503-536`): checks `qid` and `name` uniqueness (`521-530`); does not check `uuid` uniqueness, but Admin API `admin.vm.Create.*` (`qubes/api/admin.py:1253-1293`) does not accept a caller-supplied `uuid` (always `uuid.uuid4()`).
- `VMCollection.get_new_unused_qid` (`607-612`): called synchronously inside `Qubes.add_new_vm` (`1420`) before `domains.add()` (`1439`) on the single-threaded asyncio loop, avoiding concurrent qid collisions.
- `VMCollection.__delitem__` (`560-570`): checks `vm.is_halted()`, fires `domain-pre-delete`, undefines libvirt domain, removes from `_dict`, fires `domain-delete`, and records `dispid` in `_recent_dispids` if truthy (`569-570`). In `r43`, `dispid == 0` is falsy so `disp0` skips `_recent_dispids` (and maps to `10.138.0.0` in `vmid_to_ipv4`, fixed in `r44` via `randrange(1, max_dispid)`).
- Findings: **LEAD Q43-D-0038-01** in `VMCollection.get_new_unused_dispid` (`614-635`, interacting with `__init__:455-457` and `__delitem__:569-570`).

## g. Network & firewall
- Checked `_setter_default_netvm` (`690-708`) and `VMCollection.get_vms_connected_to` (`586-603`): `get_vms_connected_to` uses a visited set `dependent_vms` to avoid infinite loops; `_setter_default_netvm` rejects loops for all default-netvm VMs.
- Checked `dispid` IP derivation (`qubes/vm/mix/net.py:110-122, 223, 238`): in `r43`, `get_new_unused_dispid` can emit `dispid = 0` (`10.138.0.0`, skipped by `_recent_dispids` at `569`), fixed in `r44`.
- Findings: No firewall/anti-spoofing bypass in this chunk (the `dispid == 0` interaction with `_recent_dispids` is noted under LEAD Q43-D-0038-01).

## h. Error paths & resource exhaustion
- Checked libvirt reconnect wrappers (`VirDomainWrapper` `80-115`, `VirConnectWrapper` `125-159`): single retry per call (`_reconnect_if_dead` called at most once), no retry amplification.
- Checked `VMCollection.get_new_unused_dispid` (`614-635`): **LEAD Q43-D-0038-01** — under default `90-default.policy` (`@anyvm @dispvm allow`), any untrusted AppVM can repeatedly trigger `admin.vm.CreateDisposable` + deletion (accelerated via fast failed starts when RAM is temporarily full, where `DispVM.start` calls `_delete_domain()` -> `VMCollection.__delitem__`), pinning every deleted `dispid` in `_recent_dispids` for 7 days (`604,800`s) with no LRU eviction fallback and only `int(max_dispid**0.5) = 100` random probes, causing persistent `LookupError` DoS against all Disposable VM creation system-wide even after the attacking AppVM is terminated.

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` (636 entries) and `/srv/lanes/qubeswave/ref/tracker/advisories/` for `qubes/app.py`, `validate_kernel`, `default_kernel`, `get_new_unused_dispid`, `_recent_dispids`, `get_vm_stats`, and `VMCollection`.
- Related prior items: `QSB-047` (DispVM default networking), `QSB-066` (libvirt XML injection), `ADV:02` (paranoid backup restore tag retention), `ADV:78` (netvm stale firewall rules on IP reuse), `QubesOS/qubes-core-admin#1005` / `#11348` (delete halted `auto_cleanup` DispVMs on failed start, which directly feeds the fast failed-start path into `_recent_dispids`).
- Findings: Neither LEAD Q43-D-0038-01 nor LEAD Q43-D-0038-02 appears in `history.tsv` or `ref/tracker/advisories/`.
