# Whole-Chunk Bug-Class Sweep: Q44-G-0132

- **Chunk:** `Q44-G-0132` (`r44`, class `G`, 880 lines, 24 functions)
- **File:** `qubes-core-admin/qubes/vm/dispvm.py:1-880`
- **Comparison tree:** `r43/qubes-core-admin/qubes/vm/dispvm.py`

## a. C Memory & Integer Safety
- **Scope checked:** Entire chunk (`dispvm.py:1-880`) is pure Python running in dom0 `qubesd`; no C code, ctypes, FFI, or manual buffer/length arithmetic is present.
- **Integer conversions checked:**
  - `setter_allowed_reboots` (`dispvm.py:66-75`) delegates to `qubes.vm.qubesvm.setter_allowed_reboots` (`qubesvm.py:101-107`), which converts via `int(value)` and enforces `value >= -1`, then rejects `newvalue != 0` when `auto_cleanup=True`.
  - `get_preload_max` (`dispvm.py:98-106`) calls `int(value)` on `preload-dispvm-max`; admin API (`api/admin.py:1545-1555`) enforces printable ASCII and `dvmtemplate.py:242-246` / `adminvm.py:486-508` enforce `value.isdigit()`.
  - `DispVM._set_ephemeral_storage_config` (`dispvm.py:475`) and `DispVM._update_ephemeral_storage` (`dispvm.py:521,538`) use integer volume sizes from dom0 `Volume.size`.
  - `DispVM.on_domain_pre_paused` (`dispvm.py:791`) passes `{self.xid: 0}` (dom0-managed Xen domain ID) to `QMemmanClient.set_mem`.
- **Result:** No C memory or integer safety defects.

## b. Shared Memory & Double-Fetch
- **Scope checked:** Cross-domain reads/writes and XenStore/QubesDB interactions across `dispvm.py:1-880`.
- **Checked sites:**
  - `DispVM.on_domain_pre_paused` (`dispvm.py:786-826`) triggers `qmemmand` `do_balloon_dom({self.xid: 0})` (`qmemman/systemstate.py:339-451`), which consumes XenStore `/local/domain/<xid>/memory/meminfo` (guest-writable). Checked `systemstate.py:33-49,400-450`: `pref_mem` enforces `MIN_PREFMEM > 0`, and `do_balloon_dom` aborts after `CHECK_PERIOD_S = 3` seconds if balloon transfer speed is below `CHECK_MB_S = 100` MiB/s. No double-fetch or unguarded divide-by-zero in `dispvm.py`.
  - `DispVM.is_preload` (`dispvm.py:587-598`), `DispVM.preload_requested` (`dispvm.py:558-585`), `DispVM.on_domain_started_dispvm` (`dispvm.py:696-769`), and `DispVM.on_domain_unpaused` (`dispvm.py:846-858`) operate synchronously inside `qubesd`'s single-threaded asyncio event loop on dom0-only state; `preload-dispvm`, `preload-dispvm-completed`, `preload-dispvm-in-progress`, and `deferred-netvm-original` are in `PROHIBITED_FEATURES` (`ext/admin.py:30-35`).
- **Result:** No shared-memory or TOCTOU double-fetch defects in this chunk.

## c. Path, Filename & Filesystem Safety
- **Scope checked:** All filesystem, volume, and path operations in `dispvm.py:1-880`.
- **Checked sites:**
  - `DispVM.__init__` (`dispvm.py:376-380`) constructs default names `"disp" + str(kwargs["dispid"])` from `app.domains.get_new_unused_dispid()`; explicit names via `admin.vm.Create.DispVM` are validated by `qubes.vm.validate_name` (`api/admin.py:1641`).
  - `DispVM._set_ephemeral_storage_config` (`dispvm.py:469-477`), `DispVM._update_ephemeral_storage` (`dispvm.py:523-539`), and `DispVM._remove_ephemeral_storage` (`dispvm.py:552-556`) use hardcoded volume names (`"root"`, `"private"`, `"volatile"`, `"private-changes"`).
  - **Defect found (`dispvm.py:441`):** `self.firewall.clone(template.firewall)` populates rules only in memory and never persists `firewall.xml` under `self.dir_path`, causing named disposables to revert to allow-all `load_defaults()` on `qubesd` restart (`LEAD Q44-G-0132-01`).
- **Result:** No path traversal or symlink issues; missing `firewall.xml` persistence recorded as `LEAD Q44-G-0132-01`.

## d. Protocol Framing & Escaping
- **Scope checked:** String formatting, logging, qrexec service invocations, and XML serialization in `dispvm.py:1-880`.
- **Checked sites:**
  - `DispVM.wait_operational_preload` (`dispvm.py:688-694`) passes guest `e.stdout` through `qubes.utils.sanitize_stderr_for_log()` (`utils.py:377-388`), which caps output to 4096 bytes and replaces non-printable/control characters with `_`, preventing log/newline/ANSI injection into dom0 logs and notifications.
  - `DispVM.on_domain_started_dispvm` (`dispvm.py:709-717`) uses hardcoded service literals (`"qubes.WaitForRunningSystem"`, `"qubes.WaitForSession"`).
  - `DispVM.on_domain_pre_paused` (`dispvm.py:791`) passes integer `self.xid` and literal `0` to `QMemmanClient.set_mem`; `QMemmanClient.set_mem` formats `"{}:{}".format(key, value)` (no guest-controlled framing input).
- **Result:** No protocol framing or log-escaping injection defects.

## e. Command & Option Injection (Shell/C/Python)
- **Scope checked:** Subprocess invocations and environment handling across `dispvm.py:1-880`.
- **Checked sites:**
  - `subprocess` is imported (`dispvm.py:25`) solely for `subprocess.STDOUT` (`dispvm.py:666`) and `subprocess.CalledProcessError` (`dispvm.py:688`).
  - `DispVM.wait_operational_preload` (`dispvm.py:664`) calls `self.run_service_for_stdio(service, stderr=subprocess.STDOUT)` where `service` is exclusively one of two hardcoded strings from `on_domain_started_dispvm` (`dispvm.py:709,717`), executed via `asyncio.create_subprocess_exec` (`qubesvm.py:2316-2325`) with no shell interpolation.
- **Result:** No command, argument, or option injection defects.

## f. Policy, Authorization & State Machine
- **Scope checked:** Property inheritance, tag inheritance, firewall inheritance, deferred template state, ephemeral-storage state, and preload lifecycle state transitions across `dispvm.py:34-880`.
- **Checked sites & defects found:**
  1. `DispVM.__init__` (`dispvm.py:441`): Cloned firewall rules are never written to `firewall.xml`; named disposables silently fall back to `action=accept` after `qubesd` restart (`LEAD Q44-G-0132-01`).
  2. `DispVM.__init__` (`dispvm.py:420,436-438,451`): `super().__init__()` fires `domain-init` which adds `guivm-<default_guivm>` and `audiovm-<default_audiovm>` tags; `clone_properties()` uses `_property_init` (no `property-set` event to prune default tags); `self.tags.update(template.tags)` then appends template tags without removing default tags, exposing disposables to unauthorized GuiVM/AudioVM policy rules (`LEAD Q44-G-0132-02`).
  3. `DispVM.__init__` (`dispvm.py:424-438`) + `setter_allowed_reboots` (`dispvm.py:66-75`): `allowed_reboots` (`clone=True`) is cloned via `_property_init` onto `auto_cleanup=True` disposables, bypassing `setter_allowed_reboots`, writing invalid XML (`auto_cleanup=True` + `allowed_reboots!=0`) that crashes `qubesd` on reload and corrupts guest-reboot cleanup (`LEAD Q44-G-0132-03`).
  4. `DispVM.__init__` (`dispvm.py:424-438`) + `_setter_template` (`dispvm.py:86-94`): `active_template` (`clone=True`) is cloned from a running disposable template with a deferred template change via `_property_init`, setting `dispvm.active_template` to a `TemplateVM` (`template_for_dispvms=False`), breaking `start()`/`_preload_cleanup()` and leaving un-loadable XML that crashes `qubesd` on reload (`LEAD Q44-G-0132-04`).
  5. `DispVM.is_preload_outdated` (`dispvm.py:600-638`) + `PRELOAD_OUTDATED_IGNORED_PROPERTIES` (`dispvm.py:34-63`): Does not compare `firewall` or `tags` against the disposable template, so waiting preloaded disposables keep stale permissive firewall rules and policy tags (`LEAD Q44-G-0132-05`).
  6. `DispVM.is_preload_outdated` (`dispvm.py:615-637`) vs `DispVM._update_ephemeral_storage` (`dispvm.py:506`): Checks `appvm.features.get("ephemeral-storage", False)` instead of `check_with_template`, so enabling `ephemeral-storage` on a `TemplateVM` fails to invalidate waiting preloaded disposables (handing out non-ephemeral disposables) and permanently invalidates newly preloaded ones; also ignores deferred `TemplateVM` root-source changes when `vol.is_outdated()` returns `False` (`LEAD Q44-G-0132-06`).
  7. Checked `DispVM._update_ephemeral_storage` (`dispvm.py:498-540`), `DispVM._set_ephemeral_storage_config` (`dispvm.py:453-477`), `DispVM.has_ephemeral_storage` (`dispvm.py:479-496`), `DispVM._remove_ephemeral_storage` (`dispvm.py:542-556`): fail-closed against unsupported templates (`supported-feature.ephemeral-storage` cannot be spoofed by template-based guests per `ext/supported_features.py:39`), and `xen.xml:152` enforces `<readonly />` on `xvda`/`xvdb` while `Storage.start()` encrypts `volatile` and `private-changes` via `cryptsetup --key-file=/dev/urandom`.
  8. Checked `DispVM.on_domain_unpaused` (`dispvm.py:846-858`), `DispVM.on_domain_shutdown` (`dispvm.py:860-869`), `DispVM.on_domain_remove_from_disk` (`dispvm.py:871-880`): properly mark unpaused preloaded disposables as used and clean up preload list entries.

## g. Network & Firewall
- **Scope checked:** Network/firewall interactions touched by `dispvm.py:1-880` (`firewall.clone`, `PRELOAD_OUTDATED_IGNORED_PROPERTIES`, `is_preload_outdated`, `on_domain_unpaused` -> `use_preload` -> `apply_deferred_netvm`).
- **Checked sites:**
  - `DispVM.__init__` (`dispvm.py:441`): Unsaved `firewall.clone` causes full outbound firewall bypass on named disposables after `qubesd` restart (`LEAD Q44-G-0132-01`).
  - `DispVM.is_preload_outdated` (`dispvm.py:600-638`): Missing firewall comparison lets preloaded disposables keep stale permissive firewall rules after template tightening (`LEAD Q44-G-0132-05`).
  - `PRELOAD_OUTDATED_IGNORED_PROPERTIES` (`dispvm.py:34-63`): Ignores `ip`/`ip6`/`gateway`/`gateway6`/`visible_*` (derived from `dispid`/`netvm`), while `netvm`, `dns`, and `visible_netmask` are NOT ignored (verified in `test_024_is_preload_outdated`).
  - `DispVM.on_domain_unpaused` (`dispvm.py:846-858`): Calls `use_preload()`, which clears `preload_requested` and calls `await self.apply_deferred_netvm()` (`net.py:355-395`) to apply any netvm change that occurred while paused.
- **Result:** Firewall persistence and preload staleness defects documented in `LEAD Q44-G-0132-01` and `LEAD Q44-G-0132-05`; no additional nftables/routing rules exist in this file.

## h. Error Paths & Resource Exhaustion
- **Scope checked:** All async tasks, subprocess calls, locks, sockets, and exception handlers in `dispvm.py:1-880`.
- **Checked sites & defects found:**
  - **Defect found (`dispvm.py:663-668`):** `DispVM.wait_operational_preload` calls `self.run_service_for_stdio(service, stderr=subprocess.STDOUT)` (regression from `r43`, which passed `stdout=DEVNULL, stderr=DEVNULL`). `QubesVM.run_service_for_stdio` (`qubesvm.py:2346-2354`) reads unbounded stdout/stderr via `p.communicate()` in dom0 `qubesd` memory and fails to terminate `qrexec-client` on `asyncio.CancelledError`/timeout (`LEAD Q44-G-0132-07`).
  - `DispVM.on_domain_started_dispvm` (`dispvm.py:729-755`): If one `start_task` raises `QubesException`, sibling `start_tasks` and `break_task` are not cancelled before re-raising (minor reliability bug; `DispVM.start()` kills the VM on failure).
  - `DispVM.on_domain_pre_paused` (`dispvm.py:786-832`): Always closes `qmemman_client.sock` in `finally`; if `break_task` wins, `qmemman_task` thread finishes when `qmemmand` exits `do_balloon_dom` (bounded by `CHECK_PERIOD_S = 3`s / `CHECK_MB_S = 100` MiB/s) without fd-reuse corruption.
  - `DispVM._remove_ephemeral_storage` (`dispvm.py:552-556`): Pops `private-changes` before awaiting `changes.remove()` (non-security operational leak on storage error).
- **Result:** Unbounded dom0 memory buffering and subprocess leak in `wait_operational_preload` recorded as `LEAD Q44-G-0132-07`.

## i. Historical QSB & Duplicate Check
- **Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`** for `dispvm`, `preload`, `disposable`, `allowed_reboots`, `ephemeral-storage`, `deferred template`, `run_service_for_stdio`, `WaitForRunningSystem`, `WaitForSession`, `11318`, `11371`, `11372`, `1000`, `1014`, `1015`.
- **Findings mapped against history:**
  - `QSB-047` (2019, default DispVM networking): Fixed; `DispVM.default_dispvm` defaults to `get_active_template` (`dispvm.py:323`) and `netvm` is inherited.
  - `ADV:04-HIGH-named-disposable-loses-inherited-firewall` / `QubesOS/qubes-issues#11318` / open PR `QubesOS/qubes-core-admin#1000`: **Still unfixed in `r44` and `r43`** (`LEAD Q44-G-0132-01`).
  - `QubesOS/qubes-issues#11371` / open PR `QubesOS/qubes-core-admin#1014` (stale `guivm-*`/`audiovm-*` tags on disposables): **Still unfixed in `r44` and `r43`** (`LEAD Q44-G-0132-02`).
  - `QubesOS/qubes-issues#11372` / open PR `QubesOS/qubes-core-admin#1015` / `ADV:01-MEDIUM` / `ADV:49-MEDIUM` (stale firewall/tags on preloaded disposables): **Still unfixed in `r44` and `r43`** (`LEAD Q44-G-0132-05`).
  - `AUDIT:exp-u36-2026-12-14` / `proofs/QubesOS__qubes-core-admin__disposable-copies-active-template` (`active_template` cloned into DispVM): **In tracker only, not filed upstream, still unfixed in `r44`** (`LEAD Q44-G-0132-04`).
  - `QubesOS/qubes-core-admin#1005` (`dispvm: delete halted auto_cleanup qubes on failed start`): Already merged in `r44` (`dispvm.py:1216-1222`).
  - **Brand-new defects not present in `history.tsv` or `ref/tracker/`:**
    - `LEAD Q44-G-0132-03`: `allowed_reboots` cloned onto `auto_cleanup=True` disposables bypassing `setter_allowed_reboots` (`r44`-only).
    - `LEAD Q44-G-0132-06`: `is_preload_outdated` checks `appvm.features.get("ephemeral-storage")` instead of `check_with_template`, missing `TemplateVM`-inherited `ephemeral-storage` (and deferred TemplateVM root-source drift) (`r44`-only).
    - `LEAD Q44-G-0132-07`: `wait_operational_preload` `r44` regression removing `stdout=DEVNULL, stderr=DEVNULL` in favor of unbounded `run_service_for_stdio(..., stderr=STDOUT)` plus leaked `qrexec-client` on cancellation/timeout.
