# Bug-Class Sweep Checklist: Q43-D-0059

Chunk: `Q43-D-0059` (`r43`, class `R43D`, 502 lines, 21 functions)
Files audited:
- `qubes-core-admin/qubes/ext/core_features.py:1-255` (4 functions)
- `qubes-core-admin/qubes/ext/gui.py:1-247` (17 functions)

## a. C memory & integer safety
- **Checked**: Both chunk files are pure Python with no CFFI, `ctypes`, or binary struct packing. Traced downstream C consumers of values stored by this chunk:
  - `core_features.py:155-165` (`boot-mode.default-user.*`) -> `qubes/vm/qubesvm.py:2178` -> `qubes-core-qrexec/daemon/qrexec-daemon.c:665-675,1750` (`strlen(default_user)` added to `uint32_t hdr->len`, bounded by `QDB_MAX_DATA` = 3072 from `qubes-core-qubesdb/include/qubesdb.h:93`, sent over vchan only to the VM's own `qrexec-agent`; no dom0 buffer overflow or integer overflow).
  - `gui.py:171,205` (`str(vm.guivm.xid)` / `str(vm.xid)`) -> dom0 integer Xen domids written to QubesDB.
- **Result**: Clean in this chunk.

## b. Shared memory & double-fetch
- **Checked**:
  - `core_features.py:31-235` receives `untrusted_features` already snapshotted as a Python `dict` by `QubesMiscAPI.qubes_features_request` (`qubes/api/misc.py:53-58`) or `qubes_notify_tools` (`misc.py:86-99`). Inside `qubes_features_request`, lines 35–231 execute synchronously without yielding to the asyncio event loop; the only `await` is `vm.fire_event_async("template-postinstall")` at `core_features.py:235` AFTER `vm.features["qrexec"] = True` is already committed at `core_features.py:225`, preventing concurrent `qubes.FeaturesRequest` calls from firing `template-postinstall` twice.
  - `gui.py:145-179` (`on_domain_qdb_create`) and `gui.py:194-210` (`on_domain_start`) write dom0-owned values into guest `untrusted_qdb` (`/qubes-gui-videoram-*`, `/qubes-gui-enabled`, `/keyboard-layout`, `/qubes-gui-domain-xid`, `/guivm-windows-prefix`); they do not read back guest-writable QubesDB keys.
  - `gui.py:238-247` (`set_guivm_on_created_by`) + `qubes/api/admin.py:1349-1352`: on preloaded disposables (`DispVM.from_appvm`), `dispvm` is already running when `created-by-*` triggers `vm.guivm = guivm`, creating a state split between `vm.guivm`/`guivm-*` tag and the live QubesDB `/qubes-gui-domain-xid` (recorded under `LEAD Q43-D-0059-03`).
- **Result**: No shared-memory/double-fetch vulnerability; preloaded-disposable live state mismatch captured in `LEAD Q43-D-0059-03`.

## c. Path, filename & filesystem safety
- **Checked**:
  - `core_features.py:1-255`: performs no filesystem operations; QubesDB keys in `boot-mode.*` (`core_features.py:123-166`) can contain `/` from `qubes-core-qubesdb/daemon/db-cmds.c:61`, but are stored only as XML attribute strings in `qubes.xml` (`qubes/vm/__init__.py:341-344`), never joined into filesystem paths.
  - `gui.py:208-210`: invokes hardcoded absolute path `"/usr/bin/qubes-input-trigger"` with fixed arguments `"--all"`, `"--dom0"`.
- **Result**: Clean.

## d. Protocol framing & escaping
- **Checked**:
  - `core_features.py:44-106,123-206`: all values passed via `qubes/api/misc.py:59-63` (`safe_set = ascii_letters + digits + "-.,_= "`) or `qubes_notify_tools` (`ascii_letters + digits`). `templates/libvirt/xen.xml:65-71` interpolates `vm.bootmode_kernelopts` inside Jinja2 with `autoescape=True` (`qubes/app.py:1036`), blocking XML injection (regression check against `QSB-066`).
  - `core_features.py:123-166`: `untrusted_feature_key` is NOT checked against `admin.vm.feature.Set`'s `\A[a-zA-Z0-9_.-]+\Z` (`qubes/api/admin.py:1180`), because `misc.py:59-63` only validates values. QubesDB `verify_path` (`db-cmds.c:38-72`) allows `/`, `:`, `@` (max 63 bytes, no NUL/newline). Checked `qubes/vm/__init__.py:340-345` (`lxml.etree`), `qubes/api/__init__.py:450-459` (`send_event` NUL framing), `qubes/ext/admin.py:167-182` + `qrexec/policy/parser.py:984-1004` (`Request.__init__`), and `admin.vm.feature.List`: none crash or suffer framing injection, and `boot-mode.active` cannot select names containing `/`, `:`, `@` (`misc.py:59`). Minor non-security gap: a non-dom0 client over qrexec cannot pass `/`/`:`/`@` in `admin.vm.feature.{Get,Remove}+<arg>` due to `RPCNAME_ALLOWED_CHARSET` (`qrexec/__init__.py:50-52`).
  - `gui.py:132-143` (`on_property_set`) & `gui.py:84-90` (`on_property_pre_set`): `Tags.add` (`qubes/vm/__init__.py:178-182`) allows only `[A-Za-z0-9_-]`, whereas VM names (`qubes/vm/__init__.py:44-80` `validate_name`) allow `.`. Setting `vm.guivm` to a dotted VM name passes `property-pre-set:guivm`, mutates `vm.guivm` in memory, and raises `ValueError` in `Tags.add`; persisted on next `app.save()`, it crashes `qubesd` on reload (`LEAD Q43-D-0059-04`, duplicate of `ADV:11-LOW`).
  - `gui.py:167,218,226` (`/keyboard-layout`): validated strictly by `_setter_kbd_layout` (`qubes/vm/qubesvm.py:188-219`, ASCII, 3 `+`-separated fields, `isalpha` layout, `[a-zA-Z0-9-_]*` variant, `[a-zA-Z0-9-_:,]*` options).
- **Result**: One lead (`LEAD Q43-D-0059-04`, duplicate of `ADV:11-LOW`); `QSB-066` XML-escaping protections hold.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `core_features.py:155-166`: `boot-mode.default-user.<mode>` accepts any `safe_set` string (`[A-Za-z0-9-.,_= ]`, up to 3071 bytes, including empty string, spaces, and leading `-`) without applying `on_property_pre_set_default_user` (`qubes/vm/qubesvm.py:1257-1274`) or `_setter_default_user` (`qubesvm.py:123-135`). Traced all four `get_default_user()` consumers:
    1. `qubesvm.py:1902-1910` (`run_service`) and `qubesvm.py:1952-1958` (`run`): pass `"{}:...".format(user, ...)` to `qrexec-client` WITHOUT `--`. Verified `qubes-core-qrexec/daemon/qrexec-client.c:188-260`: because `"{user}:..."` is the single positional argument, any leading-`-` value is consumed by `getopt_long` and hits either `usage(argv[0], 0)` (for `-h`/unknown options) or `usage(argv[0], 1)` (`optind >= argc`), never executing `-l` or connecting to another domain. Affected `user=None` callers (`backup.py:880`, `api/admin.py:1910`, `qubesappmenus/receive.py:140`) already target the attacker's own VM. (Already recorded as non-security note N1 in `ref/tracker/docs/audits/entry-points-2026-12-17.md`.)
    2. `qubesvm.py:2172-2179` (`start_qrexec_daemon`): passes `--` before `<xid> <name> <default_user>`, preventing option injection.
    3. `qubesvm.py:2790` (`create_qdb_entries`): writes `/default-user` only into the VM's own QubesDB.
  - `gui.py:208-210`: `asyncio.create_subprocess_exec("/usr/bin/qubes-input-trigger", "--all", "--dom0")` uses execve (no shell) with constant arguments; checked `qubes-app-linux-input-proxy/qubes-rpc/qubes-input-trigger` — takes no VM name and only triggers dom0 systemd input-sender units whose qrexec target is controlled by dom0 policy.
- **Result**: No exploitable command/option injection across trust boundaries (non-security `boot-mode.default-user.*` / missing `--` hardening gap noted and confirmed duplicate of N1).

## f. Policy, authorization & state machine
- **Checked**:
  - `core_features.py:35`: `if getattr(vm, "template", None): return` blocks all template-based VMs in `r43` because `AppVM.template` (`appvm.py:48`) and `DispVM.template` (`dispvm.py:250`) have `allow_none=False`. (`r44` hardens this to `if hasattr(vm, "template"):` for deferred templates.) `qrexec`/`gui`/`gui-emulated` cannot overwrite already-present features (`core_features.py:224`); `anon-timezone` can only be switched on, never off (`core_features.py:209-212`). Functional bug noted at `core_features.py:165`: `new_bootmode_names.append(bootmode_value)` mixes `boot-mode.default-user.*` values into the `boot-mode.name.*` uniqueness check (non-security).
  - `gui.py:67-125`: verified `displays_itself`, `on_property_pre_set`, `on_property_pre_reset`, `on_property_pre_set_default_guivm`, and `on_domain_load_guivm_loop_check` — cycle detection is complete and terminates for all direct, indirect, and default-GuiVM loops.
  - `gui.py:181-192` (`on_property_set_default_guivm`): **LEAD Q43-D-0059-01 (NEW)** — subscribes only to `property-set:default_guivm`, omitting `property-reset:default_guivm`. Resetting `default_guivm` (`admin.property.Reset+default_guivm` -> `delattr`, or deleting the default GuiVM via `app.py:1711`) leaves stale `guivm-<old>` protected policy tags on all default-GuiVM qubes and stale `SystemInfoCache` (`qubes/api/internal.py:36-109`), allowing a revoked GuiVM to retain `@tag:guivm-<old>` Admin API and `policy.EvaluateSimple` (`qrexec_policy_daemon.py:249`) permissions. Sibling in `qubes/ext/audio.py:147`.
  - `gui.py:61-65` (`on_domain_init_load`): **LEAD Q43-D-0059-02 (PARTIAL DUP + NEW GAP)** — (a) no `clone-properties` handler for disposables (known duplicate of `#11371` / PR `#1014` / `ADV:49`, still unfixed in `r43`/`r44`), and (b) NEW gap not fixed by PR `#1014`: skips tag cleanup on `domain-load` when `vm.guivm is None` or when `guivm-<vm.guivm.name>` coexists with an extra stale `guivm-<other>` tag, letting rogue protected tags survive `qubesd` restarts permanently. Siblings in `qubes/ext/audio.py:87-93` and `qubes/ext/relay.py:26-32`.
  - `gui.py:238-247` (`set_guivm_on_created_by`): **LEAD Q43-D-0059-03 (NEW)** — `set-created-guivm` is absent from `PROHIBITED_FEATURES` (`qubes/ext/admin.py:30-35`). Any VM with `admin.vm.feature.Set` on itself (including `sys-gui` in all shipped Salt modes via `admin-local-rwx`) plus `admin.vm.Create.*`/`CreateDisposable` can set `set-created-guivm = dom0` (or another GuiVM) to bypass `admin.vm.property.Set+guivm` restrictions on created VMs/disposables, and can also mutate `guivm` on an already-running preloaded disposable (`admin.py:1349-1352`). Sibling in `qubes/ext/admin.py:194-201` (`tag-created-vm-with`).
- **Result**: Three policy/state-machine leads (`LEAD Q43-D-0059-01`, `02`, `03`).

## g. Network & firewall
- **Checked**:
  - `core_features.py:96,228-230`: allows StandaloneVM/TemplateVM to toggle its own `qubes-firewall` feature. Only read by `qubes/ext/r3compatibility.py:82`; a StandaloneVM acting as FirewallVM already controls its own netfilter, so toggling `qubes-firewall` crosses no trust boundary.
  - `core_features.py:237-255`: `set_servicevm_feature` mirrors admin-controlled `provides_network` boolean to `servicevm` feature (used for icon/menu grouping).
  - `gui.py`: no firewall, routing, or networking rules.
- **Result**: Clean.

## h. Error paths & resource exhaustion
- **Checked**:
  - `core_features.py:170`: caps accepted `boot-mode.*` entries at `len(new_bootmode_info) <= 64`. (Unbounded total keys in `qubes.FeaturesRequest` lives in `qubes/api/misc.py`, already tracked by open PR `QubesOS/qubes-core-admin#1023`.)
  - `gui.py:143`: uncaught `ValueError` in `subject.tags.add("guivm-" + newvalue.name)` occurs AFTER `_property_init` already set `subject.guivm`, leaving corrupted in-memory state persisted on the next `app.save()` (`LEAD Q43-D-0059-04`, duplicate of `ADV:11-LOW`).
  - `gui.py:246-247`: uncaught `KeyError` (nonexistent domain in `set-created-guivm`) or `QubesValueError` (loop) raised during `admin.py:1312` (`vm.tags.add("created-by-...")`) BEFORE the `try/except` rollback at `admin.py:1314-1319`, leaving a half-created ghost VM without volumes in `app.domains` (`LEAD Q43-D-0059-03`).
  - `gui.py:197-206`: `on_domain_start` does not guard `domain.untrusted_qdb is not None` (unlike `audio.py:166`), and `gui.py:208` does not await the spawned `qubes-input-trigger` process (minor reliability notes, not attacker-triggered cross-boundary DoS).
- **Result**: Two error-path defects integrated into `LEAD Q43-D-0059-03` and `LEAD Q43-D-0059-04`.

## i. Historical QSB & duplicate check
- **Checked** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QSB-066` (XML injection via `qubes.FeaturesRequest`): checked `misc.py:59` `safe_set` + `app.py:1036` Jinja2 `autoescape=True` for `boot-mode.kernelopts.*` in `xen.xml:65-71`; protection holds.
  - `QubesOS/qubes-core-admin#1022` (`admin.Events` filtering `features-request`) and `#1023` (`FeaturesRequest` count limit): both target `qubes/api/admin.py` / `qubes/api/misc.py`, outside this chunk.
  - `docs/audits/entry-points-2026-12-17.md` (N1, VMDATA): already documents `boot-mode.default-user.*` missing `default_user` validation, `qrexec-client` missing `--`, and `new_bootmode_names` collision as non-security.
  - `QubesOS/qubes-issues#11371` / `QubesOS/qubes-core-admin#1014` / `ADV:49`: already covers the `clone-properties` part of `LEAD Q43-D-0059-02` (unfixed in `r43`/`r44`), but does **not** fix the `domain-load` `guivm=None` / extra-`guivm-*` tag persistence gap in `on_domain_init_load` or `LEAD Q43-D-0059-01` (`property-reset:default_guivm`).
  - `ADV:11-LOW`: already covers `LEAD Q43-D-0059-04` (dotted GuiVM name crashing `Tags.add` / `qubesd` reload; tracker patch not yet upstreamed to `r43`/`r44`) and the `admin.py:1312` try/except rollback ordering.
  - `ADV:84-LOW`, `ADV:89-LOW`, `ADV:92-LOW`: cover `qubes-mgmt-salt-dom0-virtual-machines` GuiVM Salt policies and global read endpoints (`admin.pool.volume.List`/`admin.vm.Stats`), distinct from `LEAD Q43-D-0059-01` and `LEAD Q43-D-0059-03`.
- **Result**: Two completely new leads (`LEAD Q43-D-0059-01`, `LEAD Q43-D-0059-03`), one lead combining a known unfixed issue with a new unfixed gap (`LEAD Q43-D-0059-02`), and one known unfixed duplicate (`LEAD Q43-D-0059-04`).
