# Local audit of VAR-19 through VAR-24

Three of the six records repeat a point already documented in the tracker. Both trees support the narrower handler observations. Only the pair of runtime `maxmem` handlers is specific to r44.

| Lead | Verdict | Tag | r44 | r43 | What the saved check establishes |
|---|---|---|---|---|---|
| VAR-19 | needs-live-verification | [bug:low] | yes | yes, GuiVM only | Set registrations, not the resulting menus |
| VAR-20 | confirmed-source | [bug:low] | yes | yes | One notification on set, none on reset, with fake domains |
| VAR-21 | duplicate | ungraded | yes | yes | Network event names; the `ip6` typo was recorded before |
| VAR-22 | duplicate | ungraded | yes | no | Runtime registrations; the reset omission was discussed on core-admin #918 |
| VAR-23 | duplicate | ungraded | yes | yes | Source text only; desktop-linux-common #81 covers the separate GuiVM case |
| VAR-24 | code-note | ungraded | yes | yes | A direct method call with a simulated database, not a real database error |

## How to read the results

References give r44 first, then r43, under `<lanes>/qubeswave/trees/`. `qubes/` is in `qubes-core-admin`; the two menu packages are in `qubes-desktop-linux-common`. “Affected” means the named source behavior is present, not that a user saw a failure. A prior record covering the main claim takes precedence over novelty of a secondary detail. A duplicate need not be fixed or merged.

I compared `QUBES-VARIANT-SWEEP-3/{VARIANTS.md,NEW-VARIANTS.tsv}` with the functions and the saved checks in that directory's `out.jsonl`. Lines 3640/3708 contain the direct calls and source inspection. The first registry probe looked for the wrong attribute on methods. Lines 3726/3794 supersede it with extension `ha_events` and class `__handlers__` for VAR-19, VAR-21 and VAR-22. In `VERDICTS.tsv`, `harness_valid=yes` means valid for the limited registry or notification observation only. `no` means no behavioral run or the claimed outcome was supplied by a fake. No harness was rerun and no live system or security impact was assessed.

The shared reset path is `qubes/api/admin.py:419-450 / 349-371`: `_property_reset` deletes the attribute and saves. `qubes/__init__.py:283-340 / 312-369` emits pre-reset and reset, plus legacy deletion events, not a set event. The wildcard in `qubes/vm/mix/dvmtemplate.py:171-179` refreshes preloaded disposables. It does not replay the set handlers.

## Findings

### VAR-19: Appmenu refresh after a property reset

`AppmenusExtension.provides_network_setter` really is the GuiVM handler in `qubesappmenusext/__init__.py:184-193 / 174-183`. The cited last lines 194/184 are blank. Outside offline mode, it schedules removal for a changed, nonempty old GuiVM and schedules an update. Only r44 has `template_for_dispvms_setter:174-182`, gated by `appmenus-dispvm` and online mode. Neither registers the corresponding reset. `GUI.on_property_reset` calls its own tag handler directly (`qubes/ext/gui.py:109-130 / 127-143`); changing the global default instead emits a set event (`132-143 / 181-192`). The registry cannot show that menus stayed missing or stale. `work/RESUBMIT-CODE-desktop-linux-common-w2/TRACKER-NOTE-provides-network-handler.md:5-18` concerns the shadowed **network set** method at 166, not GuiVM reset.

### VAR-20: Inherited keyboard layout

`GUI.on_keyboard_reset` writes only to the running subject (`qubes/ext/gui.py:145-150 / 212-218`). For a change, `on_keyboard_set:152-168 / 220-236` also notifies domains using the default layout. The complete loops are `158-168 / 228-236`, not `158-166 / 228-235`; r44 uses `attached_vms`, r43 iterates directly. `qubes/vm/qubesvm.py:1067-1073 / 955-961` supplies the inherited value. The saved call counts confirm the difference, not how long a guest kept a value. `test_626_qdb_keyboard_layout_change` resets **both** domains before checking (`qubes/tests/vm/qubesvm.py:3080-3084 / 3021-3025`). The tracker’s `work/EXP-U5/finding-01/report.md:30,54` concerns a NetVM change; the titles for #1396 and #10927 do not establish this reset sequence.

### VAR-21: Network reset notifications

`NetVMMixin.on_property_set_ip6` listens for `property-reset:ipv6` (`qubes/vm/mix/net.py:673-684 / 677-688`), but the property is `ip6` (`139 / 143`). Its changed-value branch notifies the subject about `visible_ip6`, the provider about its own `gateway6` when applicable, and connected VMs about `visible_gateway6`. The tracker already records this exact typo and missed notifications in `verification/full-tcb-proof-2026-12-10/entry_points/track-06-entry-points.json:69-81` and `verification/adversarial-review/04-cross-software-interactions.md:76`. The second point is distinct: `on_property_set_provides:735-741 / 739-745` only handles set. `qubes/ext/core_features.py:237-255` handles reset for the service feature and icon, not gateways. I found no equivalent report for that second point. Earlier VAR-14 covers feature events, not these property events.

### VAR-22: Runtime maxmem updates

Only r44 has `QubesVM.on_property_pre_set_maxmem` and `on_property_set_maxmem` (`qubes/vm/qubesvm.py:3329-3340,3342-3355`). The first checks changed values on non-halted VMs without hotplug. The second requires a changed, nonzero value, qmemman, hotplug and a running VM. Neither subscribes to reset. Both trees initialize `hotplug-max` (`3261-3276 / 2831-2844`). The claimed fixed 4000 MB default is wrong: the calculation considers balancing eligibility, OS, RAM and template; assigned PCI devices make the default zero (`291-308,2397-2429 / 277-294,1982-2012`). A zero value alone does not determine hotplug (`2471-2501 / 2054-2082`). The November 18, 2026 review on core-admin #918 explicitly identifies the missing reset update, not just the symbol (`work/STYLE-CORE-ADMIN/data/maintainer-comments-core-admin-client.json:3279-3305`). It does not separately establish the pre-reset guard case.

### VAR-23: Clone menu destination

`AppmenusExtension.clone_disk_files` is identical at `qubesappmenusext/__init__.py:116-120`. It requests local `qvm-appmenus --init --create` with the source and destination, without consulting `vm.guivm`. `run_as_user:37-57` can return before launching and otherwise waits without a timeout. Compare `update_appmenus:59-84` and `remove_appmenus:86-110`. The different `on_template_postinstall` hook is at `273-275 / 259-261`. The saved check searched source strings; it did not clone a VM. Menu creation can skip internal or auto-cleanup disposable VMs (`qubesappmenus/__init__.py:295-325`). The archived desktop-linux-common #81 change and `test_180_clone_menu_in_its_guivm` already cover the non-admin GuiVM case (`work/AUDIT-DLC-81-INPUTS/pr81.diff:892-913,1081-1093`). That comparison does not cover a missing GuiVM or establish a timeout failure.

### VAR-24: Block lookup versus enumeration

`BlockDeviceExtension.on_device_get_block` (`qubes/ext/block.py:436-444 / 435-443`) calls `device_get` for a running VM outside offline mode. The helper (`389-408 / 390-407`, including `@staticmethod`) uses `.format`, not the quoted f-string. Only r44 checks for a missing QubesDB handle at `399-400`; the list calls are `401 / 400`. `on_device_list_block:410-434 / 409-433` checks names at `422 / 421`; both files define `name_re` at 42 as `\A[a-z0-9-]{1,12}\Z`, not the sweep's pattern. The fake supplied a match or raised its own `RuntimeError`. It did not measure a real boundary, `qubesdb.Error`, errno, or any Admin API operation. `work/EXP-U18/covered-clean.md:35-39` discusses enumeration. `ALL-LEADS.tsv:230,502` already covers the same helper's length concern via `parent_device`, not the direct comparison. This is not evidence of another reproduced failure.

## Duplicate search scope

I searched the 635 entries in `qubeswave/history.tsv`, `ALL-LEADS.tsv`, the two earlier `NEW-VARIANTS.tsv` files and the local `qubeswave/ref/tracker/` text. Searches covered `advisories/`, `audit/`, `docs/`, `patches/`, `work/` and `verification/`, using handler names, event strings, and combinations of reset, inheritance, clone, menu and device terms. The exact-symbol search returned 72 files across all pages. Source copies, unrelated tests and shared function names alone did not count. History lines 315, 382 and 398 cover listing speed, disposable menu updates and cloned tags respectively. The three decisive matches came from the tracker, not those summaries. No external issue status was checked.
