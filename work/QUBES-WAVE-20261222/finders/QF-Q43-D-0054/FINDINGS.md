# Findings — Chunk `Q43-D-0054`

## LEAD Q43-D-0054-01 | qubes-core-admin/qubes/api/admin.py:1176 | Paranoid backup restore can set gui-secure-paste-sequence, GUI anti-spoofing, and emulator features via admin.vm.feature.Set

- **Trust boundary & call chain:**
  - Trust boundary: Untrusted backup archive / compromised paranoid-restore DisposableVM (`@tag:backup-restore-mgmt`) -> `dom0` (`qubesd`, `qvm-start-daemon`, `qubes-guid`) and higher-trust qubes (e.g. `vault`) via the Qubes global inter-VM clipboard and dom0 GUI isolation.
  - Exact call chain:
    1. User runs `qvm-backup-restore --paranoid-mode` on an untrusted backup. `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:15` permits:
       `admin.vm.feature.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`.
    2. Even without exploiting the restore DispVM, stock `qubesadmin/backup/restore.py:2143-2148` replays every `<feature>` from the untrusted backup's `qubes.xml` via `new_vm.features[feature] = value`, calling `admin.vm.feature.Set+<feature>` on `dom0` (a compromised `@tag:backup-restore-mgmt` DispVM can also invoke `admin.vm.feature.Set` directly).
    3. `QubesAdminAPI.vm_feature_set` (`qubes-core-admin/qubes/api/admin.py:1176-1193`) checks only ASCII syntax and calls `self.fire_event_for_permission(value=value)`.
    4. `AdminExtension.on_feature_set_or_remove` (`qubes-core-admin/qubes/ext/admin.py:29-34, 62-74`) blocks only four features in `PROHIBITED_FEATURES` (`deferred-netvm-original`, `preload-dispvm`, `preload-dispvm-completed`, `preload-dispvm-in-progress`), permitting all `gui-*`, `qemu-extra-args`, `preload-dispvm-max`, `rpc-clipboard`, and `boot-mode.*` features.
    5. When the user later starts the restored qube, `dom0`'s `qvm-start-daemon` (`qubesadmin/tools/qvm_start_daemon.py:198-286, 675-680`) reads `vm.features.get("gui-...")` for all 12 entries in `GUI_DAEMON_OPTIONS` (`qvm_start_daemon.py:97-118`), serializes them to `/var/run/qubes/guid-conf.<xid>`, and launches `/usr/bin/qubes-guid -C /var/run/qubes/guid-conf.<xid>`.
    6. `qubes-guid` (`qubes-gui-daemon/gui-daemon/xside.c:4679-4765, 4864-4866`) loads the per-VM `global:` section into `Ghandles` (`g->paste_seq_mask`, `g->paste_seq_key`, `g->copy_seq_mask`, `g->copy_seq_key`, `g->allow_fullscreen`, `g->override_redirect_protection`, `g->allow_utf8_titles`). On matching keypress, `is_special_keypress()` (`xside.c:1581-1665`) evaluates `qubes.ClipboardPaste` (`qubes-gui-daemon/common/90-default-gui-daemon.policy:8`, where `ask` is treated as `allow` for the configured paste sequence) and sends the global clipboard (`MSG_CLIPBOARD_DATA`) to the restored qube.
    7. For HVM / TemplateVM restores, `templates/libvirt/xen.xml:189-209` also interpolates `vm.features.check_with_template('qemu-extra-args', '')` directly into `<emulator cmdline="..."/>`, which `qubes-vmm-xen-stubdom-linux/rootfs/init:20-90` parses as `dm_args` (including `-qubes-audio:audiovm_xid=...` and arbitrary QEMU CLI arguments).

- **Attacker control, vulnerable code, and what goes wrong:**
  - The attacker controls all `<feature>` names and ASCII values in the untrusted backup (or arbitrary `admin.vm.feature.Set` calls from a compromised `@tag:backup-restore-mgmt` DispVM) for every restored qube.
  - Vulnerable code (`qubes-core-admin/qubes/api/admin.py:1176-1193`):
    ```python
    @qubes.api.method("admin.vm.feature.Set", scope="local", write=True)
    async def vm_feature_set(self, untrusted_payload):
        untrusted_value = untrusted_payload.decode("ascii", errors="strict")
        del untrusted_payload
        if re.match(r"\A[a-zA-Z0-9_.-]+\Z", self.arg) is None:
            raise qubes.exc.QubesValueError(
                "feature name contains illegal characters"
            )
        if re.match(r"\A[\x20-\x7E]*\Z", untrusted_value) is None:
            raise qubes.exc.QubesValueError(
                f"{self.arg} value contains illegal characters"
            )
        value = untrusted_value
        del untrusted_value

        self.fire_event_for_permission(value=value)
        self.dest.features[self.arg] = value
        self.app.save()
    ```
  - Companion permission filter (`qubes-core-admin/qubes/ext/admin.py:29-34, 62-74`):
    ```python
    PROHIBITED_FEATURES = [
        "deferred-netvm-original",
        "preload-dispvm",
        "preload-dispvm-completed",
        "preload-dispvm-in-progress",
    ]
    ...
    @qubes.ext.handler(
        "admin-permission:admin.vm.feature.Set",
        "admin-permission:admin.vm.feature.Remove",
    )
    def on_feature_set_or_remove(self, vm, event, arg, **kwargs):
        if arg in PROHIBITED_FEATURES:
            raise qubes.exc.PermissionDenied(...)
    ```
  - What goes wrong:
    1. **Silent global inter-VM clipboard exfiltration (`gui-secure-paste-sequence`):** Both `validator_key_sequence()` (`qvm_start_daemon.py:55-76`) and `parse_key_sequence()` (`xside.c:4679-4732`) accept a single unmodified key (e.g. `space`, `Return`, `a`, or `Ctrl-v`), setting `g->paste_seq_mask = 0` and `g->paste_seq_key = XK_space`. When the user later interacts with the restored qube and presses that ordinary key while sensitive data (e.g. a password copied from `vault`) sits in the Qubes global clipboard, `qubes-guid` in dom0 silently pastes the global clipboard directly into the untrusted restored qube without the user ever pressing `Ctrl+Shift+V` (and without prompting, because default `90-default-gui-daemon.policy:8` treats `ask` as `allow` for the VM's paste sequence).
    2. **Silent global clipboard hijacking (`gui-secure-copy-sequence`):** Setting `gui-secure-copy-sequence` to a common key (e.g. `Return`) causes an ordinary keypress in the restored qube to overwrite the Qubes global clipboard with attacker-controlled data, poisoning the user's next `Ctrl+Shift+V` into a higher-trust qube.
    3. **Complete dom0 GUI anti-spoofing bypass (`gui-override-redirect-protection=""`, `gui-override-redirect="allow"`, `gui-allow-fullscreen="1"`, `gui-allow-utf8-titles="1"`):** Disables `g->override_redirect_protection` (`xside.c:2047`), allows `WINDOW_FLAG_FULLSCREEN` (`xside.c:3398, 3453`), and enables UTF-8 window titles (`xside.c:4760`), letting the restored untrusted qube cover 100% of the dom0 screen without colored Qubes borders/labels to spoof dom0 prompts, lock screens, or VaultVM windows.
    4. **Emulator/preloading abuse (`qemu-extra-args`, `preload-dispvm-max`, `rpc-clipboard`):** Allows injecting arbitrary stubdom QEMU CLI arguments into `xen.xml` (inherited by AppVMs if set on a restored TemplateVM) and configuring `preload-dispvm-max` / `rpc-clipboard` without dom0 consent.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: The user restores an untrusted backup using `qvm-backup-restore --paranoid-mode` (the Qubes feature specifically designed to safely restore untrusted backups) and later starts and interacts with a restored qube. For clipboard exfiltration, the user must have non-empty data in the Qubes global clipboard (and no custom `deny` rule in `qubes.ClipboardPaste` blocking the source->restored-VM pair).
  - Unverified assumption: Source-only review; end-to-end live behavior of `qvm-backup-restore --paranoid-mode` -> `qvm-start-daemon` -> `qubes-guid` keypress clipboard paste has not been executed on a live Qubes host in this session.

- **Decisive observation for verification testing:**
  - Restore a minimal backup containing a test AppVM with `<feature name="gui-secure-paste-sequence">space</feature>`, `<feature name="gui-allow-fullscreen">1</feature>`, and `<feature name="gui-override-redirect-protection"></feature>` using `qvm-backup-restore --paranoid-mode`.
  - Check in `dom0` that: (1) `qvm-features <restored-vm>` retains those three features after restore completes; (2) starting `<restored-vm>` generates `/var/run/qubes/guid-conf.<xid>` containing `secure_paste_sequence = "space";`, `allow_fullscreen = true;`, and `override_redirect_protection = false;`; (3) after copying a canary string into the Qubes global clipboard from another qube (`Ctrl+Shift+C`), pressing a plain `Space` key in `<restored-vm>` delivers the canary string into `<restored-vm>`'s X11 clipboard.

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **New.** Zero hits in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` for `gui-secure-paste`, `secure_paste_sequence`, `gui-override-redirect-protection`, or paranoid backup restore setting `gui-*` / `qemu-extra-args` features.
  - Distinct from `02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md` (`#11358`/`#1032`/`#543`, which covered leftover `backup-restore-*` tags and `net.fake-ip`), `67-LOW` (`#1013`, unmerged `sriov-pool` PR), `87-MEDIUM` (`#11412`, `disp-mgmt-*` naming), and `#11414`/`#1033` (`default_dispvm` property).

- **Presence in `r44`:**
  - **Yes — same vulnerable code in `r44`:**
    - `r44/qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:18` still grants `admin.vm.feature.Set * @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0`.
    - `r44/qubes-core-admin/qubes/api/admin.py:1534-1561` (`QubesAdminAPI.vm_feature_set`) still permits arbitrary ASCII feature names and values.
    - `r44/qubes-core-admin/qubes/ext/admin.py:30-35, 81-93` (`PROHIBITED_FEATURES`) still blocks only the same 4 features.

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_feature_set` (and `r44`):
    - Checked `qubes-core-admin/qubes/ext/admin.py:AdminExtension.on_feature_set_or_remove` (r43:62-74, r44:81-93) — only checks 4 `PROHIBITED_FEATURES` (root cause companion).
    - Checked `qubes-core-admin/qubes/api/misc.py:QubesMiscAPI.qubes_features_request` (r43:35-69, r44:36-80) and `qubes/ext/core_features.py:CoreFeatures.qubes_features_request` (r43:31-235) — allow-lists specific guest-requested features (`os-*`, `supported-feature.*`, `supported-rpc.*`, `boot-mode.*`), does NOT allow `gui-*` or `qemu-extra-args`.
    - Checked `qubes-core-admin/qubes/api/admin.py:QubesAdminAPI.vm_property_set` (r43:296-301) and `r44/qubes/ext/admin.py:on_property_set_or_reset` (r44:67-79) — `85-admin-backup-restore.policy` also grants `admin.vm.property.Set *` on `@tag:backup-restore-in-progress`, where `PROHIBITED_PROPERTIES` in `r44` only blocks `allowed_reboots_counter` and `active_template` (already examined in `dom0-core-and-xen-notes-2026-12-13.md` / `#11414`).
  - `qubesidx.py query "admin.vm.feature.Set PROHIBITED_FEATURES backup-restore-mgmt gui-secure-paste-sequence"`:
    - Checked hits `AdminExtension.on_feature_set_or_remove` (r44:81-93), `QubesMiscAPI.qubes_features_request` (r44:36-80), `QubesMiscAPI.qubes_notify_tools` (r44:82-124), `QubesAdminAPI.vm_feature_set` (r44:1534-1561), `WindowsFeatures.qubes_features_request` (r44:27-64 — sets `os`, `rpc-clipboard`, `stubdom-qrexec`, `audio-model`, `timezone`, `no-monitor-layout` on non-template VMs only; `rpc-clipboard` already noted in `entry-points-2026-12-17.md`), `ServicesExtension.supported_services` (r44:224-275 — allow-listed `supported-service.*`). No other unguarded `gui-*` writer found.

- **Confidence:** `high` — every link in the chain (`85-admin-backup-restore.policy:15` -> `restore.py:2143-2148` -> `admin.py:1176-1193` -> `ext/admin.py:29-34,62-74` -> `qvm_start_daemon.py:55-76,97-286,675-680` -> `xside.c:1581-1665,2047,3398,3453,4679-4765,4864-4866` -> `90-default-gui-daemon.policy:8`) was verified directly in the shipped source code.

---

## LEAD Q43-D-0054-02 | qubes-core-admin/qubes/api/admin.py:1191 | Rejected vm-config.* and custom-persist.* features remain in memory after exception in vm_feature_set, bypassing validation and breaking VM startup

- **Trust boundary & call chain:**
  - Trust boundary: Untrusted paranoid-restore DisposableVM (`@tag:backup-restore-mgmt`, or any caller permitted `admin.vm.feature.Set`) -> `dom0` (`qubesd` configuration store `qubes.xml`, `VMConfig` / `CustomPersist` QubesDB export on VM startup).
  - Exact call chain:
    1. Caller invokes `admin.vm.feature.Set+<key>` (permitted by default in `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:15` for `@tag:backup-restore-mgmt` -> `@tag:backup-restore-in-progress`; also replayed automatically from untrusted backup XML by `qubesadmin/backup/restore.py:2143-2148`, which catches and logs exceptions and continues restoring!).
    2. `QubesAdminAPI.vm_feature_set` (`qubes-core-admin/qubes/api/admin.py:1176-1193`) validates only `\A[a-zA-Z0-9_.-]+\Z` and `\A[\x20-\x7E]*\Z`, then executes `self.dest.features[self.arg] = value` (`admin.py:1191`).
    3. `Features.__setitem__` (`qubes-core-admin/qubes/features.py:59-95`) fires `domain-feature-pre-set:<key>`, then mutates the dictionary via `super().__setitem__(key, value)` (`features.py:84`), and only **after** mutation fires `domain-feature-set:<key>` (`features.py:87, 94`).
    4. Both `VMConfig.on_domain_feature_set` (`qubes-core-admin/qubes/ext/vm_config.py:45-73`) and `CustomPersist.on_domain_feature_set` (`qubes-core-admin/qubes/ext/custom_persist.py:107-121`) register on `domain-feature-set:*` instead of `domain-feature-pre-set:*` (contrast `ServicesExtension.on_domain_feature_pre_set` at `qubes/ext/services.py:114`).
    5. When `VMConfig` or `CustomPersist` rejects an invalid key/value by raising `QubesValueError`, `self.app.save()` (`admin.py:1192`) is skipped for that single call, **but neither `Features.__setitem__` nor `vm_feature_set` rolls back `self.dest.features[self.arg]`**.
    6. The very next `self.app.save()` triggered by any subsequent valid `admin.vm.feature.Set`, `admin.vm.property.Set`, `admin.vm.tag.Set`, or restore step persists the rejected feature to `/var/lib/qubes/qubes.xml`.
    7. When the VM later starts (`domain-qdb-create`):
       - `VMConfig.on_domain_qdb_create` (`qubes/ext/vm_config.py:34-43`) performs **no validation** and directly writes `/vm-config/-foo`, `/vm-config/.`, `/vm-config/..` to QubesDB (bypassing the leading-`-` option-injection and `.`/`..` defenses), and writes `/vm-config/<53+ chars>` exceeding QubesDB's 63-byte path limit (raising `qubesdb.Error` and aborting VM start).
       - `CustomPersist.on_domain_qdb_create` (`qubes/ext/custom_persist.py:97-105`) calls `_check_key` / `_check_value` and raises `QubesValueError`, aborting VM startup until manually removed.

- **Attacker control, vulnerable code, and what goes wrong:**
  - The attacker controls `self.arg` (`vm-config.-<name>`, `vm-config..`, `vm-config...`, `vm-config.<53+ chars>`, `custom-persist.<key>`) and `untrusted_payload` (`value`) in `admin.vm.feature.Set`.
  - Vulnerable code (`qubes-core-admin/qubes/api/admin.py:1190-1192`):
    ```python
        self.fire_event_for_permission(value=value)
        self.dest.features[self.arg] = value
        self.app.save()
    ```
  - Companion post-mutation write and late validators (`qubes/features.py:84-95`, `qubes/ext/vm_config.py:34-68`, `qubes/ext/custom_persist.py:107-117`):
    ```python
        super().__setitem__(key, value)
        if has_oldvalue:
            self.subject.fire_event(
                "domain-feature-set:" + key,
                feature=key,
                value=value,
                oldvalue=oldvalue,
            )
    ```
    ```python
    @qubes.ext.handler("domain-feature-set:*")
    def on_domain_feature_set(self, vm, event, feature, value, oldvalue=None):
        if not feature.startswith(PREFIX):
            return
        config = feature[len(PREFIX) :]
        if len(config) > 52:
            raise qubes.exc.QubesValueError(
                "VM config name must not exceed 46 bytes"
            )
        if not config:
            raise qubes.exc.QubesValueError("Empty config name not allowed")
        if not (("a" <= config[0] <= "z") or ("A" <= config[0] <= "Z")):
            raise qubes.exc.QubesValueError(
                "Config name must start with an ASCII letter"
            )
    ```
  - What goes wrong: Because `restore.py:2143-2148` catches `Exception` on each feature and continues calling `admin.vm.feature.Set` / `property.Set` / `tag.Set` (which call `self.app.save()`), a rejected `vm-config.*` or `custom-persist.*` feature is silently persisted into `qubes.xml` despite returning `QubesValueError` on the Admin API call. On VM start, `VMConfig` bypasses its `-`/`.`/`..` validation when exporting `/vm-config/<config>` to QubesDB, and overlong `vm-config.*` or malformed `custom-persist.*` features permanently break VM startup. (Note: verified directly against the real r43 `Features`, `VMConfig`, and `CustomPersist` classes in Python.)

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: Attacker can trigger `admin.vm.feature.Set` (via paranoid backup restore `@tag:backup-restore-mgmt` -> `@tag:backup-restore-in-progress`, or any delegated `admin-local-rwx` caller), followed by any subsequent call that triggers `self.app.save()`.
  - Security impact note: Under the Qubes OS threat model, the impact is validation bypass into `/vm-config/*` (leading-`-`/`.`/`..` keys written to the restored VM's own QubesDB) and persistent startup DoS of the restored VM (not dom0 code execution).

- **Decisive observation for verification testing:**
  - Call `admin.vm.feature.Set+vm-config.-injected` (payload `1`) and `admin.vm.feature.Set+custom-persist.bad` (payload `notabs`) on a halted VM; observe both calls return `QubesValueError`.
  - Immediately call `admin.vm.feature.Get+vm-config.-injected` and `admin.vm.feature.Get+custom-persist.bad` (or `admin.vm.feature.List`) and observe both rejected features are still present on the VM; perform any unrelated `admin.vm.feature.Set` (saving `qubes.xml`), restart `qubesd`, and verify both rejected features persist and that starting the VM writes `/vm-config/-injected` to QubesDB (and fails `domain-qdb-create` on `custom-persist.bad`).

- **Duplicate check (`history.tsv` and `ref/tracker/`):**
  - **New.** Zero matches in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` for `on_domain_feature_set`, `VMConfig`, or `CustomPersist` post-mutation validation bypass. (Related structural pattern in `DeviceCollection.assign` retaining refused USB assignments was recorded in `entry-points-2026-12-17.md`, which is a separate device-collection bug.)

- **Presence in `r44`:**
  - **Yes — same vulnerable code in `r44`:**
    - `r44/qubes-core-admin/qubes/api/admin.py:1560-1561` (`QubesAdminAPI.vm_feature_set`)
    - `r44/qubes-core-admin/qubes/features.py:84-95` (`Features.__setitem__`)
    - `r44/qubes-core-admin/qubes/ext/vm_config.py:35-73` (`VMConfig.on_domain_feature_set` still hooks `domain-feature-set:*`, `on_domain_qdb_create` still unvalidated)
    - `r44/qubes-core-admin/qubes/ext/custom_persist.py:98-121` (`CustomPersist.on_domain_feature_set` still hooks `domain-feature-set:*`)

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/vm_config.py:VMConfig.on_domain_feature_set` and `qubesidx.py similar r44:qubes-core-admin/qubes/ext/custom_persist.py:CustomPersist.on_domain_feature_set`:
    - Checked `qubes-core-admin/qubes/ext/services.py:ServicesExtension.on_domain_feature_pre_set` (r43:114-140) — **clean** (properly validates on `domain-feature-pre-set:*` before dict mutation).
    - Checked `qubes-core-admin/qubes/ext/services.py:ServicesExtension.on_domain_feature_set` (r43:142-179) — **clean** (only performs runtime QubesDB sync and `service.meminfo-writer` migration; validation is in `pre_set`).
    - Checked `qubes-core-admin/qubes/ext/custom_persist.py:CustomPersist.on_domain_feature_set` (r43:107-121, r44:107-121) — **affected sibling** (included in this lead).
  - `qubesidx.py query "domain-feature-set raise QubesValueError instead of domain-feature-pre-set"`:
    - Checked `AdminVM.on_feature_pre_set_preload_dispvm_{max,threshold,delay}` (r43:383-466), `DVMTemplateMixin.on_feature_pre_set_preload_dispvm*` (r43:181-332), `DispVM.on_feature_pre_set_ephemeral_storage` (r44:882-903) — all **clean** (properly use `domain-feature-pre-set:*`).
    - Checked `DVMTemplateMixin.on_feature_set_preload_dispvm_max` (r43:247-269) and `TemplateVM.on_feature_bootmode_appvm_set` (r43:125-140) — do not perform validation raises.

- **Confidence:** `high` — directly reproduced in Python against the real `r43` `Features`, `VMConfig`, and `CustomPersist` implementations (`QubesValueError` raised while rejected keys remained in `vm.features`, `VMConfig.on_domain_qdb_create` exported `/vm-config/-injected`, `/vm-config/.`, `/vm-config/..`, and `CustomPersist.on_domain_qdb_create` raised `QubesValueError` blocking VM start).
