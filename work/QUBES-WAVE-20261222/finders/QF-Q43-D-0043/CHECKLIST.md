# Bug-Class Sweep Checklist: Q43-D-0043

Target chunk: `qubes-core-admin/qubes/config.py:1-113` (tree `r43`, class `R43D`, 1 entry `<module-top>` at lines 52-113).
Comparison tree: `r44` (`qubes-core-admin/qubes/config.py:1-129`).

## a. C memory & integer safety
- **Checked**: `qubes-core-admin/qubes/config.py:1-113` (pure Python module; no C code, ctypes, FFI, or binary structs). Audited all numeric constants for overflow, truncation, or boundary issues in downstream consumers:
  - `defaults["memory"] = 400`, `defaults["hvm_memory"] = 400` (`config.py:72-73`) -> `qubes/vm/qubesvm.py:786-792` (default MiB).
  - `defaults["private_img_size"] = 2 * 1024**3`, `defaults["root_img_size"] = 10 * 1024**3` (`config.py:81-82`) -> `qubes/storage/__init__.py:997-998`, `qubes/vm/{appvm,templatevm,standalonevm,dispvm}.py`.
  - `max_qid = 10000`, `max_dispid = 10000` (`config.py:96-97`) -> `qubes/vm/__init__.py:113` (`0 <= value <= max_qid`), `qubes/app.py:609,615-616`, and `qubes/vm/mix/net.py:110-122,238,242`. Both fit comfortably within 16-bit IPv4/IPv6 mapping (`vmid_to_ipv4("10.137", 10000) == 10.137.39.94`, IPv6 max `::a89:2710` / `::a8a:270f`) with no octet overflow or DispVM/AppVM collision (`a8a` vs `a89`).
  - `max_default_label = 8` (`config.py:101`) -> asserted equal to `max(self.labels.keys())` in `qubes/app.py:1351` and checked in `qubes/api/admin.py:935,953`.
  - `suspend_timeout = 60` (`config.py:109`) -> positive integer timeout in `qubes/vm/qubesvm.py:1746-1815` and `qubes/api/internal.py:322,420`.
- **Result**: Clean.

## b. Shared memory & double-fetch
- **Checked**: `qubes-core-admin/qubes/config.py:1-113` and consumer `qmemman_avail_mem_file = "/var/run/qubes/qmemman-avail-mem"` (`config.py:113`).
  - No vchan, Xen grant rings, X11 SHM, QubesDB, or XenStore reads/writes occur in `config.py`.
  - `qmemman_avail_mem_file` is written atomically inside dom0 by `qmemmand` (`qubes/qmemman/systemstate.py:554-559`: write `.tmp`, `chmod 0o644`, `os.replace`) and read in dom0 by `DVMTemplateMixin` (`qubes/vm/mix/dvmtemplate.py:530-539`). Guests have no access to `/var/run/qubes/`.
- **Result**: Clean.

## c. Path, filename & filesystem safety
- **Checked**: Every path constant in `qubes-core-admin/qubes/config.py:52-68,85-92,104,113`:
  - `qubes_base_dir = "/var/lib/qubes"` (`config.py:52`) and relative subdirs `appvms`, `vm-templates`, `qubes.xml`, `vm-kernels` (`config.py:60-63`), plus `pool_configs` (`config.py:85-92`): all root-owned dom0 paths, no `/tmp` or guest-writable paths.
  - `system_path` executables (`config.py:55-58`): all absolute root-owned binary paths (`/usr/sbin/qrexec-daemon`, `/usr/bin/qrexec-client`, `/usr/lib/qubes/qubes-rpc-multiplexer`, `/usr/sbin/qubesdb-daemon`).
  - `system_path["qubes_icon_dir"] = "/usr/share/icons/hicolor/128x128/devices"` (`config.py:66`, removed in `r44`): only referenced by deprecated `Label.icon_path` and `Label.icon_path_dispvm` (`qubes/__init__.py:113-136`), which have zero callers across the entire `r43` tree.
  - `system_path["dom0_services_dir"] = "/var/run/qubes-service"` (`config.py:67`): only accessed by `ServicesExtension.add_dom0_service` / `remove_dom0_service` (`qubes/ext/services.py:36-66`) when `vm.name == "dom0"` (`qubes/ext/services.py:175,200`), and `on_domain_feature_pre_set` (`qubes/ext/services.py:126-134`) rejects `/`, `.`, `..`, and empty names.
  - `backup_profile_dir = "/etc/qubes/backup"` (`config.py:104`): dom0-only path; `qubes/api/admin.py:1977-1985,2016-2018,2034-2042` enforces `self.dest.name == "dom0"` and `"/" not in self.arg` before joining `self.arg + ".conf"`.
  - `qmemman_avail_mem_file = "/var/run/qubes/qmemman-avail-mem"` (`config.py:113`): dom0-only runtime file under `/var/run/qubes/`.
  - **Non-security caller observation (outside this chunk)**: `qubes/backup.py:300` (same in `r44` at `qubes/backup.py:293`) references `qubes.config.system_path["qubes_base_dir"]` when `FileToBackup(..., subdir=None)` is called, which would raise `KeyError` because `qubes_base_dir` is a module-level attribute rather than a `system_path` key. All callers across `r43` (`qubes/backup.py:421,431,437,441,448,474,943`) pass a non-`None` `subdir`, so the branch is unreachable and dom0-only.
- **Result**: Clean.

## d. Protocol framing & escaping
- **Checked**: `qubes-core-admin/qubes/config.py:1-113`, specifically string constants interpolated into XML or command lines:
  - `defaults["kernelopts"] = "swiotlb=2048"` (`config.py:74`), `defaults["kernelopts_pcidevs"] = ""` (`config.py:75`), `defaults["kernelopts_common"]` (`config.py:76-80`): constant ASCII tokens interpolated into `templates/libvirt/xen.xml:67,69,71` via `QubesVM.kernelopts_common` (`qubes/vm/qubesvm.py:2695-2732`). Trailing space on line 79 separates `kernelopts_common` from `kernelopts` and is preserved even when `no_nomodeset` strips `"nomodeset"` via `" ".join(...)` (`qubesvm.py:2728-2730`).
  - `defaults["libvirt_uri"] = "xen:///"` (`config.py:71`): static URI passed to `VirConnectWrapper` (`qubes/app.py:211`).
  - `qubes_ipv6_prefix = "fd09:24ef:4179:0000"` (`config.py:107`): valid static 64-bit ULA prefix formatted into `ipaddress.IPv6Address` (`qubes/vm/mix/net.py:238,242`).
- **Result**: Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked**: `qubes-core-admin/qubes/config.py:1-113` and all exec/cmdline consumers:
  - No `subprocess`, `os.system`, `eval`, `exec`, or environment variable lookups occur in `config.py`.
  - All executable paths in `system_path` (`config.py:55-58`) are absolute paths invoked via `asyncio.create_subprocess_exec` / `start_daemon` without a shell (`qubes/vm/qubesvm.py:1903,1953,2195,2225`, `qubes/vm/adminvm.py:346`).
  - `defaults["kernelopts_common"]` (`config.py:76-80`) includes `"xen_privcmd.unrestricted "` as a fallback when `default-kernelopts-common.txt` is absent (`qubes/vm/qubesvm.py:2712-2718`). Verified against upstream commit `c83e74bb` and `/srv/lanes/qubeswave/ref/tracker/docs/qubes-issue-9717-dev-xen-permissions-research.md`: this is a deliberate Qubes compatibility setting so `libvchan-xen` continues to work after XSA-482; it only affects intra-VM `/dev/xen/privcmd` access (`qubes` group -> guest hypercalls, tracked in Qubes #9717) and does not cross a guest -> dom0/hypervisor boundary (a compromised guest already controls its own kernel and hypercall interface).
- **Result**: Clean.

## f. Policy, authorization & state machine
- **Checked**: `qubes-core-admin/qubes/config.py:1-113`:
  - Checked whether shared mutable dicts (`system_path` at lines 54-68, `defaults` and nested `pool_configs` at lines 70-93) are mutated anywhere at runtime across `r43`: grep confirms zero runtime assignments outside unit tests; `qubes/app.py:1353` explicitly calls `copy.deepcopy(qubes.config.defaults["pool_configs"])` before modifying entries.
  - `max_default_label = 8` (`config.py:101`) prevents removal of built-in labels via `admin.label.Remove` (`qubes/api/admin.py:953`).
  - No qrexec policy evaluation, feature/tag filtering, or DispVM/preloaded-DispVM state transitions live in `config.py`.
- **Result**: Clean.

## g. Network & firewall
- **Checked**: `qubes-core-admin/qubes/config.py:96-97,107` and network consumers (`qubes/vm/mix/net.py:110-122,216-243`):
  - `qubes_ipv6_prefix = "fd09:24ef:4179:0000"` (`config.py:107`) is an RFC 4193 ULA prefix with separate interface-ID namespaces for regular qubes (`::a89:<qid>`) and disposables (`::a8a:<dispid>`).
  - `max_qid = 10000` and `max_dispid = 10000` (`config.py:96-97`) keep all generated IPv4 (`10.137.0.0/16`, `10.138.0.0/16`) and IPv6 addresses in-range and disjoint.
  - Note (non-security, outside this chunk): `qubes/app.py:616` draws `dispid` via `randrange(qubes.config.max_dispid)`, allowing `0` (1-in-10,000 chance), which `vmid_to_ipv4` maps to `10.138.0.0`; this does not create a spoofing or firewall bypass and is not a defect in `config.py`.
  - No firewall or nftables rules are defined in `config.py`.
- **Result**: Clean.

## h. Error paths & resource exhaustion
- **Checked**: `qubes-core-admin/qubes/config.py:1-113`:
  - `suspend_timeout = 60` (`config.py:109`) bounds `qubes.SuspendPre`, `qubes.SuspendPost`, `qubes.SuspendPreAll`, and `qubes.SuspendPostAll` waits (`qubes/vm/qubesvm.py:1746-1815`, `qubes/api/internal.py:322,420`) so a hanging guest cannot wedge dom0 suspend/resume indefinitely.
  - `max_qid = 10000` and `max_dispid = 10000` (`config.py:96-97`) bound QID and DispID space; DispVM creation is gated by dom0/qrexec policy and memory limits before `max_dispid` can be exhausted.
  - No file descriptors, locks, grants, or dynamic allocations beyond small static dicts exist in `config.py`.
- **Result**: Clean.

## i. Historical QSB, delta & duplicate check
- **Checked**:
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `config.py`, `qube_log_files`, `no-logs-cleanup`, `remove_logs`, `xen_privcmd`, `qubes_base_dir`, `qubes_icon_dir`, `backup_profile_dir`, `dom0_services_dir`, `qmemman_avail_mem_file`, `qubes_ipv6_prefix`, `max_qid`, `max_dispid`, `suspend_timeout`.
  - No historical QSB targets `qubes/config.py`. `xen_privcmd.unrestricted` relates to XSA-482 (`QubesOS/qubes-linux-utils#138`, commit `c83e74bb`) and intra-VM Qubes issue `#9717` (documented in `tracker/docs/qubes-issue-9717-dev-xen-permissions-research.md`).
  - Checked `r43` vs `r44` diff of `qubes-core-admin/qubes/config.py`:
    1. `r43` retains obsolete `system_path["qubes_icon_dir"]` (`config.py:64-66`), removed in `r44` (unused by any caller in `r43`).
    2. `r44` adds `qube_log_files` (`r44/qubes/config.py:112-129`) for `QubesVM.remove_logs()` (`r44/qubes/vm/qubesvm.py:2719-2762`), a non-security maintenance feature cleaning up dom0 logs on VM deletion unless `no-logs-cleanup` is set. Its absence in `r43` is not a cross-boundary security vulnerability in `config.py`.
  - Cross-repo index check via `qubesidx.py similar` and `qubesidx.py query` on `r43` confirmed all related functions (`Qubes.load_initial_values`, `Qubes.__init__`, `Pool.config`, `QubesVM.dir_path`, `QubesVM.kernelopts_common`, `_default_kernelopts`, `QubesVM.bootmode_kernelopts`, `QubesVM.kernel_path`) consume these constants safely.
- **Result**: Clean.
