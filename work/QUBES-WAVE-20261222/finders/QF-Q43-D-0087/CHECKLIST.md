# Whole-Chunk Bug-Class Sweep — Q43-D-0087

Target: `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:1-830` (tree `r43`, class `R43D`, 34 functions).

## a. C memory & integer safety

This chunk is pure Python (no C code, `ctypes`, `struct`, or raw buffer handling). Checked all numeric conversions, arithmetic, and slice bounds:

- `dvmtemplate.py:198-203` (`on_feature_pre_set_preload_dispvm_delay`) and `dvmtemplate.py:587` (`get_feat_preload_delay`): validates `preload-dispvm-delay` using bare `float(value)` with no `math.isfinite()` check or upper cap. Accepts `"inf"`, `"-inf"`, and `"nan"` (and huge floats like `"1e308"`), which reach `await asyncio.sleep(abs(delay))` at `dvmtemplate.py:517` and sleep indefinitely (**LEAD Q43-D-0087-02**).
- `dvmtemplate.py:241-245` (`on_feature_pre_set_preload_dispvm_max`): validates `(value or "0").isdigit()` (ASCII-only via `admin.vm.feature.Set` at `qubes/api/admin.py:1178`) with **no upper bound**, allowing arbitrarily large integers (e.g., `10000`, `999999999`) to pass into `get_feat_preload_max()` (`dvmtemplate.py:644`) and `on_domain_preload_dispvm_used()` (`dvmtemplate.py:524-560`) (**LEAD Q43-D-0087-01**).
- `dvmtemplate.py:540-542` (`on_domain_preload_dispvm_used`): computes `memory = getattr(self, "memory", 0) * 1024**2` and `int(available_memory / memory)`. `QubesVM.memory` (`qubes/vm/qubesvm.py:779-797`) uses `_setter_positive_int` (`qubesvm.py:101-109`), preventing division by zero (`memory >= 1`), but allowing `memory = 1` (1 MiB), which inflates `unrestricted_preload` to tens of thousands of concurrent disposables on normal hosts (**LEAD Q43-D-0087-01**).
- `dvmtemplate.py:599` (`get_feat_preload_threshold`): reads dom0-only `preload-dispvm-threshold` (validated by `AdminVM.on_feature_pre_set_preload_dispvm_threshold` via `isdigit()`), multiplies by `1024**2`; no untrusted caller.
- `dvmtemplate.py:806-807` (`remove_preload_excess`): slices `old_preload[:max_preload]` and `old_preload[max_preload:]`; all callers (`dvmtemplate.py:217,383,458,520`, `qubes/api/internal.py:282`) pass `0` or `None` (resolving to non-negative `get_feat_preload_max()`).

## b. Shared memory & double-fetch (TOCTOU / async races)

No Xen grant rings, X11 SHM, or shared memory buffers exist in this chunk. Checked cooperative `asyncio` interleavings and state transitions:

- `dvmtemplate.py:517-560` (`on_domain_preload_dispvm_used`): re-checks `self.can_preload()` after `await asyncio.sleep(abs(delay))`. When spawning via `DispVM.from_appvm(self, preload=True)` (`qubes/vm/dispvm.py:783-842`), `can_gen_disposable()`, `app.add_new_vm()`, and `dispvm.mark_preload()` (updating `preload-dispvm`) execute synchronously before the first `await dispvm.create_on_disk()`. Therefore, concurrent `@dispvm` calls from an ordinary AppVM cannot race past a normal `preload-dispvm-max` limit.
- `dvmtemplate.py:530-542` (`on_domain_preload_dispvm_used`): reads `/var/run/qubes/qmemman_avail_mem` once before launching `asyncio.gather(...)` across `can_preload` tasks; because Xen memory is not yet allocated during `create_on_disk()`, multiple templates or large `can_preload` values use the same snapshot (amplifying **LEAD Q43-D-0087-01**).
- `dvmtemplate.py:730-766` (`request_preload`): synchronously calls `dispvm.mark_preload_requested()` (`qubes/vm/dispvm.py:887-895`), removing `dispvm.name` from `preload-dispvm` and setting `preload_requested = True` before returning, preventing two concurrent callers from receiving the same preloaded disposable.
- `dvmtemplate.py:373-385` (`__on_pre_set_dvmtemplate`), `446-458` (`__on_pre_property_set_template`), `701-715` (`refresh_outdated_preload`): a preloaded disposable with `preload_requested == True` has `is_preload == True` (`dispvm.py:445`) even though it is already removed from `preload-dispvm`. Thus `__on_pre_set_dvmtemplate` / `__on_pre_property_set_template` skip it in `dependencies` and `remove_preload_excess(0)` does not remove it (narrow dom0-only admin race, not guest-triggerable).

## c. Path, filename & filesystem safety

- `dvmtemplate.py:530-535` (`on_domain_preload_dispvm_used`): the sole filesystem operation is `open(qubes.config.qmemman_avail_mem_file, "r", encoding="ascii")`, a hardcoded dom0 runtime path (`/var/run/qubes/qmemman_avail_mem`, root-owned). No guest-controlled paths, symlinks, temp files, or permission changes occur in this file.

## d. Protocol framing & escaping

- `dvmtemplate.py:89,285-286,345-346,611,788,813`: `preload-dispvm` stores space-separated VM names. The feature is blocked from all Admin API callers by `PROHIBITED_FEATURES` (`qubes/ext/admin.py:32`) and validated against `self.app.domains` (`dvmtemplate.py:313-319`), where domain names cannot contain whitespace.
- `dvmtemplate.py:501-508,783-787,808-812`: `self.log.info(event_log)` passes an already-formatted string with zero extra format arguments, so Python `logging` does not perform a second `%`-interpolation even if `reason` contains `%`.
- `dvmtemplate.py:46-48` (`icon`): concatenates `"templatevm-" + self.label.name`, where `label` is validated against dom0's `app.labels`.

## e. Command & option injection (Shell/C/Python)

- Zero calls to `subprocess`, `os.system`, `os.popen`, `eval`, `exec`, `compile`, or environment variable handling in `dvmtemplate.py`.
- `dvmtemplate.py:235,510,826`: RPC service name `"qubes.WaitForRunningSystem"` is a hardcoded constant used only for feature lookup (`supported-rpc.qubes.WaitForRunningSystem`).

## f. Policy, authorization & state machine

- **LEAD Q43-D-0087-01 (`dvmtemplate.py:219-245, 247-269, 411-425, 460-476, 478-560`)**: Default policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5,15,17` allows `@tag:backup-restore-mgmt` (untrusted paranoid backup-restore disposable) to create AppVMs and call `admin.vm.feature.Set *` and `admin.vm.property.Set *` on `@tag:backup-restore-in-progress` domains. `qubes/ext/admin.py:30-35` (`PROHIBITED_FEATURES`) omits `preload-dispvm-max` and `preload-dispvm-delay`. Neither `on_feature_pre_set_preload_dispvm_max`, `on_feature_set_preload_dispvm_max`, `__on_set_dvmtemplate`, `__on_property_set_template`, nor `on_domain_preload_dispvm_used` checks for `backup-restore-in-progress` (or `prohibit-start`), and `on_domain_preload_dispvm_used` spawns `can_preload` `DispVM.from_appvm(self, preload=True)` tasks concurrently before `BackupRestoreExtension.on_domain_pre_start` (`qubes/ext/backup_restore.py:33-40`) runs during `dispvm.start()`. Also reachable by any delegated `admin-local-rwx` qube.
- **LEAD Q43-D-0087-02 (`dvmtemplate.py:181-203, 516-517, 567-576`)**: `on_feature_pre_set_preload_dispvm_delay` (reachable via `85-admin-backup-restore.policy:15` and `admin-local-rwx`) accepts `"inf"`, `"-inf"`, and `"nan"`, causing `await asyncio.sleep(abs(delay))` in `on_domain_preload_dispvm_used` to hang permanently.
- **LEAD Q43-D-0087-03 (`dvmtemplate.py:171-179, 685-721, 723-766`)**:
  - `request_preload()` hands out waiting paused preloaded disposables to `@dispvm` callers (`90-default.policy:41,48,52,59,102,131,135`) without checking whether `prohibit-start` was set on the disposable template; `QubesVM.start()` (`qubes/vm/qubesvm.py:1413-1418`) returns early when `get_power_state() != "Halted"`, completely bypassing `prohibit-start`.
  - `on_dvmtemplate_property_changed` (`171-179`) skips `"default_dispvm"` (listed in `PRELOAD_OUTDATED_IGNORED_PROPERTIES`, `dispvm.py:37`), has no sibling handler for `domain-feature-set:*`/`domain-feature-delete:*`, and calls `refresh_outdated_preload()` (`685-721`) which relies solely on `DispVM.is_preload_outdated()` (`dispvm.py:449-481`). When `dvmtemplate` and its waiting preloaded `DispVM` both inherit a global or template default (`default_guivm`, `default_audiovm`, `default_kernel`, `default_netvm`, or `TemplateVM` properties forwarded by `TemplateVM.on_property_set_child` at `templatevm.py:164-184`), both dynamic getters evaluate to the new default, so `getattr(self, k) != getattr(appvm, k)` is `False` and the stale running preload is never refreshed.
  - Stock `r43` also lacks invalidation for `firewall-changed` and `domain-tag-add/delete` (known duplicate of `QubesOS/qubes-issues#11372` / PR `qubes-core-admin#1015`).
- Verified clean state-machine handlers: `on_domain_loaded` (`65-122`), `__on_domain_pre_start` (`124-143`), `on_dvmtemplate_remove_from_disk` (`145-160`), `on_dvmtemplate_domain_shutdown` (`162-169`), `on_feature_delete_preload_dispvm_max` (`205-217`), `on_feature_pre_set_preload_dispvm` (`271-330`, blocked from Admin API by `PROHIBITED_FEATURES`), `on_feature_set_preload_dispvm` (`332-352`), `__on_pre_set_dvmtemplate` (`354-385`), `__on_pre_del_dvmtemplate` (`387-397`, still fired by deprecated `property-pre-del:` in `qubes/__init__.py:330,359`), `__on_changed_dvmtemplate_icon` (`399-409`), `__on_pre_property_set_template` (`427-458`), `supports_preload` (`819-830`, `qubes.FeaturesRequest` only mutates `self.src`, never a disposable's template).
- Non-security latent bugs noted in `r43`:
  - `dvmtemplate.py:696-713` (`refresh_outdated_preload` with `skip_check=True`): assigns `outdated = self.dispvms` (an un-filtered generator yielding all disposables, not only preloads); line 709 exhausts the generator so line 712 builds `tasks = []`, stripping preloads from `preload-dispvm` without cleaning them up. No caller in `r43` passes `skip_check=True`; fixed in `r44` (commit `0127da52`).
  - `dvmtemplate.py:324` (`on_feature_pre_set_preload_dispvm`): `getattr(self.app.domains[qube], "template") != self` lacks a `None` default and raises `AttributeError` for `dom0`/TemplateVM/StandaloneVM; unreachable from guests due to `PROHIBITED_FEATURES`, fixed in `r44`.
  - `dvmtemplate.py:377-380,452-455`: trailing comma makes `msg` a 1-tuple instead of a string (fixed in `r44`).
  - `dvmtemplate.py:736` (`request_preload`): `self.app.domains[item]` lacks a membership check (`if item not in self.app.domains`), unlike `remove_preload_excess:815`.

## g. Network & firewall

`dvmtemplate.py` does not manipulate `nftables`, routing, or netvm interfaces directly. Its security interaction with networking/firewall is via preload invalidation (`dvmtemplate.py:171-179, 685-721, 723-766`):

- Stock `r43` does not refresh waiting preloaded disposables on `firewall-changed` (already tracked in `ADV:01-MEDIUM`, `ADV:49-MEDIUM`, `QubesOS/qubes-issues#11372`, PR `qubes-core-admin#1015`).
- Waiting preloaded disposables also retain stale `ipv6`, `net.fake-ip`, `net.fake-gateway`, `net.fake-netmask`, and `service.*` features, and are not discarded when `app.default_netvm` changes while both `dvmtemplate` and the preloaded `DispVM` inherit the default (covered under **LEAD Q43-D-0087-03**).

## h. Error paths & resource exhaustion

- **LEAD Q43-D-0087-01 (`dvmtemplate.py:219-269, 411-425, 460-476, 478-560`)**: Setting `preload-dispvm-max=10000` (unbounded) and `memory=1` (1 MiB) on a `backup-restore-in-progress` (or `admin-local-rwx`-managed) `dvmtemplate` causes `on_domain_preload_dispvm_used` to launch `O(10^4)` concurrent `DispVM.from_appvm(self, preload=True)` tasks in `asyncio.gather` (`dvmtemplate.py:555-560`; or unbounded `want_preload` if `qmemman_avail_mem_file` is missing at `536-538`). Before `dispvm.start()` fails on `backup-restore-in-progress`, `DispVM.gen_disposable` (`dispvm.py:831-840`) executes `add_new_vm` + `mark_preload` (`O(N^2 log N)` synchronous validation in `on_feature_pre_set_preload_dispvm:271-330` blocking `qubesd`) + `create_on_disk` (concurrent LVM/storage volume creation storm, with no `try/except` cleanup in `gen_disposable:836` if `create_on_disk` fails, leaking orphaned `DispVM`s in `app.domains` and `qubes.xml`) + `app.save()` + `_delete_domain()`, which inserts every deleted `dispid` into `app.domains._recent_dispids` (`qubes/app.py:457,570`) for **7 days** (`_no_dispid_reuse_period = 604800`), permanently breaking all disposable creation system-wide (`LookupError` in `get_new_unused_dispid`, `qubes/app.py:614-635`) until `qubesd` is restarted.
- **LEAD Q43-D-0087-02 (`dvmtemplate.py:181-203, 516-517`)**: Non-finite `preload-dispvm-delay` (`inf`, `-inf`, `nan`) causes `await asyncio.sleep(abs(delay))` to hang indefinitely, leaking immortal `asyncio` tasks and VM object references in `qubesd`.
- `dvmtemplate.py:555-560`: `asyncio.gather` runs without `return_exceptions=True`; if one task raises (e.g., `LookupError` when `dispid`/`qid` space fills), `gather` aborts early while sibling tasks keep running in the background.

## i. Historical QSB & duplicate check

Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:

- **QSB-047 (2019)**, **QSB-066 (2021)**, **QSB-118 (2026)**: Checked; unrelated mechanisms (default DispVM netvm, libvirt XML injection, `qvm-copy-to-vm` error reporting).
- **`ADV:01-MEDIUM` / `ADV:49-MEDIUM` / `QubesOS/qubes-issues#11372` / PR `qubes-core-admin#1015`**: Already reported stale `firewall.rules` and `tags` on waiting preloaded disposables (still present in stock `r43`).
- **`ADV:02-MEDIUM` / `RETRACTED-03-HIGH` / `ADV:20-MEDIUM-OPTIN` (`H02-05`) / `WORKAROUNDS.md:553`**: Reported leftover `backup-restore-mgmt` tag (`#11358`/`#1032`) and retracted `H02-05` (which claimed a preloaded disposable boots *during* paranoid restore, refuted because `BackupRestoreExtension.on_domain_pre_start` blocks `dispvm.start()`), noting only post-restore boot after `finalize_tags()`. **Did NOT report** the in-restore unbounded `preload-dispvm-max` + `memory=1` dom0 `qubesd` DoS, storage creation storm, orphaned-VM error path, and 7-day system-wide `dispid` exhaustion (**LEAD Q43-D-0087-01** is **NEW**), nor the non-finite `preload-dispvm-delay` immortal task leak (**LEAD Q43-D-0087-02** is **NEW**).
- **`EXP-U7` finding-02 (`proofs/QubesOS__qubes-core-admin__preload-keeps-old-features`, tracker-only `bug:low`, not filed upstream)**: Previously documented general feature changes and `default_dispvm` remaining stale on waiting preloaded disposables. **Did NOT cover** `prohibit-start` bypass via `request_preload()` / `QubesVM.start()` early return, nor the dynamic-default blind spot when global `default_guivm`/`default_audiovm`/`default_kernel`/`default_netvm` or `TemplateVM` properties change (**LEAD Q43-D-0087-03** is **partially new / partially tracker-only duplicate**, explicitly split in `FINDINGS.md`).
- **`AUDIT:exp-u36-2026-12-14`** (`r44` deferred template changes, `#11418`/`#1041`) and **`AUDIT:tor-browser-preloaded-freeze-2026-12-18`**: Checked; distinct issues.
- **Upstream `r44` commit `0127da52`**: Already fixed the latent `refresh_outdated_preload(skip_check=True)` generator exhaustion bug in `r44`.
