# Security Audit Findings — Chunk Q43-D-0087

Target chunk: `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:1-830` (`r43`, class `R43D`).

---

## LEAD Q43-D-0087-01 | qubes-core-admin/qubes/vm/mix/dvmtemplate.py:478 | Unbounded `preload-dispvm-max` with low `memory` triggers parallel DispVM storm, `qubesd` DoS, and 7-day system-wide `dispid` exhaustion during paranoid backup restore or from delegated Admin API

### Trust boundary and call chain

- **Trust boundary 1 (default Qubes OS paranoid backup restore)**: Untrusted backup archive / compromised paranoid-restore disposable (`@tag:backup-restore-mgmt`) -> **dom0 (`qubesd`)** (system-wide availability impact across all qubes).
- **Trust boundary 2 (delegated local Admin API)**: Compromised domain with `admin-local-rwx` over its own subset of qubes -> **dom0 (`qubesd`)** (system-wide availability impact across qubes outside its delegated scope).

Exact call chain:
1. Default policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5,15,17` grants `@tag:backup-restore-mgmt`:
   - `admin.vm.Create.AppVM * @tag:backup-restore-mgmt dom0 allow target=dom0`
   - `admin.vm.feature.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`
   - `admin.vm.property.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`
2. `qubes-core-admin/qubes/ext/admin.py:30-35` (`PROHIBITED_FEATURES`) blocks only `deferred-netvm-original`, `preload-dispvm`, `preload-dispvm-completed`, and `preload-dispvm-in-progress`; `preload-dispvm-max` is allowed.
3. `qubes-core-admin/qubes/api/admin.py:297-319` (`admin.vm.property.Set`) sets `template_for_dispvms=True` and `memory=1` (1 MiB, accepted by `_setter_positive_int` at `qubes-core-admin/qubes/vm/qubesvm.py:101-109, 779-782`) on the newly created `backup-restore-in-progress` AppVM (whose template provides `qrexec=1` and `supported-rpc.qubes.WaitForRunningSystem=1`).
4. `qubes-core-admin/qubes/api/admin.py:1176-1193` (`admin.vm.feature.Set`) sets `preload-dispvm-max` to a large integer (e.g. `10000` or `999999`) -> `DVMTemplateMixin.on_feature_pre_set_preload_dispvm_max` (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:219-245`) accepts any ASCII digit string with no upper bound -> `DVMTemplateMixin.on_feature_set_preload_dispvm_max` (`dvmtemplate.py:247-269`) immediately schedules `self.fire_event_async("domain-preload-dispvm-start", reason=reason)` (alternate/repeatable triggers: `DVMTemplateMixin.__on_set_dvmtemplate` at `dvmtemplate.py:411-425` and `DVMTemplateMixin.__on_property_set_template` at `dvmtemplate.py:460-476`).
5. `DVMTemplateMixin.on_domain_preload_dispvm_used` (`dvmtemplate.py:478-560`) computes `can_preload = min(int(available_memory / (self.memory * 1024**2)), want_preload)` (or unbounded `want_preload` if `qmemman_avail_mem_file` is absent) and calls `await asyncio.gather(*[DispVM.from_appvm(self, preload=True) for _ in range(can_preload)])`.
6. `DispVM.from_appvm` -> `DispVM.gen_disposable` (`qubes-core-admin/qubes/vm/dispvm.py:818-842`) executes `app.add_new_vm()` (allocating QIDs and dispids via `VMCollection.get_new_unused_dispid` at `qubes-core-admin/qubes/app.py:614-635`), `dispvm.mark_preload()` (`dispvm.py:844-854`, invoking `on_feature_pre_set_preload_dispvm` at `dvmtemplate.py:271-330` on every append), `await dispvm.create_on_disk()`, and `app.save()` **before** `await dispvm.start()` (`dispvm.py:840`) ever triggers `BackupRestoreExtension.on_domain_pre_start` (`qubes-core-admin/qubes/ext/backup_restore.py:33-40`).
7. When `dispvm.start()` fails on `backup-restore-in-progress`, `DispVM.start` (`dispvm.py:1002-1010`) calls `self._delete_domain()` -> `del self.app.domains[self]` (`qubes-core-admin/qubes/app.py:560-570`), recording every deleted `dispid` in `app.domains._recent_dispids` for `_no_dispid_reuse_period = 7 * 24 * 60 * 60` seconds (`qubes-core-admin/qubes/app.py:457`).

### Attacker control, vulnerable code, and failure mode

The attacker controls `template_for_dispvms`, `memory` (down to `1` MiB), `preload-dispvm-max` (any ASCII digit string), and the number of AppVMs / trigger toggles during paranoid backup restore (or on delegated `admin-local-rwx` VMs).

Vulnerable code (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:241-245, 260-269, 414-425, 465-476, 524-560`):

```python
        value = value or "0"
        if not value.isdigit():
            raise qubes.exc.QubesValueError(
                "Invalid preload-dispvm-max value: not a digit"
            )
```

```python
        if value == oldvalue:
            return
        if not getattr(self, "template_for_dispvms"):
            return
        if self.is_global_preload_set():
            return
        reason = "local feature was set to " + repr(value)
        asyncio.ensure_future(
            self.fire_event_async("domain-preload-dispvm-start", reason=reason)
        )
```

```python
        max_preload = self.get_feat_preload_max()
        want_preload = max_preload - len(self.get_feat_preload())
        if want_preload <= 0:
            self.log.info("Not preloading due to limit hit")
            return

        avail_mem_file = qubes.config.qmemman_avail_mem_file
        try:
            with open(avail_mem_file, "r", encoding="ascii") as file:
                available_memory = max(
                    0, int(file.read()) - self.get_feat_preload_threshold()
                )
        except FileNotFoundError:
            can_preload = want_preload
            self.log.warning("File containing available memory was not found")
        else:
            memory = getattr(self, "memory", 0) * 1024**2
            unrestricted_preload = int(available_memory / memory)
            can_preload = min(unrestricted_preload, want_preload)
            ...
        self.log.info("Preloading '%d' qube(s)", can_preload)
        await asyncio.gather(
            *[
                qubes.vm.dispvm.DispVM.from_appvm(self, preload=True)
                for _ in range(can_preload)
            ]
        )
```

What goes wrong:
1. **Immediate in-restore bypass of `backup-restore-in-progress` isolation**: Even though `BackupRestoreExtension.on_domain_pre_start` prevents the created disposables from booting, `on_domain_preload_dispvm_used` creates thousands of `DispVM`s in parallel before `start()` is reached. With `memory=1` MiB on a 16 GiB host (~10-14 GiB available), a single `admin.vm.feature.Set +preload-dispvm-max` call with `10000` computes `can_preload >= 10000`.
2. **Synchronous `qubesd` event-loop lockup (`O(N^2 log N)`)**: Before the first `await dispvm.create_on_disk()` yields, every coroutine runs `app.add_new_vm()` + `dispvm.mark_preload()`, rewriting `appvm.features["preload-dispvm"]` and invoking `on_feature_pre_set_preload_dispvm` (`dvmtemplate.py:271-330`) on a growing list of 1..N names (`sorted()`, `set()`, membership checks) synchronously on the single-threaded `qubesd` event loop.
3. **Persistent 7-day system-wide `dispid` exhaustion**: `qubes.config.max_dispid` is `10000` (`qubes/config.py:97`), and `VMCollection.get_new_unused_dispid()` (`qubes/app.py:614-635`) only attempts `int(10000**0.5) = 100` random draws while excluding `_recent_dispids` for 7 days (`_no_dispid_reuse_period = 604800`, `qubes/app.py:457,570`). Exhausting the `dispid` pool breaks `DispVM` creation for **all** qubes and dom0 (`LookupError`) for 7 days until `qubesd` is restarted.
4. **Dom0 storage / `qubes.xml` storm and orphaned domains**: Thousands of concurrent `create_on_disk()` calls (LVM thin snapshots / file-reflink clones) and `app.save()` writes thrash dom0 storage; if `create_on_disk()` fails under load (e.g., `EMFILE` or LVM pool pressure), `DispVM.gen_disposable` (`dispvm.py:836`) has no `try/except` rollback, leaving orphaned `DispVM` objects occupying QIDs/dispids in `app.domains` and saved into `qubes.xml` by sibling tasks.
5. **Amplification for delegated `admin-local-rwx` qubes**: On a non-restore domain (no `backup-restore-in-progress` tag), `dispvm.start()` is not blocked at all, causing `qubesd` to attempt booting thousands of Xen domains simultaneously.

### Preconditions and unverified assumptions

- Under Qubes OS defaults, requires the user to restore an untrusted backup in `--paranoid-mode` (`qvm-backup-restore --paranoid-mode`, which spawns `@tag:backup-restore-mgmt` governed by `85-admin-backup-restore.policy`), OR an opt-in delegated `admin-local-rwx` policy granting a non-dom0 qube write access to a subset of VMs.
- Unverified assumption: whether stock `qubesadmin/backup/restore.py` (located outside the `r43`/`r44` repos in `trees/`) forwards `memory=1`, `template_for_dispvms=True`, and `preload-dispvm-max=10000` passively from a crafted backup `qubes.xml` without needing code execution inside `disp-backup-restore`. Even if the client filters or orders them differently, a compromised `disp-backup-restore` (the exact threat model of `--paranoid-mode`) directly invokes the allowed Admin API calls under `85-admin-backup-restore.policy:5,15,17`.

### Decisive observation for verification

With a throwaway AppVM tagged `backup-restore-in-progress` (using a template with `qrexec=1` and `supported-rpc.qubes.WaitForRunningSystem=1`), set `template_for_dispvms=True`, `memory=1`, and `preload-dispvm-max=50` (bounded safe test value, rather than 10,000) via `admin.vm.property.Set` / `admin.vm.feature.Set` from a test caller with `85-admin-backup-restore.policy` rights. Observe:
- Before fix: `qubesd` immediately logs `"Preloading '50' qube(s)"`, invokes `add_new_vm` + `create_on_disk` + `app.save` 50 times in parallel before `BackupRestoreExtension.on_domain_pre_start` rejects `start()`, and inserts 50 new entries into `app.domains._recent_dispids` (and on `preload-dispvm-max` >= `max_dispid`, `get_new_unused_dispid()` raises `LookupError` for subsequent unrelated disposable requests).
- After fix (checking `backup-restore-in-progress` before preloading, capping `preload-dispvm-max`, and enforcing a sane concurrency/minimum-memory floor): `admin.vm.feature.Set +preload-dispvm-max` either rejects the out-of-range/in-restore value or schedules zero preloads (`0` `DispVM`s created, `0` `create_on_disk` calls, `0` entries added to `_recent_dispids`).

### Duplicate check

- **NEW.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:20-MEDIUM-OPTIN` (`H02-05` retraction, lines 254-270) tested only `preload-dispvm-max=1` and concluded `backup-restore-in-progress` prevented impact during restore, noting only post-restore boot after `finalize_tags()` (`WORKAROUNDS.md:553`).
  - `ADV:02-MEDIUM` (`#11358`, `#1032`) covered leftover `backup-restore-mgmt` tags, not preload DoS or `dispid` exhaustion.
  - Neither `history.tsv` nor `ref/tracker/` reports the in-restore unbounded `preload-dispvm-max` + `memory=1` `qubesd` DoS, storage creation storm, orphaned-domain leak on `create_on_disk` error, or 7-day system-wide `dispid` exhaustion.

### Other tree (`r44`) check

**Present in `r44`.** `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/vm/mix/dvmtemplate.py` has the exact same unbounded validation and unguarded preload spawn at lines `219-270`, `411-476`, and `520-600`, `qubes/ext/admin.py:30-35` still omits `preload-dispvm-max`, and `qubes-rpc-policy/85-admin-backup-restore.policy:18,20` still grants `admin.vm.feature.Set *` and `admin.vm.property.Set *` on `@tag:backup-restore-in-progress`.

### Cross-repo variant check (`qubesidx.py`)

Checked `qubesidx.py similar` on `on_feature_pre_set_preload_dispvm_max` and `on_domain_preload_dispvm_used`, and `qubesidx.py query --tree r43 'domain-feature-pre-set isdigit unbounded integer validation preload spawn'`:
- `qubes-core-admin/qubes/vm/adminvm.py:444-467` (`AdminVM.on_feature_pre_set_preload_dispvm_max`): delegates to `default_dispvm`'s `domain-feature-pre-set:preload-dispvm-max` (no upper bound; also skips validation entirely if `app.default_dispvm` is `None`); dom0/admin-global-rwx only.
- `qubes-core-admin/qubes/vm/adminvm.py:383-400` (`AdminVM.on_feature_pre_set_preload_dispvm_threshold`): `value.isdigit()` with no upper bound; dom0/admin-global-rwx only.
- `qubes-core-admin/qubes/vm/dispvm.py:818-842` (`DispVM.gen_disposable`): companion error-path gap (missing `try/except` rollback on `create_on_disk()` failure after `add_new_vm()` + `mark_preload()`).

### Confidence

**High.** Every step of the policy rule, feature/property validation, memory arithmetic, `asyncio.gather` fan-out, `DispVM.gen_disposable` ordering before `domain-pre-start`, and `_recent_dispids` 7-day retention was directly verified in `r43` and `r44` source code.

---

## LEAD Q43-D-0087-02 | qubes-core-admin/qubes/vm/mix/dvmtemplate.py:181 | Non-finite `preload-dispvm-delay` (`nan`, `inf`, `-inf`) causes immortal `asyncio.sleep` task leaks in `qubesd`

### Trust boundary and call chain

- **Trust boundary**: `@tag:backup-restore-mgmt` (`85-admin-backup-restore.policy:15`) or delegated `admin-local-rwx` qube -> **dom0 (`qubesd`)**.

Exact call chain:
1. Caller invokes `admin.vm.feature.Set +preload-dispvm-delay` (`qubes-core-admin/qubes/api/admin.py:1176-1193`) with pure ASCII payload `"inf"`, `"-inf"`, or `"nan"` (passes `[\x20-\x7E]*` regex at `api/admin.py:1184`; not blocked by `PROHIBITED_FEATURES` at `qubes/ext/admin.py:30-35`).
2. `DVMTemplateMixin.on_feature_pre_set_preload_dispvm_delay` (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:181-203`) validates only `float(value)`, accepting `nan`, `inf`, and `-inf`.
3. When the disposable template later replenishes preloads via `DVMTemplateMixin.fill_preload_gap` (`dvmtemplate.py:562-577`, where `max(5, float("inf")) == inf`) or `DispVM.use_preload` (`qubes-core-admin/qubes/vm/dispvm.py:924-931`, where both `nan` and `inf` are passed directly), `DVMTemplateMixin.on_domain_preload_dispvm_used` (`dvmtemplate.py:516-517`) executes `await asyncio.sleep(abs(delay))`.

### Attacker control, vulnerable code, and failure mode

The attacker controls the ASCII string stored in `preload-dispvm-delay`.

Vulnerable code (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:194-203` and `516-517`):

```python
        if value == oldvalue:
            return
        if not value:
            value = "0"
        try:
            float(value)
        except ValueError:
            raise qubes.exc.QubesValueError(
                "Invalid preload-dispvm-delay value: not an integer or float"
            )
```

```python
        if delay:
            await asyncio.sleep(abs(delay))
```

What goes wrong:
- In Python 3 `asyncio`, both `await asyncio.sleep(abs(float("inf")))` and `await asyncio.sleep(abs(float("nan")))` never wake up (verified directly on this host's Python 3 runtime).
- Preload replenishment for the disposable template stalls permanently, and every subsequent `fill_preload_gap` (for `inf`/`-inf`) or `use_preload` (for `nan`/`inf`/`-inf`) spawns another uncollectible `asyncio.Task` in `qubesd` holding references to the `AppVM` and `DispVM` objects.

### Preconditions and unverified assumptions

- Requires either a restored qube from a `--paranoid-mode` backup (`85-admin-backup-restore.policy:15`) that is later used as a disposable template (and has preloading triggered), or a delegated `admin-local-rwx` qube setting `preload-dispvm-delay` on a disposable template it can modify.
- Negative finite numbers are intentional (`fill_preload_gap:568` and `dispvm.py:925` treat `delay < 0` as "refill only when queue is empty", then sleep `abs(delay)`); only non-finite (`nan`/`±inf`) and unreasonably huge finite values are invalid.

### Decisive observation for verification

Set `preload-dispvm-delay` on a test disposable template to `"inf"` and `"nan"` via `admin.vm.feature.Set`.
- Before fix: both values are accepted and stored without error; invoking `on_domain_preload_dispvm_used(..., delay=appvm.get_feat_preload_delay())` never completes and leaves a live sleeping task in `asyncio.all_tasks()`.
- After fix (requiring `math.isfinite(val)` and a reasonable upper bound in both `DVMTemplateMixin.on_feature_pre_set_preload_dispvm_delay` and `AdminVM.on_feature_pre_set_preload_dispvm_delay`): `"inf"`, `"-inf"`, and `"nan"` are rejected with `QubesValueError`.

### Duplicate check

- **NEW.** Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: `WORKAROUNDS.md:554` lists `admin.vm.feature.Set +preload-dispvm-delay` in a broad paranoid-restore deny policy, but neither `history.tsv` nor `ref/tracker/` reports the missing `math.isfinite()` validation or immortal `asyncio.sleep(nan/inf)` task leak.

### Other tree (`r44`) check

**Present in `r44`.** Identical code in `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/vm/mix/dvmtemplate.py:181-203` and `556-557`.

### Cross-repo variant check (`qubesidx.py`)

Checked `qubesidx.py similar` on `on_feature_pre_set_preload_dispvm_delay` and `qubesidx.py query --tree r43 'float value feature pre-set asyncio sleep nan inf delay'`:
- **Sibling variant found**: `qubes-core-admin/qubes/vm/adminvm.py:402-424` (`AdminVM.on_feature_pre_set_preload_dispvm_delay`) has the exact same bare `float(value)` check without `math.isfinite()`. If set on `dom0`, `check_with_adminvm` propagates `nan`/`inf` to every disposable template without a local override.
- `qubes-core-admin/qubes/vm/qubesvm.py:2927-2940` (`QubesVM.delay`): internal helper taking caller-supplied `delay` (all internal callers pass constant integers).

### Confidence

**Medium.** The missing `math.isfinite()` check and permanent `asyncio.sleep` hang are 100% confirmed, while cross-boundary impact under Qubes OS defaults is bounded because it requires a paranoid-restored qube to later be used as a disposable template (or an opt-in `admin-local-rwx` policy).

---

## LEAD Q43-D-0087-03 | qubes-core-admin/qubes/vm/mix/dvmtemplate.py:723 | Waiting preloaded disposables bypass template `prohibit-start`, ignore global/template dynamic default changes, and keep stale features / `default_dispvm`

### Trust boundary and call chain

- **Trust boundary**: Compromised AppVM calling a `@dispvm` qrexec service (`qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.GetImageRGBA`, `qubes.VMShell`, `qubes.VMExec`, `qubes.VMExecGUI` — all `allow` for `@anyvm @dispvm` in `qubes-core-admin/qubes-rpc-policy/90-default.policy:41,48,52,59,102,131,135`), or untrusted document/URL opened in a disposable -> **dom0 policy / isolation controls** after a dom0 administrator tightens settings on a disposable template while preloaded disposables are waiting.

Exact call chain:
1. Dom0 admin tightens the disposable template (or global/base-template defaults) while 1-2 preloaded disposables are paused and waiting:
   - Case A (NEW — `prohibit-start` bypass): Admin sets `prohibit-start` feature on `default-dvm` (`qvm-features default-dvm prohibit-start "compromised"`). `DVMTemplateMixin` has no `domain-feature-set:*` handler, so waiting preloaded disposables are not discarded.
   - Case B (NEW — dynamic default blind spot): `default-dvm` and its preloaded `DispVM` both inherit a global or template default (`default_guivm`, `default_audiovm`, `default_kernel`, `default_netvm`, or `TemplateVM` properties forwarded by `TemplateVM.on_property_set_child` at `qubes/vm/templatevm.py:164-184`). Admin changes that default -> `DVMTemplateMixin.on_dvmtemplate_property_changed` (`dvmtemplate.py:171-179`) calls `DVMTemplateMixin.refresh_outdated_preload` (`dvmtemplate.py:685-721`) -> `DispVM.is_preload_outdated()` (`qubes/vm/dispvm.py:449-481`) compares `getattr(self, k) != getattr(appvm, k)` (`dispvm.py:475`). Because both dynamic getters resolve to the **new** default, the comparison returns `False`, leaving the already-running preloaded disposable attached to the old GuiVM/AudioVM/kernel or booted on the old NetVM.
   - Case C (tracker-only prior finding `EXP-U7` finding-02, not upstreamed; plus stock `r43` `#11372` firewall/tags): Admin sets `default_dispvm=None` on `default-dvm` (`"default_dispvm"` is skipped at `dvmtemplate.py:178` and `dispvm.py:37,474` via `PRELOAD_OUTDATED_IGNORED_PROPERTIES`) or tightens cloned security features (`ipv6`, `gui-allow-fullscreen`, `gui-allow-utf8-titles`, `gui`, `anon-timezone`, `service.*`, `net.fake-*`).
2. An untrusted AppVM calls a `@dispvm` qrexec service -> `qrexec-policy-exec.py:310-313` calls `admin.vm.CreateDisposable` (`qubes/api/admin.py:1322-1355`) -> `DispVM.from_appvm(appvm)` (`dispvm.py:786-791`) -> `DVMTemplateMixin.request_preload()` (`dvmtemplate.py:723-766`).
3. `request_preload()` calls `qube.is_preload_outdated()` (`dvmtemplate.py:737`), which returns `{}` for all three cases, marks the stale preloaded disposable as requested (`dvmtemplate.py:765`), and `DispVM.get_preload()` (`dispvm.py:856-875`) unpauses and returns it.
4. For Case A (`prohibit-start`), `qrexec-policy-exec.py:313` then calls `admin.vm.Start` -> `QubesVM.start()` (`qubes/vm/qubesvm.py:1413-1418`) sees `self.get_power_state() != "Halted"` and returns immediately **before** checking `self.features.get("prohibit-start", False)` at line `1418`!

### Attacker control, vulnerable code, and failure mode

An untrusted AppVM can invoke `@dispvm` services directly under default `90-default.policy` and consume the waiting preloaded disposable with stale permissions/configuration (or launch a disposable from a `prohibit-start` template).

Vulnerable code (`qubes-core-admin/qubes/vm/mix/dvmtemplate.py:171-179, 699-706, 735-766`):

```python
    @qubes.events.handler("property-reset:*", "property-set:*")
    def on_dvmtemplate_property_changed(self, _event, name, **_kwargs) -> None:
        """
        Refresh preloaded disposables if property affects the disposable.
        """
        if not getattr(self, "template_for_dispvms"):
            return
        if name not in qubes.vm.dispvm.PRELOAD_OUTDATED_IGNORED_PROPERTIES:
            self.refresh_outdated_preload(delay=30)
```

```python
        for qube in dispvms:
            if not qube.is_preload:
                continue
            if qube.is_preload_outdated():
                assert isinstance(outdated, list)
                outdated.append(qube)
```

```python
        for item in preload_dispvm:
            qube = self.app.domains[item]
            if outdated_reason := qube.is_preload_outdated():
                ...
                continue
            dispvm = qube
            break
        ...
        dispvm.mark_preload_requested()
        return dispvm
```

What goes wrong:
- **Case A (`prohibit-start` bypass)**: Setting `prohibit-start` on a disposable template fails to stop waiting preloaded disposables from being unpaused and handed to untrusted `@dispvm` callers until the preload queue is emptied.
- **Case B (dynamic default blind spot)**: Changing `qubes-prefs default_guivm`, `default_audiovm`, `default_kernel`, or `default_netvm` (or updating `TemplateVM` properties like `kernel`/`kernelopts`) leaves waiting preloaded disposables running on the old GuiVM/AudioVM/kernel/boot-NetVM because `is_preload_outdated()` compares two dynamic property getters that both return the new default.
- **Case C (`default_dispvm` and security features)**: Setting `default-dvm`'s `default_dispvm` to `None` (to disable nested disposables) or tightening features (`ipv6`, `gui-allow-fullscreen`, `gui-allow-utf8-titles`, `anon-timezone`, `service.*`) does not discard waiting preloaded disposables.

### Preconditions and unverified assumptions

- Preloading is enabled by default on fresh Qubes OS 4.3 installs with >= ~15 GiB RAM (`preload-dispvm-max = 1`, or `2` at >= 32 GiB RAM) and on `qubes-dist-upgrade` from 4.2.
- Requires a dom0 administrator to change `prohibit-start`, a global/template default, `default_dispvm`, or a security feature while 1-2 preloaded disposables are already waiting; affects only those waiting disposables until drained. No untrusted qube can itself trigger the config change.
- For `default_kernel` specifically, verify whether `Qubes` fires `property-reset:kernel` on child domains or whether `is_preload_outdated()` is only invoked at `request_preload()` time (in either case, `getattr(self, "kernel") == getattr(appvm, "kernel")` evaluates equal because both inherit `app.default_kernel`).

### Decisive observation for verification

With a waiting paused preloaded disposable (`dispXXXX`) on a disposable template (`test-dvm`):
1. Set `qvm-features test-dvm prohibit-start "maintenance"` and invoke a `@dispvm:test-dvm` request (or `DispVM.from_appvm(test_dvm)`). Before fix: `dispXXXX` is unpaused and returned without raising the `prohibit-start` exception. After fix: `prohibit-start` immediately discards waiting preloads and `from_appvm` / `start` refuses with `"Qube start is prohibited"`.
2. With `test-dvm` using default `kernel` or `guivm`, change `qubes-prefs default_kernel` (or `default_guivm`) and inspect `dispXXXX.is_preload_outdated()` and the running domain's actual kernel/guivm. Before fix: `is_preload_outdated()` returns `{}` and `dispXXXX` is handed out still running the old kernel/guivm. After fix: the preloaded disposable is discarded because its boot-time effective setting differs from the new default.

### Duplicate check

- **Partially NEW / partially known**:
  - **NEW**: Case A (`prohibit-start` bypass via `request_preload()` + `QubesVM.start()` early return on `Paused` state) and Case B (dynamic default comparison blind spot when `default_guivm`/`default_audiovm`/`default_kernel`/`default_netvm` or base `TemplateVM` properties change) are not in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
  - **Already tracked (tracker-only, not upstreamed)**: Case C (general cloned features and `default_dispvm` in `PRELOAD_OUTDATED_IGNORED_PROPERTIES`) was documented in `ref/tracker/work/EXP-U7/SUMMARY.md` (finding-02) and `ref/tracker/proofs/QubesOS__qubes-core-admin__preload-keeps-old-features/README.md` (`bug:low`, stayed in tracker after its strict all-features patch caused false positives on `gui-events-max-delay`/`menu-items`).
  - **Already reported upstream**: Stale `firewall.rules` and `tags` in stock `r43` are `QubesOS/qubes-issues#11372` / PR `qubes-core-admin#1015` (`ADV:01-MEDIUM`, `ADV:49-MEDIUM`).

### Other tree (`r44`) check

**Present in `r44`.** `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qubes/vm/mix/dvmtemplate.py` added a feature refresh handler solely for `ephemeral-storage` (`dvmtemplate.py:357-371`); `prohibit-start`, other features, `default_dispvm`, dynamic global/template defaults, firewall, and tags remain unhandled in `r44` (`dvmtemplate.py:171-179, 725-755, 757-800` and `dispvm.py:34-62, 600-638`).

### Cross-repo variant check (`qubesidx.py`)

Checked `qubesidx.py similar` on `on_dvmtemplate_property_changed` and `qubesidx.py query --tree r43 'preloaded disposable outdated property feature prohibit-start refresh'`:
- `qubes-core-admin/qubes/vm/dispvm.py:34-61, 449-481` (`PRELOAD_OUTDATED_IGNORED_PROPERTIES`, `DispVM.is_preload_outdated`): companion outdatedness check that skips `default_dispvm`, omits `prohibit-start` and cloned features, and compares dynamic property getters instead of boot-time snapshots.
- `qubes-core-admin/qubes/vm/qubesvm.py:1413-1427` (`QubesVM.start`): skips `prohibit-start` when `get_power_state() != "Halted"` (i.e., `Paused` preloaded disposables).
- `qubes-core-admin/qubes/ext/gui.py:181-192` (`on_property_set_default_guivm`), `qubes/ext/audio.py:147-158` (`on_property_set_default_audiovm`), `qubes/app.py:1756-1766` (`on_property_set_default_netvm`), `qubes/vm/templatevm.py:164-184` (`on_property_set_child`): fire property events on `dvmtemplate` when defaults change, triggering `refresh_outdated_preload()` which then misses the change because `is_preload_outdated()` compares live dynamic getters.

### Confidence

**Medium.** Code paths for `prohibit-start` bypass and dynamic-default comparison blind spot are 100% verified in `r43` and `r44`, while real-world security severity is tempered because exploitation requires a dom0 configuration change while 1-2 preloaded disposables are already waiting and self-heals once those waiting disposables are consumed.
