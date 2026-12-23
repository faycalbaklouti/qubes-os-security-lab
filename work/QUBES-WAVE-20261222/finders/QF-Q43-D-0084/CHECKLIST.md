# Security Audit Checklist — Chunk Q43-D-0084

- **Target:** `qubes-core-admin/qubes/vm/qubesvm.py:2083-2977` (tree `r43`, class `R43D`, 895 lines, 32 functions)
- **Date:** 2026-12-23
- **Comparison tree:** `r44` (`qubes-core-admin/qubes/vm/qubesvm.py:2536-3468`)

## a. C memory & integer safety (and Python-to-C / numeric boundaries)
- **Checked:**
  - `QubesVM.request_mem` (`qubesvm.py:2084-2126`): integer arithmetic on `self.memory`, `self.stubdom_mem`, `self.vcpus`, `self.maxmem`, `MEM_OVERHEAD_BASE`, `MEM_OVERHEAD_PER_VCPU`, and `maxmem * 8192`. All property inputs are validated as positive or non-negative Python `int`s (`qubesvm.py:101-120,779-825`) and sent as decimal ASCII over `/var/run/qubes/qmemman.sock` (`qmemman/client.py:39`). No guest-controlled values enter `request_mem`.
  - `QubesVM.get_pref_mem` (`qubesvm.py:2907-2925`): passes guest-writable XenStore value `/local/domain/<xid>/memory/meminfo` to `qubes.qmemman.algo.refresh_meminfo_for_domain` (`qmemman/algo.py:37-52`, `isdigit()` only, no length limit) and `qubes.qmemman.algo.pref_mem` (`qmemman/algo.py:56`, `dom.mem_used * 1.3`). Writing >=309 ASCII digits triggers Python `OverflowError: int too large to convert to float`. However, `get_pref_mem` has 0 non-test callers across the entire `r43` tree (marked unreachable; removed in `r44`), and the underlying `qmemman/algo.py` bug is already tracked in `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`.
  - `QubesVM.start_qrexec_daemon` (`qubesvm.py:2155-2211`): passes `self.get_default_user()` to C binary `qrexec-daemon` (`qubes-core-qrexec/daemon/qrexec-daemon.c:1750,661-679`), where `default_user` is used via `strlen()` and `libvchan_send()` (no fixed stack buffer overflow in `qrexec-daemon`; protocol injection is covered under (d)/(f)).
  - `QubesVM.start_qubesdb` (`qubesvm.py:2213-2230`): passes `str(self.xid)` and `self.name` (<=31 ASCII chars) to `qubesdb-daemon` (`db-daemon.c:889-943`, parsed with `atoi`).
  - `QubesVM.set_notes` (`qubesvm.py:2757-2769`): caller `api/admin.py:2162-2186` enforces a 256,000-byte limit before calling `libqubes-pure` `qubes_pure_code_point_safe_for_display(ord(c))` via ctypes.
- **Findings:** No new memory/integer vulnerability in reachable code of this chunk.

## b. Shared memory & double-fetch / TOCTOU
- **Checked:**
  - `QubesVM.start_time` (`qubesvm.py:2676-2692`): reads XenStore `/vm/<uuid>/start_time`, which is dom0-owned and not guest-writable.
  - `QubesVM.create_qdb_entries` (`qubesvm.py:2833-2844`): creates XenStore `/local/domain/<xid>/memory/meminfo` and sets XenStore permissions to `[{"dom": self.xid}]` (owner `self.xid` + dom0 only, `XS_PERM_NONE` for other domains), and writes `memory/hotplug-max` under dom0-owned `memory/`.
  - `QubesVM.get_pref_mem` (`qubesvm.py:2907-2925`): reads guest-writable `/local/domain/<xid>/memory/meminfo` once into a local variable (unreachable, 0 callers in `r43`).
  - `QubesVM.get_power_state` (`qubesvm.py:2475-2490`): invokes `libvirt_domain.state()[0]` up to five times sequentially; races against domain teardown are caught via `VIR_ERR_NO_DOMAIN` -> `"Halted"`.
  - `QubesVM.create_on_disk` (`qubesvm.py:2232-2259`), `remove_from_disk` (`2261-2285`), `clone_disk_files` (`2287-2326`): operate exclusively inside dom0-owned `/var/lib/qubes/` directories inaccessible to guests.
- **Findings:** Clean for shared-memory and cross-boundary TOCTOU defects.

## c. Path, filename & filesystem safety
- **Checked:**
  - `self.dir_path` (`qubesvm.py:1099-1103`): `os.path.join(qubes_base_dir, self.dir_path_prefix, self.name)`. `self.name` is strictly validated by `validate_name` (`qubes/vm/__init__.py:44-95`: `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, len <= 31, not `Domain-0`/`none`/`default`, cannot end with `-dm`). Prevents `..`, `/`, leading `.`, and `-dm` stubdom collisions.
  - `QubesVM.create_on_disk` (`2236-2259`), `QubesVM.remove_from_disk` (`2281-2285`, `shutil.rmtree` does not follow symlinks), `QubesVM.clone_disk_files` (`2308-2312`): operate only on validated `self.dir_path`.
  - `QubesVM.is_qrexec_running` (`2549-2559`): constructs `/var/run/qubes/qrexec.%s` with `self.name` or `self.name + "-dm"`; `validate_name` blocks `/` and `-dm` suffix collisions.
  - `QubesVM.kernelopts_common` (`2705-2718`): joins `self.storage.kernels_dir` with literal `"default-kernelopts-common.txt"`; `self.kernel` is validated by `_setter_kernel` (`qubesvm.py:69-81`, forbids `/`) and `validate_kernel` (`app.py:711-735`, requires installed kernel directory containing `vmlinuz`).
  - `QubesVM.notes_file` (`2738-2741`), `get_notes` (`2743-2755`), `set_notes` (`2757-2769`): join validated `self.dir_path` with literal `"notes.txt"`.
  - `QubesVM.relative_path` (`2775-2782`): unused (`unreachable`, 0 callers in `r43`, removed in `r44`).
- **Findings:** Clean for path traversal, symlink following, and filename safety.

## d. Protocol framing & escaping
- **Checked:**
  - **LEAD (`QubesVM.get_default_user`, `qubesvm.py:2347-2360`):** Returns `self.features.check_with_template(f"boot-mode.default-user.{self.bootmode}", None)` without validating against the username rules enforced on `default_user` (`_setter_default_user` at `123-135` and `on_property_pre_set_default_user` at `1257-1274`, which explicitly forbid `:`, spaces, leading `-`, and empty values). When a caller with `admin.vm.feature.Set` (which permits all printable ASCII `[\x20-\x7E]*` including `:`, `api/admin.py:1184`) sets `boot-mode.default-user.<mode>` to `"root:<cmd> #"` and activates `<mode>`, `start_qrexec_daemon` (`2178`) passes that string to `qrexec-daemon` as `default_user`. Any `DEFAULT:QUBESRPC ...` invocation is rewritten by `qrexec-daemon.c:661-679` into `"root:<cmd> #:QUBESRPC ..."`, which `libqrexec/exec.c:550,569` splits on the first `:` and dispatches to `qrexec-agent.c:316` (`execle(pw->pw_shell, ..., "-c", cmd, ...)`) as `root` shell execution. Recorded as **LEAD Q43-D-0084-01**.
  - `QubesVM._update_libvirt_domain` (`2884-2901`) -> `create_config_file()` (`vm/__init__.py:584-598`) -> `templates/libvirt/xen.xml`: Jinja2 environment uses `autoescape=True` (`app.py:1036`), and no template under `templates/libvirt/` uses `| safe`. `boot-mode.kernelopts.<mode>` from `qubes.FeaturesRequest` is further constrained to `[A-Za-z0-9\-.,_= ]` (`api/misc.py:61`). No XML injection.
  - `QubesVM.start_qrexec_daemon` (`2208`): `err.stderr.decode()` decodes dom0 `qrexec-daemon` startup errors (fixed ASCII messages + `strerror`, no guest-controlled bytes).
- **Findings:** 1 lead (`Q43-D-0084-01` on `QubesVM.get_default_user`).

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `QubesVM.start_daemon` (`2128-2153`): uses `asyncio.create_subprocess_exec` (no shell) and inserts `"--"` after `["runuser", "-u", qubes_group.gr_mem[0]]` (`2145`), preventing option injection into `runuser`.
  - `QubesVM.start_qrexec_daemon` (`2155-2211`): inserts `"--"` before positional `xid`, `name`, and `user` arguments (`2165, 2174`), preventing option injection into `qrexec-daemon`'s `getopt_long`.
  - `QubesVM.start_qubesdb` (`2213-2230`): invokes `qubesdb-daemon` via `start_daemon` with `str(self.xid)` and `self.name`; `db-daemon.c:899` only treats `--rw-socket-perms=` as an option.
  - **LEAD (`QubesVM.get_default_user`, `qubesvm.py:2347-2360` -> `run_service:1881,1902-1910` and `run:1950,1952-1958`):** Via `qubes.FeaturesRequest` (`90-default.policy:25`, `allow` for `@anyvm -> dom0`), a StandaloneVM or TemplateVM can set `boot-mode.default-user.<mode>` to a leading-`-` string (e.g. `"-h"`, `"-l..."`, allowed by `api/misc.py:61` and `ext/core_features.py:156-186`) and activate it via `boot-mode.active`. `get_default_user()` returns it unvalidated, and `run_service()`/`run()` pass `"{user}:QUBESRPC ..."` / `"{user}:{command}"` to `qrexec-client` **without `"--"`**, triggering GNU `getopt_long` option injection in dom0's `qrexec-client` (`qrexec-client.c:188`). Because the injected string is the last positional argument, `-l` does not execute local dom0 commands (stopped by `if (optind >= argc)` at `qrexec-client.c:258`), while `-h` prints usage and exits `0` without running the service. Documented as part of **LEAD Q43-D-0084-01**.
- **Findings:** Option injection into `qrexec-client` via unvalidated `get_default_user()` (`Q43-D-0084-01`).

## f. Policy, authorization & state machine
- **Checked:**
  - `QubesVM.get_default_user` (`2347-2360`): bypasses both `on_property_pre_set_default_user` (`1257-1274`) and `_setter_default_user` (`123-135`), and `boot-mode.default-user.*` is absent from `PROHIBITED_FEATURES` (`ext/admin.py:30-35`) and lacks a `domain-feature-pre-set` validator. Allows `admin.vm.feature.Set` callers (such as a GuiVM, limited management VM, or `backup-restore-mgmt`) to escalate feature-write access into arbitrary root shell execution on any `DEFAULT:QUBESRPC` call to that VM, bypassing `qubes.VMShell` deny policy (`Q43-D-0084-01`).
  - `QubesVM.create_on_disk` (`2232-2259`), `remove_from_disk` (`2261-2285`), `clone_disk_files` (`2287-2326`): Admin API callers (`api/admin.py:1308,1365-1382`) enforce permission events, halted-state checks, `installed_by_rpm`, and `dom0` exclusion.
  - `QubesVM.create_qdb_entries` (`2784-2846`): honors `anon-timezone` (guests can only enable `anon-timezone`, never drop it, `ext/core_features.py:209-212`); writes fresh 512-bit CSPRNG `/qubes-random-seed` (`os.urandom(64)` -> SHA-512).
  - `QubesVM.on_domain_is_fully_usable` (`2564-2575`) and `start_qrexec_daemon` (`2184-2191`): `qrexec` feature can only be advertised by a TemplateVM/StandaloneVM if not already present in `vm.features` (`core_features.py:224`), affecting only that VM's own startup wait and usability check.
  - `QubesVM.delay` (`2927-2940`): only invoked for delayed cleanup of preloaded disposables (`dispvm.py:884`, `dvmtemplate.py:752`).
- **Findings:** Policy/authorization escalation via `get_default_user()` (`Q43-D-0084-01`).

## g. Network & firewall
- **Checked:**
  - `QubesVM.create_qdb_entries` (`2806-2824`): writes `/qubes-netvm-*` keys when `self.provides_network` is set and delegates client keys to `update_qdb_netvm_entries()`.
  - `QubesVM.update_qdb_netvm_entries` (`2848-2881`): writes `/qubes-mac`, `/qubes-ip`, `/qubes-netmask`, `/qubes-gateway`, `/qubes-{primary,secondary}-dns`, and conditionally `/qubes-ip6` / `/qubes-gateway6` when `self.netvm is not None`; removes all 8 keys in the `else:` branch when `self.netvm is None`.
  - **Non-security functional bug noted:** When switching a running VM from an IPv6-enabled NetVM to an IPv6-disabled NetVM (or from 2 DNS servers to fewer), lines `2862-2867` omit `else: self.untrusted_qdb.rm(...)`, leaving stale `/qubes-ip6`, `/qubes-gateway6`, and `/qubes-secondary-dns` in QubesDB (and `qubes/vm/mix/net.py:643-644` returns early when `newvalue is None` without calling `update_qdb_netvm_entries()`). Inside the guest, `network/setup-ip:231-242` will apply stale IPv6/secondary-DNS entries on VIF add. However, this is not triggerable by an untrusted guest (only by dom0/Admin-API changing `netvm`), and downstream NetVM isolation is enforced independently by the NetVM's own firewall (`qubes-iptables` / `whonix-firewall`), so it is a functional/reliability bug rather than a cross-boundary security vulnerability.
- **Findings:** No cross-boundary network/firewall vulnerability in this chunk; 1 functional QubesDB stale-entry bug noted above.

## h. Error paths & resource exhaustion
- **Checked:**
  - `QubesVM.request_mem` (`2104-2124`): if `qmemman_client.request_mem()` raises `IOError` after `socket.connect()`, `qmemman_client.close()` is not explicitly called before re-raising (minor FD cleanup until GC, only on local dom0 qmemman socket failure).
  - `QubesVM.create_on_disk` (`2246-2256`): rolls back `storage.remove()` and `os.rmdir(self.dir_path)` on `storage.create()` exception.
  - `QubesVM.clone_disk_files` (`2312-2323`): does not remove `self.dir_path` if `storage.clone(src)` fails (dom0-only library method, non-security).
  - `QubesVM.libvirt_undefine` (`2333-2339`): `except libvirt.libvirtError` checks `VIR_ERR_NO_DOMAIN` without re-raising other libvirt errors (non-security, halted-VM teardown only).
  - `QubesVM.get_cputime` (`2642-2652`): has duplicate `if self.libvirt_domain is None:` and calls `self.libvirt_domain.isActive()` once outside the `try` block at line 2647 (minor race bug if domain disappears concurrently; refactored in `r44`).
  - `QubesVM.start_time` (`2689-2690`): checks `if start_time != "":` without checking `is not None` (fixed to `if not start_time:` in `r44`; dom0-owned XenStore path).
  - `QubesVM.set_notes` (`2757-2769`): caller `api/admin.py:2162` enforces a 256,000-byte payload cap, preventing unbounded disk/memory consumption.
  - `QubesVM.delay` (`2927-2940`): called via `asyncio.ensure_future(...)` with constant 2-second delay; exceptions inside `coros` are logged by asyncio and do not crash `qubesd`.
- **Findings:** No guest-triggerable resource exhaustion or security-impacting error path in this chunk.

## i. Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QSB-038` (qube name validation / qrexec policy bypass): `validate_name` (`qubes/vm/__init__.py:44-95`) protects `dir_path`, `is_qrexec_running`, `start_qrexec_daemon`, and `start_qubesdb`.
  - `QSB-066` (XML injection through libvirt domain configuration via `qubes.FeaturesRequest`): checked `_update_libvirt_domain` (`2884-2901`) and `templates/libvirt/xen.xml`; Jinja2 `autoescape=True` is active and no `| safe` filters exist.
  - `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation`: covers leftover `backup-restore-mgmt` tag and `net.fake-ip` validation; does NOT cover `boot-mode.default-user.*` / `QubesVM.get_default_user`.
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion`: covers the >=309-digit `qmemman/algo.py` `OverflowError` also reachable if unreachable `QubesVM.get_pref_mem` were called.
  - `QubesOS/qubes-core-admin#1018`: docstring fix for `get_power_state()`.
  - `QubesOS/qubes-core-admin#1019` / `qubes-issues#11400`: empty payload handling in `notes.Set`.
  - `ref/tracker/audit/phase1/core-admin.md:44`: covers `\x0b`/`\x0c` XML persistence DoS on `kernelopts`/`bootmode` properties; does NOT cover `boot-mode.default-user.*` or `QubesVM.get_default_user`.
- **Findings:** **LEAD Q43-D-0084-01** (`QubesVM.get_default_user`) is **NEW** (not in `history.tsv` or `ref/tracker/`) and affects both `r43` and `r44`.
