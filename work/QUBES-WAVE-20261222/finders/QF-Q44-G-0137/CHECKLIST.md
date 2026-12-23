# Bug-Class Security Audit Checklist — Chunk Q44-G-0137

Target: `qubes-core-admin/qubes/vm/qubesvm.py:2108-2844` (tree `r44`, class `G`, 737 lines, 26 functions).

## a. C memory & integer safety
- **Scope:** Chunk is Python (`qubes/vm/qubesvm.py`), so there is no direct C pointer/buffer arithmetic in the chunk itself.
- **Boundary C callees checked:**
  - `qubes-core-qrexec/daemon/qrexec-client.c:161-433` (invoked by `run_service` `:2317` and `run` `:2367`): checked `getopt_long`, `parse_int`, `parse_connect`, `xstrdup`, and `handshake_and_go` for length/signedness issues reachable from Python arguments. `connection_timeout` is passed as `str(connection_timeout)` (dom0-controlled int); `user` from `get_default_user()` reaches `argv[optind]` without `--` (see class e / `LEAD Q44-G-0137-03`).
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:662-678,1743` (invoked by `start_qrexec_daemon` `:2626`): checked `DEFAULT:` replacement arithmetic (`hdr->len -= default_user_keyword_len_without_colon; hdr->len += strlen(default_user);`). `default_user` length from QubesDB `/features-request/` is bounded to a few KiB while `MAX_QREXEC_CMD_LEN` is 1 MiB and `hdr->len` is `uint32_t`; no 32-bit integer overflow occurs.
  - `qubes-core-qubesdb/daemon/db-daemon.c:874-943` (invoked by `start_qubesdb` `:2656`): receives `str(self.xid)` and `self.name` (validated VM name, max 31 chars); no integer/buffer safety defect.
  - `get_boot_mem` (`qubesvm.py:2503-2535`): Python arbitrary-precision integers; all inputs (`memory`, `maxmem`, `vcpus`, `stubdom_mem`) validated by `_setter_positive_int` (`:109`) or `_setter_non_negative_int` (`:121`).
- **Result:** Clean for C memory/integer overflows in this chunk's callees.

## b. Shared memory & double-fetch (TOCTOU)
- **Checked:**
  - `QubesVM.is_qrexec_running` (`qubesvm.py:3108`, called by `run_service` `:2308`): checks `os.path.exists("/var/run/qubes/qrexec.%s" % name)` before `qrexec-client` connects. If a guest disconnects `qrexec-agent` right after the check, `qrexec-client` fails cleanly with `QREXEC_EXIT_PROBLEM` (126), whereas disconnecting before the check raises `QubesVMError` (which `suspend()`/`:2152` and `resume()`/`:2210` fail to catch — see class f / `LEAD Q44-G-0137-02`).
  - `start_qrexec_daemon` (`qubesvm.py:2596-2601`): reads `self.stubdom_uuid` (`:1112`, validated against `_vm_uuid_re` and cached in `self._stubdom_uuid`) and `self.stubdom_xid` (`:1129`, validated with `.isdigit()` and cached in `self._stubdom_xid`) from XenStore (`/local/domain/{xid}/image/device-model-domid` and `/local/domain/{stubdom_xid}/vm`), both dom0-written nodes.
  - `get_default_user` (`qubesvm.py:2824-2837`): reads `boot-mode.default-user.{self.bootmode}` from `self.features` (populated from guest QubesDB `/features-request/` via `qubes/api/misc.py:52-75` and `qubes/ext/core_features.py:155-206`). Missing validation is a data-validation defect (`LEAD Q44-G-0137-03`), not a double-fetch.
  - `kill` (`:2119-2139`), `suspend` (`:2149-2185`), `pause` (`:2191-2197`), `resume` (`:2207-2234`), `unpause` (`:2239-2247`): libvirt power-state transitions are synchronized via `change_libvirt_state`; however `suspend()`/`:2172` awaits `PMSUSPENDED` with `timeout=None` and `_domain_stopped_coro` (`:1935-1985`) never resolves non-`STOPPED` waiters (`LEAD Q44-G-0137-04`).
- **Result:** No shared-memory double-fetch bug; lifecycle event synchronization gap tracked in `LEAD Q44-G-0137-04`.

## c. Path, filename & filesystem safety
- **Checked:**
  - `kernel_path` (`qubesvm.py:2431-2449`) and `initramfs_path` (`qubesvm.py:2451-2458`): `self.kernel` is validated by `_setter_kernel` (`:67`, rejects `/`) and `on_property_pre_set_kernel` (`:1399`) -> `qubes.app.validate_kernel` (`qubes/app.py:988-1012`, requires `/var/lib/qubes/vm-kernels/<kernel>/vmlinuz` to exist). Even `kernel=".."` or `"."` fails `validate_kernel` because no `vmlinuz` exists in `/var/lib/qubes` or `/var/lib/qubes/vm-kernels`, and `kernel` is dom0-controlled.
  - `use_memory_hotplug` (`qubesvm.py:2491-2494`): `pathlib.Path(self.storage.kernels_dir) / "memory-hotplug-supported"` is only evaluated when `not self.is_kernel_from_vm()` (so `self.kernel` is non-empty and validated under `/var/lib/qubes/vm-kernels`).
  - `create_on_disk` (`qubesvm.py:2664-2691`), `remove_from_disk` (`:2693-2720`), `clone_disk_files` (`:2764-2803`): all use `self.dir_path` (`:1216`, `os.path.join(qubes_base_dir, dir_path_prefix, self.name)`), where `self.name` is strictly restricted by `qubes/vm/__init__.py:44` (`\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, length <= 31, no `/`, no leading `.` or `-`). `clone_disk_files` asserts `not os.path.exists(self.dir_path)` (`:2782`).
  - `remove_logs` (`qubesvm.py:2722-2762`): scans only fixed dom0-owned directories in `qubes.config.qube_log_files` (`qubes/config.py:117-129`); uses `re.escape(pattern.format(name))` anchored with `\A...\Z`; explicitly excludes `libxl-driver.log` (and even if `self.name == "libxl-driver"`, `libxl-driver-dm.log` keeps `files` non-empty, preventing an empty alternation); skips symlinks and non-regular files via `entry.is_file(follow_symlinks=False)` (`:2754`) before `os.unlink(entry.path)`.
- **Result:** Clean.

## d. Protocol framing & escaping
- **Checked:**
  - `run_service` (`qubesvm.py:2323`): formats `"{}:QUBESRPC {} {}".format(user, service, source)`. `source` is `"dom0"` or a validated domain name; `service` is supplied by dom0 callers; `user` defaults to `self.get_default_user()`, which can return unvalidated `boot-mode.default-user.<mode>` containing spaces, commas, `=`, leading `-`, or empty string (via `qubes.FeaturesRequest`, `qubes/api/misc.py:67`), or even `:` and arbitrary printable ASCII (via delegated `admin.vm.feature.Set`, `qubes/api/admin.py:1552`). See `LEAD Q44-G-0137-03`.
  - `run` (`qubesvm.py:2371`): formats `"{}:{}".format(user, command)` with the same unvalidated `get_default_user()` source (`LEAD Q44-G-0137-03`).
  - `suspend` (`qubesvm.py:2161`) and `resume` (`qubesvm.py:2224`): pass `e.stderr` through `qubes.utils.sanitize_stderr_for_log()` (`qubes/utils.py:377`, caps to 4096 bytes and printable ASCII without newlines/control chars) before logging. However, truncation occurs only *after* `run_service_for_stdio` has already buffered unbounded stderr in memory (`LEAD Q44-G-0137-01`).
  - `start_qrexec_daemon` (`qubesvm.py:2639`): `err.stderr.decode()` decodes stderr from `qrexec-daemon`'s parent process (`qrexec-daemon.c:315-380`), which redirects child stderr to `/var/log/qubes/qrexec.<name>.log` before touching guest vchan and only emits fixed dom0 ASCII strings on the parent's stderr.
- **Result:** Framing/validation gap in `get_default_user` -> `run_service`/`run` (`LEAD Q44-G-0137-03`).

## e. Command & option injection (Shell/C/Python)
- **Checked:**
  - `run_service` (`qubesvm.py:2317-2325`) and `run` (`qubesvm.py:2367-2373`): use `asyncio.create_subprocess_exec` (no shell), **but omit `"--"`** before the final `"{}:QUBESRPC {} {}"` / `"{}:{}"` argument passed to `/usr/bin/qrexec-client`. Because `get_default_user()` (`:2824-2837`) returns unvalidated `boot-mode.default-user.<mode>` (which may start with `-` when set by an untrusted StandaloneVM/TemplateVM via `qubes.FeaturesRequest`), `qrexec-client`'s `getopt_long` parses it as CLI options (`-h` / unknown `-x` print usage to stdout and exit 0; `-l`/`-d`/`-p`/`-w`/`-c` exit 1). See `LEAD Q44-G-0137-03`.
  - `start_daemon` (`qubesvm.py:2574-2580`): uses `asyncio.create_subprocess_exec` (no shell) and explicitly inserts `"--"` after `["runuser", "-u", qubes_group.gr_mem[0]]`.
  - `start_qrexec_daemon` (`qubesvm.py:2595-2611`): explicitly passes `"--"` before positional `xid`, `name`, and `self.get_default_user()`, preventing option injection into `qrexec-daemon`.
  - `start_qubesdb` (`qubesvm.py:2656-2660`): passes `str(self.xid)` and `self.name` (cannot start with `-` due to `validate_name`), so it cannot inject `--rw-socket-perms=` into `qubesdb-daemon`.
- **Result:** Option injection into dom0 `qrexec-client` in `run_service` and `run` via `get_default_user` (`LEAD Q44-G-0137-03`).

## f. Policy, authorization & state machine
- **Checked:**
  - Admin API callers (`qubes/api/admin.py:1299,1311,1323,1335,1347,1738,1816`) all invoke `self.fire_event_for_permission()` before calling `pause`, `unpause`, `suspend`, `resume`, `kill`, `create_on_disk`, `remove_from_disk`.
  - `suspend` (`qubesvm.py:2152-2170`) and `resume` (`qubesvm.py:2210-2232`): gate `qubes.SuspendPre`/`qubes.SuspendPost` on `self.features.check_with_template("qrexec", False)` without checking `self.is_qrexec_running()` and only catch `(subprocess.CalledProcessError, asyncio.TimeoutError)`. If an untrusted guest stops `qrexec-agent` (causing `qrexec-daemon` to unlink `/var/run/qubes/qrexec.<name>` in `qrexec-daemon.c:1596`), `run_service` raises uncaught `QubesVMError`, aborting `suspend()` before `pMSuspendForDuration()`/`pause()` and skipping `domain-resumed` in `resume()` (`LEAD Q44-G-0137-02`).
  - `suspend` (`qubesvm.py:2172-2177`): awaits `change_libvirt_state(event="PMSUSPENDED")` with `timeout=None`, while `_domain_stopped_coro` (`:1935-1985`) only resolves `"STOPPED"` (`LEAD Q44-G-0137-04`).
  - `is_memory_balancing_possible` (`:2397-2429`) and `use_memory_hotplug` (`:2471-2501`): guest-advertised `qrexec`, `supported-service.*`, and `supported-feature.memory-hotplug` are restricted to non-template-based VMs and boolean values, and cannot exceed dom0 `memory`/`maxmem` limits.
  - `get_default_user` (`:2824-2837`): bypasses `on_property_pre_set_default_user` (`:1381-1396`), and `boot-mode.default-user.*` is not in `PROHIBITED_FEATURES` (`qubes/ext/admin.py:30-35`) (`LEAD Q44-G-0137-03`).
  - `unpause` (`:2243`): sets `self.skip_unpause_event = True` before `libvirt_domain.resume()`; if `resume()` raises, the flag stays set (dom0-only edge case on a paused VM, not guest-triggerable).
  - `kill` (`:2109-2140`), `pause` (`:2188-2198`), `get_power_state` (`:2839-2844`), `libvirt_undefine` (`:2805-2816`): state transitions verified clean.
- **Result:** State-machine defects in `suspend`/`resume` (`LEAD Q44-G-0137-02`, `LEAD Q44-G-0137-04`) and feature validation bypass in `get_default_user` (`LEAD Q44-G-0137-03`).

## g. Network & firewall
- **Scope:** Chunk contains no network/firewall rule generation.
- **Cross-component seams checked:** `qubes/vm/mix/net.py:391` calls `self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root")` (10s timeout) against a NetVM/ProxyVM, inheriting the unbounded stdout/stderr buffering and timeout subprocess leak in `QubesVM.run_service_for_stdio` (`LEAD Q44-G-0137-01`). `domain-unpaused` fired by `unpause` (`:2246`) invokes `on_domain_unpaused_net` (`mix/net.py:397`) to apply deferred NetVM changes cleanly.
- **Result:** No direct firewall bug in chunk; NetVM caller reaches `LEAD Q44-G-0137-01`.

## h. Error paths & resource exhaustion
- **Checked:**
  - `run_service_for_stdio` (`qubesvm.py:2327-2356`) and `run_for_stdio` (`qubesvm.py:2375-2395`):
    1. Unbounded `await p.communicate(input=input)` with default `stdout=PIPE, stderr=PIPE` allows any untrusted guest to stream unbounded data over Xen vchan into dom0 `qubesd`'s heap until dom0 OOM kills `qubesd` (`LEAD Q44-G-0137-01`). Many callers (`qubes.USBAttach`, `qubes.USBDetach`, `qubes.ResizeDisk`, `qubes.DetachPciDevice`, `qubes.AudioInputEnable/Disable`, `qubes.BackupPassphrase`, `qubes.UpdateAppMenusFor/RemoveAppMenusFor`) have no timeout at all, and even timed callers (`qubes.SuspendPre`/`SuspendPost` 60s, preload 60s, uplink 10s) give ample time to push gigabytes over vchan.
    2. Neither method catches `BaseException`/`asyncio.CancelledError` to terminate/kill and reap `p`, so every `asyncio.wait_for(..., timeout)` expiry leaves a live orphan `qrexec-client` process holding pipes and a vchan data port slot in `qrexec-daemon` (`LEAD Q44-G-0137-01`).
  - `suspend` (`qubesvm.py:2152-2185`) and `resume` (`qubesvm.py:2210-2232`): missing `QubesVMError` catch (`LEAD Q44-G-0137-02`) and unbounded `change_libvirt_state(event="PMSUSPENDED")` (`LEAD Q44-G-0137-04`).
  - `request_mem` (`qubesvm.py:2537-2558`): closes `qmemman_client` when `not got_memory`; on `IOError` during `_send`, socket relies on GC (dom0-only socket, not guest-triggerable).
  - `create_on_disk` (`qubesvm.py:2664-2691`): cleans up volumes and `self.dir_path` on exception.
  - `remove_from_disk` (`qubesvm.py:2693-2720`): uses `try ... finally` so `shutil.rmtree(self.dir_path)` runs even if `storage.remove()` raises.
- **Result:** Critical dom0 OOM DoS and subprocess/FD leak in `run_service_for_stdio` and `run_for_stdio` (`LEAD Q44-G-0137-01`), plus error-path bugs in `suspend`/`resume` (`LEAD Q44-G-0137-02`, `LEAD Q44-G-0137-04`).

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` (635 entries) and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-038** (`qrexec-daemon.c`, `qubespolicy`): qube name handling in qrexec policy — distinct from `boot-mode.default-user` / `qrexec-client` missing `--`.
  - **QSB-066** (`qubes.FeaturesRequest` XML injection): fixed character filtering in `qubes/api/misc.py:67` (`safe_set = ascii_letters + digits + "-.,_= "`), which still permits leading `-`, spaces, `,`, `=`, and empty string; boot-mode `default-user` feature was added later without username validation (`LEAD Q44-G-0137-03`).
  - **ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion** and **ADV:60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap**: covered `qubesdb-daemon`, `qmemman`, `xenstored`, and `xenconsoled` — NOT `qubesd` `run_service_for_stdio` / `run_for_stdio` unbounded `p.communicate()` (`LEAD Q44-G-0137-01`).
  - **Rudd-O/ansible-qubes#22**: unbounded stdout/stderr read in third-party `ansible-qubes`, unrelated to `qubes-core-admin`.
  - **tracker/verification/adversarial-review/03-gpt62-astra-cross-component-invariants.md (B4/B5/B6)** and **04-cross-software-interactions.md (#12)**: documented `52qubes-pause-vms` masking `qubesd-query` exit codes and `internal.SuspendPre` unawaited preload cleanup, NOT `QubesVM.suspend()`/`resume()` uncaught `QubesVMError` on disconnected `qrexec-agent` (`LEAD Q44-G-0137-02`) or `change_libvirt_state(event="PMSUSPENDED")` unbounded wait (`LEAD Q44-G-0137-04`).
  - **tracker/patches/verified/post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch**: addressed cancelled lifecycle waiters in `start()`, NOT `PMSUSPENDED` in `suspend()` (`LEAD Q44-G-0137-04`).
  - **QubesOS/qubes-core-admin#1018**: docstring-only PR for `get_power_state()`.
- **Result:** All four leads (`Q44-G-0137-01` through `Q44-G-0137-04`) are new, unreported defects in `r44` (with `01`, `02`, and `03` also present in `r43`).
