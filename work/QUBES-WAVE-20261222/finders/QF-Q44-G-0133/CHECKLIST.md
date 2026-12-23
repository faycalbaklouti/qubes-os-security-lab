# Bug-Class Sweep Checklist: Q44-G-0133 (`qubes-core-admin/qubes/vm/dispvm.py:881-1229`)

Whole-chunk second-pass review across all 9 bug classes (a-i) over `qubes-core-admin/qubes/vm/dispvm.py:881-1229` (tree `r44`, 349 lines, 16 functions).

## (a) C memory & integer safety
- **Scope:** Pure Python (`qubes-core-admin/qubes/vm/dispvm.py:881-1229`). No C buffers, pointer arithmetic, `ctypes`, or fixed-width integer truncation.
- **Checked arithmetic:** `timeout = int(self.qrexec_timeout * 1.2)` at `dispvm.py:1064` (uses dom0-controlled `qrexec_timeout` property, positive integer). No attacker-controlled lengths or allocations in this chunk.
- **Result:** Clean (N/A for C memory bugs; Python integer usage safe).

## (b) Shared memory & double-fetch / TOCTOU
- **Checked:**
  - `dispvm.py:1066-1077` (`DispVM.get_preload`): Checks `self.features.get("preload-dispvm-completed", False)` before awaiting `self.preload_complete.wait()`, then checks `self.is_paused()`. There is no check after `preload_complete.wait()` that the disposable is still in `self.app.domains` or still running, and when `self.is_paused()` is true, `await self.unpause()` relies on `DispVM.on_domain_unpaused` (`dispvm.py:856`) which skips `use_preload()` if `self.is_fully_usable()` became false (guest killed `qrexec-agent` / `qrexec-daemon` exited), yet `get_preload()` still returns `True` (recorded under **LEAD Q44-G-0133-02**).
  - `dispvm.py:1163-1189` (`DispVM.cleanup`) vs `dispvm.py:1191-1223` (`DispVM.start`): `DispVM.start()` awaits `self._update_ephemeral_storage()` at `dispvm.py:1204` **before** `super().start()` acquires `self.startup_lock` (`qubesvm.py:1548`). `DispVM.cleanup()` does not acquire `self.startup_lock` either; `self.kill()` -> `cancel_start()` sees `startup_lock.locked() == False`, raises `QubesVMNotStartedError`, and deletes the domain while `_update_ephemeral_storage()` is creating/resizing `private-changes` (recorded under **LEAD Q44-G-0133-03**).
  - `dispvm.py:1225-1229` (`DispVM.create_qdb_entries`): Writes constant strings `"none"` and `"1"` to the disposable's own `untrusted_qdb` during startup; does not read back untrusted QubesDB/XenStore keys.
- **Result:** Leads found in async state TOCTOU (`get_preload`, `cleanup`/`start`).

## (c) Path, filename & filesystem safety
- **Checked:**
  - `dispvm.py:1038` (`gen_disposable` -> `create_on_disk()`), `dispvm.py:1160` (`_delete_domain` -> `remove_from_disk()`), `dispvm.py:1204` (`start` -> `_update_ephemeral_storage()`).
  - All domain names (`disp<dispid>`) and volume paths are dom0-generated; `QubesVM.remove_logs()` (`qubesvm.py:2722-2762`) uses `follow_symlinks=False` and anchored regexes.
  - `dispvm.py:1034-1040` (`gen_disposable`): Does not persist `firewall.xml` after `create_on_disk()` creates `self.dir_path` (known issue `QubesOS/qubes-issues#11318`, `QubesOS/qubes-core-admin#1000`, `ADV:04-HIGH-named-disposable-loses-inherited-firewall`, still unmerged in `r44`).
- **Result:** No path traversal or symlink issues in chunk; unmerged firewall persistence gap noted under **LEAD Q44-G-0133-04**.

## (d) Protocol framing & escaping
- **Checked:**
  - `dispvm.py:1055`: `appvm.features["preload-dispvm"] = " ".join(preload_dispvm or [])` joins dom0-validated VM names (alphanumeric/`_`/`-`, no whitespace); validated by `on_feature_pre_set_preload_dispvm` (`dvmtemplate.py:272`).
  - `dispvm.py:1227-1229`: Constant QubesDB values `"none"` and `"1"`.
  - No shell/XML/regex/Assuan/desktop-file formatting with untrusted input in this chunk.
- **Result:** Clean.

## (e) Command & option injection (Shell/C/Python)
- **Checked:**
  - No `subprocess`, `os.system`, `eval`, or shell invocation directly inside `dispvm.py:881-1229`.
  - `dispvm.py:1113,1123` (`use_preload`) calls `await self.apply_deferred_netvm()`, which executes `self.run_service_for_stdio("qubes.WaitForNetworkUplink", user="root")` (`net.py:390-395`) with constant service name and no untrusted arguments; however, guest-side failure/timeout is uncaught (see class (h) and **LEAD Q44-G-0133-02**).
- **Result:** Clean for injection; guest-RPC error propagation covered in class (h).

## (f) Policy, authorization & state machine
- **Checked:**
  - `dispvm.py:882-903` (`on_feature_pre_set_ephemeral_storage`): Requires `supported-feature.ephemeral-storage` on active template (`check_with_template(..., False)`); `_update_ephemeral_storage` (`dispvm.py:509`) re-enforces with `active=False` at start. `SupportedFeaturesExtension` (`qubes/ext/supported_features.py:39-44`) rejects `qubes.FeaturesRequest` from template-based VMs, and default policies (`qubes-rpc-policy/85-admin-backup-restore.policy`) do not allow untrusted qubes to create or mutate DispVMs.
  - `dispvm.py:905-960` (`on_property_pre_reset_template`, `on_property_pre_set_template`, `on_property_set_template`): Unsetting template is unconditionally blocked (`dispvm.py:918`); changing template of a running `auto_cleanup` DispVM is blocked (`dispvm.py:936`); named disposables delegate to `qubes.vm.appvm.template_changed` (`dispvm.py:958`). (Halted `auto_cleanup` DispVMs skip `template_changed`, a dom0-only functional quirk.)
  - `dispvm.py:962-1017` (`from_appvm`, `can_gen_disposable`): Enforces `template_for_dispvms=True` (`dispvm.py:1005`) and `can_preload()` (`dispvm.py:1010`). Stale firewall/tags on preloaded disposables live in `is_preload_outdated()` (`dispvm.py:600-639`) / `request_preload()` (`dvmtemplate.py:757`) and are already reported in `qubes-issues#11372` and `qubes-core-admin#1015`.
  - `dispvm.py:1046-1056` (`mark_preload`) and `dispvm.py:1089-1097` (`mark_preload_requested`): Synchronous state transitions before any `await`; protected features (`preload-dispvm`, `preload-dispvm-completed`, `preload-dispvm-in-progress`) are blocked in `qubes/ext/admin.py:30-35`.
  - `dispvm.py:1099-1133` (`use_preload`) and `dispvm.py:1058-1087` (`get_preload`): Preload-to-used state machine breaks if `apply_deferred_netvm()` fails/times out or if `unpause()` runs when `is_fully_usable()` is false (**LEAD Q44-G-0133-02**).
  - `dispvm.py:1150-1223` (`_delete_domain`, `cleanup`, `start`): State machine deadlock between `DispVM.start()` bare `except:` catching `CancelledError`, `_delete_domain()` -> `remove_from_disk()` -> `_ensure_shutdown_handled()` -> `_domain_stopped_lock`, and `QubesVM._domain_stopped_coro()` -> `cancel_start()` (**LEAD Q44-G-0133-01**); plus `DispVM.start():1212` returning `None` instead of re-raising when `self not in self.app.domains` (**LEAD Q44-G-0133-03**).
- **Result:** Multiple state-machine leads found (01, 02, 03).

## (g) Network & firewall
- **Checked:**
  - `dispvm.py:1113,1123` (`use_preload` -> `apply_deferred_netvm()`): Applies deferred netvm changes (`property-pre-set:netvm`, `property-set:netvm`, `del features["deferred-netvm-original"]`, then `qubes.WaitForNetworkUplink`). Because `apply_deferred_netvm()` checks `if getattr(self, "is_preload", False): return`, `NetVMMixin.on_domain_unpaused_net` returns early while `is_preload` is still true during MRO-ordered `domain-unpaused` dispatch. However, if `netvm` starts concurrently (`on_domain_started_net` at `net.py:348-349`) after `use_preload()` clears `preload_requested=False` / removes from preload list and yields at `WaitForNetworkUplink`, or if `WaitForNetworkUplink` fails/times out, `use_preload()` aborts before `app.save()`, leaving `preload-dispvm-in-progress` set and leaking the running disposable (**LEAD Q44-G-0133-02**).
  - `dispvm.py:1019-1044` (`gen_disposable`): Cloned firewall rules from `DispVM.__init__` (`dispvm.py:441`) are still never saved to `firewall.xml` on disk, so a `qubesd` restart resets them to `0 accept` (known duplicate of `QubesOS/qubes-issues#11318`, `QubesOS/qubes-core-admin#1000`, `ADV:04`, noted in **LEAD Q44-G-0133-04**).
  - No `nft`/`iptables` rules in this chunk.
- **Result:** Deferred-netvm error-path lead (02) and known firewall persistence gap (04).

## (h) Error paths & resource exhaustion
- **Checked:**
  - **LEAD Q44-G-0133-01 (`dispvm.py:1150-1161, 1191-1223`):** Guest-triggerable permanent AB-BA deadlock in `qubesd`! When a disposable guest powers off/crashes/reboots mid-start (during `start_qrexec_daemon()` or `domain-start` in `qubesvm.py:1710-1725`), `_domain_stopped_coro()` acquires `_domain_stopped_lock` and awaits `cancel_start()` -> `startup_task`. `DispVM.start()`'s bare `except:` (`dispvm.py:1206`) catches `asyncio.CancelledError`, calls `self.kill()` -> raises `QubesVMNotStartedError`, calls `self._delete_domain()` (`dispvm.py:1222`) which runs `del self.app.domains[self]` (`dispvm.py:1159`) and then `await self.remove_from_disk()` (`dispvm.py:1160`) -> `_ensure_shutdown_handled()` -> blocks forever on `_domain_stopped_lock`. Both tasks, the `admin.vm.Start` handler (non-cancellable in `qubesd`) and `qrexec-daemon-common.c` / `qrexec-policy-exec` child hang indefinitely; `storage.stop()`, `storage.remove()`, `rmtree`, and `app.save()` never run, leaking LVM snapshots, dm-crypt ephemeral mappings, VM dirs, and tasks per attempt.
  - **LEAD Q44-G-0133-02 (`dispvm.py:1058-1087, 1099-1133`):** Uncaught `apply_deferred_netvm()` failure (`CalledProcessError` / `QubesException` from guest `qubes.WaitForNetworkUplink`) in `use_preload()` + missing cleanup in `get_preload()` leaks running unpaused disposables with `preload-dispvm-in-progress=True` and stalls preload refill; `is_fully_usable()==False` on `unpause()` returns `True` without calling `use_preload()`.
  - **LEAD Q44-G-0133-03 (`dispvm.py:1163-1189, 1191-1223`):** Unlocked window between `DispVM.start():1204` (`await self._update_ephemeral_storage()`) and `super().start()` acquiring `startup_lock` allows `DispVM.cleanup()` to remove the domain concurrently while `private-changes` is created/resized, after which `DispVM.start():1212` returns `None` instead of re-raising `QubesVMNotFoundError`.
  - **LEAD Q44-G-0133-04 (`dispvm.py:1019-1044`):** `DispVM.gen_disposable()` has no `try/except` rollback if `await dispvm.create_on_disk()` fails (unlike `QubesAdminAPI._vm_create` at `admin.py:1735-1741`), leaving an uncreated `DispVM` in `app.domains` (and in `preload-dispvm` if `preload=True`, poisoning a preload slot and hanging subsequent `get_preload()` callers for `1.2 * qrexec_timeout` = 72 s).
- **Result:** 4 error-path / resource-exhaustion leads documented in `FINDINGS.md`.

## (i) Historical QSB & duplicate check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QSB-047` (2019, default DispVM networking): addressed via `default_dispvm` defaulting to active template; not regressed here.
  - `ADV:04-HIGH-named-disposable-loses-inherited-firewall` / `QubesOS/qubes-issues#11318` / `QubesOS/qubes-core-admin#1000`: Still unmerged in `r44` (`dispvm.py:1019-1044` still never calls `firewall.save()`). Noted as **already reported** alongside the **new** missing rollback in `gen_disposable()`.
  - `ADV:01` / `ADV:49` / `QubesOS/qubes-issues#11372` / `QubesOS/qubes-core-admin#1015`: Preloaded disposables keeping stale firewall/tags (lives in `is_preload_outdated()` outside this chunk, already reported).
  - `AUDIT:exp-u36-2026-12-14` (`proofs/QubesOS__qubes-core-admin__disposable-copies-active-template`): `DispVM.__init__` copying `active_template` from a running disposable template with a pending template change (`dispvm.py:425-439`, outside this chunk; causes `TemplateVM` to reach `mark_preload`/`start` and fail).
  - `QubesOS/qubes-core-admin#1005` (merged on `release4.3`) and `QubesOS/qubes-core-admin#1045` (open on `release4.3`, `proofs/QubesOS__qubes-core-admin__release4.3-dispvm-cleanup-lock/README.md`): Fixed/fixing `cleanup()` vs `start()` race on `release4.3`. Line 77 of `release4.3-dispvm-cleanup-lock/README.md` briefly hypothesized from code reading that `main` (`r44`) has the `cancel_start()` / `_domain_stopped_lock` lock cycle on `xl destroy`, **but no issue, advisory, or PR was ever filed for `main` (`r44`), and the guest-triggerable `guest -> dom0` mid-start shutdown/crash trigger and `DispVM.start()` bare-`except:` root cause were never reported or analyzed**.
  - **LEAD Q44-G-0133-02** (`use_preload` / `get_preload` + `apply_deferred_netvm` / `is_fully_usable`), **LEAD Q44-G-0133-03** (`cleanup()` vs `_update_ephemeral_storage()` + `DispVM.start():1212` swallowed exception), and the `gen_disposable()` `create_on_disk()` rollback gap in **LEAD Q44-G-0133-04** have **no prior entry** in `history.tsv` or `ref/tracker/`.
