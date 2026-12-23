# Findings - Q44-G-0140

Target chunk: `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:1-870` (tree `r44`, 35 functions)

---

## LEAD Q44-G-0140-01 | qubes-core-admin/qubes/vm/mix/dvmtemplate.py:517 | Unbounded `preload-dispvm-max` and `template_for_dispvms` trigger concurrent `DispVM` creation/boot in `qubesd`, bypassing `CreateDisposable`/`Start` policy and `backup-restore-in-progress` isolation (dom0 I/O storm, 7-day `dispid` exhaustion, and unauthorized VM execution)

### Trust boundary and call chain
- **Boundary 1 (default shipped policy)**: `untrusted backup archive or compromised @tag:backup-restore-mgmt DispVM -> dom0 (qubesd)` during `qvm-backup-restore --paranoid-mode`.
  - `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5-6,18,20` grants `@tag:backup-restore-mgmt` `admin.vm.Create.AppVM`, `admin.vm.Create.StandaloneVM`, `admin.vm.feature.Set *`, and `admin.vm.property.Set *` on `@tag:backup-restore-in-progress`, while deliberately omitting `admin.vm.CreateDisposable` and `admin.vm.Start`.
  - `qubes/api/admin.py:1535-1561` (`vm_feature_set`) -> `self.dest.features[self.arg] = value` -> `qubes/features.py:70-95` -> `DVMTemplateMixin.on_feature_pre_set_preload_dispvm_max` (`dvmtemplate.py:219-246`) -> `DVMTemplateMixin.on_feature_set_preload_dispvm_max` (`dvmtemplate.py:248-270`) -> `asyncio.ensure_future(self.fire_event_async("domain-preload-dispvm-start", ...))` -> `DVMTemplateMixin.on_domain_preload_dispvm_used` (`dvmtemplate.py:517-600`) -> `DispVM.from_appvm(self, preload=True)` (`dispvm.py:963-996`) -> `DispVM.gen_disposable` (`dispvm.py:1020-1044`) -> `app.add_new_vm` (`qubes/app.py:891-912` `get_new_unused_dispid`) -> `dispvm.create_on_disk()` -> `app.save()` -> `dispvm.start()` -> `BackupRestoreExtension.on_domain_pre_start` (`ext/backup_restore.py:33-40`) fails -> `dispvm._delete_domain()` (`dispvm.py:1150-1161`) -> `del self.app.domains[self]` (`qubes/app.py:846-847` records `dispid` in `_recent_dispids` for 7 days).
  - Equivalent triggers also fire from `admin.vm.property.Set` (`qubes/api/admin.py:345-380`) -> `DVMTemplateMixin.__on_set_dvmtemplate` (`dvmtemplate.py:459-473`) or `DVMTemplateMixin.__on_property_set_template` (`dvmtemplate.py:495-515`).
- **Boundary 2 (delegated management / GuiVM policy)**: `limited AdminVM/GuiVM with admin.vm.feature.Set (and optionally admin.vm.property.Set) on a VM, but denied admin.vm.CreateDisposable and admin.vm.Start -> dom0 (qubesd)`.
  - Same call chain without `backup-restore-in-progress`: `dispvm.start()` succeeds, creating and booting hidden (`internal=True`) running `DispVM`s in dom0 despite lacking `CreateDisposable` and `Start` policy permission.

### Attacker-controlled inputs, vulnerable code, and failure mode
The attacker controls `memory` (`admin.vm.property.Set +memory`, where `_setter_positive_int` at `qubes/vm/qubesvm.py:110-118` accepts `1` MiB), `template_for_dispvms` (`True`), `template` (any existing template with preload RPCs, or a newly created `StandaloneVM` with `qrexec=1`, `supported-rpc.qubes.WaitForRunningSystem=1`, `supported-rpc.qubes.WaitForSession=1` set via `admin.vm.feature.Set`), and `preload-dispvm-max` (any ASCII digit string, e.g., `"9999"`).

Vulnerable code in `qubes-core-admin/qubes/vm/mix/dvmtemplate.py`:

```python
# lines 241-246 (on_feature_pre_set_preload_dispvm_max):
        value = value or "0"
        if not value.isdigit():
            raise qubes.exc.QubesValueError(
                "Invalid preload-dispvm-max value: not a digit"
            )

# lines 260-270 (on_feature_set_preload_dispvm_max):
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

# lines 461-473 (__on_set_dvmtemplate):
        if not newvalue:
            return
        if newvalue == oldvalue:
            return
        if not self.can_preload():
            return
        asyncio.ensure_future(
            self.fire_event_async(
                "domain-preload-dispvm-start",
                reason="template_for_dispvms was set to True",
            )
        )

# lines 566-599 (on_domain_preload_dispvm_used):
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
1. **No cap, no restore-tag guard, and `memory=1` amplification**: `on_feature_pre_set_preload_dispvm_max` imposes no upper bound, and `on_domain_preload_dispvm_used` divides `available_memory` by `self.memory * 1024**2`. With `memory = 1` (1 MiB, legal under `_setter_positive_int`), a host with 12 GiB available memory computes `unrestricted_preload = 12288` (and if `qmemman-avail-mem` is absent, `can_preload = want_preload` with no cap at all).
2. **During-restore dom0 disk/LVM/`qubesd` storm and 7-day system-wide `dispid` exhaustion**: During `qvm-backup-restore --paranoid-mode`, `disp-backup-restore` is still present in `app.domains` (so `QubesOS/qubes-issues#9963` does not block `DispVM` creation). `asyncio.gather` synchronously adds up to thousands of `DispVM` objects, appends each to `preload-dispvm` (O(N^2) list/set validation in `on_feature_pre_set_preload_dispvm`), launches thousands of concurrent `create_on_disk()` storage allocations and `app.save()` rewrites of `qubes.xml`, and only fails afterwards in `dispvm.start()` (`backup-restore-in-progress`). On cleanup, every failed `DispVM` calls `del self.app.domains[self]` (`qubes/app.py:846-847`), inserting its `dispid` into `_recent_dispids` with `_no_dispid_reuse_period = 7 * 24 * 60 * 60` (`qubes/app.py:734`, `max_dispid = 10000`). Once ~9,500-9,999 dispids are consumed (1-3 `admin.vm.feature.Set` waves, or a single crafted backup XML restored in paranoid mode without even exploiting the restore client), `get_new_unused_dispid()` (`qubes/app.py:891-912`, 100 random probes) raises `LookupError`, breaking all unnamed disposable launches system-wide for 7 days until `qubesd` is restarted.
3. **Unauthorized VM startup (policy bypass & post-restore auto-boot)**:
   - For any delegated AdminVM/GuiVM granted `admin.vm.feature.Set` (without `admin.vm.CreateDisposable` or `admin.vm.Start`), `on_feature_set_preload_dispvm_max` / `__on_set_dvmtemplate` / `__on_property_set_template` directly creates and boots hidden (`internal=True`) `DispVM`s inside `qubesd`.
   - For paranoid backup restore, `qubes/backup.py:861-862` preserves `preload-dispvm-max` in backups; once `backup-restore-in-progress` is removed (and once `#9963` is resolved by `#1025` or on non-paranoid restores), `qubes/api/internal.py:464-468` (suspend/resume) and `linux/aux-tools/preload-dispvm` (boot) automatically start a hidden preloaded `DispVM` running the untrusted restored `private` volume without user start consent.

### Preconditions and unverified assumptions
- Default Qubes OS configuration ships `85-admin-backup-restore.policy`; Boundary 1 triggers whenever the user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup (either via crafted backup metadata alone or a compromised `disp-backup-restore`).
- Boundary 2 applies to any delegated AdminVM/GuiVM policy granting `admin.vm.feature.Set` (without `CreateDisposable`/`Start`) on a VM.
- Unverified by live execution (source-only audit): exact peak LVM thin-pool / `qubesd` memory footprint before `get_new_unused_dispid()` raises `LookupError` on a live host, and whether `qvm-backup-restore` client sets `memory` before `preload-dispvm-max` in its property/feature restore order (a compromised `disp-backup-restore` controls call order arbitrarily).

### Decisive verification observation
- In a test `qubesd` / unit harness with `85-admin-backup-restore.policy` semantics: create a VM tagged `backup-restore-in-progress` (with `created-by-<existing_vm>`), set `memory=1`, `template_for_dispvms=True`, and `preload-dispvm-max=50` (and repeat or test larger values with a mocked `create_on_disk`). Observe that (a) `admin.vm.feature.Set +preload-dispvm-max` returns success without checking `backup-restore-in-progress`, (b) `on_domain_preload_dispvm_used` invokes `DispVM.from_appvm` 50 times concurrently and creates on-disk volumes before `domain-pre-start` rejects startup, and (c) all 50 consumed dispids are added to `app.domains._recent_dispids` (and when repeated to saturate `max_dispid`, `get_new_unused_dispid()` raises `LookupError` for an unrelated qube). For Boundary 2, remove `backup-restore-in-progress` and observe `DispVM.start()` executes purely from `admin.vm.feature.Set +preload-dispvm-max`.

### Duplicate check
- **Partially reported in internal tracker (never filed upstream); major amplification/DoS and policy-bypass paths are NEW**:
  - `ref/tracker/verification/adversarial-review/third-pass/h02-qrexec-policy-result.json`, `h05b-backup-restore-result.json`, and `v05b-backup-restore-verdict.json` previously noted the post-restore / non-paranoid auto-boot of a hidden `DispVM` via `preload-dispvm-max` under `85-admin-backup-restore.policy`, and `patches/verified/core-python/11317b-qubes-core-admin-client-paranoid-restore-main.patch` added client-side post-restore stripping of `preload-dispvm-max`. Neither was submitted upstream (`history.tsv` / `submissions.md` have no issue or PR for `preload-dispvm-max` in `qubes-core-admin`), and client-side post-restore stripping does not prevent during-restore execution.
  - **New (not in `history.tsv` or `ref/tracker/`)**: (1) `memory=1` MiB division amplification + unbounded `preload-dispvm-max` + `FileNotFoundError` uncapped fallback triggering a during-restore concurrent `create_on_disk()` / `qubes.xml` storm and 7-day system-wide `_recent_dispids` exhaustion even while `BackupRestoreExtension` blocks `start()` and without hitting `#9963`; (2) `StandaloneVM` self-sufficiency without any pre-existing TemplateVM; (3) delegated limited AdminVM/GuiVM bypass of missing `admin.vm.CreateDisposable`/`admin.vm.Start` permissions.

### Comparison with `r43`
- **Present in `r43`**: identical vulnerable code exists in `r43/qubes-core-admin/qubes/vm/mix/dvmtemplate.py:219-270, 427-441, 456-560` and `r43/qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy`.

### Cross-repo variant check (`qubesidx.py`)
- `qubesidx.py similar -k 8 r44:qubes-core-admin/qubes/vm/mix/dvmtemplate.py:DVMTemplateMixin.on_feature_set_preload_dispvm_max`:
  - `qubes-core-admin/qubes/vm/adminvm.py:AdminVM.on_feature_pre_set_preload_dispvm_max` (486-509) and `AdminVM.on_feature_set_preload_dispvm_max` (511-533): checked; delegates validation to `default_dispvm` and triggers `domain-preload-dispvm-start` on `default_dispvm`, but `dom0` features are not writable by `@tag:backup-restore-mgmt`.
  - `AdminVM.on_feature_delete_preload_dispvm_max` (468-484): checked; dom0-only target.
- `qubesidx.py similar -k 8 r44:qubes-core-admin/qubes/vm/mix/dvmtemplate.py:DVMTemplateMixin.on_domain_preload_dispvm_used`:
  - `qubes-core-admin/linux/aux-tools/preload-dispvm:main` (25-60): checked; runs at boot in dom0 and fires `admin.vm.CreateDisposable +preload` for every `AppVM` with `template_for_dispvms=True` and `preload-dispvm-max > 0`, which also triggers post-restore auto-boot of restored qubes if `preload-dispvm-max` was retained.
- `qubesidx.py query --tree r44 -k 8 "feature set handler triggers domain creation or VM start without permission or backup-restore-in-progress check"`:
  - Checked `qubes/ext/backup_restore.py:BackupRestoreExtension.on_domain_pre_start` (33-40): only intercepts `domain-pre-start`, not `domain-preload-dispvm-start` or `create_on_disk()`.
  - Checked `qubes/vm/qubesvm.py:QubesVM.on_create_on_disk` (1466-1477), `qubes/ext/audio.py:AUDIO.on_domain_start` (160-171), `qubes/ext/gui.py:GUI.on_domain_start` (220-234): none trigger new VM creation from `feature.Set`.

### Confidence
- **High**: Every policy rule (`85-admin-backup-restore.policy`), Admin API validator (`admin.py:1542-1561`, `qubesvm.py:110-118`), `DVMTemplateMixin` handler (`dvmtemplate.py:219-270, 459-473, 495-515, 517-600`), `DispVM.gen_disposable` / `start` cleanup path (`dispvm.py:1020-1044, 1150-1223`), and `_recent_dispids` 7-day lockout (`app.py:734, 846-847, 891-912`) was verified directly in both `r44` and `r43`.

---

## LEAD Q44-G-0140-02 | qubes-core-admin/qubes/vm/mix/dvmtemplate.py:181 | `preload-dispvm-delay` accepts non-finite and huge floats (`nan`, `inf`, `-inf`, `1e308`), permanently wedging `qubesd` preload refill coroutines in `asyncio.sleep`

### Trust boundary and call chain
- **Boundary**: `untrusted backup / compromised @tag:backup-restore-mgmt DispVM` (via shipped default `85-admin-backup-restore.policy:18`: `admin.vm.feature.Set *`) or `delegated limited AdminVM` -> `dom0 (qubesd)`.
- **Call chain**:
  - Set path: `admin.vm.feature.Set +preload-dispvm-delay` (`qubes/api/admin.py:1542-1561`, allows printable ASCII including `"inf"`, `"-inf"`, `"nan"`, `"1e308"`) -> `DVMTemplateMixin.on_feature_pre_set_preload_dispvm_delay` (`dvmtemplate.py:181-203`).
  - Consume path 1: `DVMTemplateMixin.request_preload` (`dvmtemplate.py:763`) -> `DVMTemplateMixin.fill_preload_gap` (`dvmtemplate.py:602-617`) -> `DVMTemplateMixin.get_feat_preload_delay` (`dvmtemplate.py:619-628`) -> `delay=max(5, delay)` -> `DVMTemplateMixin.on_domain_preload_dispvm_used` (`dvmtemplate.py:556-557`: `await asyncio.sleep(abs(delay))`).
  - Consume path 2: `DispVM.use_preload` (`qubes/vm/dispvm.py:1126-1133`) -> `delay = appvm.get_feat_preload_delay()` -> `appvm.fire_event_async("domain-preload-dispvm-used", dispvm=self, delay=delay)` -> `DVMTemplateMixin.on_domain_preload_dispvm_used` (`dvmtemplate.py:556-557`: `await asyncio.sleep(abs(delay))`).

### Attacker-controlled inputs, vulnerable code, and failure mode
The attacker controls the ASCII string stored in `preload-dispvm-delay` on any restoring or delegated VM.

Vulnerable code in `qubes-core-admin/qubes/vm/mix/dvmtemplate.py`:

```python
# lines 194-203 (on_feature_pre_set_preload_dispvm_delay):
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

# lines 556-557 (on_domain_preload_dispvm_used):
        if delay:
            await asyncio.sleep(abs(delay))

# lines 619-628 (get_feat_preload_delay):
    def get_feat_preload_delay(self) -> float:
        assert isinstance(self, qubes.vm.BaseVM)
        value = self.features.check_with_adminvm("preload-dispvm-delay", 3)
        value = float(value or 0)
        return value
```

What goes wrong:
- Python's `float()` accepts `"inf"`, `"-inf"`, `"nan"`, and `"1e308"` without raising `ValueError`.
- In `on_domain_preload_dispvm_used:556-557`, `bool(float("nan"))` and `bool(float("inf"))` are both `True`, and `asyncio.sleep(abs(delay))` sleeps indefinitely for `nan`, `inf`, `-inf`, and `1e308` (verified in Python 3: `asyncio.sleep(abs(float("nan")))` never returns).
- In `fill_preload_gap:608-615`, `float("inf")` and `1e308` survive `max(5, delay)` and hang forever (`float("nan")` is masked by `max(5, nan) == 5` in `fill_preload_gap`, but reaches `on_domain_preload_dispvm_used` directly from `DispVM.use_preload:1126-1132`, where `nan < 0` is `False`). For `"-inf"` when the preload list becomes empty, `delay < 0 and appvm.get_feat_preload()` is `False`, so `abs(-inf) == inf` also hangs forever.
- Every preload refill scheduled for that disposable template leaks a permanently suspended `asyncio.Task` holding references to the `AppVM`/`DispVM` in `qubesd` and silently disables automatic preload refilling for that template.

### Preconditions and unverified assumptions
- Requires an attacker able to call `admin.vm.feature.Set +preload-dispvm-delay` on a disposable template (e.g., `@tag:backup-restore-mgmt` during paranoid restore, or a delegated AdminVM), and subsequent use of disposables from that template.
- Standalone impact is bounded to permanently stalled refill tasks and memory/task retention in `qubesd` (not arbitrary code execution or cross-VM data disclosure).

### Decisive verification observation
- Set `appvm.features["preload-dispvm-delay"] = "inf"` (and separately `"nan"` and `"-inf"`). Observe `on_feature_pre_set_preload_dispvm_delay` does not raise `QubesValueError`, and invoking `on_domain_preload_dispvm_used(..., delay=appvm.get_feat_preload_delay())` under a short `asyncio.wait_for(..., timeout=1)` times out without completing or raising, leaving the task stuck indefinitely in `asyncio.sleep`.

### Duplicate check
- **New**: Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. (Related non-finite float validation fixes in the tracker targeted `qui-updater` progress percentages, not `preload-dispvm-delay`.)

### Comparison with `r43`
- **Present in `r43`**: identical code at `r43/qubes-core-admin/qubes/vm/mix/dvmtemplate.py:181-203, 516-517, 579-588`.

### Cross-repo variant check (`qubesidx.py`)
- `qubesidx.py similar -k 8 r44:qubes-core-admin/qubes/vm/mix/dvmtemplate.py:DVMTemplateMixin.on_feature_pre_set_preload_dispvm_delay`:
  - **Confirmed sibling variant**: `qubes-core-admin/qubes/vm/adminvm.py:AdminVM.on_feature_pre_set_preload_dispvm_delay` (444-466) uses the exact same bare `float(value)` check without `math.isfinite()` (dom0-only feature target, so lower exposure than per-VM `dvmtemplate.py`).
  - `AdminVM.on_feature_pre_set_preload_dispvm_threshold` (425-442): uses `value.isdigit()`, not `float()`.
- `qubesidx.py query --tree r44 -k 8 "validate feature float without checking isfinite nan inf before asyncio sleep"`:
  - Checked `qubes/vm/qubesvm.py:QubesVM.delay` (3416-3429): takes internal `delay` argument (not directly from untrusted feature strings), calls `asyncio.sleep(delay)`.
  - Checked `qubes/vm/adminvm.py:444-466` (confirmed sibling above).

### Confidence
- **Medium**: The missing `math.isfinite()` / range validation and indefinite `asyncio.sleep` hang on `"inf"`/`"-inf"`/`"nan"` are 100% verified in source and Python 3 runtime behavior; rated `medium` because exploitation requires write access to `preload-dispvm-delay` (paranoid restore or delegated AdminVM) and impact is limited to stuck `qubesd` refill tasks and broken preloading on that template.

---

## LEAD Q44-G-0140-03 | qubes-core-admin/qubes/vm/mix/dvmtemplate.py:357 | R4.4 `ephemeral-storage` enabled on a `TemplateVM` is ignored by preload refresh and `is_preload_outdated()`, handing out waiting preloaded disposables with unencrypted disk storage (or infinitely discarding valid preloads)

### Trust boundary and call chain
- **Boundary**: `untrusted content/workload in a DispVM + offline/forensic disk access -> confidentiality of disposable writes` (anti-forensics guarantee of Qubes OS 4.4 `ephemeral-storage`), plus `preload availability` when `ephemeral-storage=1` is set on a `TemplateVM`.
- **Call chain**:
  - `qvm-features <TemplateVM> ephemeral-storage 1` (`admin.vm.feature.Set +ephemeral-storage` on a `TemplateVM`).
  - `TemplateVM` (`qubes/vm/templatevm.py:38-188`) does not inherit `DVMTemplateMixin` and has no handler for `domain-feature-set:ephemeral-storage`, so `DVMTemplateMixin.on_feature_set_ephemeral_storage` (`dvmtemplate.py:357-371`) never runs for derived disposable templates.
  - On next disposable launch (e.g., peer qube invoking `qubes.OpenInVM` / `@dispvm`): `DispVM.from_appvm` (`dispvm.py:990`) -> `DVMTemplateMixin.request_preload` (`dvmtemplate.py:757-800`) -> `qube.is_preload_outdated()` (`dispvm.py:600-638`, specifically lines `615-619`) checks `bool(appvm.features.get("ephemeral-storage", False))` instead of `appvm.features.check_with_template("ephemeral-storage", False)`, disagreeing with `DispVM._update_ephemeral_storage` (`dispvm.py:506`).

### Attacker-controlled inputs, vulnerable code, and failure mode
An untrusted qube or document opened in a disposable writes data inside the disposable, relying on dom0's `ephemeral-storage` configuration to keep all guest writes off unencrypted disk snapshots.

Vulnerable code in `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:357-371` and its interaction with `qubes/vm/dispvm.py:506, 615-619`:

```python
# qubes-core-admin/qubes/vm/mix/dvmtemplate.py:357-371:
    @qubes.events.handler(
        "domain-feature-set:ephemeral-storage",
        "domain-feature-delete:ephemeral-storage",
    )
    def on_feature_set_ephemeral_storage(self, event, feature, **kwargs):
        """
        Refresh preloaded disposables after changing the
        ``ephemeral-storage`` feature.
        """
        # pylint: disable=unused-argument
        if getattr(self, "template_for_dispvms", False):
            self.refresh_outdated_preload()

# qubes-core-admin/qubes/vm/mix/dvmtemplate.py:768-770 (request_preload):
        for item in preload_dispvm:
            qube = self.app.domains[item]
            if outdated_reason := qube.is_preload_outdated():

# qubes-core-admin/qubes/vm/dispvm.py:506 (_update_ephemeral_storage, called in start()):
        if not self.features.check_with_template("ephemeral-storage", False):
            await self._remove_ephemeral_storage()
            return

# qubes-core-admin/qubes/vm/dispvm.py:615-619 (is_preload_outdated):
        if self.has_ephemeral_storage != bool(
            appvm.features.get("ephemeral-storage", False)
        ):
            differed["features"] = ["ephemeral-storage"]
            return differed
```

What goes wrong:
1. **Silent non-ephemeral fallback for waiting preloads**: `DispVM._update_ephemeral_storage` (`dispvm.py:506`) uses `self.features.check_with_template("ephemeral-storage", False)`, so setting `ephemeral-storage=1` on a `TemplateVM` enables ephemeral storage on every newly started `DispVM` derived from that template. However, if a preloaded disposable was already waiting before `ephemeral-storage=1` was set on the `TemplateVM`, `on_feature_set_ephemeral_storage` never fires (it only binds to `DVMTemplateMixin`, not `TemplateVM`), and `request_preload()` -> `is_preload_outdated()` checks `appvm.features.get("ephemeral-storage", False)` -> `False == False` (not outdated). `request_preload()` therefore hands out the non-ephemeral waiting disposable (`root` and `private` remain writable unencrypted snapshots instead of read-only + ephemeral encrypted `private-changes`).
2. **Infinite discard loop once TemplateVM already has `ephemeral-storage=1`**: Conversely, any preloaded disposable started while `TemplateVM` has `ephemeral-storage=1` (and `dvmtemplate` does not set it directly) gets `has_ephemeral_storage == True` via `DispVM._update_ephemeral_storage`, yet `request_preload()` -> `is_preload_outdated()` compares `True != bool(appvm.features.get("ephemeral-storage", False))` (`True != False`) and discards EVERY preloaded disposable on every request, permanently defeating preloading and repeatedly spawning/tearing down disposables.

### Preconditions and unverified assumptions
- Requires Qubes OS 4.4 (where `ephemeral-storage` was added), preloading enabled (default on >=15 GiB RAM hosts), and the user enabling `ephemeral-storage` on a `TemplateVM` (rather than directly on the disposable template `AppVM`).
- As with `QubesOS/qubes-issues#11372`, an untrusted guest cannot trigger the `TemplateVM` feature change itself; the security consequence occurs when sensitive/untrusted workloads run in the stale waiting preload under an expected anti-forensics disk configuration.

### Decisive verification observation
- On R4.4 with a template supporting `supported-feature.ephemeral-storage` and a disposable template `dvm` with `preload-dispvm-max=1`:
  1. Wait for preload `dispA` (`has_ephemeral_storage == False`), then set `TemplateVM.features["ephemeral-storage"] = True`. Observe `dispA` is NOT refreshed, and `dvm.request_preload()` returns `dispA` with `has_ephemeral_storage == False` (`root.rw == True`, `private.rw == True`, no `private-changes`).
  2. Next, allow preload `dispB` to start while `TemplateVM.features["ephemeral-storage"] == "1"`. Observe `dispB.has_ephemeral_storage == True`, yet `dvm.request_preload()` logs `Discarding preloaded disposable as it has features: ephemeral-storage` and falls back to a cold start on every request.

### Duplicate check
- **New**: Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. (Note: `ref/tracker/proofs/QubesOS__qubes-core-admin__preload-keeps-old-features/patches/...patch` explicitly placed `"ephemeral-storage"` in `PRELOAD_OUTDATED_IGNORED_FEATURES` and did not address `TemplateVM`-level inheritance.)

### Comparison with `r43`
- **Not present in `r43`**: `ephemeral-storage` and `on_feature_set_ephemeral_storage` were introduced in `r44`.

### Cross-repo variant check (`qubesidx.py`)
- `qubesidx.py similar -k 8 r44:qubes-core-admin/qubes/vm/mix/dvmtemplate.py:DVMTemplateMixin.on_feature_set_ephemeral_storage`:
  - `qubes-core-admin/qubes/vm/dispvm.py:DispVM.on_feature_pre_set_ephemeral_storage` (882-903) and `DVMTemplateMixin.on_feature_pre_set_ephemeral_storage` (334-355): checked; both use `check_with_template("supported-feature.ephemeral-storage", False)` (default `active=True`, minor mismatch with `dispvm.py:510` `active=False`, but `dispvm.py:510` fails closed on start).
  - `DispVM._update_ephemeral_storage` (498-540): checked; uses `self.features.check_with_template("ephemeral-storage", False)` (line 506), confirming TemplateVM inheritance is active at start time while `dispvm.py:417` (`__init__`) and `dispvm.py:616` (`is_preload_outdated`) only use `.features.get(...)`.
- `qubesidx.py query --tree r44 -k 8 "refresh outdated preloaded disposables when template feature firewall or tag changes"`:
  - Checked `qubes-core-admin/qubes/vm/templatevm.py:TemplateVM.on_template_domain_shutdown` (111-123): propagates `domain-shutdown` to child `template_for_dispvms` AppVMs via `refresh_outdated_preload()`, confirming `TemplateVM` already has the pattern to notify derived disposable templates, yet omits `domain-feature-set:ephemeral-storage` / `domain-feature-delete:ephemeral-storage`.

### Confidence
- **Medium**: The code mismatch across `dvmtemplate.py:357-371`, `templatevm.py`, and `dispvm.py:417, 506, 615-619` is 100% deterministic from source inspection; rated `medium` because the confidentiality gap requires a dom0 feature change on a `TemplateVM` rather than an unassisted guest-initiated boundary crossing.

---

## LEAD Q44-G-0140-04 | qubes-core-admin/qubes/vm/mix/dvmtemplate.py:171 | Waiting preloaded disposables keep stale firewall rules, tags, non-ephemeral features, and `default_dispvm` after disposable template changes

### Trust boundary and call chain
- **Boundary**: `untrusted content/code inside a DispVM -> NetVM/sys-firewall and qrexec policy enforcement` (after dom0 tightens the disposable template while preloaded disposables are waiting).
- **Call chain**:
  - Preloaded `DispVM` clones `template.firewall`, `template.features` (except `preload-dispvm*` and `ephemeral-storage`), `template.tags`, and `default_dispvm` at creation time (`qubes/vm/dispvm.py:422-451`).
  - When dom0 tightens the disposable template's firewall (`firewall-changed`), tags (`domain-tag-add:*`/`domain-tag-delete:*`), security-relevant features (`domain-feature-set:*`/`domain-feature-delete:*`, e.g., `service.*`, `vm-config.*`, `gui-allow-fullscreen`, `net.fake-ip`), or `default_dispvm` (listed in `PRELOAD_OUTDATED_IGNORED_PROPERTIES` at `dispvm.py:38`), `DVMTemplateMixin.on_dvmtemplate_property_changed` (`dvmtemplate.py:171-179`) does not trigger `refresh_outdated_preload` (`dvmtemplate.py:725-755`).
  - On the next disposable launch, `DVMTemplateMixin.request_preload` (`dvmtemplate.py:757-800`) calls `qube.is_preload_outdated()` (`dispvm.py:600-638`), which does not compare firewall rules, tags, non-ephemeral features, or `default_dispvm`, and hands out the stale waiting disposable.

### Attacker-controlled inputs, vulnerable code, and failure mode
Untrusted files/URLs/code opened in the disposable run inside the stale preloaded disposable and can reach network destinations blocked by the updated template firewall or invoke qrexec rules permitted by the stale tags/`default_dispvm`.

Vulnerable code in `qubes-core-admin/qubes/vm/mix/dvmtemplate.py`:

```python
# lines 171-179 (on_dvmtemplate_property_changed):
    @qubes.events.handler("property-reset:*", "property-set:*")
    def on_dvmtemplate_property_changed(self, _event, name, **_kwargs) -> None:
        """
        Refresh preloaded disposables if property affects the disposable.
        """
        if not getattr(self, "template_for_dispvms"):
            return
        if name not in qubes.vm.dispvm.PRELOAD_OUTDATED_IGNORED_PROPERTIES:
            self.refresh_outdated_preload(delay=30)

# lines 725-739 (refresh_outdated_preload):
    def refresh_outdated_preload(
        self, skip_check: bool = False, delay: Union[int, float] = 4
    ) -> None:
        assert isinstance(self, qubes.vm.BaseVM)
        outdated = []
        for qube in self.dispvms:
            if not qube.is_preload:
                continue
            if skip_check or qube.is_preload_outdated():
                outdated.append(qube)

# lines 768-770 (request_preload):
        for item in preload_dispvm:
            qube = self.app.domains[item]
            if outdated_reason := qube.is_preload_outdated():
```

What goes wrong:
- Because `dvmtemplate.py` registers no handlers for `firewall-changed`, `domain-tag-add:*`/`domain-tag-delete:*`, or general `domain-feature-set:*`/`domain-feature-delete:*`, and `PRELOAD_OUTDATED_IGNORED_PROPERTIES` skips `default_dispvm`, the 1-2 preloaded disposables already waiting (default on >=15 GiB RAM installs) keep the old permissive firewall rules, tags, features, and `default_dispvm` until consumed.

### Preconditions and unverified assumptions
- Preloading must be enabled on the disposable template (default on fresh Qubes OS 4.3+ installs with >=15 GiB RAM) and dom0 must tighten the template's firewall, tags, features, or `default_dispvm` while a preloaded disposable is waiting.

### Decisive verification observation
- With one preloaded disposable waiting on a disposable template, add a leading `drop` firewall rule (or modify a policy-relevant tag, `service.*` feature, or `default_dispvm`) on the disposable template, then request a disposable (`qvm-run --dispvm=<template>`). Observe `request_preload()` hands out the pre-existing waiting disposable with the old firewall rules/tags/features/`default_dispvm` rather than discarding it and starting a fresh disposable.

### Duplicate check
- **Already reported (still unpatched in `trees/r44` and `trees/r43`)**:
  - Firewall and tags: `QubesOS/qubes-issues#11372`, open PR `QubesOS/qubes-core-admin#1015`, `ADV:01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall`, and `ADV:49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix` in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`.
  - Non-ephemeral features and `default_dispvm`: `ref/tracker/proofs/QubesOS__qubes-core-admin__preload-keeps-old-features/README.md` (retained in tracker after the broad feature-comparison patch conflicted with Whonix `gui-events-max-delay` and appmenus `menu-items`).

### Comparison with `r43`
- **Present in `r43`**: identical vulnerable code at `r43/qubes-core-admin/qubes/vm/mix/dvmtemplate.py:171-179, 685-760`.

### Cross-repo variant check (`qubesidx.py`)
- `qubesidx.py similar -k 8 r44:qubes-core-admin/qubes/vm/mix/dvmtemplate.py:DVMTemplateMixin.on_dvmtemplate_property_changed` and `DVMTemplateMixin.request_preload`:
  - Checked `qubes-core-admin/qubes/vm/dispvm.py:DispVM.is_preload_outdated` (600-638): confirms firewall, tags, non-ephemeral features, and `default_dispvm` are absent from staleness detection.
  - Checked `qubes-core-admin/qubes/vm/dispvm.py:DispVM.use_preload` (1099-1133): applies `apply_deferred_netvm()` on unpause, but performs no firewall/tag/feature sync.
- `qubesidx.py query --tree r44 -k 8 "refresh outdated preloaded disposables when template feature firewall or tag changes"`:
  - Checked `TemplateVM.on_template_domain_shutdown` (`templatevm.py:111-123`) and `DVMTemplateMixin.on_dvmtemplate_domain_shutdown` (`dvmtemplate.py:162-169`): only handle VM shutdowns, not firewall/tag/feature edits.

### Confidence
- **High**: Verified verbatim in `r44` and `r43` source and already reproduced live in Qubes OS 4.3.2 (`ref/tracker/proofs/QubesOS__qubes-core-admin__1015-r2/` and `preload-keeps-old-features/`).
