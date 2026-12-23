# Bug-Class Sweep Checklist - Q44-G-0140

Target: `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:1-870` (tree `r44`, class `G`, 35 functions, 870 lines)
Comparison tree: `r43` (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:1-830`, 34 functions)

## (a) C Memory and Integer Safety (Numeric, Float, and Bounds Safety in Python)
- Checked `dvmtemplate.py:181-203` (`on_feature_pre_set_preload_dispvm_delay`) and `619-628` (`get_feat_preload_delay`):
  - Parses user/admin-supplied feature text with bare `float(value)` without `math.isfinite()` or range bounds. Accepts `"nan"`, `"inf"`, `"-inf"`, and `"1e308"` (all printable ASCII passing `qubes/api/admin.py:1552`). Found: **LEAD Q44-G-0140-02**.
- Checked `dvmtemplate.py:219-246` (`on_feature_pre_set_preload_dispvm_max`) and `653-684` (`get_feat_global_preload_max`, `get_feat_preload_max`):
  - Validates `value.isdigit()` with no upper bound. Admin API (`qubes/api/admin.py:1545-1555`) enforces printable ASCII (`[\x20-\x7E]*`), so non-ASCII Unicode digits like `\u00b2` (which pass `str.isdigit()` and fail `int()`) cannot reach `on_feature_pre_set_preload_dispvm_max` over Admin API, though direct Python/dom0 API callers could still pass non-ASCII digits. Unbounded ASCII integers (e.g., `"9999"` or `"100000"`) are accepted and feed directly into `on_domain_preload_dispvm_used`. Found: **LEAD Q44-G-0140-01**.
- Checked `dvmtemplate.py:570-585` (`on_domain_preload_dispvm_used`):
  - `available_memory = max(0, int(file.read()) - self.get_feat_preload_threshold())`, `memory = getattr(self, "memory", 0) * 1024**2`, `unrestricted_preload = int(available_memory / memory)`.
  - Verified `QubesVM.memory` (`qubes/vm/qubesvm.py:110-118, 859-862`) uses `_setter_positive_int`, which prevents `memory == 0` (`ZeroDivisionError`), but permits `memory = 1` (1 MiB), inflating `unrestricted_preload` to `available_memory / 1 MiB` (10,000+ on a typical host). On `FileNotFoundError`, `can_preload = want_preload` removes all memory capping. Found: **LEAD Q44-G-0140-01**.
- Checked `dvmtemplate.py:630-640` (`get_feat_preload_threshold`): reads dom0-only feature `preload-dispvm-threshold` (validated via `isdigit()` in `qubes/vm/adminvm.py:439`), converts to bytes. Clean.

## (b) Shared Memory and Double-Fetch / TOCTOU Races
- Checked `dvmtemplate.py:517-600` (`on_domain_preload_dispvm_used`):
  - Single-threaded asyncio concurrency check: `DispVM.gen_disposable` (`qubes/vm/dispvm.py:1033-1038`) calls `app.add_new_vm` and `dispvm.mark_preload()` synchronously before the first `await dispvm.create_on_disk()`. Therefore, concurrent callers waking from `asyncio.sleep()` see updated `len(self.get_feat_preload())` once `mark_preload()` runs; however, within a single invocation `asyncio.gather(*[DispVM.from_appvm(self, preload=True) for _ in range(can_preload)])` launches up to `can_preload` concurrent VM creations simultaneously, and repeated `admin.vm.feature.Set +preload-dispvm-max` calls fire concurrent unthrottled `ensure_future` tasks while failed starts delete domains and reset `len(preload-dispvm)` back to 0. Found: **LEAD Q44-G-0140-01**.
- Checked `dvmtemplate.py:124-143` (`__on_domain_pre_start`) and `qubes/storage/__init__.py:839-863`:
  - Checks `vol.snapshots_disabled` and `vm.is_running()` for `vm in self.dispvms`. Because `QubesVM.startup_lock` is per-VM (not shared across template and derived disposables), there is a narrow local async window if dom0 starts a `snapshots_disabled` disposable template at the exact instant a disposable starts; `snapshots_disabled` is opt-in (`revisions_to_keep = -1`), and `storage.start()` re-checks `vol.source.is_running()` before attaching. Noted as non-default race, no lead filed.
- Checked `dvmtemplate.py:725-755` (`refresh_outdated_preload`):
  - Iterates `self.dispvms` and checks `qube.is_preload` (`dispvm.py:596`: `self.name in preload_dispvm or self.preload_requested`). If a preloaded disposable was just claimed (`preload_requested=True`) and is awaiting `get_preload()`, a simultaneous `refresh_outdated_preload()` can schedule `cleanup()` on that in-flight disposable (local reliability race only, no cross-boundary privilege gain).
- Checked `dvmtemplate.py:757-800` (`request_preload`):
  - Line 769 indexes `self.app.domains[item]` without verifying `item in self.app.domains` (unlike `on_domain_loaded:79`, `on_feature_set_preload_dispvm:391`, and `remove_preload_excess:849`). Because `DispVM._delete_domain()` and `on_domain_remove_from_disk` call `_preload_cleanup()`, normal paths keep the list synchronized; an abnormal dom0 removal could leave a dangling name causing `KeyError` until `qubesd` restart. Non-security reliability note.

## (c) Path, Filename, and Filesystem Safety
- Checked `dvmtemplate.py:44-51` (`icon`): concatenates `"templatevm-" + self.label.name`; `label.name` is validated against `app.labels` (`validate_label_name` allows only safe label characters). Clean.
- Checked `dvmtemplate.py:570-575`: opens constant path `qubes.config.qmemman_avail_mem_file` (`/var/run/qubes/qmemman-avail-mem`, dom0 root-owned). No attacker-controlled path components anywhere in `dvmtemplate.py`. Clean.
- Checked `dvmtemplate.py:145-160` (`on_dvmtemplate_remove_from_disk`): calls `disp.cleanup()` on dom0 `DispVM` objects only. Clean.

## (d) Protocol Framing and Escaping
- Checked space-delimited `preload-dispvm` serialization/deserialization at `dvmtemplate.py:77-85`, `272-332`, `373-393`, `642-651`, `802-822`, `824-851`:
  - `qubes.vm.validate_name` forbids spaces in VM names; `on_feature_pre_set_preload_dispvm` rejects duplicates, empty tokens from double spaces (not in `self.app.domains`), non-domains, and domains whose `get_active_template` != `self`.
  - External modification via Admin API is blocked by `PROHIBITED_FEATURES` (`qubes/ext/admin.py:32-34`), and `qubes/backup.py:861` strips `preload-dispvm`, `preload-dispvm-completed`, and `preload-dispvm-in-progress` on backup. Clean.
- Checked log formatting at `dvmtemplate.py:538-547`, `816-821`, `841-846`:
  - Builds `event_log` with `%` interpolation then calls `self.log.info(event_log)` with no positional `*args`. In Python `logging`, `%` formatting is skipped when `args` is empty, so `%` characters inside `reason` or strings cannot trigger format-string exceptions. Clean.

## (e) Command and Option Injection
- Checked all 870 lines of `dvmtemplate.py`: no `subprocess`, `os.system`, `popen`, `eval`, `exec`, shell commands, or environment variable manipulation. All external effects go through `qubesd` Python APIs (`DispVM.from_appvm`, `cleanup`, `fire_event*`). Clean.

## (f) Policy, Authorization, and State Machine
- Checked `dvmtemplate.py:219-270`, `459-473`, `495-515`, `517-600` against `qubes-rpc-policy/85-admin-backup-restore.policy`, `qubes/ext/admin.py`, and `qubes/ext/backup_restore.py`:
  - `85-admin-backup-restore.policy:5-6,18,20` grants `@tag:backup-restore-mgmt` `admin.vm.Create.AppVM`, `Create.StandaloneVM`, `admin.vm.feature.Set *`, and `admin.vm.property.Set *` on `@tag:backup-restore-in-progress`, while intentionally omitting `admin.vm.CreateDisposable` and `admin.vm.Start`.
  - `PROHIBITED_FEATURES` (`ext/admin.py:30-35`) omits `preload-dispvm-max` and `preload-dispvm-delay`; `PROHIBITED_PROPERTIES` (`ext/admin.py:37-40`) omits `template_for_dispvms` and `memory`.
  - `on_feature_set_preload_dispvm_max`, `__on_set_dvmtemplate`, `__on_property_set_template`, and `on_domain_preload_dispvm_used` perform no check for `"backup-restore-in-progress" in self.tags` and no authorization check for `CreateDisposable`/`Start`. Setting `preload-dispvm-max` or `template_for_dispvms=True` triggers immediate internal `DispVM` creation and startup in `qubesd`. Found: **LEAD Q44-G-0140-01**.
- Checked `dvmtemplate.py:334-371` (`on_feature_pre_set_ephemeral_storage`, `on_feature_set_ephemeral_storage`) with `dispvm.py:417, 506, 615` (new in `r44`):
  - `DispVM._update_ephemeral_storage` (`dispvm.py:506`) checks `self.features.check_with_template("ephemeral-storage", False)`, so `ephemeral-storage` inherits from the underlying `TemplateVM`. However, `on_feature_set_ephemeral_storage` only handles `DVMTemplateMixin` (not `TemplateVM`), and `DispVM.is_preload_outdated()` (`dispvm.py:615-617`) checks only `appvm.features.get("ephemeral-storage", False)`. Waiting preloads miss TemplateVM-level `ephemeral-storage=1` (staying non-ephemeral), and preloads created after TemplateVM-level `ephemeral-storage=1` are falsely flagged outdated on every request. Found: **LEAD Q44-G-0140-03**.
- Checked `dvmtemplate.py:171-179`, `725-800` (`on_dvmtemplate_property_changed`, `refresh_outdated_preload`, `request_preload`):
  - Waiting preloaded disposables are not refreshed or rejected when the disposable template's firewall rules, tags, non-ephemeral features, or `default_dispvm` change. Found: **LEAD Q44-G-0140-04** (already reported upstream in `#11372`/`#1015` and tracker `preload-keeps-old-features`, unpatched in `r44`).
- Checked `dvmtemplate.py:395-445` (`__on_pre_set_dvmtemplate`):
  - `qube_props = ["default_dispvm", "management_dispvm", "template"]` omits `"active_template"`, allowing `template_for_dispvms` to be disabled while a running named disposable still uses `self` as `active_template` after a deferred template change. Verified `app.py:1954` (`vm_remove`) checks all VMProperties (including `active_template`), and `__on_domain_pre_start` still guards `snapshots_disabled` without checking `template_for_dispvms`. Minor functional inconsistency, not a security defect.
- Checked `dvmtemplate.py:475-515` (`__on_pre_property_set_template`, `__on_property_set_template`):
  - `__on_pre_property_set_template` is a dead no-op in `r44`. In `__on_property_set_template`, returning early when `self.is_running()` defers preload replacement until shutdown (`on_dvmtemplate_domain_shutdown`), where `exp-u36` Finding 2 (`dispvm.py:425-439` copying `active_template` onto a new `DispVM`) is the known `qubes.xml` corruption bug (outside `dvmtemplate.py`, already documented in `AUDIT:exp-u36-2026-12-14`).
- Checked `dvmtemplate.py:853-870` (`supports_preload`) with `ext/supported_features.py:76-106`:
  - Although `ext/supported_features.py:supported_rpc` lacks a `template` guard so an AppVM can call `qubes.FeaturesRequest` for `supported-rpc.*`, it only sets `True` or deletes keys on the AppVM itself (never writing `""`), so `check_with_template` still resolves TemplateVM-advertised RPCs, and spoofing support on an AppVM only affects its own disposables' preload timeout. Clean.

## (g) Network and Firewall
- `dvmtemplate.py` contains no nftables/iptables/vif/routing rules directly.
- Checked interaction with disposable firewall inheritance: `DispVM.__init__` (`dispvm.py:441`) clones `template.firewall` at preload creation time, while `dvmtemplate.py:171-179, 725-800` does not watch `firewall-changed` or verify firewall parity on `request_preload()`. Covered under **LEAD Q44-G-0140-04** (already reported in `QubesOS/qubes-issues#11372` / `QubesOS/qubes-core-admin#1015`).

## (h) Error Paths and Resource Exhaustion
- Checked `dvmtemplate.py:219-270, 517-600`:
  - Setting `memory=1` MiB + `preload-dispvm-max=9999` causes `on_domain_preload_dispvm_used` to launch thousands of concurrent `DispVM.from_appvm(self, preload=True)` tasks via `asyncio.gather` (or full `want_preload` if `qmemman-avail-mem` is absent). Each failed start during paranoid restore still creates volumes (`create_on_disk()`), rewrites `qubes.xml` (`app.save()`), and locks its `dispid` in `app.domains._recent_dispids` (`qubes/app.py:734, 847`) for 7 days (`max_dispid = 10000`), causing dom0 I/O/LVM/`qubesd` exhaustion and a 7-day system-wide unnamed DisposableVM DoS. Repeated `admin.vm.feature.Set +preload-dispvm-max` calls enqueue unlimited concurrent `ensure_future` tasks. Found: **LEAD Q44-G-0140-01**.
- Checked `dvmtemplate.py:181-203, 556-557, 619-628`:
  - Setting `preload-dispvm-delay` to `"inf"`, `"-inf"`, `"nan"`, or `"1e308"` parks `await asyncio.sleep(abs(delay))` indefinitely inside `qubesd`, leaking tasks and references and wedging preload refills. Found: **LEAD Q44-G-0140-02**.
- Checked `dvmtemplate.py:559-564` and `824-851` (`remove_preload_excess`):
  - `on_domain_preload_dispvm_used:560` calls `remove_preload_excess(reason="there may be absent qubes")`, but `remove_preload_excess` only slices `old_preload[max_preload:]` and does not prune absent domains within `old_preload[:max_preload]`. Minor logic/comment mismatch, no cross-boundary trigger.
- Checked `dvmtemplate.py:118` (`on_domain_loaded`): calls `asyncio.ensure_future(dispvm.cleanup())`; safe inside running `qubesd` event loop (offline CLI tools pass `offline_mode=True` which skips line 99). Clean.

## (i) Historical QSB and Duplicate Check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-047` (disposable `netvm` defaults): unrelated to `dvmtemplate.py` handlers, fixed upstream.
  - `ADV:01-MEDIUM`, `ADV:49-MEDIUM`, `QubesOS/qubes-issues#11372`, `QubesOS/qubes-core-admin#1015`: already report stale firewall rules and tags on waiting preloaded disposables (`LEAD Q44-G-0140-04`); still unpatched in `trees/r44` and `trees/r43`.
  - `ref/tracker/proofs/QubesOS__qubes-core-admin__preload-keeps-old-features/README.md`: already records stale features and `default_dispvm` on waiting preloaded disposables (`LEAD Q44-G-0140-04`); still unpatched in `trees/r44` and `trees/r43`.
  - `ref/tracker/verification/adversarial-review/third-pass/h02-qrexec-policy-result.json`, `h05b-backup-restore-result.json`, `v05b-backup-restore-verdict.json`: previously noted paranoid-restore / normal-restore post-restore hidden DispVM auto-boot via `preload-dispvm-max` (never filed upstream in `history.tsv`/`submissions.md`); did NOT identify `memory=1` amplification, unbounded `preload-dispvm-max` during-restore `create_on_disk()` storm, 7-day `_recent_dispids` system-wide exhaustion, `StandaloneVM` self-sufficiency, or delegated limited-AdminVM `CreateDisposable`/`Start` bypass (**LEAD Q44-G-0140-01**).
  - `AUDIT:exp-u36-2026-12-14` (`disposable-copies-active-template`): already records R4.4 `qubes.xml` corruption when spawning a disposable from a running dvmtemplate with a pending template change (root cause in `dispvm.py:425-439`, outside this chunk).
  - `ADV:02-MEDIUM`, `ADV:67-LOW`, `QubesOS/qubes-issues#11414`, `QubesOS/qubes-core-admin#1032/#1033`, `qubes-core-admin-client#543`: cover paranoid-restore tags, `sriov-pool`, and `default_dispvm`, not `dvmtemplate.py` resource/`dispid` exhaustion or `preload-dispvm-delay` `nan`/`inf`.
  - **New findings with zero prior reports**: `LEAD Q44-G-0140-01` (during-restore `memory=1` + unbounded `preload-dispvm-max` concurrent LVM/`qubes.xml` storm & 7-day `dispid` exhaustion + delegated `CreateDisposable`/`Start` bypass), `LEAD Q44-G-0140-02` (`preload-dispvm-delay` non-finite float `asyncio.sleep` hang), and `LEAD Q44-G-0140-03` (R4.4 TemplateVM `ephemeral-storage` preload mismatch).
