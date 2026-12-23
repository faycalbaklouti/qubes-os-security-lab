# Summary: Q43-D-0099

- **Chunk**: `Q43-D-0099` (`r43`, class `R43D`, `qubes-desktop-linux-common/qubesappmenusext/__init__.py:1-261`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0099 LEDGER.tsv` -> `OK Q43-D-0099 rows=20` (exit 0)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions**: 20
- **clean**: 9 (`__init__`, `create_on_disk`, `clone_disk_files`, `collect_pending_tasks`, `collect_done_tasks`, `remove_from_disk`, `on_feature_del_appmenus_dispvm`, `on_feature_del_internal`, `on_domain_shutdown`)
- **lead**: 9 (`run_as_user`, `update_appmenus`, `remove_appmenus`, `label_setter`, `provides_network_setter` [174-183], `on_feature_set_appmenus_dispvm` [202-209], `on_feature_set_internal`, `on_domain_start`, `on_template_postinstall`)
- **unreachable**: 2 (`provides_network_setter` [166-172], `on_feature_set_appmenus_dispvm` [193-200] — both shadowed in `AppmenusExtension.__dict__` by duplicate method definitions before `qubes.ext.Extension.__new__` registers handlers)
- **not-built**: 0

## Leads Grouped by Confidence (`FINDINGS.md` — 4 distinct leads)

### High confidence (2)
1. **LEAD Q43-D-0099-01** (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:107`, `:98-110`, `:229-247`): Unvalidated and unprohibited `menu-remove-pending-for` feature causes dom0-initiated shell command injection via `run_for_stdio` (on qubes without `supported-rpc.qubes.RemoveAppMenusFor`, bypassing `qubes.VMShell`/`qubes.VMExec` deny policies) or arbitrary directory `shutil.rmtree` via `qubes.RemoveAppMenusFor` (on qubes with it), plus `menu-update-pending-for` containing `dom0` crashes `QubesVM.start()` with unhandled `AttributeError`. Present in `r44`; new.
2. **LEAD Q43-D-0099-02** (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:74`, `:72-84`, `:98-110`): Unbounded stdout/stderr buffering (`run_service_for_stdio` / `run_for_stdio` without `DEVNULL` or size cap) and missing `asyncio.wait_for` timeouts allow a compromised non-dom0 GuiVM (`sys-gui`) or a paranoid-mode backup-restore DispVM (`@tag:backup-restore-mgmt` setting `restored_vm.guivm` to itself under default `85-admin-backup-restore.policy:17`) to OOM `qubesd` in dom0 and permanently deadlock VM creation, removal, startup (`startup_lock`), and shutdown/restart (`_domain_stopped_lock`). Present in `r44`; new.

### Medium confidence (2)
3. **LEAD Q43-D-0099-03** (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:259`, `:37-57`): `on_template_postinstall` ignores `vm.guivm` (bypassing `guivm=None` and `guivm=sys-gui` isolation) and runs `qvm-sync-appmenus` locally in dom0 via `run_as_user` with no timeout on `await proc.wait()` when an untrusted StandaloneVM/TemplateVM sends `qrexec=1` via `qubes.FeaturesRequest`. Present in `r44`; new.
4. **LEAD Q43-D-0099-04** (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:174`, `:158-227`): Synchronous handlers (`label_setter`, `provides_network_setter`, `on_feature_set_appmenus_dispvm` for `menu-items`, `on_feature_set_internal`) spawn unbounded concurrent `asyncio.ensure_future` appmenu subprocesses in dom0 with no coalescing/throttling, and `provides_network_setter` acts on arbitrary non-GuiVM `guivm` targets (mutating unrelated qubes' pending-menu features or invoking qrexec on them). Present in `r44`; new.

### Low confidence (0)
- None.

## Notable Non-Security Functional Bugs Observed
- Duplicate `provides_network_setter` (`:166-172` shadowed by `:174-183`; still present in `r44`) leaves `property-set:provides_network` unhandled (previously noted in tracker `TRACKER-NOTE-provides-network-handler.md`).
- Duplicate `on_feature_set_appmenus_dispvm` (`:193-200` shadowed by `:202-209` in `r43`; fixed in `r44`) leaves `domain-feature-set:appmenus-dispvm` unhandled in `r43`.
- `collect_pending_tasks` (`:124`) leaks empty list keys in `self.vm_tasks` for removed VMs; `run_as_user` (`:47`) does not catch `IndexError` on empty `qubes` group; `on_feature_set_internal` (`:224`) ignores falsy `""`; `on_domain_start` (`:238,:247`) can drop concurrently queued pending-menu entries across `await`; `clone_disk_files` (`:116-120`) ignores `vm.guivm`.
