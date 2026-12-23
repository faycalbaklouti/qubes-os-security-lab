# Bug-Class Checklist - Chunk Q44-G-0131

Target: `qubes-core-admin/qubes/vm/appvm.py:1-209` (tree `r44`, class `G`, 209 lines, 10 functions).

## a. C memory & integer safety
- Checked: `qubes/vm/appvm.py:1-209`.
- Result: Clean / not applicable. The module is pure Python with no C/FFI/ctypes bindings, raw buffers, pointer arithmetic, vchan framing, or fixed-width integer arithmetic.

## b. Shared memory & double-fetch
- Checked: `qubes/vm/appvm.py:1-209`, plus `QubesVM.is_halted()` (`qubes/vm/qubesvm.py:3057`) and `QubesVM.set_power_state()` (`qubes/vm/qubesvm.py:3036-3056`).
- Result: No shared memory, Xen grant ring, X11 SHM, QubesDB, or XenStore reads/writes occur in `appvm.py`. `vm.is_halted()` queries dom0-internal cached power state and libvirt.
- Non-security TOCTOU observation: `template_changed()` (`appvm.py:70`) checks `vm.is_halted()` without holding `vm.startup_lock`. If dom0 changes `vm.template` while `vm.start()` is in `"Transient"` state (`qubesvm.py:1577`) and startup then fails before `domain-spawn`, `start()` resets `_power_state = "Halted"` and emits `domain-start-failed` (`qubesvm.py:1627,1675`) without emitting `domain-shutdown`, leaving a halted VM with a stale `active_template` until a later shutdown or `qubesd` restart.

## c. Path, filename & filesystem safety
- Checked: `qubes/vm/appvm.py:31-43, 96, 100, 162-178` and storage callees `qubes/storage/__init__.py:571-616`, `qubes/app.py:1532-1565`.
- Result: No direct filesystem paths, symlinks, or temp files are handled in `appvm.py`. `AppVM.__init__` (`appvm.py:170-176`) deep-copies `default_volume_config`, skips volumes already defined on `AppVM`, and strips `"vid"` when copying extra template volume configs so an `AppVM` never aliases a `TemplateVM` volume ID. `vm.app.save()` writes `qubes.xml` atomically via `qubes.utils.replace_file()`, though premature invocation during `domain-load` corrupts `<volume-config/>` entries (see item f and `LEAD Q44-G-0131-04`).

## d. Protocol framing & escaping
- Checked: `qubes/vm/appvm.py:1-209`, `qubes/vm/__init__.py:729-767` (`VMProperty.sanitize` / `__set__`), `qubes/api/admin.py:372-380, 1615-1695`.
- Result: No wire framing, regexes, globs, or hand-built XML exist in `appvm.py`. `AppVM.on_property_pre_reset_template` (`appvm.py:197-200`) interpolates `default_template.name` (validated by `qubes.vm.validate_name`) into an exception string. `qubes.xml` serialization uses `lxml.etree`.

## e. Command & option injection (Shell/C/Python)
- Checked: `qubes/vm/appvm.py:1-209`.
- Result: Clean. No subprocess execution, shell invocation, `eval`/`exec`, or environment variable handling exists anywhere in `appvm.py`.

## f. Policy, authorization & state machine
- Checked:
  - `qubes/vm/appvm.py:31-108, 111-209`
  - `qubes/ext/admin.py:37-105` (`PROHIBITED_PROPERTIES` blocks direct Admin API `Set`/`Reset` of `active_template`)
  - `qubes/qubes-rpc-policy/90-default.policy` and `85-admin-backup-restore.policy`
  - `qubes/events.py:165-170, 216-243` (reversed MRO event dispatch for non-pre events)
  - `qubes/vm/dispvm.py:280-286, 424-441, 498-540, 600-646, 860-869, 920-960, 1020-1215`
  - `qubes/vm/mix/dvmtemplate.py:66-123, 170-176, 396-445, 475-515, 725-780`
  - `qubes/app.py:766-865, 1015-1055, 1447-1565, 1944-1980`
  - `qubes/storage/__init__.py:571-616` and pool drivers (`lvm.py`, `file.py`, `reflink.py`, `zfs.py`, `callback.py`)
- Findings:
  1. `LEAD Q44-G-0131-01` (`appvm.py:124-130`, `appvm.py:61-76`): `AppVM.active_template` omits `clone=False` (default `True` in `qubes/__init__.py:177`). Once `template_changed()` records `active_template = oldvalue` on a running disposable template, any untrusted guest calling default-allowed `@dispvm` services triggers `DispVM.__init__` -> `clone_properties()`, writing the `TemplateVM` into the disposable's `active_template` without calling `_setter_template`. Startup and error cleanup both crash with `AttributeError`, leaving the invalid entry in `/var/lib/qubes/qubes.xml` and wedging `qubesd` across restarts.
  2. `LEAD Q44-G-0131-02` (`appvm.py:204-209`, `appvm.py:61-76`): `AppVM.on_property_set_template` registers on `property-set:template` (reversed MRO, after `LocalVM`-bound extensions such as Whonix/Kicksecure) rather than `property-pre-set:template`, so extensions read `active_template == newvalue` and strip/apply policy tags (`anon-vm`, `sdwdate-gui-client`) on a still-running guest.
  3. `LEAD Q44-G-0131-03` (`appvm.py:46-58`, `appvm.py:79-108`): `domain_loaded()` -> `apply_deferred_template()` -> `template_changed_update_storage_tree()` runs per-VM in alphabetical `vm.name` order during `Qubes.load()` (`app.py:1497-1499`). Any halted descendant disposable sorting after its disposable template (e.g., `sys-firewall`, `sys-net`, `sys-usb` after `debian-13-dvm` or `fedora-44-dvm`) still has `qube.storage is None`, crashing `qubesd` startup and `qvm-backup` (`backup.py:845`, `offline_mode=True`) with `AttributeError: 'NoneType' object has no attribute 'init_volume'`.
  4. `LEAD Q44-G-0131-04` (`appvm.py:79-108`): `apply_deferred_template()` calls `vm.app.save()` (`appvm.py:96, 100`) inside `domain-load` while all alphabetically-later domains still have `volumes == {}`, serializing empty `<volume-config/>` for them into `/var/lib/qubes/qubes.xml` (losing `ephemeral="True"`, custom `pool`, `size`, `revisions_to_keep`, `rw`, and `private-changes`). In addition, `appvm.py:90-91` compares `Volume` objects by identity (`is not`), causing false triggers on `CallbackPool` and uncached `ThinPool`/`ZFSPool` loads. (Cross-file sibling: `DVMTemplateMixin.on_domain_loaded` at `dvmtemplate.py:122`, present in both `r44` and `r43`.)
- Other checked invariants that held or are minor/outside chunk:
  - `get_qube_prop_deps()` (`app.py:1015-1052`) checks all `VMProperty` fields including `active_template`, blocking deletion of a `TemplateVM` still referenced as `active_template`.
  - `AdminExtension` (`ext/admin.py:39,67-105`) blocks direct Admin API `Set`/`Reset` of `active_template`.
  - `AppVM.on_property_pre_reset_template` (`appvm.py:192-202`) unconditionally forbids unsetting `template`.
  - `DispVM._update_ephemeral_storage()` (`dispvm.py:498-540`) re-applies `ephemeral-storage` (`rw=False`) on start after `template_changed_update_storage()` resets `root`/`private` to `default_volume_config`; `ephemeral=True` is forbidden on `snap_on_start` volumes (`storage/__init__.py:212`).
  - Minor edge case: `apply_deferred_template()` does not invalidate paused preloaded disposables, and `DVMTemplateMixin.on_dvmtemplate_domain_shutdown` runs before `AppVM.on_domain_shutdown` in reversed MRO; on default LVM/reflink normal shutdown `private.is_outdated()` masks this, but on `FilePool` (`file.py:293`, `is_outdated()` always `False`) or when applied during `domain-load`, stale paused preloads keep running the old template.
  - Outside-chunk note: `DVMTemplateMixin.__on_pre_set_dvmtemplate` (`dvmtemplate.py:416`) omits `"active_template"` from `qube_props`, and `Storage._update_volume_config_source` (`storage/__init__.py:573-585`) walks `template` rather than `active_template`.

## g. Network & firewall
- Checked: `qubes/vm/appvm.py:1-209`.
- Result: Clean / not applicable. No netvm, nftables/iptables, routing, conntrack, or DNS logic exists in `appvm.py`.

## h. Error paths & resource exhaustion
- Checked: `qubes/vm/appvm.py:31-108, 162-209`, `qubes/api/__init__.py:518-527`, `qubes/app.py:1497-1507`.
- Findings:
  - Unhandled `AttributeError` in `template_changed_update_storage_tree` -> `template_changed_update_storage` (`appvm.py:58, 43`) aborts `Qubes.load()` (`LEAD Q44-G-0131-03`).
  - Partial/empty `<volume-config/>` state written to `qubes.xml` by `vm.app.save()` (`appvm.py:96, 100`) during `Qubes.load()` (`LEAD Q44-G-0131-04`).
  - Minor error-path quirk in `AppVM.__init__` (`appvm.py:170`): if `@tag:backup-restore-mgmt` calls `admin.vm.Create.AppVM +dom0`, `AdminVM` has no `volume_config` so `template.volume_config.items()` raises `AttributeError` before `VMProperty` validates `vmclass=TemplateVM`. `QubesDaemonProtocol` (`qubes/api/__init__.py:518`) catches it per request and closes only the client transport without adding any domain or crashing `qubesd`.
  - No unbounded loops, allocations, or FD/lock leaks in `appvm.py` (`default_volume_config` has 4 entries).

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv` (635 entries) and `/srv/lanes/qubeswave/ref/tracker/`.
- Historical QSBs checked: `QSB-013`, `QSB-045`, `QSB-047`, `QSB-050`, `QSB-066`, `QSB-118`, `QSB-122` (no regressions in `appvm.py`).
- Prior audit matches (both still unfixed in `r44`):
  - `LEAD Q44-G-0131-01` matches Finding 2 of `AUDIT:exp-u36-2026-12-14` (`ref/tracker/proofs/QubesOS__qubes-core-admin__disposable-copies-active-template/README.md`, kept in tracker, not submitted upstream).
  - `LEAD Q44-G-0131-02` matches Finding 1 of `AUDIT:exp-u36-2026-12-14`, reported upstream as `QubesOS/qubes-issues#11418` with open PR `QubesOS/qubes-core-admin#1041`.
- New findings not in `history.tsv` or `ref/tracker/`:
  - `LEAD Q44-G-0131-03` (`qube.storage is None` crash in `Qubes.load()` / `qvm-backup`).
  - `LEAD Q44-G-0131-04` (premature `vm.app.save()` in `domain-load` wiping `<volume-config/>` for later VMs + `is not` identity check on `appvm.py:90-91`, plus cross-tree sibling `dvmtemplate.py:122`).
