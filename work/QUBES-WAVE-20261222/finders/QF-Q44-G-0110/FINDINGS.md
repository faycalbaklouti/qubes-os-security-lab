# Security Audit Findings: Q44-G-0110

## LEAD Q44-G-0110-01 | qubes-core-admin/qubes/ext/gui.py:132 | Missing property-reset:default_guivm handler leaves stale guivm-* authorization tags on all default-GuiVM qubes

- **Trust boundary & call chain:** `Former GuiVM (or newly created qube reusing former GuiVM name) -> dom0 / peer qubes`
  1. Administrator resets `default_guivm` back to `dom0` via `admin.property.Reset+default_guivm` (`qubes-core-admin/qubes/api/admin.py:439-450` -> `delattr(app, "default_guivm")`), or deletes the `default_guivm` domain triggering `Qubes.on_domain_deleted` (`qubes-core-admin/qubes/app.py:1982-1994` -> `delattr(self, "default_guivm")`).
  2. `qubes.property.__delete__` (`qubes-core-admin/qubes/__init__.py:310-314`) fires `"property-reset:default_guivm"` on `app` (and never fires `"property-set:default_guivm"`).
  3. `GUI.on_property_set_default_guivm` (`qubes-core-admin/qubes/ext/gui.py:132-143`) registers ONLY for `"property-set:default_guivm"`, so it does not run.
  4. `SystemInfoCache` (`qubes-core-admin/qubes/api/internal.py:41-66, 103-108`) also registers no `property-reset:default_guivm` handler on `app`, relying on per-VM `property-set:guivm` / `domain-tag-*` events that never fire.
  5. `qrexec-policy-daemon` (`qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:247-259`, `policy.EvalGUI`) and Admin API / qrexec policies referencing `@tag:guivm-<old_guivm>` continue authorizing the former GuiVM across all default-`guivm` domains.

- **Attacker control, vulnerable code, and failure mode:**
  A compromised GuiVM (e.g., `sys-gui`) that an administrator revokes by resetting `default_guivm` to default (`dom0`), or a later VM created with the deleted GuiVM's name, exploits the stale protected tag `guivm-<old_guivm>` remaining on every VM whose `guivm` property is default.

  ```python
  # qubes-core-admin/qubes/ext/gui.py:132-143
      @qubes.ext.handler("property-set:default_guivm", system=True)
      def on_property_set_default_guivm(
          self, app, event, name, newvalue, oldvalue=None
      ):
          for vm in app.domains:
              if hasattr(vm, "guivm") and vm.property_is_default("guivm"):
                  vm.fire_event(
                      "property-set:guivm",
                      name="guivm",
                      newvalue=newvalue,
                      oldvalue=oldvalue,
                  )
  ```

  Because `"property-reset:default_guivm"` is unhandled, `vm.guivm` immediately resolves back to `dom0` (so `qubes-prefs default_guivm` and `qvm-prefs <vm> guivm` both display `dom0`), while every default-`guivm` qube keeps its `guivm-<old_guivm>` tag (persisted by `app.save()` in `qubes/api/admin.py:450`) and `SystemInfoCache` keeps serving both the stale tag and stale `"guivm"` field. Until `qubesd` is restarted, the revoked GuiVM keeps full `@tag:guivm-<old_guivm>` qrexec/Admin API access and `policy.EvalGUI` privileges over every default-GuiVM qube (including VaultVM and AppVMs). Compare with `qubes/app.py:2036-2075`, where `default_netvm`, `default_allowed_reboots`, and `default_dispvm` all handle both `property-set:` and `property-reset:`.

- **Preconditions & unverified assumptions:**
  - Requires a non-default `default_guivm` (such as `sys-gui`) to have been configured and then reset via `qubes-prefs -D default_guivm` / `admin.property.Reset+default_guivm` or via deleting the `default_guivm` qube, without restarting `qubesd`.
  - Default Qubes OS ships with `default_guivm=dom0`, so this affects opt-in GuiVM deployments when reverting to dom0 or replacing a GuiVM.
  - Unverified live: exact policy files shipped by `qubes-desktop-linux-manager` / GuiVM Salt formulas (outside this source tree), though `qrexec_policy_daemon.py:249-259` (`policy.EvalGUI`) and `qubes/ext/admin.py:53` (`PROTECTED_TAG_PREFIXES`) confirm `guivm-<name>` is a security-enforcement tag.

- **Decisive observation for verification:**
  Set `app.default_guivm = sys_gui` (observing `guivm-sys-gui` added to a default-`guivm` AppVM `work`), then reset `del app.default_guivm` (via `admin.property.Reset+default_guivm`). Observe that `work.guivm` is now `dom0`, yet `"guivm-sys-gui" in work.tags` remains `True`, `"guivm-dom0" in work.tags` is `False`, and `SystemInfoCache.get_system_info(app)["domains"]["work"]` still lists `"guivm-sys-gui"` in `"tags"` and `"sys-gui"` as `"guivm"`.

- **Duplicate check:** New. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/` for `default_guivm` and `property-reset:default` (0 hits). `ADV:49` (`qubes-core-admin#1015`) only covers `DispVM.__init__` / `clone_properties` tag sync.

- **Comparison with `r43`:** Same vulnerable code exists in `r43` (`qubes-core-admin/qubes/ext/gui.py:181-192`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/gui.py:GUI.on_property_set_default_guivm` and `qubesidx.py query --tree r44 "property-set default_guivm property-reset stale policy tag"`:
    - **Vulnerable sibling:** `qubes-core-admin/qubes/ext/audio.py:147-158` (`AUDIO.on_property_set_default_audiovm`) has the exact same omission of `"property-reset:default_audiovm"`, leaving stale `audiovm-<old>` tags on reset.
    - **Clean comparisons:** `qubes-core-admin/qubes/app.py:2036-2049` (`on_property_set_default_netvm`), `2051-2067` (`on_property_set_default_allowed_reboots`), and `2069-2085` (`on_property_set_default_dispvm`) all handle both `property-set:` and `property-reset:`.

- **Confidence:** `high` — directly proven from `property.__delete__` (`qubes/__init__.py:310-314`), `admin.py:449`, `app.py:1994`, `gui.py:132-143`, `api/internal.py:103-149`, and `qrexec_policy_daemon.py:249-259`.

---

## LEAD Q44-G-0110-02 | qubes-core-admin/qubes/ext/core_features.py:119 | Repeated qubes.FeaturesRequest with fresh boot-mode.* keys grows dom0 qubesd Emitter._match_event_handlers cache without bound (R4.4)

- **Trust boundary & call chain:** `guest (StandaloneVM or TemplateVM) -> dom0 (qubesd)`
  1. Compromised StandaloneVM or TemplateVM writes 64 unique `/features-request/boot-mode.kernelopts.<unique_id>` keys to its QubesDB and invokes `qubes.FeaturesRequest` on `dom0` (permitted for `@anyvm` by default in `qubes-core-admin/qubes-rpc-policy/90-default.policy:25`).
  2. `QubesMiscAPI.qubes_features_request` (`qubes-core-admin/qubes/api/misc.py:42-80`) fires `"features-request"`.
  3. `CoreFeatures.qubes_features_request` (`qubes-core-admin/qubes/ext/core_features.py:119-178`) deletes up to 64 old `boot-mode.*` keys and inserts up to 64 new attacker-named `boot-mode.*` keys into `vm.features`.
  4. `Features.__delitem__` and `Features.__setitem__` (`qubes-core-admin/qubes/features.py:55-57, 70-95`) fire four distinct events per rotated key: `domain-feature-pre-delete:<key>`, `domain-feature-delete:<key>`, `domain-feature-pre-set:<key>`, and `domain-feature-set:<key>`.
  5. `Emitter._get_event_funcs` (`qubes-core-admin/qubes/events.py:206-243`) invokes `Emitter._match_event_handlers(handlers_tuple, event)` (`qubes/events.py:178-187`) for each class in the VM's MRO plus `self`.
  6. `Emitter._match_event_handlers` is decorated with `@functools.cache` (unbounded `maxsize=None`, introduced in `r44`), permanently caching every unique `(handlers_tuple, event)` key until `Emitter.close()` runs.

- **Attacker control, vulnerable code, and failure mode:**
  The attacker controls up to 64 arbitrary `bootmode_name` suffixes per `qubes.FeaturesRequest` call (each QubesDB path up to 63 bytes via `QDB_MAX_PATH=64`, leaving 24 bytes for `<bootmode_name>` after `/features-request/boot-mode.kernelopts.`).

  ```python
  # qubes-core-admin/qubes/ext/core_features.py:166-178
          if (
              # Disallow duplicate boot mode names
              len(new_bootmode_names) == len(set(new_bootmode_names))
              # Don't allow more than 64 boot modes
              and len(new_bootmode_info) <= 64
              # Don't allow wiping all boot modes
              and len(new_bootmode_info) > 0
          ):
              for feature_key in old_bootmode_info:
                  if feature_key not in new_bootmode_info:
                      del vm.features[feature_key]
              for feature_key, feature_val in new_bootmode_info.items():
                  vm.features[feature_key] = feature_val
  ```

  ```python
  # qubes-core-admin/qubes/events.py:178-187 (r44)
      @staticmethod
      @functools.cache
      def _match_event_handlers(handlers_tuple: tuple, event: str) -> tuple:
          handlers = tuple(
              h_func
              for h_name, h_func_set in handlers_tuple
              for h_func in h_func_set
              if fnmatch.fnmatchcase(event, h_name)
          )
          return handlers
  ```

  Even though `core_features.py:170` bounds the live `vm.features` dictionary to 64 boot-mode keys, rotating fresh key names across repeated `qubes.FeaturesRequest` calls emits up to 256 new unique `event` strings per RPC, inserting ~1,000+ permanent cache entries per call into `Emitter._match_event_handlers`'s unbounded `@functools.cache` inside dom0's long-lived `qubesd` daemon. Because `cache_clear()` is only called in `Emitter.close()` (`qubes/events.py:113-115`), a compromised StandaloneVM or TemplateVM can grow `qubesd`'s resident memory without bound until dom0 OOM-kills `qubesd` (breaking VM management for all qubes).

- **Preconditions & unverified assumptions:**
  - Works under default Qubes OS R4.4 policy (`90-default.policy:25: qubes.FeaturesRequest * @anyvm dom0 allow`) from any compromised StandaloneVM or TemplateVM (no `template` attribute).
  - Assumes no unrelated `Emitter.close()` (e.g., DispVM teardown) clears the shared staticmethod cache faster than the guest can invoke `qubes.FeaturesRequest`; in a tight loop, a single guest easily outpaces normal VM shutdowns.

- **Decisive observation for verification:**
  From a StandaloneVM or TemplateVM on `r44`, invoke `qubes.FeaturesRequest` `N` times with rotating sets of 64 fresh `boot-mode.kernelopts.k<i>` keys. Inspect `qubes.events.Emitter._match_event_handlers.cache_info().currsize` and `qubesd` RSS before and after; `currsize` grows linearly with `N` without bound and RSS never returns to baseline.

- **Duplicate check:** New. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/` for `_match_event_handlers` and `functools.cache` (0 hits).

- **Comparison with `r43`:** Not present in `r43`. The `@functools.cache` optimization in `qubes/events.py:178-187` was added in `r44`.

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/core_features.py:CoreFeatures.qubes_features_request` and `qubesidx.py query --tree r44 "functools cache unbounded event name memory exhaustion"`:
    - **Even broader vulnerable siblings in `r44`:**
      - `qubes-core-admin/qubes/ext/supported_features.py:76-106` (`SupportedFeaturesExtension.supported_rpc`): lacks both a `hasattr(vm, "template")` check AND any 64-entry cap, so **any AppVM** can trigger unbounded `Emitter._match_event_handlers` cache growth (and unbounded `vm.features`/`qubes.xml` growth) via `supported-rpc.<id>`.
      - `qubes-core-admin/qubes/ext/supported_features.py:34-74` (`supported_features`) and `qubes-core-admin/qubes/ext/services.py:224-275` (`supported_services`): same unbounded event-name amplification from StandaloneVM/TemplateVM.
    - Root cause spans `qubes/events.py:178-187` (unbounded `@functools.cache` on untrusted event names; should be bounded `lru_cache(maxsize=...)` or avoid caching per-feature-name strings).

- **Confidence:** `high` — deterministic unbounded memory allocation in dom0 `qubesd` verified directly from `core_features.py:119-178`, `features.py:55-95`, and `events.py:178-243`.

---

## LEAD Q44-G-0110-03 | qubes-core-admin/qubes/ext/core_features.py:123 | Unvalidated boot-mode.* feature keys accept /, :, @ characters rejected by dom0 Admin API and qrexec

- **Trust boundary & call chain:** `guest (StandaloneVM or TemplateVM) -> dom0 (qubesd / Admin API / GuiVM admin clients)`
  1. Compromised StandaloneVM or TemplateVM writes `/features-request/boot-mode.kernelopts.a/b:c@d` = `"1"` to QubesDB (permitted by `verify_path` in `qubes-core-qubesdb/daemon/db-cmds.c:38-72`, which allows `[a-zA-Z0-9_/:@.-]`).
  2. Guest calls `qubes.FeaturesRequest` (`90-default.policy:25: @anyvm -> dom0 allow`).
  3. `QubesMiscAPI.qubes_features_request` (`qubes-core-admin/qubes/api/misc.py:56-75`) validates ONLY `untrusted_value`, never `untrusted_key`.
  4. `CoreFeatures.qubes_features_request` (`qubes-core-admin/qubes/ext/core_features.py:123-178`) splits on `.`, checks only `len == 3`, `bootmode_name != ""`, and `bootmode_name != "default"`, then writes `vm.features[feature_key] = feature_val` (`qubes/features.py:59-95`, no key check) and `api/misc.py:80` persists it to `qubes.xml`.
  5. Subsequent dom0 or remote Admin API calls to `admin.vm.feature.Remove` (`qubes/api/admin.py:1526`) or `admin.vm.feature.Set` (`admin.py:1543`) call `_validate_feature_name(self.arg)` (`admin.py:105-115`), which rejects any character outside `[a-zA-Z0-9_.+-]+` with `ProtocolError`. Remote qrexec calls to `admin.vm.feature.Get+<key>` are likewise rejected by `RPCNAME_ALLOWED_CHARSET` (`qubes-core-qrexec/qrexec/__init__.py:50-52`).

- **Attacker control, vulnerable code, and failure mode:**
  The guest controls `bootmode_name` within `[a-zA-Z0-9_/:@-]` (excluding `.`).

  ```python
  # qubes-core-admin/qubes/ext/core_features.py:123-136
              if untrusted_feature_key.startswith("boot-mode.kernelopts."):
                  bootmode_key_parts = untrusted_feature_key.split(".")
                  if len(bootmode_key_parts) != 3:
                      # Boot mode key contains unexpected data, reject it
                      continue
                  bootmode_name = bootmode_key_parts[2]
                  if bootmode_name == "":
                      continue
                  if bootmode_name == "default":
                      # "default" is reserved, cannot set kernelopts for it
                      continue
                  bootmode_feature = untrusted_feature_key
                  bootmode_value = untrusted_feature_value
                  new_bootmode_info[bootmode_feature] = bootmode_value
  ```

  The same missing character check applies to `boot-mode.name.<bootmode_name>` and `boot-mode.default-user.<bootmode_name>` at lines 141-165. Once persisted into `vm.features` and `qubes.xml`, `admin.vm.feature.List` (`admin.py:1403-1405`) returns the poisoned key, while `admin.vm.feature.Remove` and `admin.vm.feature.Set` refuse to remove or overwrite it (`ProtocolError: feature name contains illegal characters`), and any Admin API client operating over qrexec (e.g., GuiVM / management VM enumerating `vm.features` via `admin.vm.feature.Get+<key>`) fails policy argument validation (`RPCNAME_ALLOWED_CHARSET`), causing persistent management DoS on that VM's features until manual `qubes.xml` editing or another `FeaturesRequest` from the VM.

- **Preconditions & unverified assumptions:**
  - Works under default Qubes OS policy (`90-default.policy:25`) from any compromised StandaloneVM or TemplateVM.
  - Note: local dom0 `admin.vm.feature.Get` over `/var/run/qubesd.sock` skips `_validate_feature_name`, so `qvm-features <vm>` listing works in dom0 itself, whereas `qvm-features --unset <vm> <key>` (`admin.vm.feature.Remove`) fails even in dom0, and remote Admin API `Get` over qrexec fails.

- **Decisive observation for verification:**
  From a StandaloneVM or TemplateVM, write `/features-request/boot-mode.kernelopts.bad/key:1@x` = `"1"` and call `qubes.FeaturesRequest`. Verify `admin.vm.feature.List` includes `boot-mode.kernelopts.bad/key:1@x`, then call `admin.vm.feature.Remove+boot-mode.kernelopts.bad/key:1@x` from dom0 and observe `ProtocolError: feature name contains illegal characters`.

- **Duplicate check:** New. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/` for `boot-mode.kernelopts` and `_validate_feature_name` (0 hits).

- **Comparison with `r43`:** Same vulnerable code exists in `r43` (`qubes-core-admin/qubes/ext/core_features.py:123-178`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/core_features.py:CoreFeatures.qubes_features_request` and `qubesidx.py query --tree r44 "features-request untrusted feature key validation vm.features"`:
    - **Vulnerable siblings:** `qubes-core-admin/qubes/api/misc.py:56-75` (`QubesMiscAPI.qubes_features_request` omits key validation for all extensions), `qubes-core-admin/qubes/ext/supported_features.py:46-69` (`supported_features`), `qubes-core-admin/qubes/ext/supported_features.py:82-103` (`supported_rpc` — reachable from ANY AppVM), and `qubes-core-admin/qubes/ext/services.py:236-259` (`supported_services`).
    - **Clean comparison:** `qubes-core-admin/qubes/api/admin.py:105-115, 1526, 1543` (`_validate_feature_name`).

- **Confidence:** `high` — directly verified across `db-cmds.c:38-72`, `api/misc.py:56-75`, `core_features.py:123-165`, `admin.py:105-115, 1526`, and `qrexec/__init__.py:50-52`.

---

## LEAD Q44-G-0110-04 | qubes-core-admin/qubes/ext/core_features.py:155 | Unvalidated boot-mode.default-user values bypass default_user checks and inject options into dom0 qrexec-client

- **Trust boundary & call chain:** `guest (StandaloneVM or TemplateVM) -> dom0 (qubesd / qrexec-client)`
  1. Compromised StandaloneVM or TemplateVM writes `/features-request/boot-mode.kernelopts.m` = `""`, `/features-request/boot-mode.default-user.m` = `"-h"` (or `"-l..."`, `"-k"`, `"-e"`, `"foo bar"`, `""`), and `/features-request/boot-mode.active` = `"m"` (and `boot-mode.appvm-default` = `"m"` on a TemplateVM), then calls `qubes.FeaturesRequest` (`90-default.policy:25`).
  2. `QubesMiscAPI.qubes_features_request` (`qubes/api/misc.py:69-75`) allows `ascii_letters + digits + "-.,_= "` (including leading `-`, spaces, `,`, `=`, and empty string).
  3. `CoreFeatures.qubes_features_request` (`qubes-core-admin/qubes/ext/core_features.py:155-196`) stores `boot-mode.default-user.m` and `boot-mode.active` with zero username validation — bypassing `QubesVM._setter_default_user` (`qubes/vm/qubesvm.py:132-144`) and `QubesVM.on_property_pre_set_default_user` (`qubes/vm/qubesvm.py:1381-1398`), which explicitly forbid empty values, leading `-`, spaces, `,`, and `=`.
  4. `QubesVM.get_default_user()` (`qubes/vm/qubesvm.py:2824-2837`) returns the unvalidated `boot-mode.default-user.<bootmode>` feature directly.
  5. `QubesVM.run_service` (`qubes/vm/qubesvm.py:2295-2325`) and `QubesVM.run` (`qubes/vm/qubesvm.py:2364-2373`) invoke `/usr/bin/qrexec-client -d <name> "{user}:..."` without a `--` end-of-options terminator.
  6. `qrexec-client`'s `getopt_long` (`qubes-core-qrexec/daemon/qrexec-client.c:188-260`) parses the leading `-` in `"{user}:..."` as CLI options.

- **Attacker control, vulnerable code, and failure mode:**
  The attacker controls the exact string stored in `boot-mode.default-user.<mode>` over `[a-zA-Z0-9-.,_= ]*` (up to QubesDB max value size) and activates that mode via `boot-mode.active` (when the VM's `bootmode` property is default) or for descendant AppVMs via `boot-mode.appvm-default`.

  ```python
  # qubes-core-admin/qubes/ext/core_features.py:154-165
              if untrusted_feature_key.startswith(
                  "boot-mode.name."
              ) or untrusted_feature_key.startswith("boot-mode.default-user."):
                  if (
                      untrusted_feature_key.startswith("boot-mode.default-user.")
                      and bootmode_name == "default"
                  ):
                      continue
                  bootmode_feature = untrusted_feature_key
                  bootmode_value = untrusted_feature_value
                  new_bootmode_info[bootmode_feature] = bootmode_value
                  new_bootmode_names.append(bootmode_value)
  ```

  ```python
  # qubes-core-admin/qubes/vm/qubesvm.py:2317-2325
          return await asyncio.create_subprocess_exec(
              qubes.config.system_path["qrexec_client_path"],
              "-d",
              str(name),
              *(("-w", str(connection_timeout)) if connection_timeout else ()),
              *(("-t", "-T") if filter_esc else ()),
              "{}:QUBESRPC {} {}".format(user, service, source),
              **kwargs,
          )
  ```

  When `boot-mode.default-user.<mode>` starts with `-`:
  - With `"-h"` (or any unrecognized flag letter like `"-z"`), `qrexec-client.c:253-255` calls `usage(argv[0], 0)` and **exits with status 0 (false success)** without running the service.
  - With valid option flags (`"-e"`, `"-k"`, `"-l..."`, `"-d..."`), `getopt_long` consumes the argument as an option and hits `optind >= argc` (`qrexec-client.c:258-259`), exiting with status 1 and breaking dom0's `vm.run_service` / `vm.run` calls.
  - Note on severity boundary: `-l` does **not** trigger dom0 `do_exec` through `qubesvm.py:2317` or `2367` because no second positional argument follows, so `optind >= argc` aborts first. Also, for calls targeting the StandaloneVM itself, a compromised StandaloneVM already controls its own `qrexec-agent` exit codes; however, this completely bypasses `on_property_pre_set_default_user`'s option-injection check, affects dom0 `qrexec-client` CLI parsing, and breaks `qrexec-client` without ever contacting the VM (including on AppVMs inheriting `boot-mode.appvm-default`).
  - Adjacent functional bug at line 165: `new_bootmode_names.append(bootmode_value)` runs for `boot-mode.default-user.*` too, causing duplicate-name rejection when two boot modes share a `default-user`.

- **Preconditions & unverified assumptions:**
  - Works under default Qubes OS policy (`90-default.policy:25`) from any StandaloneVM or TemplateVM whose `bootmode` property is unset (default).
  - Unverified outside `r44` repos: whether any out-of-tree caller (e.g., `qubes-core-admin-client` or custom dom0 scripts) passes `boot-mode.default-user.*` or `get_default_user()` to `qrexec-client` with additional trailing arguments or through a shell, which would escalate option injection to `-l` command execution.

- **Decisive observation for verification:**
  From a StandaloneVM with default `bootmode`, send `qubes.FeaturesRequest` with `boot-mode.kernelopts.m=""`, `boot-mode.default-user.m="-h"`, `boot-mode.active="m"`. Observe `vm.get_default_user() == "-h"` (bypassing `on_property_pre_set_default_user`), and invoke `vm.run_service_for_stdio("qubes.SuspendPre")`: `qrexec-client` prints usage text and exits 0 without ever contacting the VM's `qrexec-daemon`.

- **Duplicate check:** New. Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/` for `boot-mode.default-user` and `default_user` (0 hits).

- **Comparison with `r43`:** Same vulnerable code exists in `r43` (`qubes-core-admin/qubes/ext/core_features.py:155-186`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/core_features.py:CoreFeatures.qubes_features_request` and `qubesidx.py query --tree r44 "default_user option injection qrexec-client boot-mode"`:
    - `qubes-core-admin/qubes/vm/qubesvm.py:2296, 2317-2325` (`run_service`) and `2365, 2367-2373` (`run`): both omit `--` before `"{user}:..."` when invoking `qrexec-client`.
    - `qubes-core-admin/qubes/vm/qubesvm.py:2604-2611` (`start_qrexec_daemon`): safely passes `--` before `self.get_default_user()`.
    - `qubes-core-admin/qubes/api/admin.py:1542` (`admin.vm.feature.Set`): also has no `domain-feature-pre-set:boot-mode.default-user.*` validation handler (e.g., reachable during paranoid backup restore on restored VMs).

- **Confidence:** `medium` — the validation bypass and `qrexec-client` option injection in dom0 are verified line-by-line, but security impact inside `r44` alone is bounded to option-parsing hijack / false exit-0 / broken `run_service` (no dom0 RCE via `qubesvm.py` because `optind >= argc` prevents `-l` execution).

---

## LEAD Q44-G-0110-05 | qubes-core-admin/qubes/ext/gui.py:170 | GUI.on_domain_init_load fails to prune stale or duplicate guivm-* authorization tags when guivm is None or expected tag coexists with extra tags (plus unfixed DispVM clone-properties gap)

- **Trust boundary & call chain:** `GuiVM / peer qube -> dom0 / other qubes` (protected policy tag integrity)
  1. During `qubesd` startup (`qubes-core-admin/qubes/app.py:1499` firing `"domain-load"`) or VM creation (`QubesVM.__init__` firing `"domain-init"`), `GUI.on_domain_init_load` (`qubes-core-admin/qubes/ext/gui.py:170-176`) runs to reconcile `guivm-*` tags with `vm.guivm`.
  2. When `vm.guivm` is `None`, line 173 (`if not guivm: return`) returns immediately without removing any stale `guivm-*` tags from `vm.tags`.
  3. When `vm.guivm` is set and `"guivm-" + guivm.name` is already in `vm.tags` alongside an extra stale `"guivm-<other>"` tag, line 175 (`if "guivm-" + guivm.name not in vm.tags:`) skips calling `on_property_set`, leaving the extra `"guivm-<other>"` tag permanently attached.
  4. Additionally, `GUI` has no `clone-properties` handler, so `DispVM.__init__` (`qubes-core-admin/qubes/vm/dispvm.py:437` -> `qubes/__init__.py:785`) clones a template's `guivm` (e.g., `None` or `sys-gui`) after `domain-init` already stamped `guivm-<default_guivm>`, leaving wrong `guivm-*` tags (and for a persisted/named DispVM with `guivm=None`, defect (2) prevents `domain-load` from ever cleaning it even across `qubesd` restarts).

- **Attacker control, vulnerable code, and failure mode:**

  ```python
  # qubes-core-admin/qubes/ext/gui.py:170-176
      @qubes.ext.handler("domain-init", "domain-load")
      def on_domain_init_load(self, vm, event):
          guivm = getattr(vm, "guivm", None)
          if not guivm:
              return
          if "guivm-" + guivm.name not in vm.tags:
              self.on_property_set(vm, event, name="guivm", newvalue=guivm)
  ```

  `guivm-<name>` is a protected authorization tag (`qubes/ext/admin.py:53`) used by `qrexec-policy-daemon` (`qrexec_policy_daemon.py:249-259`) and GuiVM Admin API policies to grant a GuiVM control over its managed domains. Because `on_domain_init_load` short-circuits on `if not guivm: return` and `if "guivm-" + guivm.name not in vm.tags:`, stale `guivm-*` tags on headless (`guivm=None`) VMs or duplicate `guivm-*` tags survive `qubesd` reloads indefinitely instead of being pruned by `on_property_set`. In particular, a named disposable created from a `guivm=None` disposable template receives `guivm-<default_guivm>` on `domain-init`, clones `guivm=None` silently, and retains `guivm-<default_guivm>` even after `qubesd` restarts (so a `sys-gui` default GuiVM retains policy authority over a supposedly headless disposable).

- **Preconditions & unverified assumptions:**
  - Requires a VM with `guivm=None` (e.g., a disposable cloned from a `guivm=None` disposable template, or a VM with a stale `guivm-*` tag in `qubes.xml`) or a VM carrying multiple `guivm-*` tags, plus a GuiVM policy matching `@tag:guivm-<name>`.

- **Decisive observation for verification:**
  1. Create a disposable template with `guivm=None` while `default_guivm=sys-gui`, create a named disposable from it, save `qubes.xml`, and reload `Qubes()` (`domain-load`). Observe `disp.guivm is None`, yet `"guivm-sys-gui"` remains in `disp.tags` both before and after reload.
  2. Load a VM with `guivm=dom0` and `tags={"guivm-dom0", "guivm-sys-gui"}` via `domain-load`; observe `"guivm-sys-gui"` is not removed.

- **Duplicate check:** Partially reported. The `DispVM.__init__` / `clone-properties` missing tag-sync part is already reported in `ADV:49` (`QubesOS/qubes-issues#11372`, `qubes-core-admin#1015`, unmerged in `r44`). The `on_domain_init_load` early-return gaps (`guivm is None` skipping cleanup and duplicate `guivm-*` tags bypassing cleanup on `domain-load`) are new (0 hits in `history.tsv` and `ref/tracker/`).

- **Comparison with `r43`:** Same vulnerable code exists in `r43` (`qubes-core-admin/qubes/ext/gui.py:61-65`).

- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/ext/gui.py:GUI.on_domain_init_load` and `qubesidx.py query --tree r44 "domain-init domain-load stale guivm audiovm relayvm tag cleanup"`:
    - **Vulnerable siblings:** `qubes-core-admin/qubes/ext/audio.py:87-93` (`AUDIO.on_domain_init_load`) and `qubes-core-admin/qubes/ext/relay.py:26-32` (`Relay.on_domain_init_load`) use the identical `if getattr(vm, ...): if prefix + name not in vm.tags:` guard, failing to prune stale `audiovm-*` / `relayvm-*` tags when the property is `None` or when duplicate tags coexist.

- **Confidence:** `medium` — tag-reconciliation bypass on `domain-load` is directly proven from `gui.py:170-176` and `dispvm.py:437`, though exploiting it requires non-default `guivm=None` / `sys-gui` configuration or pre-existing stale tags.
