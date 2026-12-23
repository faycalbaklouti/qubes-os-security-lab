# Audit Summary: Q44-G-0163

- **Chunk:** `Q44-G-0163` (`r44`, class `G`, 275 lines, 21 functions)
- **File:** `qubes-desktop-linux-common/qubesappmenusext/__init__.py:1-275`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (thinking: `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0163 LEDGER.tsv` -> `OK Q44-G-0163 rows=21` (exit 0)

## Exact Function Verdict Counts

| Category | Count |
|---|---:|
| Total functions | 21 |
| `clean` | 3 |
| `lead` | 17 |
| `unreachable` | 1 |
| `not-built` | 0 |

- **Clean (3):** `AppmenusExtension.__init__` (32-35), `AppmenusExtension.clone_disk_files` (116-120), `AppmenusExtension.collect_done_tasks` (131-149).
- **Unreachable (1):** `AppmenusExtension.provides_network_setter` (166-172, `@qubes.ext.handler('property-set:provides_network')`) — non-security functional bug: shadowed in `AppmenusExtension.__dict__` by the identically named `provides_network_setter` at lines 184-193 (`property-set:guivm`), so `qubes.ext.Extension.__new__` never registers it.
- **Lead-flagged functions (17, consolidated into 5 security leads in `FINDINGS.md`):** `run_as_user`, `update_appmenus`, `remove_appmenus`, `create_on_disk`, `collect_pending_tasks`, `remove_from_disk`, `label_setter`, `template_for_dispvms_setter`, `provides_network_setter` (184-193), `on_feature_del_appmenus_dispvm`, `on_feature_set_appmenus_dispvm`, `on_feature_set_menu_items`, `on_feature_del_internal`, `on_feature_set_internal`, `on_domain_start`, `on_domain_shutdown`, `on_template_postinstall`.

## Security Leads Grouped by Confidence (5 Total)

### High Confidence (3)
- **`LEAD Q44-G-0163-01`** (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:107`, also `100`, `246-252`): Unvalidated `menu-remove-pending-for` tokens allow remote `/bin/sh -c` command injection in target VMs via `run_for_stdio` (bypassing `qubes.VMShell` / `admin.vm.Console` policy for any caller with `admin.vm.feature.Set`) and arbitrary directory `shutil.rmtree` deletion inside GuiVMs via `qubes.RemoveAppMenusFor+` (`..` or `/home/user`). **New** (absent from `history.tsv` and missed by `AUDIT-DLC-81-NEON`); present identically in `r43`.
- **`LEAD Q44-G-0163-02`** (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:74`, also `81`, `100`, `107`, `112-114`, `122-129`, `151-156`, `184-193`, `263-271`): Unbounded stdout/stderr reads (`p.communicate()`), missing timeouts, uncaught `QubesVMError`/`QubesVMNotRunningError`, and unrestricted `admin.vm.property.Set+guivm` self-assignment allow a compromised GuiVM — or `@tag:backup-restore-mgmt` under default Qubes OS `85-admin-backup-restore.policy:20` — to OOM-kill dom0 `qubesd`, permanently hang VM lifecycle locks (`create_on_disk`, `remove_from_disk`, `on_domain_shutdown`, `on_domain_start`), or leak DispVM/VM storage volumes. **New**; present identically in `r43`.
- **`LEAD Q44-G-0163-03`** (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:260`, also `60`, `247`, `253-261`): Unvalidated `menu-update-pending-for` allows persistent VM boot-kill DoS via `dom0` (`AdminVM` has no `.guivm` attribute, raising `AttributeError` in `domain-start` before the feature is deleted) and unauthorized cross-VM/cross-GuiVM menu updates (missing `target.guivm == vm` check and `PROHIBITED_FEATURES` guard). **Previously identified internally** in `ref/tracker/work/AUDIT-DLC-81-NEON/FINDINGS.md` (F1 on unmerged PR #81), still unfixed in stock `r44` and `r43` and absent from `history.tsv`.

### Medium Confidence (2)
- **`LEAD Q44-G-0163-04`** (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:275`, also `37-57`): `on_template_postinstall` ignores `vm.guivm` (even `sys-gui` or `None`) and bypasses `qubes.SyncAppMenus` qrexec policy to execute `qvm-sync-appmenus` in dom0 on first `qrexec=1` via `qubes.FeaturesRequest`, parsing untrusted desktop/icon data in dom0 and awaiting `run_as_user` with no timeout. **New**; present identically in `r43`.
- **`LEAD Q44-G-0163-05`** (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:163`, also `158-241`): All 8 active synchronous property/feature setters unconditionally spawn concurrent `asyncio.ensure_future` tasks and dom0/GuiVM `qvm-appmenus` subprocesses without `value == oldvalue` guards, coalescing, or concurrency caps, enabling dom0 process/RAM/FD exhaustion from `@tag:backup-restore-mgmt` or a compromised GuiVM. **Mostly new** (only PR #81's new handler was noted in `AUDIT-DLC-81-NEON`); present in `r43`.

### Low Confidence (0)
- None.

## Non-Security Functional / Hardening Notes
- **Dead shadowed handler:** `AppmenusExtension.provides_network_setter` (`lines 166-172`, `property-set:provides_network`) is overwritten by `provides_network_setter` (`lines 184-193`, `property-set:guivm`).
- **Missing `IndexError` catch:** `run_as_user` (`lines 45-50`) catches `KeyError` on `grp.getgrnam('qubes')` but not `IndexError` on `qubes_group.gr_mem[0]` (unlike `adminvm.py:368`).
- **`on_feature_set_internal` asymmetry:** Setting `internal` to `""` (false) at lines 233-241 does not schedule `update_appmenus` (only `domain-feature-delete:internal` does).
- **`clone_disk_files` GuiVM mismatch:** Hardcodes dom0 `run_as_user(['qvm-appmenus', ...])` at lines 116-120 regardless of `vm.guivm`.
