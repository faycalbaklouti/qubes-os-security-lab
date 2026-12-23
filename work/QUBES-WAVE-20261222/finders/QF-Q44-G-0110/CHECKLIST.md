# Whole-Chunk Bug-Class Sweep: Q44-G-0110

Chunk scope (`r44`, 635 lines, 30 functions):
- `qubes-core-admin/qubes/ext/core_features.py:1-255`
- `qubes-core-admin/qubes/ext/custom_persist.py:1-134`
- `qubes-core-admin/qubes/ext/gui.py:1-246`

## a. C memory & integer safety
- Checked: all three files are pure Python dom0 `qubesd` extensions with no C code, ctypes, struct packing, or raw pointer/buffer arithmetic.
- Checked integer parsing and comparisons:
  - `core_features.py:98-100`: `bool(int(untrusted_value))` guarded by `untrusted_value in ("1", "0")`.
  - `core_features.py:103-106`: `qubes-agent-version` checked by `_version_re.fullmatch` (`[0-9]{1,3}\.[0-9]{1,3}`). (Note: `templates/libvirt/devices/block.xml:20` compares this feature lexicographically `>= '4.2'`, which is a non-security quirk for major version >= 10.)
  - `custom_persist.py:49-55`: key length checked against `QDB_KEY_LIMIT - len(QDB_PREFIX)` (`63 - 9 = 54`).
  - `custom_persist.py:79-87`: octal mode parsed via `int(mode, 8)` with `0 <= ... <= 0o7777` bounds check (`ValueError` caught).
- Found: no C memory or integer safety defects.

## b. Shared memory & double-fetch
- Checked: no xen grant pages, vchan rings, or X11 SHM buffers in this chunk.
- Checked QubesDB reads (`qubes/api/misc.py:56-63` feeding `core_features.py:31`): `untrusted_qdb.list("/features-request/")` followed by `untrusted_qdb.read(key)` happens in `api/misc.py` before dispatching `features-request`; if a key is removed between `list` and `read`, `read` returns `None` (`AttributeError` in `api/misc.py`, outside this chunk). Inside `core_features.py`, `untrusted_features` is a static Python dict snapshot.
- Checked QubesDB writes in `custom_persist.py:91-95, 97-134` and `gui.py:145-208, 220-230`: dom0 writes to guest `untrusted_qdb` (dom0 -> guest direction); guests cannot inject into dom0 via these writes.
- Found: no shared-memory or TOCTOU double-fetch defects in this chunk.

## c. Path, filename & filesystem safety
- Checked: `core_features.py` and `gui.py` perform no filesystem path joins or file opens on untrusted input (`gui.py:232-234` executes literal `/usr/bin/qubes-input-trigger`).
- Checked `custom_persist.py:57-89` (`_check_value_path`, `_check_value`): paths are never opened in dom0; they are written to the VM's own `/persist/<key>` QubesDB tree and consumed inside the guest by `vm-systemd/bind-dirs.sh` and `mount-dirs.sh`. Only dom0/Admin API (and paranoid backup restore for the restored untrusted VM itself) can set `custom-persist.*`; `qubes.FeaturesRequest` does not accept `custom-persist.*`.
- Checked `custom_persist.py:42-55` (`_check_key`): does not reject `+` (which is allowed by `admin.py:111` `_validate_feature_name` but rejected by QubesDB `verify_path` in `db-cmds.c:38-72`), and `custom_persist.py:123-134` (`on_domain_feature_delete`) calls `vm.untrusted_qdb.rm("/persist/" + key)` which removes the entire `/persist/` directory if an empty-key `custom-persist.` was left in memory by post-mutation validation (non-security admin/functional bugs).
- Found: no cross-boundary path/filesystem vulnerabilities.

## d. Protocol framing & escaping
- Checked XML / Jinja2 escaping for features set by `core_features.py`:
  - `qubes/app.py:1386-1395` configures Jinja2 `autoescape=True` for `templates/libvirt/xen.xml`, and `api/misc.py:69-75` restricts all `qubes.FeaturesRequest` values to `ascii_letters + digits + "-.,_= "` (no `<`, `>`, `&`, `"`, `'`, `\n`, `\r`, `\0`).
  - `qubes.xml` serialization uses `lxml.etree` attributes/text escaping.
- Checked feature KEY character validation (`core_features.py:123-167`):
  - **LEAD Q44-G-0110-03**: `api/misc.py:56-75` never validates `untrusted_key`, and QubesDB `verify_path` (`qubes-core-qubesdb/daemon/db-cmds.c:38-72`) allows `/`, `:`, `@` in keys. `core_features.py:123-167` only checks `len(split(".")) == 3`, non-empty, and `!= "default"`, permitting `boot-mode.kernelopts.<a/b:c@d>` (and `.name.` / `.default-user.`) to be persisted into `vm.features` and `qubes.xml`. These keys violate `admin.py:105-115` `_validate_feature_name` (`[a-zA-Z0-9_.+-]+`) and `RPCNAME_ALLOWED_CHARSET` (`qrexec/__init__.py:50-52`), making them unremovable via `admin.vm.feature.Remove` (`qvm-features --unset`) and breaking remote qrexec Admin API queries (`admin.vm.feature.Get+<key>`).
- Checked QubesDB `/keyboard-layout` (`gui.py:149-168, 195`): validated strictly by `_setter_kbd_layout` (`qubesvm.py:197-228`).
- Checked log injection (`core_features.py:69-73, 86-89`): values already filtered to `ascii_letters + digits + "-.,_= "` by `api/misc.py:69` before logging.
- Found: 1 lead (`Q44-G-0110-03`).

## e. Command & option injection (Shell/C/Python)
- Checked subprocess invocations in chunk:
  - `gui.py:231-234` (`on_domain_start`): `await asyncio.create_subprocess_exec("/usr/bin/qubes-input-trigger", "--all", "--dom0")` uses fixed literal argv with no shell and no attacker-controlled arguments. (Non-security note: `input-dom0-proxy` is not in `PROHIBITED_FEATURES`, so paranoid backup restore can set it on a restored VM, causing `FileNotFoundError` on default dom0 without `qubes-input-proxy-sender` or triggering dom0 input services bounded by qrexec policy.)
  - `gui.py:38-47` (`send_gui_mode`): dead/unreachable method calling async `vm.run_service("qubes.SetGuiMode", input=...)` without `await` and with an invalid `input=` kwarg.
- Checked downstream command/option sinks fed by chunk:
  - **LEAD Q44-G-0110-04**: `core_features.py:155-186` accepts unvalidated `boot-mode.default-user.<mode>` values from any StandaloneVM or TemplateVM (allowing leading `-`, spaces, `,`, `=`, and empty string via `api/misc.py:69`), bypassing `qubesvm.py:132-144` (`_setter_default_user`) and `qubesvm.py:1381-1398` (`on_property_pre_set_default_user`). `QubesVM.get_default_user()` (`qubesvm.py:2824-2837`) passes this value into `QubesVM.run_service` (`qubesvm.py:2296, 2317-2325`) and `QubesVM.run` (`qubesvm.py:2365, 2367-2373`), which invoke `/usr/bin/qrexec-client -d <name> "{user}:..."` without `--`. A leading `-` injects flags into `qrexec-client`'s `getopt_long` (`qrexec-client.c:188-260`), causing exit-0 false success (e.g. `-h` / unknown option) or exit-1 failure (`-k`/`-e`/`-l...`), though `-l` does not execute locally because `optind >= argc` aborts first.
  - `QubesVM.start_qrexec_daemon` (`qubesvm.py:2604-2611`) safely passes `--` before `self.get_default_user()`.
- Found: 1 lead (`Q44-G-0110-04`).

## f. Policy, authorization & state machine
- Checked `core_features.py:34`: `if hasattr(vm, "template"): return` correctly excludes template-based AppVMs and DispVMs in `r44` (hardened vs `r43`'s `getattr(vm, "template", None)`).
- Checked `core_features.py:208-213` (`anon-timezone`): allows turning on (`"1"`), never dropping.
- Checked `core_features.py:219-235`: `qrexec`/`gui`/`gui-emulated` cannot override an already-present feature; `template-postinstall` only fires on initial `False -> True` transition of `qrexec`.
- Checked `core_features.py:155-168`: functional logic bug where `new_bootmode_names.append(bootmode_value)` runs for `boot-mode.default-user.*` as well as `boot-mode.name.*`, causing legitimate duplicate default users across boot modes to reject the whole update.
- Checked `custom_persist.py:107-121`: functional state-machine bug where validation runs in post-event `domain-feature-set:*` instead of `domain-feature-pre-set:*`, leaving rejected invalid features in `vm.features` in memory until the next `app.save()`. Not reachable by untrusted guests under default policy.
- Checked `gui.py:49-107` (`displays_itself`, `on_property_pre_set`, `on_property_pre_reset`, `on_property_pre_set_default_guivm`, `on_domain_load_guivm_loop_check`): out-degree-1 cycle detection with `seen` set is complete and sound.
- Checked `gui.py:210-218` (`set_guivm_on_created_by`): `created-by-*` tags are protected by `PROTECTED_TAG_PREFIXES` (`qubes/ext/admin.py:53,116`) and `set-created-guivm` is admin-only.
- Checked `gui.py:132-143` (`on_property_set_default_guivm`):
  - **LEAD Q44-G-0110-01**: Missing handler for `property-reset:default_guivm`. Resetting `default_guivm` (`admin.property.Reset+default_guivm` / `qubes-prefs -D default_guivm`) or deleting the `default_guivm` domain (`qubes/app.py:1994`) fires `property-reset:default_guivm`, leaving stale `guivm-<old_guivm>` authorization tags on every default-`guivm` VM (and stale `SystemInfoCache` entries), so the former GuiVM (or a new VM reusing its name) retains `@tag:guivm-<old_guivm>` qrexec/Admin API and `policy.EvalGUI` (`qrexec_policy_daemon.py:249-259`) privileges.
- Checked `gui.py:170-176` (`on_domain_init_load`):
  - **LEAD Q44-G-0110-05**: Early returns when `guivm` is `None` or when `"guivm-" + guivm.name` is already in `vm.tags` prevent pruning stale or extra `guivm-*` authorization tags on `domain-load` / `domain-init`; additionally, `GUI` lacks a `clone-properties` handler for `DispVM.__init__` (`dispvm.py:437`, previously reported in `ADV:49` / `qubes-core-admin#1015`, still unfixed in `r44`).
- Found: 2 leads (`Q44-G-0110-01`, `Q44-G-0110-05`).

## g. Network & firewall
- Checked: no iptables/nftables, routing, DNS, or `vif+` firewall rules in this chunk.
- Checked `core_features.py:96, 228-230` (`qubes-firewall` feature toggle): allows StandaloneVM/TemplateVM to set or clear its own `qubes-firewall` capability flag; `provides_network` VMs already control downstream traffic and clearing `qubes-firewall` fails closed for downstream firewall assignment.
- Checked `core_features.py:237-255` (`set_servicevm_feature`): only toggles cosmetic/menu `servicevm` feature and icon based on trusted `provides_network` boolean.
- Found: no network or firewall vulnerabilities.

## h. Error paths & resource exhaustion
- Checked `core_features.py:119-178` + `qubes/events.py:178-188`:
  - **LEAD Q44-G-0110-02**: Although `core_features.py:170` caps stored boot-mode features at 64, rotating 64 new `boot-mode.kernelopts.<id>` keys per `qubes.FeaturesRequest` (permitted from `@anyvm` to `dom0` by default in `90-default.policy:25`) emits up to 256 unique `domain-feature-{pre-set,set,pre-delete,delete}:<key>` event names per RPC call. In `r44`, `Emitter._match_event_handlers` (`qubes/events.py:178-187`) caches `(handlers_tuple, event)` with unbounded `@functools.cache` (cleared only on `Emitter.close()`), allowing a compromised StandaloneVM or TemplateVM to exhaust dom0 `qubesd` memory without bound.
- Checked `gui.py:220-230` (`on_domain_start`): iterates `attached_vms` checking `domain.is_running()` without `domain.untrusted_qdb is not None` (unlike `audio.py:166`), and does not await `proc.wait()` on `qubes-input-trigger`; non-security robustness issues.
- Checked `gui.py:236-246` (`on_domain_pre_shutdown`): passes `self` instead of `vm` to `QubesVMInUseError(self, ...)` and does not exclude preloaded disposables (`is_preload`, unlike `audio.py:78`); non-security functional issues.
- Found: 1 lead (`Q44-G-0110-02`).

## i. Historical QSB & duplicate check
- Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/` for `core_features`, `custom_persist`, `ext/gui`, `qubes.FeaturesRequest`, `QSB-066`, `default_guivm`, `property-reset:default`, `_match_event_handlers`, `functools.cache`, `boot-mode.default-user`, `boot-mode.kernelopts`, `send_gui_mode`, and `custom-persist`.
- Checked QSB-066 (XML injection via `qubes.FeaturesRequest` -> libvirt XML): fixed by `autoescape=True` (`qubes/app.py:1394`) and `api/misc.py:69` `safe_set`; verified `bootmode_kernelopts` in `templates/libvirt/xen.xml:65-71` cannot break out of `<cmdline>`.
- Checked `ADV:49` (`QubesOS/qubes-issues#11372`, `qubes-core-admin#1015`): already reported the `DispVM.__init__` / `clone_properties` stale `guivm-*` and `audiovm-*` tag bug (still unmerged in `r44`); did NOT cover `property-reset:default_guivm` (`LEAD Q44-G-0110-01`) or `on_domain_init_load` failing to prune tags on `guivm=None` / duplicate tags (`LEAD Q44-G-0110-05` parts 1-2).
- Checked `ADV:02` and `ADV:67`: covered paranoid backup restore `backup-restore-mgmt` tag retention and `sriov-pool`; none of `Q44-G-0110-01` through `Q44-G-0110-04` or the `on_domain_init_load` cleanup gaps in `Q44-G-0110-05` appear in `history.tsv` or `ref/tracker/`.
