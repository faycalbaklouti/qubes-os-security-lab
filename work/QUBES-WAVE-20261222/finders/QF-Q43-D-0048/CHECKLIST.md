# Bug-Class Audit Checklist: Q43-D-0048 (`qubes-core-admin/qubes/features.py:1-218`)

Tree: `r43` (delta class `R43D` vs `r44`, 218 lines, 13 functions).

## a. C memory & integer safety
- **Checked**: `qubes-core-admin/qubes/features.py:1-218` is pure Python 3 (`dict` subclass). Confirmed no `ctypes`, C extensions, FFI, manual buffer math, or native memory allocations appear in the file.
- **Result**: Clean (not applicable to this module).

## b. Shared memory & double-fetch
- **Checked**: `Features` (`qubes/features.py:28-218`) operates solely on an in-memory dom0 Python `dict` owned by `BaseVM.features` (`qubes/vm/__init__.py:261`), with no direct vchan/Xen grant or shared-memory reads. Traced QubesDB-backed callers in `qubes/api/misc.py:53-58` (`qubes.FeaturesRequest`) and `qubes/api/misc.py:88-98` (`qubes.NotifyTools`): both read guest QubesDB values once into a local `untrusted_features` dict before validating and dispatching `features-request`. Checked `Features.__setitem__` (`qubes/features.py:64-95`): `oldvalue` is read once before `domain-feature-pre-set:*`; none of the registered `domain-feature-pre-set:*` handlers (`qubes/ext/services.py:114`, `qubes/vm/adminvm.py:383,402,444`, `qubes/vm/mix/dvmtemplate.py:181,219,271`) mutate `self[key]` re-entrantly.
- **Result**: Clean.

## c. Path, filename & filesystem safety
- **Checked**: `qubes/features.py:1-218` performs no filesystem operations. Traced downstream event handlers that turn feature keys/values into paths or QubesDB keys:
  - `qubes/ext/services.py:114-139` validates `service.*` in `domain-feature-pre-set:*` (rejects empty names, `/`, `.`, `..`, and `>48` bytes except `app-dispvm.*`); `dom0_services_dir` writes only occur when `vm.name == "dom0"`.
  - `qubes/ext/vm_config.py:45-73` and `qubes/ext/custom_persist.py:107-121` validate `vm-config.*` and `custom-persist.*` inside `domain-feature-set:*` (after `Features.__setitem__` mutates `super().__setitem__` at `qubes/features.py:85`). Because `Features.__setitem__` does not roll back post-set exceptions, a rejected `admin.vm.feature.Set` leaves the invalid entry in `vm.features` in memory until the next `app.save()`. This is an extension-side bug (validation belongs in `domain-feature-pre-set:*`) and is already tracked and rejected as non-security in `ref/tracker/verification/adversarial-review/third-pass/h05a-admin-fw-api-result.json:255-256` and `ref/tracker/advisories/02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md:22`, as `/vm-config/*` and `/persist/*` only affect the destination VM itself.
  - `qubes/vm/__init__.py:340-345` serializes `self.features` into `qubes.xml` via `lxml.etree.Element("feature", name=feature)` (safe XML attribute/text encoding).
- **Result**: Clean in `qubes/features.py`.

## d. Protocol framing & escaping
- **Checked**:
  - Event name construction in `Features.__delitem__` (`qubes/features.py:55,57`) and `Features.__setitem__` (`qubes/features.py:71,79,87,94`): concatenates `"domain-feature-*:" + key`. Checked `qubes/events.py:157`: `fnmatch.fnmatch(event, h_name)` puts `event` first (literal string) and registered handler pattern `h_name` second, so wildcard characters in `key` cannot hijack handler dispatch.
  - Checked `admin.Events` framing (`qubes/api/__init__.py:446-459` `send_event`, `qubes/ext/admin.py:165` `event.replace(":", "_")`) and `admin.vm.feature.List` (`qubes/api/admin.py:1083` `"\n".join`). Every untrusted write path restricts keys and values to ASCII without NUL or newline: `admin.vm.feature.Set` enforces `arg` in `\A[a-zA-Z0-9_.-]+\Z` and `value` in `\A[\x20-\x7E]*\Z` (`qubes/api/admin.py:1178-1187`), `qubes.FeaturesRequest` enforces `untrusted_value` in `ascii_letters + digits + "-.,_= "` (`qubes/api/misc.py:61-64`), and `qubesdb-daemon` `verify_path` restricts QubesDB keys to `<64` bytes of `a-zA-Z0-9-/_.:@` (`qubes-core-qubesdb/daemon/db-cmds.c:39-69`).
  - Note: unlike `Tags.add` (`qubes/vm/__init__.py:180-183`), `Features.__setitem__` does not itself enforce a key charset; consequently `qubes.FeaturesRequest` -> `qubes/ext/supported_features.py:supported_rpc` (lines 76-106) can store `supported-rpc.*` keys containing `/`, `:`, or `@`. Verified that none of `qubes.xml`, `admin.Events`, `qrexec.policy.parser.Request`, `admin.vm.feature.List`, or `supported-rpc.*` consumers crash or allow injection from `/`, `:`, or `@`.
  - Checked libvirt XML rendering of `check_with_template` values in `templates/libvirt/xen.xml` and `templates/libvirt/devices/block.xml`: Jinja2 environment sets `autoescape=True` (`qubes/app.py:1036`, post-QSB-066 mitigation).
- **Result**: Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked**: `qubes/features.py:1-218` has no `subprocess`, `os.system`, `popen`, `eval`, `exec`, or environment manipulation. Checked downstream callers using `check_with_template` values in command lines (`qubes/vm/qubesvm.py:1881,1950,2178` `get_default_user()` -> `boot-mode.default-user.*`; `templates/libvirt/xen.xml:189` `qemu-extra-args`): `qemu-extra-args` is not settable by guests via `qubes.FeaturesRequest`, and `boot-mode.*` is only accepted by `core_features.py` from non-template-based VMs (TemplateVM/StandaloneVM, trusted for their own rootfs/boot).
- **Result**: Clean in `qubes/features.py`.

## f. Policy, authorization & state machine
- **Checked**:
  - Admin API policy (`qubes-core-admin/qubes-rpc-policy/generate-admin-policy`, `admin-local-ro`, `admin-local-rwx`, `85-admin-backup-restore.policy`, `90-default.policy`): under Qubes OS defaults, `admin-local-ro` and `admin-local-rwx` are empty, denying all `admin.vm.feature.*` calls from untrusted qubes; only `85-admin-backup-restore.policy:15` allows `admin.vm.feature.Set` from `@tag:backup-restore-mgmt` to `@tag:backup-restore-in-progress`. `AdminExtension.on_feature_set_or_remove` (`qubes/ext/admin.py:30-35,62-74`) blocks `PROHIBITED_FEATURES` (`deferred-netvm-original`, `preload-dispvm`, `preload-dispvm-completed`, `preload-dispvm-in-progress`).
  - `Features.check_with_{template,netvm,adminvm,template_and_adminvm}` (`qubes/features.py:193-218`) are pure dom0 lookup helpers; exposing them through `admin.vm.feature.CheckWith*` (`scope="local", read=True` in `qubes/api/admin.py:1097-1163`) is intentional for scoped management/GUI domains needing effective inherited features, and is denied to all untrusted qubes under defaults.
  - Cycle safety in `Features._recursive_check` (`qubes/features.py:169-177`): `attr=None` runs 1 iteration; `attr="template"` is strictly acyclic by VM class hierarchy (`DispVM -> AppVM/StandaloneVM -> TemplateVM`, max 3 hops); `attr="netvm"` is prevented from forming cycles by `_setter_netvm` (`qubes/vm/mix/net.py:72-86`), `_setter_default_netvm` (`qubes/app.py:690-709`), `on_property_pre_reset_netvm` (`qubes/vm/mix/net.py:567-574`), and `on_domain_load_netvm_loop_check` (`qubes/vm/mix/net.py:293-312`).
  - `r43` vs `r44` delta (`qubes/features.py:193-218`): `r44` adds `active=True` and queries `"active_template"` to support deferred template changes. Verified `r43` has no `active_template` property and forbids changing `template` on any running `AppVM` (`qubes/vm/appvm.py:131-139`), running `DispVM` (`qubes/vm/dispvm.py:722-740`), or `DVMTemplateMixin` with running non-preload disposables while destroying preloaded disposables (`qubes/vm/mix/dvmtemplate.py:427-458`).
  - Event contract and dict-method surface:
    - `Features.__delitem__` (`qubes/features.py:55`) omits `pre_event=True` on `domain-feature-pre-delete:` (reversing MRO order compared to `__setitem__` lines 71, 79) and fires `domain-feature-pre-delete:` before `super().__delitem__(key)` verifies membership (emitting a spurious pre-delete event before `KeyError`). No handler in `r43` registers `domain-feature-pre-delete:*`; non-security bug.
    - `Features` disarms `pop`, `popitem`, and `setdefault` (`qubes/features.py:101-117`) and overrides `clear` and `update`, but does not override Python 3.9+ `dict.__ior__` (`|=`), which bypasses `__setitem__`, string coercion, and events if invoked. Verified zero occurrences of `features |=` across all 11 `r43` repositories.
- **Result**: Clean for cross-boundary security defects.

## g. Network & firewall
- **Checked**: All network-related callers of `Features`: `NetVMMixin` (`qubes/vm/mix/net.py:62,199,253` calling `check_with_netvm("ipv6", False)` and `net.py:182,192,206` calling `check_with_template("net.fake-*", None)`), `R3Compatibility` (`qubes/ext/r3compatibility.py:82` calling `check_with_template("qubes-firewall", False)`). Verified that guests cannot set `ipv6` or `net.fake-*` via `qubes.FeaturesRequest`. Noted two already-tracked bugs outside this chunk:
  - `qubes/vm/mix/net.py:690-735` registers `feature-pre-set:*` / `feature-set:*` instead of `domain-feature-pre-set:*` / `domain-feature-set:*` (dead validators; tracked in `ADV:02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`).
  - `qubes-gui-daemon/qubesguidaemon/mic.py:135,170` calls `audiovm.features.check_with_netvm("supported-rpc.qubes.AudioInputEnable/Disable", False)` instead of `check_with_template` (already tracked in `ref/tracker/work/FINDINGS-ENTRY-POINTS-20261217/docs.patch:355`).
- **Result**: Clean in `qubes/features.py`.

## h. Error paths & resource exhaustion
- **Checked**:
  - `Features.__setitem__` (`qubes/features.py:85-95`) does not roll back `super().__setitem__(key, value)` if a `domain-feature-set:*` handler raises (interacts with `vm_config.py`/`custom_persist.py`, already tracked as non-security in `ADV:42-MEDIUM` and `h05a`).
  - `Features.update` (`qubes/features.py:119-129`) and `Features.clear` (`qubes/features.py:97-99`) perform per-key mutations without rollback if a mid-loop pre-event raises; only called internally (`BaseVM.__init__`, `DispVM.__init__` while `events_enabled=False`, and unit tests).
  - `Features.__setitem__` imposes no cap on entry count; an untrusted guest writing many `/features-request/supported-rpc.*` keys in QubesDB can cause `supported_features.py:supported_rpc` + `api/misc.py:69` (`self.app.save()`) to persist them into `qubes.xml`, but the missing bounds belong to `qubesdb-daemon` (already tracked as `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md`) and `qubes/api/misc.py` / `qubes/ext/supported_features.py`, not the generic `Features` container.
- **Result**: Clean in `qubes/features.py`.

## i. Historical QSB & duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/qsb-066-2021.txt`, and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-066 (2021)** — XML injection through libvirt domain configuration via `qubes.FeaturesRequest`: mitigated by Jinja2 `autoescape=True` (`qubes/app.py:1036`) and `safe_set` filtering in `qubes/api/misc.py:61-64`. No regression in `qubes/features.py`.
  - **QubesOS/qubes-issues#11374 / qubes-core-admin#1017** — `admin.vm.feature.CheckWithTemplate` silently ignores unknown `+options`: affects `r44` `qubes/api/admin.py:_get_template_feature_options`, not `r43` and not `qubes/features.py`.
  - **ADV:02-MEDIUM** — dead `feature-pre-set:net.fake-*` handlers in `qubes/vm/mix/net.py:690-735` (mismatch with `domain-feature-pre-set:*` fired by `qubes/features.py:71,79`): confirmed `features.py` matches all other handlers and docs (`qubesvm.py:609-654`).
  - **ADV:42-MEDIUM / h05a** — `vm_config.py` and `custom_persist.py` validating in `domain-feature-set:*` instead of `domain-feature-pre-set:*`: already tracked and fixed outside `qubes/features.py`.
  - **ADV:06-LOW** — unbounded QubesDB growth (`qubes-core-qubesdb`).
  - **ADV:89-LOW-OPTIN** — limited GuiVM read scope (`admin.vm.Stats`, `admin.pool.volume.List`).
  - **FINDINGS-ENTRY-POINTS-20261217** — `mic.py` `check_with_netvm` on `audiovm`.
- **Result**: No new or unfixed QSB regressions or sibling variants in `qubes/features.py`.
