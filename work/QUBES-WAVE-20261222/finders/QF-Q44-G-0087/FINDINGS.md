# Security Findings — Chunk Q44-G-0087

Chunk: `Q44-G-0087` | tree: `r44` | files:
- `qubes-core-admin/linux/aux-tools/cleanup-dispvms:1-12` (1 function: `clean`)
- `qubes-core-admin/linux/aux-tools/preload-dispvm:1-64` (2 functions: `lead`)

---

## LEAD Q44-G-0087-01 | qubes-core-admin/linux/aux-tools/preload-dispvm:22 | Unbounded `int()` conversion of `preload-dispvm-max` persistently crashes boot-time DispVM preloading (and host suspend via synced copy)

### Trust boundary and call chain
- **Trust boundary**:
  1. `untrusted backup archive / compromised backup-restore-mgmt DispVM -> dom0` (during `qvm-backup-restore --paranoid-mode`, using shipped default policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5,18,20`).
  2. `compromised scoped management/GUI qube (holding admin-local-rwx on a single managed AppVM, without dom0/global rights) -> dom0` (persistent host-wide DoS affecting all other qubes' preloading and host suspend).
- **Exact call chain**:
  1. Attacker creates or configures an `AppVM` based on a preload-capable template (e.g. default Fedora/Debian template) with `template_for_dispvms=True` and sets feature `preload-dispvm-max` to >=4,301 ASCII digits (up to `QubesDaemonProtocol.buffer_size = 65536` bytes, `qubes-core-admin/qubes/api/__init__.py:383`):
     - Under default paranoid backup restore: `85-admin-backup-restore.policy:5,18,20` allows `@tag:backup-restore-mgmt` `admin.vm.Create.AppVM`, `admin.vm.property.Set *`, and `admin.vm.feature.Set *` on `@tag:backup-restore-in-progress`. Even without exploiting the backup parser, `qubesadmin/backup/restore.py:2111-2146` restores `template_for_dispvms` and `preload-dispvm-max` verbatim from the backup's `qubes.xml`.
     - Under scoped `admin-local-rwx`: the caller directly invokes `admin.vm.property.Set+template_for_dispvms` and `admin.vm.feature.Set+preload-dispvm-max` on its managed AppVM.
  2. `qubes-core-admin/qubes/api/admin.py:1536-1563` (`QubesAdminAPI.vm_feature_set`) validates only ASCII printable characters (`\A[\x20-\x7E]*\Z`), fires `admin-permission:admin.vm.feature.Set` (`qubes-core-admin/qubes/ext/admin.py:30-35,76-88` — `PROHIBITED_FEATURES` does not include `preload-dispvm-max`), stores `self.dest.features["preload-dispvm-max"] = value`, and calls `self.app.save()`.
  3. `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:219-246` (`DVMTemplateMixin.on_feature_pre_set_preload_dispvm_max`) checks only `value.isdigit()` with no length bound. `on_feature_set_preload_dispvm_max` (`dvmtemplate.py:248-270`) does not call `int(value)` synchronously; it schedules `domain-preload-dispvm-start` asynchronously via `asyncio.ensure_future`, so `admin.vm.feature.Set` succeeds and persists the >=4,301-digit string to `/var/lib/qubes/qubes.xml`.
  4. On every boot, `qubes-core-admin/linux/systemd/qubes-preload-dispvm.service:9` executes `/usr/lib/qubes/preload-dispvm` -> `main()` (`qubes-core-admin/linux/aux-tools/preload-dispvm:25-44`) -> `get_preload_max(qube)` (`preload-dispvm:15-22`).
  5. At `preload-dispvm:22`, `int(value)` raises an unhandled `ValueError: Exceeds the limit (4300 digits) for integer string conversion` on Python 3.11+ (Qubes OS 4.3/4.4 dom0 runs Python 3.13/3.14), aborting `main()` inside the `appvms` list comprehension before `admin.vm.CreateDisposable+preload` is called for any legitimate disposable template.
  6. In addition, the synced copy `qubes-core-admin/qubes/vm/dispvm.py:98-137` (`get_preload_max` / `get_preload_templates`) raises the exact same unhandled `ValueError` at line 1 of `internal.SuspendPre` (`qubes-core-admin/qubes/api/internal.py:304`) and in `internal.SuspendPost` (`qubes/api/internal.py:464`), persistently breaking host suspend (`systemctl suspend`) for all qubes.

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls**: The string value of `qube.features["preload-dispvm-max"]` on a restored or managed `AppVM` with `template_for_dispvms=True` (any ASCII digit string of 4,301 to ~65,500 digits).
- **Vulnerable code** (`qubes-core-admin/linux/aux-tools/preload-dispvm:15-44`):
```python
def get_preload_max(qube) -> int | None:
    """
    Get the ``preload-dispvm-max`` feature as an integer.

    :param qubes.vm.qubes.QubesVM qube: Qube to query the feature from.
    """
    value = qube.features.get("preload-dispvm-max", None)
    return int(value) if value else value


async def main():
    app = qubesadmin.Qubes()
    domains = app.domains
    default_dispvm = getattr(app, "default_dispvm", None)
    global_max = get_preload_max(domains["dom0"])
    appvms = [
        qube
        for qube in domains
        if (
            qube.klass == "AppVM"
            and getattr(qube, "template_for_dispvms", False)
            and (
                (qube != default_dispvm and get_preload_max(qube))
                or (
                    (qube == default_dispvm and global_max)
                    or (global_max is None and get_preload_max(qube))
                )
            )
        )
    ]
```
- **What goes wrong**: Python 3.11+ enforces `sys.get_int_max_str_digits() == 4300` by default (CVE-2020-10735). Because `dvmtemplate.py:243` validates only `value.isdigit()` without bounding digit count and `preload-dispvm:22` calls `int(value)` with no length check or exception handler, a single poisoned `AppVM` causes `get_preload_max(qube)` to raise `ValueError` during the `appvms` list comprehension in `main()`. `qubes-preload-dispvm.service` fails persistently on every boot without preloading any legitimate disposable template (`default_dispvm`, Whonix DVMs, etc.), and `internal.SuspendPre` fails persistently on every suspend attempt via the synced copy `qubes/vm/dispvm.py:106` until a dom0 administrator manually identifies and removes the feature.

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults**:
  - For the paranoid-restore boundary: the user restores an untrusted backup with `qvm-backup-restore --paranoid-mode`, and the restored `AppVM` uses a template supporting `qrexec`, `qubes.WaitForRunningSystem`, and `qubes.WaitForSession` (standard on default Fedora/Debian Qubes 4.3/4.4 templates).
  - For the scoped-admin boundary (opt-in): a non-dom0 domain has `admin-local-rwx` (specifically `admin.vm.property.Set` and `admin.vm.feature.Set`) over at least one `AppVM` whose template supports preload RPCs.
  - Note: an ordinary unprivileged AppVM under default policy (with no paranoid restore and no Admin API rights) cannot trigger this via `qubes.FeaturesRequest` or `qubes.NotifyTools`.
- **Unverified assumptions**: Source review only; live `qubes-preload-dispvm.service` boot failure and `qvm-backup-restore --paranoid-mode` round-trip with a 4,301-digit `preload-dispvm-max` were not executed in this lane (verified in source and confirmed `int("9" * 4301)` raises `ValueError` on Python 3.12+).

### Decisive verification observation
- On a test `AppVM` with `template_for_dispvms=True` (created via `qvm-backup-restore --paranoid-mode` or `admin.vm.feature.Set` from a scoped caller), observe that:
  1. Setting `preload-dispvm-max` to `"9" * 4301` returns success from `admin.vm.feature.Set` and persists in `qubes.xml`.
  2. Running `/usr/lib/qubes/preload-dispvm` exits non-zero with `ValueError: Exceeds the limit (4300 digits) for integer string conversion` before printing or invoking `admin.vm.CreateDisposable+preload` for an unrelated legitimate disposable template (e.g. `default-dvm` with `preload-dispvm-max=1`).
  3. Calling `internal.SuspendPre` raises the same `ValueError` at `qubes/vm/dispvm.py:106` before suspending any VM.
  4. After bounding `preload-dispvm-max` (e.g. <=19 ASCII digits as in `AbstractQubesAPI.validate_number`, or rejecting/catching invalid values in both `dvmtemplate.py`, `qubes/vm/dispvm.py`, and `linux/aux-tools/preload-dispvm`), step 1 is rejected with `QubesValueError` and step 2 still preloads unrelated templates even if an invalid value already exists in `qubes.xml`.

### Duplicate check (`history.tsv` and `ref/tracker/`)
- **Partially prior in tracker, NEVER reported/fixed upstream, and `linux/aux-tools/preload-dispvm` was missed even by the tracker patch**:
  - `ref/tracker/audit/phase1/core-admin.md:95` (item `L2`, summarized in `advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md`) noted the unbounded `isdigit()`/`int()` 4300-digit bug in `qubes/vm/dispvm.py:85` (`get_preload_max`) and `qubes/vm/mix/dvmtemplate.py:243`, and patched those two files in unsent tracker patch `patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch:519-549`.
  - **What is new here**:
    1. Neither `core-admin.md` nor any patch in `ref/tracker/patches/` patched or mentioned `qubes-core-admin/linux/aux-tools/preload-dispvm:22` (despite `qubes/vm/dispvm.py:97` explicitly noting `# Keep in sync with linux/aux-tools/preload-dispvm`).
    2. Prior tracker coverage treated `preload-dispvm-max` as dom0-user/admin-only and did not identify the default-policy cross-boundary trigger via `qvm-backup-restore --paranoid-mode` (`85-admin-backup-restore.policy:18`).
    3. No upstream issue or PR was sent (confirmed in `11-LOW-dom0-qubesd-startup-and-save-failures.md` and `docs/submissions.md`); both `r44` and `r43` remain unfixed.

### Comparison tree (`r43`)
- **Affected**: `qubes-core-admin/linux/aux-tools/preload-dispvm` is byte-for-byte identical in `r43` (`r43-delta.tsv`: 0 added, 0 removed), and `dvmtemplate.py` / `qubes/vm/dispvm.py` have the same unbounded `isdigit()` and `int(value)`.

### Cross-repo variant check (`qubesidx.py`)
- `qubesidx.py similar r44:qubes-core-admin/linux/aux-tools/preload-dispvm:get_preload_max`:
  - `qubes-core-admin/qubes/vm/dispvm.py:98-106` (`get_preload_max`, score `0.9898`): **same bug** (`int(value) if value else value`), called by `get_preload_templates` (`dispvm.py:110-137`) -> `internal.SuspendPre`/`SuspendPost` (`qubes/api/internal.py:304,464`).
  - `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:668-684` (`get_feat_preload_max`, score `0.9170`) and `:653-666` (`get_feat_global_preload_max`, score `0.8885`): **same bug** (`int(value or 0)` on `preload-dispvm-max`).
  - `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:630-640` (`get_feat_preload_threshold`, score `0.8575`) and `qubes-core-admin/qubes/vm/adminvm.py:425-442` (`on_feature_pre_set_preload_dispvm_threshold`, score `0.7897`): **same pattern** (`isdigit()` without length bound + `int()`), though `preload-dispvm-threshold` is read only from `dom0`.
  - `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:219-246` (`on_feature_pre_set_preload_dispvm_max`, score `0.8491`): root-cause validator missing length bound.
  - `qubes-core-admin/qubes/vm/adminvm.py:486-509` (`AdminVM.on_feature_pre_set_preload_dispvm_max`, score `0.8296`): skips validation entirely when `app.default_dispvm is None` (dom0-only).
- `qubesidx.py query --tree r44 "isdigit int unbounded string digits conversion feature ValueError"`:
  - `qubes-core-admin/qubes/api/__init__.py:357-379` (`AbstractQubesAPI.validate_number`, score `0.6582`): **safe** — explicitly enforces `len(untrusted_number) >= 20` (<=19 ASCII digits) before `int()`.
  - `qubes-app-linux-split-gpg2/splitgpg2/__init__.py:184-199` (`sanitize_int`, score `0.6332`): **safe** — bounds `length <= len(str(max_value))` before `int()`.
  - `qubes-core-admin/qubes/ext/block.py:289-297` (`BlockDevice._get_possible_partition_number`, score `0.5038`): operates on sanitized QubesDB block `port_id` (bounded by QubesDB key length).
  - Also checked `qubes-core-admin/qubes/api/misc.py:126-148` (`qubes_notify_updates`, prior `L2` / `exp-u36` finding 5): same missing length bound before `int(untrusted_update_count)`, affects only the calling qube's RPC.

### Confidence
- **High**: Every step from `85-admin-backup-restore.policy` / `admin.vm.feature.Set` (`buffer_size = 65536`) through `dvmtemplate.py:243` (`isdigit()`) and `qubes.xml` persistence to `preload-dispvm:22` (`int(value)`) is verified directly in `r44` source, and Python's 4,300-digit `ValueError` is deterministic on Python 3.11+.

---

## LEAD Q44-G-0087-02 | qubes-core-admin/linux/aux-tools/preload-dispvm:30 | `preload-dispvm:main` auto-boots hidden disposables from untrusted paranoid-mode restored AppVMs (and allows concurrent memory exhaustion)

### Trust boundary and call chain
- **Trust boundary**:
  1. `untrusted backup archive / compromised backup-restore-mgmt DispVM -> dom0` (during `qvm-backup-restore --paranoid-mode`, using shipped default policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5,18,20,22`).
  2. `compromised scoped management/GUI qube (admin-local-rwx on one AppVM) -> dom0` (for concurrent host memory exhaustion via unbounded `preload-dispvm-max`, without needing `admin.vm.Start`).
- **Exact call chain**:
  1. During `qvm-backup-restore --paranoid-mode`, an untrusted backup defines an `AppVM` (`evil-dvm`, backed by a preload-capable template and carrying attacker-controlled payloads in `private.img`, e.g. `/rw/config/rc.local` or user-session autostart entries) with `template_for_dispvms=True` and `preload-dispvm-max="1"` (or a large integer such as `"100"`).
  2. `qubesadmin/backup/restore.py:2111-2146` restores `template_for_dispvms=True` and `preload-dispvm-max` verbatim via `admin.vm.property.Set` and `admin.vm.feature.Set`, both permitted by default `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:18,20` (`@tag:backup-restore-mgmt` -> `@tag:backup-restore-in-progress`); `qubes/ext/admin.py:30-35` omits `preload-dispvm-max` from `PROHIBITED_FEATURES`.
  3. During restore itself, the immediate `domain-preload-dispvm-start` fired by `dvmtemplate.py:267` is blocked by `BackupRestoreExtension.on_domain_pre_start` (`qubes/ext/backup_restore.py:37`) because `DispVM.__init__` (`qubes/vm/dispvm.py:451`) copies `backup-restore-in-progress` from `evil-dvm`. However, `evil-dvm`'s `template_for_dispvms=True` and `preload-dispvm-max` remain persisted in `qubes.xml`.
  4. When restore finishes, `RestoreInDisposableVM.finalize_tags()` (`qubesadmin/backup/dispvm.py:251-265`) adds `restored-from-backup-at-YYYY-MM-DD` and removes `backup-restore-in-progress`, without stripping `preload-dispvm-max`.
  5. On the next reboot, `qubes-core-admin/linux/systemd/qubes-preload-dispvm.service:9` (enabled via `rpm_spec/core-dom0.spec.in:144`) runs `/usr/lib/qubes/preload-dispvm` -> `main()` (`qubes-core-admin/linux/aux-tools/preload-dispvm:25-60`).
  6. `main()` (`preload-dispvm:30-44`) includes `evil-dvm` without checking for `restored-from-backup-*` tags or capping `maximum`, and invokes `qube.qubesd_call(qube.name, "admin.vm.CreateDisposable", "preload")` concurrently in a `ThreadPoolExecutor` (`preload-dispvm:48-60`).
  7. `qubes/api/admin.py:1775-1779` fires `domain-preload-dispvm-start` -> `DVMTemplateMixin.on_domain_preload_dispvm_used` (`qubes/vm/mix/dvmtemplate.py:553-597`) -> `DispVM.gen_disposable(self, preload=True)` (`qubes/vm/dispvm.py:1019-1044`) -> `await dispvm.start()`.
  8. Inside `DispVM.on_domain_started_dispvm` (`qubes/vm/dispvm.py:696-769`), the hidden (`internal=True`) disposable boots `evil-dvm`'s untrusted restored `private` volume and waits for `qubes.WaitForRunningSystem` and `qubes.WaitForSession` to complete **before** pausing — executing attacker-controlled boot/session code from the restored backup without user interaction, with `evil-dvm`'s `netvm` (typically `sys-firewall`), and (with high `preload-dispvm-max` or multiple restored AppVMs dispatched concurrently via `ThreadPoolExecutor`) starting up to `available_memory // vm.memory` disposables simultaneously and exhausting free host RAM above `preload-dispvm-threshold` (default `0` if unset).
  9. The same post-restore trigger also fires on suspend/resume via `internal.SuspendPost` (`qubes/api/internal.py:464-470` -> `qubes/vm/dispvm.py:get_preload_templates`).

### Attacker-controlled input, vulnerable code, and failure mode
- **Attacker controls**: `template_for_dispvms=True`, `preload-dispvm-max` (any positive integer, e.g. `"1"` or `"100"`), and `private.img` contents of one or more `AppVM`s in an untrusted backup restored with `--paranoid-mode` (or `preload-dispvm-max` on a managed AppVM for a scoped `admin-local-rwx` caller).
- **Vulnerable code** (`qubes-core-admin/linux/aux-tools/preload-dispvm:30-60`):
```python
    appvms = [
        qube
        for qube in domains
        if (
            qube.klass == "AppVM"
            and getattr(qube, "template_for_dispvms", False)
            and (
                (qube != default_dispvm and get_preload_max(qube))
                or (
                    (qube == default_dispvm and global_max)
                    or (global_max is None and get_preload_max(qube))
                )
            )
        )
    ]
    method = "admin.vm.CreateDisposable"
    loop = asyncio.get_running_loop()
    tasks = []
    with concurrent.futures.ThreadPoolExecutor() as executor:
        for qube in appvms:
            if qube == default_dispvm and global_max is not None:
                maximum = global_max
                msg = f"global:{qube}:{maximum}"
            else:
                maximum = get_preload_max(qube)
                msg = f"{qube}:{maximum}"
            print(repr(msg))
            exec_args = qube.qubesd_call, qube.name, method, "preload"
            future = loop.run_in_executor(executor, *exec_args)
            tasks.append(future)
        await asyncio.gather(*tasks)
```
- **What goes wrong**:
  1. **Unintended automatic execution of untrusted restored backup code**: On reboot (via `preload-dispvm:main`) or resume (`SuspendPost`), dom0 automatically boots hidden (`internal=True`) disposables from an untrusted paranoid-mode restored AppVM even if the user never starts that AppVM or opens a disposable from it, executing `/rw` startup/session code before `pause()` (and with network connectivity if `netvm` is set). Note that a paranoid-mode backup can similarly leave `autostart=True` on a restored AppVM (which starts visibly via `qubes-vm@.service`); `preload-dispvm` creates an additional stealthy (`internal=True`) auto-execution vector even when `autostart=False` and even if `autostart` is audited or stripped.
  2. **Concurrent host RAM exhaustion / preload starvation**: Because `preload-dispvm:main` caps neither per-qube `maximum` nor total concurrent preload requests, and launches all matching templates in parallel via `ThreadPoolExecutor`, each concurrent `on_domain_preload_dispvm_used` reads `/var/run/qubes/qmemman-avail-mem` before sibling preloads allocate memory, allowing a high `preload-dispvm-max` (or multiple restored AppVMs) to saturate host memory and starve legitimate preloads (`default_dispvm`).

### Preconditions and unverified assumptions
- **Preconditions under Qubes OS defaults**:
  - User restores an untrusted backup using `qvm-backup-restore --paranoid-mode` (`85-admin-backup-restore.policy` is active by default), and subsequently reboots (for `preload-dispvm`) or suspends/resumes (for `internal.SuspendPost`).
  - Restored `AppVM` references a preload-capable template (default Fedora/Debian templates in Qubes 4.3/4.4 support `qubes.WaitForRunningSystem` and `qubes.WaitForSession`).
  - `qubes-preload-dispvm.service` is enabled and kernel cmdline does not set `qubes.skip_autostart`.
  - **Explicit bound**: Mid-restore auto-boot while `backup-restore-in-progress` is still present does **not** happen (verified in `qubes/vm/dispvm.py:451` and `qubes/ext/backup_restore.py:37`, matching the prior live retraction of `H02-05`); execution occurs post-restore after `finalize_tags()` removes `backup-restore-in-progress`.
- **Unverified assumptions**: Source review only; live end-to-end reboot after paranoid restore with `preload-dispvm-max` set was not executed in this lane.

### Decisive verification observation
- Restore an untrusted backup containing an `AppVM` (`autostart=False`, `template_for_dispvms=True`, `preload-dispvm-max="1"`, and a marker script in `/rw/config/rc.local`) using `qvm-backup-restore --paranoid-mode`:
  1. Confirm that after restore finishes (`finalize_tags()`), `evil-dvm` has `restored-from-backup-*`, `template_for_dispvms=True`, `preload-dispvm-max="1"`, and `autostart=False`.
  2. Run `/usr/lib/qubes/preload-dispvm` (as executed at next boot by `qubes-preload-dispvm.service`).
  3. Observe that `preload-dispvm` prints `'evil-dvm:1'` and triggers `admin.vm.CreateDisposable+preload`, booting an `internal=True` `dispNNNN` from `evil-dvm` whose `/rw/config/rc.local` executes before `dispNNNN` is paused.
  4. With `preload-dispvm-max` stripped/denied during paranoid restore (in `85-admin-backup-restore.policy` and/or `qubesadmin/backup/dispvm.py`) and/or `preload-dispvm` skipping `restored-from-backup-*` templates, confirm zero disposables are preloaded from `evil-dvm`.

### Duplicate check (`history.tsv` and `ref/tracker/`)
- **Previously identified in tracker (`H05B-01`), NEVER fixed upstream**:
  - `ref/tracker/verification/adversarial-review/08-third-pass-deep-hunt-ledger.md:107-110` refuted mid-restore boot (`H02-05`) and explicitly confirmed post-restore auto-boot after `finalize_tags()` removes `backup-restore-in-progress` (`H05B-01`).
  - Tracker-only patches (`patches/verified/core-python/11317b-qubes-core-admin-client-paranoid-restore-main.patch:62` stripping `preload-dispvm-max` in `qubesadmin/backup/dispvm.py`, and withdrawn `03-UNSAFE-qubes-core-admin-firewall-restore-devices.patch:62` denying `admin.vm.feature.Set +preload-dispvm-max` in `85-admin-backup-restore.policy`) were **not** included in upstream PRs `QubesOS/qubes-core-admin#1032` or `qubes-core-admin-client#543` (which cover only `backup-restore-*` tags).
  - Unfixed in both `r44` and `r43`. Note also that the `ThreadPoolExecutor` concurrent RAM-exhaustion / `qmemman-avail-mem` race in `preload-dispvm:48-60` was not previously analyzed in the tracker.

### Comparison tree (`r43`)
- **Affected**: `qubes-core-admin/linux/aux-tools/preload-dispvm` and `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy` have the same vulnerable behavior in `r43` (`preload-dispvm` is byte-for-byte identical between `r43` and `r44`).

### Cross-repo variant check (`qubesidx.py`)
- `qubesidx.py similar r44:qubes-core-admin/linux/aux-tools/preload-dispvm:main`:
  - `qubes-core-admin/qubes/vm/dispvm.py:110-137` (`get_preload_templates`, score `0.8247`) -> called by `internal.SuspendPost` (`qubes/api/internal.py:464-470`): **same post-restore auto-boot trigger** on host suspend/resume (`domain-preload-dispvm-start` fired for every template in `get_preload_templates(self.app)`).
  - `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:517-600` (`on_domain_preload_dispvm_used`, score `0.8756`): computes `unrestricted_preload = int(available_memory / memory)` with no upper bound and starts all `can_preload` disposables concurrently via `asyncio.gather`, racing `qmemman-avail-mem` when invoked concurrently for multiple templates by `preload-dispvm:main`.
  - `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:248-270` (`on_feature_set_preload_dispvm_max`, score `0.7862`): triggers preload on feature set (blocked during paranoid restore by `BackupRestoreExtension.on_domain_pre_start`, active immediately for non-paranoid restore or scoped `admin-local-rwx`).
- `qubesidx.py query --tree r44 "preload-dispvm-max backup restore paranoid autostart disposable"`:
  - `qubes-core-admin/qubes/api/admin.py:1744-1786` (`QubesAdminAPI.create_disposable`, score `0.7369`): dispatches `admin.vm.CreateDisposable+preload` directly into `domain-preload-dispvm-start`.
  - Checked `qubes-core-admin/qubes/ext/backup_restore.py:32-40`: blocks starting a VM while `backup-restore-in-progress` is set, but imposes no restriction once `finalize_tags()` removes the tag, and `qubes/ext/admin.py:30-35` leaves `preload-dispvm-max` out of `PROHIBITED_FEATURES`.

### Confidence
- **Medium**: The full code path (`85-admin-backup-restore.policy` -> `restore.py` -> `finalize_tags()` -> `preload-dispvm:main` -> `admin.vm.CreateDisposable+preload` -> `DispVM.start()` running `/rw` before `pause()`) is completely verified in source, but confidence is `medium` rather than `high` because (a) exploitation requires the user to restore an untrusted backup in `--paranoid-mode` (an uncommon, opt-in workflow) or grant `admin-local-rwx` to a non-dom0 domain, (b) `autostart=True` is similarly unfiltered in upstream paranoid restore, and (c) the post-reboot execution was not re-tested live in this source-only lane.
