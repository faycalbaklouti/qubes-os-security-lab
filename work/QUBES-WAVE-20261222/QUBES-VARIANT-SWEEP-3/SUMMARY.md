# QUBES-VARIANT-SWEEP-3 Summary

Completed the final Phase 4 semantic (`qubesidx.py`) and syntactic (`rg` + AST) variant sweep across all **34 net-new reproduced findings** from `QUBES-HARNESS-BATCH8` (9), `QUBES-HARNESS-BATCH9` (7), `QUBES-HARNESS-BATCH10` (10), and `QUBES-HARNESS-BATCH11` (8) (skipping the 10 rows already marked `duplicate`), covering all **14 Qubes TCB repositories** in `<lanes>/qubeswave/trees/r44/` and **11 mirrored repositories** in `<lanes>/qubeswave/trees/r43/`.

## Top-Line Accounting
- **Parent findings swept:** `34/34` (grouped into 8 structural defect classes A–H; 34 `qubesidx.py` semantic queries + 39 code-to-code `similar` searches in `work/qubesidx_sweep.json`, plus exhaustive `rg` and Python AST sweeps).
- **Confirmed `NEW-VARIANT`s (absent from `ALL-LEADS.tsv` [572 leads], `SWEEP-1` [`VAR-01`..`VAR-08`], `SWEEP-2` [`VAR-09`..`VAR-18`], `history.tsv` [635 entries], and `ref/tracker/`):** **`6`** (`VAR-19` through `VAR-24`).
- **Parents yielding `NEW-VARIANT`s:** `4/34` (`Q44-G-0108-06`+`Q44-G-0110-01` -> 4 variants; `Q44-G-0163-04` -> 1 variant; `Q44-G-0109-02` & `Q44-G-0105-03`+`Q44-G-0111-02` -> 1 shared variant).
- **Remaining parents:** `18/34` `already-in-leads` (siblings already tracked in `ALL-LEADS.tsv`, Sweeps 1–2, or `ref/tracker/`), `12/34` `no-unspotted-variant` (parent is the unique instance across all 14 repos).
- **Read-only tree integrity:** Verified `git status --porcelain` clean across all 25 `r44`/`r43` trees.

## Confirmed `NEW-VARIANT`s (`VAR-19` – `VAR-24`)

| ID | Parent Lead | Repo & Location | Function | r44 / r43 | Confidence | Summary |
|---|---|---|---|---|---|---|
| `VAR-19` | `Q44-G-0108-06`+`Q44-G-0110-01` | `qubes-desktop-linux-common/qubesappmenusext/__init__.py:184` | `AppmenusExtension.provides_network_setter` (`guivm`) | `yes` / `yes` (`r43:174`) | `high` | Missing `property-reset:guivm` (and `r44` `property-reset:template_for_dispvms` at `:174`): resetting `vm.guivm` back to `default_guivm` never removes stale appmenu entries from the revoked GuiVM or adds them to the new GuiVM. |
| `VAR-20` | `Q44-G-0108-06`+`Q44-G-0110-01` | `qubes-core-admin/qubes/ext/gui.py:145` | `GUI.on_keyboard_reset` | `yes` / `yes` (`r43:212`) | `high` | `property-reset:keyboard_layout` updates only the GuiVM itself and omits `attached_vms` propagation (unlike `on_keyboard_set`), leaving attached running VMs on stale `/keyboard-layout` values. |
| `VAR-21` | `Q44-G-0108-06`+`Q44-G-0110-01` | `qubes-core-admin/qubes/vm/mix/net.py:673` | `NetVMMixin.on_property_set_ip6` | `yes` / `yes` (`r43:677,739`) | `high` | Dead `"property-reset:ipv6"` feature-name typo (should be `"property-reset:ip6"`) so resetting `vm.ip6` never resets `gateway6`/`visible_ip6`/`visible_gateway6`, plus missing `"property-reset:provides_network"` at `:735`. |
| `VAR-22` | `Q44-G-0108-06`+`Q44-G-0110-01` | `qubes-core-admin/qubes/vm/qubesvm.py:3329` | `QubesVM.on_property_pre_set_maxmem` | `yes` / `no` | `high` | `r44`-only missing `property-pre-reset:maxmem` & `property-reset:maxmem` handlers: `admin.vm.property.Reset+maxmem` bypasses the `QubesVMNotHaltedError` guard on running non-hotplug VMs and skips updating XenStore `memory/hotplug-max` on running hotplug VMs. |
| `VAR-23` | `Q44-G-0163-04` | `qubes-desktop-linux-common/qubesappmenusext/__init__.py:116` | `AppmenusExtension.clone_disk_files` | `yes` / `yes` (`r43:116`) | `high` | Exact sibling of `on_template_postinstall`: unconditionally runs `qvm-appmenus --quiet --init --create` in dom0 with no timeout and without checking `vm.guivm`, bypassing `sys-gui`/`None` GuiVM isolation on clone. |
| `VAR-24` | `Q44-G-0109-02`+`Q44-G-0111-02` | `qubes-core-admin/qubes/ext/block.py:436` | `BlockDeviceExtension.on_device_get_block` | `yes` / `yes` (`r43:435`) | `high` | Unlike `on_device_list_block` (`:422`), passes caller-supplied `port_id` directly to `device_get()` -> `untrusted_qdb.list()` without `name_re` or `QDB_MAX_PATH` validation (accepts `/` subpaths, raises unhandled `qubesdb.Error` on >=42-byte `port_id`, lacks `untrusted_qdb is None` guard on `r43:400`). |

## Deliverables Written
- `<lanes>/QUBES-VARIANT-SWEEP-3/VARIANTS.md`
- `<lanes>/QUBES-VARIANT-SWEEP-3/NEW-VARIANTS.tsv`
- `<lanes>/QUBES-VARIANT-SWEEP-3/SUMMARY.md`
- `<lanes>/QUBES-VARIANT-SWEEP-3/STATUS` (`done: 34/34 swept, 6 new variants found`)
