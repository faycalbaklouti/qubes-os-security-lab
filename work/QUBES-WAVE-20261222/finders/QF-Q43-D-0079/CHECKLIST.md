# Bug-Class Sweep Checklist: Q43-D-0079 (`qubes-core-admin/qubes/vm/dispvm.py:1-895`, tree `r43`)

Chunk scope: `qubes-core-admin/qubes/vm/dispvm.py:1-895` (27 functions/blocks, Python 3 running in dom0 `qubesd`).

## (a) C memory & integer safety
- **Checked:** Pure Python module (`qubes/vm/dispvm.py:1-895`). Verified no `ctypes`, `cffi`, `struct`, `memoryview`, or C extension pointer arithmetic in chunk.
- **Integer conversions checked:**
  - `get_preload_max` (`dispvm.py:83-84`): `int(value) if value else value` on `qube.features["preload-dispvm-max"]`. Value is validated via `value.isdigit()` in `DVMTemplateMixin.on_feature_pre_set_preload_dispvm_max` (`dvmtemplate.py:242`) and cannot be set by guests via `qubes.FeaturesRequest` (`qubes/ext/core_features.py`). Note: `AdminVM.on_feature_pre_set_preload_dispvm_max` (`adminvm.py:456`) returns early without digit validation if `app.default_dispvm` is `None`, which is a dom0-admin-only quirk (no untrusted input).
  - `DispVM.get_preload` (`dispvm.py:863`): `timeout = int(self.qrexec_timeout * 1.2)` — bounded integer derived from dom0 VM property `qrexec_timeout`.
- **Result:** Clean for C memory/integer safety.

## (b) Shared memory & double-fetch
- **Checked:** No Xen grant ring, vchan SHM, or X11 SHM reads in `dispvm.py:1-895`.
- **TOCTOU / async state checks:**
  - `DispVM.mark_preload_requested` (`dispvm.py:887-895`) removes `self.name` from `appvm.features["preload-dispvm"]` and sets `self.preload_requested = True` synchronously before yielding, preventing concurrent callers from double-allocating the same preloaded disposable.
  - `DispVM.from_appvm` (`dispvm.py:786-791`) -> `DispVM.get_preload` (`dispvm.py:864-873`) vs `DispVM.on_domain_started_dispvm` (`dispvm.py:546-595`) and `DispVM.on_domain_pre_paused` (`dispvm.py:610-657`): `preload_complete.set()` runs only after `await self.pause()` finishes or catches `QubesVMCancelledPauseError`, so `get_preload()` sees the settled paused/running state.
  - **Edge case noted (non-security / reliability):** In `DispVM.on_domain_pre_paused` (`dispvm.py:617-650`), when `break_task` wins the `asyncio.as_completed` race, `qmemman_task.cancel()` does not interrupt the blocking thread running `qmemman_client.set_mem({self.xid: 0})`, while `finally:` closes `qmemman_client.sock` from the main asyncio loop thread concurrently with the worker thread's `recv(1024)`.
  - **Edge case noted (non-security / reliability):** In `DispVM.gen_disposable` (`dispvm.py:834-836`), `dispvm.mark_preload()` appends `dispvm.name` to `appvm.features["preload-dispvm"]` before `await dispvm.create_on_disk()`. If `create_on_disk()` fails, the uncreated VM remains in `preload-dispvm` and `app.domains` (tracked as **LEAD Q43-D-0079-05**).
- **Result:** One async ordering / rollback defect (**LEAD Q43-D-0079-05**); no shared-memory double-fetch issues.

## (c) Path, filename & filesystem safety
- **Checked:** `dispvm.py:1-895` performs no direct filesystem path construction, `open()`, `os.path.join()`, or symlink operations.
- **Indirect filesystem effects checked:**
  - `DispVM.__init__` (`dispvm.py:397`): calls `self.firewall.clone(template.firewall)` (`qubes/firewall.py:516-529`), which only copies rules in memory and never persists `/var/lib/qubes/appvms/<name>/firewall.xml` on disk. After `qubesd` restarts, `Firewall.load()` sees no `firewall.xml` and silently falls back to `0 accept` (**LEAD Q43-D-0079-01**).
  - `DispVM.__init__` (`dispvm.py:331-334`): unnamed disposable names are always `"disp" + str(dispid)` where `dispid` is a random integer from `app.domains.get_new_unused_dispid()` (`qubes/app.py:614-635`). Named disposables are validated by `qubes.vm.validate_name` in `admin.py:1261`.
  - `DispVM.on_property_set_template` (`dispvm.py:758`): calls `qubes.vm.appvm.template_changed_update_storage(self)` (`qubes/vm/appvm.py:31-41`), which reinitializes `snap_on_start` volumes cleanly for halted disposables.
- **Result:** Missing persistence of `firewall.xml` (**LEAD Q43-D-0079-01**); no path traversal or symlink issues.

## (d) Protocol framing & escaping
- **Checked:**
  - `dispvm.py:853`, `dvmtemplate.py:788`: `preload-dispvm` is space-separated VM names (`" ".join(...)`). VM names are restricted by `qubes.vm.validate_name` (no spaces/control chars) and `preload-dispvm` is in `PROHIBITED_FEATURES` (`qubes/ext/admin.py:32`).
  - `DispVM.wait_operational_preload` (`dispvm.py:506-528`): redirects `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL` so guest output is never parsed or logged; service name is hardcoded to `"qubes.WaitForRunningSystem"` (`dispvm.py:548`). (Note: `r44` later changed this to `stderr=subprocess.STDOUT` with `sanitize_stderr_for_log(e.stdout)`.)
  - `DispVM.on_domain_pre_paused` (`dispvm.py:618`): passes `{self.xid: 0}` (dom0 integer Xen domain ID) to `QMemmanClient.set_mem`, formatted as `"{}:{}\n"` over `/var/run/qubes/qmemman.sock`.
  - XML serialization uses `QubesVM.__xml__` via `lxml.etree` (not string formatting).
- **Result:** Clean.

## (e) Command & option injection (Shell/C/Python)
- **Checked:**
  - `subprocess` is imported at `dispvm.py:27` and used only for `subprocess.DEVNULL` (`dispvm.py:509-510`) and `subprocess.CalledProcessError` (`dispvm.py:522`). No `subprocess.Popen`, `os.system`, `shell=True`, `eval`, or `exec` calls exist in `dispvm.py:1-895`.
  - `run_service_for_stdio` in `wait_operational_preload` (`dispvm.py:507`) receives only the hardcoded service string `"qubes.WaitForRunningSystem"`.
- **Result:** Clean.

## (f) Policy, authorization & state machine
- **Checked every authorization boundary, inheritance rule, and preload state transition in `dispvm.py:1-895`:**
  1. **Firewall persistence gap (`dispvm.py:397`, `DispVM.__init__`):** `self.firewall.clone(template.firewall)` does not write `firewall.xml`, causing silent fail-open to `0 accept` on `qubesd` restart or reboot for named disposables and surviving preloads (**LEAD Q43-D-0079-01**).
  2. **Protected tag corruption & `created-by-*` event firing (`dispvm.py:376-405`, `DispVM.__init__`):**
     - `super().__init__` enables `events_enabled = True` (`qubesvm.py:1196`) and fires `domain-init`, stamping default `guivm-*`/`audiovm-*` tags before `clone_properties` copies non-default template `guivm`/`audiovm` without firing `property-set:*` (leaving stale default tags alongside template tags).
     - Line 405 (`self.tags.update(template.tags)`) runs *after* `clone_properties` with `events_enabled = True` and without filtering `PROTECTED_TAG_PREFIXES = ("created-by-", "guivm-", "audiovm-", "relayvm-")` (`ext/admin.py:48`). It re-injects template `guivm-*`/`audiovm-*` tags onto disposables created with explicit `guivm=`/`audiovm=` overrides (not fixed even by PR `#1014`), propagates `created-by-*` tags to disposables created by other callers, re-triggers `GUI.set_guivm_on_created_by` (`ext/gui.py:238-246`, capable of overwriting an explicitly changed `template.guivm = dom0` back to the creator's `set-created-guivm`), and raises `KeyError` if the template's original creator domain was removed (**LEAD Q43-D-0079-02**).
  3. **Incomplete outdated-preload detection (`dispvm.py:34-61, 449-481`, `PRELOAD_OUTDATED_IGNORED_PROPERTIES` & `DispVM.is_preload_outdated`):**
     - `is_preload_outdated()` checks only `volumes["private"].size`, `vol.is_outdated()`, and `property_dict()` keys outside `PRELOAD_OUTDATED_IGNORED_PROPERTIES`.
     - It fails to detect template changes to `firewall` rules, `tags`, security-relevant `features` copied at `dispvm.py:398-404` (e.g. `gui-allow-fullscreen`, `service.*`, `ipv6`, `net.fake-*`, `prohibit-start`), and `default_dispvm` (explicitly listed in `PRELOAD_OUTDATED_IGNORED_PROPERTIES` at `dispvm.py:37`, stopping both `dvmtemplate.on_dvmtemplate_property_changed` and `is_preload_outdated`).
     - Also noted: on legacy `file` storage pools (`qubes/storage/file.py:305`), `FileVolume.is_outdated()` unconditionally returns `False`, so root/private volume updates are missed there too (non-default pool).
     - Tracked as **LEAD Q43-D-0079-03**.
  4. **Preloaded disposable handed out before `created-by-<src>` breaks `set-created-guivm` (`dispvm.py:760-794`, `DispVM.from_appvm` + `qubes/api/admin.py:1349-1352`):**
     - When a caller whose `set-created-guivm` feature redirects created VMs to a GuiVM (e.g. `sys-gui`) invokes `admin.vm.CreateDisposable` on a preloaded disposable template whose own `guivm` is `dom0` (or another GuiVM), `DispVM.from_appvm()` returns an already-booted, already-unpaused disposable whose `/qubes-gui-domain-xid` and running `qubes-guid` are already bound to `dom0`.
     - Subsequent `dispvm.tags.add("created-by-" + str(self.src))` (`admin.py:1351`) triggers `GUI.set_guivm_on_created_by` (`ext/gui.py:246`), mutating `vm.guivm` and the `guivm-*` tag on the already-running VM without disconnecting `dom0`'s `qubes-guid` or updating `/qubes-gui-domain-xid`. Also `from_appvm` silently drops `**kwargs` whenever a preload is returned.
     - Tracked as **LEAD Q43-D-0079-04**.
  5. **`DispVM.default_dispvm` missing setter in `r43` (`dispvm.py:279-285`):** Unlike `r44` (`dispvm.py:324`), `r43` omits `setter=qubes.vm.setter_disposable_template` on `DispVM.default_dispvm` (and on `QubesVM`/`AdminVM`/`Qubes`). However, `DispVM.can_gen_disposable` (`dispvm.py:804`) still enforces `template_for_dispvms=True` at creation time, and setting `default_dispvm` requires dom0/admin permission (no guest reachability under defaults).
  6. **`DispVM.on_domain_unpaused` (`dispvm.py:671-683`) + `DispVM.get_preload` (`dispvm.py:870-873`) edge case (non-security / reliability):** If a paused preloaded disposable loses `qrexec` before unpause (`is_fully_usable() == False`), `on_domain_unpaused` skips `use_preload()` while `get_preload()` still returns `True`, leaving `internal=True`, `preload_requested=True`, and deferred netvm unapplied. On normal qrexec `@dispvm` calls, `qrexec-client -k` immediately kills the disposable when connecting to the missing qrexec socket, so no realistic cross-boundary exploit was demonstrated.
  7. **`DispVM.preload_requested` setter (`dispvm.py:424-428`) quirk (non-security):** Calls `self.preload_requested_event.set()` even when assigned `False` (`dispvm.py:910` in `use_preload()`), which only executes after startup/pause has already finished.
  8. **Template change validation (`dispvm.py:64-72, 707-758`):** `_setter_template`, `on_property_pre_reset_template`, and `on_property_pre_set_template` properly enforce `template_for_dispvms=True`, forbid unsetting `template`, and forbid changing `template` on non-halted disposables.

## (g) Network & firewall
- **Checked:**
  - `dispvm.py` delegates firewall enforcement to `NetVMMixin` (`qubes/vm/mix/net.py`) and `qubes/firewall.py`, and network attachment/deferred-netvm to `apply_deferred_netvm()` (called in `use_preload`, line 911/921, outside this chunk).
  - Checked firewall inheritance (`dispvm.py:397`, **LEAD Q43-D-0079-01**), stale preload firewall rules (`dispvm.py:449-481`, **LEAD Q43-D-0079-03**), and `PRELOAD_OUTDATED_IGNORED_PROPERTIES` (`dispvm.py:34-61`): verified `netvm` is NOT ignored (changing `appvm.netvm` properly marks preloads outdated), whereas `ip`/`ip6`/`gateway`/`gateway6`/`visible_*` are ignored because each DispVM derives its own IP (`10.138.x.y`) from `dispid`.
  - No `nft`/`iptables` rules or direct packet handling in `dispvm.py`.
- **Result:** Firewall persistence and stale-preload firewall leads captured under **LEAD Q43-D-0079-01** and **LEAD Q43-D-0079-03**.

## (h) Error paths & resource exhaustion
- **Checked:**
  - **`DispVM.gen_disposable` (`dispvm.py:830-842`):** No `try/except` rollback around `await dispvm.create_on_disk()` (`dispvm.py:836`), unlike `QubesAdminAPI._vm_create` (`admin.py:1314-1317`). On `create_on_disk()` failure (e.g. pool space/metadata exhaustion under guest-triggered `@dispvm` pressure via `90-default.policy`), `dispvm` remains permanently in `app.domains` (persisted on next `app.save()`) and, when `preload=True`, remains in `appvm.features["preload-dispvm"]` with `preload-dispvm-in-progress=True`, causing the next `@dispvm` requester to stall for `int(qrexec_timeout * 1.2)` (72s) in `get_preload()` (**LEAD Q43-D-0079-05**).
  - **`DispVM.on_domain_started_dispvm` (`dispvm.py:557-583`) & `DispVM.on_domain_pre_paused` (`dispvm.py:614-648`):** If `wait_operational_preload` or `qmemman_task` raises an exception (other than `CancelledError`), `break_task` (`asyncio.create_task(self.preload_requested_event.wait())`) is not cancelled in a `finally:` block, leaking a waiting task referencing `self.preload_requested_event` (minor memory leak per failed preload).
  - **`DispVM.get_preload` (`dispvm.py:863-885`):** Catches only `asyncio.TimeoutError` for fallback cleanup; if `await self.unpause()` or `await self.use_preload()` raises another exception (e.g. `subprocess.CalledProcessError` from `qubes.WaitForNetworkUplink` in `apply_deferred_netvm`, or `QubesVMNotPausedError`), `cleanup()` is not scheduled and the exception propagates to `admin.vm.CreateDisposable` (minor leak on transient error).
  - **`DispVM.on_domain_pre_paused` (`dispvm.py:618`) -> `qmemmand`:** `do_balloon_dom({str(self.xid): 0})` holds `qmemman` `GLOBAL_LOCK` while ballooning; existing qmemman guest-stall DoS is tracked in `ADV:06-LOW-DOS-qmemman-freeze`.
  - **`DispVM.wait_operational_preload` (`dispvm.py:506-513`):** Properly bounded by `self.qrexec_timeout` with stdio redirected to `DEVNULL`.
- **Result:** Missing `create_on_disk()` rollback tracked as **LEAD Q43-D-0079-05**; minor task/cleanup leaks noted above.

## (i) Historical QSB & duplicate check
- **Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`** for `dispvm`, `preload`, `disposable`, `firewall`, `11318`, `11371`, `11372`, `1000`, `1014`, `1015`, `U7-02`, `QSB-047`, `set-created-guivm`, `gen_disposable`, `create_on_disk`:
  - **QSB-047** (2019, insecure default DispVM networking): addressed `DispVM.default_dispvm` defaulting to `self.template` (`dispvm.py:279-285`) rather than global `app.default_dispvm`. Still holds in `r43`, except preloaded disposables miss subsequent `appvm.default_dispvm` changes (**LEAD Q43-D-0079-03**).
  - **QubesOS/qubes-issues#11318 / QubesOS/qubes-core-admin#1000 / `ADV:04-HIGH-named-disposable-loses-inherited-firewall`:** Matches **LEAD Q43-D-0079-01** (open, unmerged in `r43` and `r44`).
  - **QubesOS/qubes-issues#11371 / QubesOS/qubes-core-admin#1014:** Matches Half A of **LEAD Q43-D-0079-02** (stale default `guivm-*`/`audiovm-*` tags on `DispVM.__init__`; open, unmerged in `r43` and `r44`). Half B (`dispvm.py:405` unconditionally copying `PROTECTED_TAG_PREFIXES` including `created-by-*`, `guivm-*`, `audiovm-*`, `relayvm-*` and firing `domain-tag-add:created-by-*`) is **NEW** and not fixed by `#1014`.
  - **QubesOS/qubes-issues#11372 / QubesOS/qubes-core-admin#1015 / `ADV:01-MEDIUM` / `ADV:49-MEDIUM`:** Matches firewall & tags parts of **LEAD Q43-D-0079-03** (open, unmerged; `#1015` patches firewall only, leaving tags unfixed). Tracker-only held finding **`U7-02`** (`docs/audits/held-findings-evidence-2026-12-12.md`) matches the features & `default_dispvm` parts of **LEAD Q43-D-0079-03** (held, not submitted upstream; unfixed in `r43` and `r44` except `ephemeral-storage` in `r44`).
  - **QubesOS/qubes-core-admin#1005 (merged) / #11348 (closed):** Fixed `DispVM.start()` failure leaving halted `auto_cleanup` DispVMs (lines 989-1010, outside this chunk); did **not** fix `DispVM.gen_disposable()` `create_on_disk()` failure (**LEAD Q43-D-0079-05**, **NEW**).
  - **QubesOS/qubes-core-admin#1045 (open):** Addresses `DispVM.cleanup()` waiting for start in progress (outside chunk lines 1-895).
  - **`set-created-guivm` broken by preloaded `DispVM.from_appvm` (`LEAD Q43-D-0079-04`):** **NEW** (0 hits in `history.tsv` and `ref/tracker/`).
