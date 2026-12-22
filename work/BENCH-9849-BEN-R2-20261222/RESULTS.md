# Live R4.4 Performance Benchmark Results: `QubesOS/qubes-core-admin#1052` + `QubesOS/qubes-core-admin-client#561` on `QubesOS/qubes-issues#9849`

Internal benchmarking, profiling, and verification record answering `@ben-grande`'s 22 Dec 2026 16:01 UTC follow-up (`#issuecomment-7957866812`) on `QubesOS/qubes-issues#9849`, measured on the exact same nested Qubes OS R4.4 306-qube setup (`15` running, `291` halted, `KSM=0` host + dom0, QEMU `mem-merge=off`, working `gbulb` event loop fix) as Round 1 (`R/BENCH-9849-BEN-20261222/`). No public prose, GitHub comments, or upstream patches were written or posted.

---

## 0. Executive Summary (Direct Answers for `@ben-grande`)

1. **Unmodified `#1052` + `#561` do not speed up `qubes-update-gui` at all:**
   - `QubesOS/qubes-core-admin-client#561` (`c7df027c6f47`) adds `VMCollection.prefetch_properties()` calling `admin.vm.GetAllData`, **but invokes it only in `qubesadmin/tools/qvm_ls.py:664`**. Neither `VMCollection.refresh_cache()`, `QubesVM._get_derived_vms()`, nor `QubesUpdater` (`qubes-desktop-linux-manager`) calls `prefetch_properties()`.
   - Installed verbatim, `qubes-update-gui` makes **`0`** `admin.vm.GetAllData` calls: **Arm E-verbatim** takes **`1,247.6 ms`** warm (`637` RPCs) and **Arm F-verbatim** takes **`481.6 ms`** warm (`334` RPCs, identical to Arm D).
2. **When `QubesUpdater` is wired to call `domains.prefetch_properties()` on `Next` (`--prefetch-next`, policy allowed in dom0, `N=306`, `KSM=0`):**
   - **Arm E-wired (`#1052` + `#561` ONLY, stock `core-admin` + stock `client`):**
     - Warm median (`5` trials): **`1,197.1 ms` (`1,127.9..1,317.6 ms`)**, GTK freeze **`1,205.1 ms`**, cold `qubesd`: **`1,324.2 ms`**, **`332` RPCs** (`1x admin.vm.GetAllData` + `303x admin.vm.CurrentState` + `28x admin.vm.feature.Get`).
     - **Why it is still ~`1.20 s` without our PRs:**
       1. `#561`'s `_update_vms()` does **not** carry `#541`'s fix to refill `existing_vm._power_state_cache` after `connection-established` -> `_invalidate_cache_all()` wipes existing VM objects' caches. Consequently, `vm.is_running()` still fires all **`303` `admin.vm.CurrentState` RPCs (`532.8 ms` warm / `676.6 ms` cold)**.
       2. Inside stock `qubesd`, `admin.vm.GetAllData` itself takes **`595.0 ms` client wall** (`578.7 ms` server-side `exec_wall_med`, `345.2 ms` server CPU) serializing all ~55 properties for all 306 qubes (645.5 KB) while internal `app.domains[...]` lookups still sort all 306 VMs without `#1046`/`#1051`.
   - **Arm F-wired (`#1052` + `#561` + all 6 of our perf PRs combined, policy allowed in dom0):**
     - Collapses **609 RPCs** (`1x List` + `305x GetAll` + `303x CurrentState`) into **1 single `admin.vm.GetAllData` RPC** (`645.5 KB`), leaving **`29` total RPCs** (`1x GetAllData` + `28x feature.Get` for the 12 running qubes).
     - Warm median (`5` trials): **`395.6 ms` (`361.2..410.4 ms`)**, GTK freeze **`395.8 ms`**, 2 templates: **`404.6 ms`**, cold `qubesd`: **`756.6 ms`**.
     - Adding `#1052` + `#561` + wiring `prefetch_properties()` on top of our 6 PRs (Arm D **`482.9 ms`** warm / `816.0 ms` cold) saves **`87.3 ms` (-18.1%) warm** (`59.4 ms` cold) in dom0.
     - Server-side `qubesd` profiling proves our `#1046` + `#1051` speed up `admin.vm.GetAllData` itself by **1.77x** (`578.65 ms -> 326.39 ms` server wall; `345.21 ms -> 182.14 ms` server CPU). The remaining **`383.4 ms`** inside `prefetch_properties()` (`341.5 ms` RPC wall + `~42 ms` Python unescaping/parsing of 645.5 KB) is the irreducible cost of serializing and parsing all ~55 properties for all 306 VMs (291 halted).
3. **`<100 ms` (`<0.1 s`) human-response threshold verdict:**
   - **Neither Arm E (`1,197 ms` warm / `1,324 ms` cold) nor Arm F (`396 ms` warm / `757 ms` cold) crosses below `@ben-grande`'s `<100 ms` threshold.**
   - Even in the absolute best case (Arm F-wired in dom0, warm `qubesd`, all 8 PRs merged and `QubesUpdater` updated to call `prefetch_properties()`), `next_clicked()` still blocks the GTK main loop for **`~396 ms` warm (`~4x` the 100 ms threshold) and `757 ms` cold** — and **`483–525 ms` warm / `816–951 ms` cold** whenever `admin.vm.GetAllData` is denied by policy (such as in a non-dom0 interface qube / GuiVM).
   - Therefore, disabling `button_next`, offloading `populate_restart_list()` off the GTK main thread, showing an intermediate loading/spinner indicator (the same `timeout=0.1` + `Gtk.Spinner` pattern already used in `SummaryPage.restart_selected_vms()`), and avoiding scanning all 291 halted VMs (e.g., walking `.template` only for the running candidates, which took `84.4 ms` even on unpatched stock `qubesd` in Round 1) remain necessary.
4. **Arm G (Policy-denied non-dom0 interface-qube fallback):**
   - Verified with real R4.4 `qrexec.policy.parser.FilePolicy` that `#1052`'s `91-admin-default-deny.policy` (line 8: `admin.vm.GetAllData * @anyvm @adminvm deny notify=no`) denies non-dom0 callers (`qrexec.exc.AccessDenied`) by default with `notify=no`.
   - Verified both simulated **`PermissionDenied`** (`qubesd`-level deny) and **`QubesDaemonAccessError`** (actual `QubesRemote.qubesd_call` exception on qrexec policy deny): `#561`'s `prefetch_properties()` catches both cleanly with **zero crashes, zero regressions, and identical `12` restart rows**:
     - **Arm G-E (`#1052` + `#561` ONLY, `PermissionDenied`):** `1,540.8 ms` warm (`1,308.9..1,700.0 ms`), `2,495.2 ms` cold, `638` RPCs (`1` denied `GetAllData` + `637` fallback).
     - **Arm G-F (`#1052` + `#561` + our 6 PRs, `PermissionDenied`):** `524.9 ms` warm (`519.0..534.3 ms`), `951.1 ms` cold, `335` RPCs (`1` denied `GetAllData` + `334` fallback).
     - **Arm G-F-QrexecDeny (`#1052` + `#561` + our 6 PRs, `QubesDaemonAccessError`):** `505.8 ms` warm (`499.1..508.4 ms`), `335` RPCs.
   - Normal-use `qvm-ls` sanity check across all 306 qubes confirmed **byte-for-byte identical output** (`SHA256 03e46976583250df302efb27373fe6a439a2b8e60b13f853168424d9bd304ae8`) across Stock, Arm E allowed/denied, and Arm F allowed/denied, while cutting `qvm-ls` wall time from `722.4 ms` (`307` RPCs) -> `617.9 ms` (Arm E, `1` RPC) -> **`452.3 ms`** (Arm F, `1` RPC).

---

## 1. Exact Round-1 PR Inventory (All 6 Open Perf PRs Measured in Round 1)

Verified from `R/BENCH-9849-BEN-20261222/raw/scripts/run_pr_arms_n306.sh`, `GITHUB-SNAPSHOT` (taken `2026-12-22T15:36:24Z`), and byte-for-byte production diff comparison against Round 1's applied patches (`6/6` production diffs identical):

| # | Repository | PR | URL | Title | Branch | Head Commit SHA | All Commit SHAs (base -> head) | Direct Effect on `#9849` |
|---|---|---|---|---|---|---|---|---|
| 1 | `QubesOS/qubes-core-admin` | `#1046` | https://github.com/QubesOS/qubes-core-admin/pull/1046 | Look up qubes by name without sorting them `[perf:low]` | `lookup-without-sorting` | `f191e17f304bcb18e9dd80d31a338938b06d11e4` | `df1dcf7b72e7` (tests), `29c0ab4be49a` (fix), `f191e17f304b` (tests) | Strong: cuts `decode_vm()` 15x and `admin.vm.GetAllData` / `GetAll` server lookup cost |
| 2 | `QubesOS/qubes-core-admin` | `#1047` | https://github.com/QubesOS/qubes-core-admin/pull/1047 | Speed up PCI and block device listings `[perf:low]` | `device-listing-caches` | `6685ba96df75cace62985e5423e9776afae5fb75` | `a7eef9981b4b`, `d26a0926279b`, `1ca059e0caf6`, `31fe9bed3a74`, `89d163ec8c75`, `fcd8d2d03859`, `279d437eac20`, `876fe1016687`, `6685ba96df75` | Indirect only (reduces background `qui-devices` contention after `qubesd` restart) |
| 3 | `QubesOS/qubes-core-admin` | `#1049` | https://github.com/QubesOS/qubes-core-admin/pull/1049 | Check for netvm loops by walking up the netvm chain `[perf:low]` | `netvm-loop-walk` | `0056e867ac50e7d2eec6ba81f5a6f47fed104455` | `01d82e9a9171` (tests), `8e17d9766f66` (fix), `0056e867ac50` (tests) | Not on `populate_restart_list()` hot path |
| 4 | `QubesOS/qubes-core-admin` | `#1050` | https://github.com/QubesOS/qubes-core-admin/pull/1050 | Read each entry point group once `[perf:low]` | `entry-points-once` | `0c4f844373459615b584fcb4aa87de0a81d5d185` | `df7a64275ea5` (fix), `0c4f84437345` (tests) | Indirect only (speeds up `admin.deviceclass.List` ~43–57x on tray reconnect) |
| 5 | `QubesOS/qubes-core-admin` | `#1051` | https://github.com/QubesOS/qubes-core-admin/pull/1051 | Sort qubes by a key instead of comparisons `[perf:low]` | `domains-sort-key` | `2acbbdfb866d2ec8d322100217bc3f74f3ddf635` | `3f7f0e41eacb` (tests), `c2af9d2d9baf` (fix), `2acbbdfb866d` (tests) | Moderate: cuts `admin.vm.List` / `GetAllData` sort comparisons and removes redundant `sorted()` |
| 6 | `QubesOS/qubes-core-admin-client` | `#541` | https://github.com/QubesOS/qubes-core-admin-client/pull/541 | Fill empty power state caches from admin.vm.List `[perf:low]` | `power-state-from-vm-list` | `94172ed20fee42a4fb9a259cd33b3318a4d65013` | `84f0555e9f17` (tests), `af78e182cf1a` (fix), `94172ed20fee` (tests) | Strong: eliminates all `303` `admin.vm.CurrentState` RPCs after `connection-established` |

---

## 2. Inspection & Merge Compatibility of `#1052` and `#561`

### 2.1 PR Metadata & Exact Mechanism

| Repository | PR | URL | Title | Author | Base (`main`) SHA | Head Commit SHA |
|---|---|---|---|---|---|---|
| `QubesOS/qubes-core-admin` | `#1052` | https://github.com/QubesOS/qubes-core-admin/pull/1052 | Add admin.vm.GetAllData to list VMs with their properties | `hippalectryon-0` | `76417673f49ba45865ef5109470dd9126018b79c` | `c93b0eea715af4ebf35ef2b1cd144c5f70440b44` |
| `QubesOS/qubes-core-admin-client` | `#561` | https://github.com/QubesOS/qubes-core-admin-client/pull/561 | Fetch VM properties in one call for qvm-ls | `hippalectryon-0` | `eef200fd55e283319fbf12487c74e1ef2492de31` | `c7df027c6f47a348bda87e67b896adba3c76372b` |

- **New Admin API service (`#1052`):**
  - Method name: **`admin.vm.GetAllData`** (`qubes/api/admin.py`, `vm_get_all_data`, `wants_payload=False`, `wants_arg=False`, `dest_adminvm=True`, `scope="global"`, `read=True`), added to `Makefile` (`ADMIN_API_METHODS_SIMPLE`, creating `/etc/qubes-rpc/admin.vm.GetAllData -> ../../var/run/qubesd.sock`) and `rpm_spec/core-dom0.spec.in`.
  - Wire format: for each visible domain, emits the `admin.vm.List` header line (`<name> class=... state=... uuid=...
`), followed by `request._property_get_all(vm, bulk=True)` lines, followed by a blank line (`
`).
- **Policy files & permission checks (`#1052`):**
  - Explicitly adds **`admin.vm.GetAllData * @anyvm @adminvm deny notify=no`** to **`qubes-rpc-policy/91-admin-default-deny.policy`** (line 8), muting spurious denial notifications when non-dom0 callers probe `admin.vm.GetAllData` and fall back.
  - Because `vm_get_all_data` declares `scope="global", read=True`, `qubes-rpc-policy/generate-admin-policy` automatically emits `!include-service admin.vm.GetAllData * include/admin-global-ro` into `/etc/qubes/policy.d/90-admin-default.policy` during package build.
  - In `qubes/ext/admin.py`, adds `filter_bulk_properties` (`@qubes.ext.handler("admin-permission:admin.vm.property.GetAll")`) so non-dom0 callers that *are* allowed `admin.vm.GetAllData` still have `admin.vm.List` and per-destination `admin.vm.property.GetAll` policy enforced via `self.policy_allows()` (keeping the header line + blank line when properties are denied for a VM; skipping per-VM policy checks when caller is `AdminVM`/dom0).
- **Client implementation & fallback behavior (`#561`):**
  - Adds `VMCollection.prefetch_properties(self) -> None` in `qubesadmin/app.py`, factors `VMCollection._update_vms(self, headers)` out of `refresh_cache()`, and factors `PropertyHolder._cache_properties(self, properties_str)` out of `_fetch_all_properties()` in `qubesadmin/base.py`.
  - **Call site limitation:** `#561` calls `domains.prefetch_properties()` **only** in `qubesadmin/tools/qvm_ls.py:662-664` (when non-list columns are requested). Neither `VMCollection.refresh_cache()`, `QubesVM._get_derived_vms()`, nor `qubes-desktop-linux-manager` (`QubesUpdater`) calls `prefetch_properties()`.
  - **Fallback when service is denied or missing:** `prefetch_properties()` guards `if self._initialized or not self.app.cache_enabled: return`, then wraps `self.app.qubesd_call("dom0", "admin.vm.GetAllData")` in:
    ```python
    except (qubesadmin.exc.QubesDaemonAccessError,
            qubesadmin.exc.ProtocolError,
            qubesadmin.exc.PermissionDenied):
        return
    ```
    When denied (`PermissionDenied` from `qubesd`, or `QubesDaemonAccessError` raised by `QubesRemote.qubesd_call` when `qrexec-client-vm` returns non-zero under `91-admin-default-deny.policy`), `prefetch_properties()` returns cleanly with `self._initialized` still `False`, so the next iteration over `domains` transparently falls back to `admin.vm.List` + per-VM `admin.vm.property.GetAll`.

### 2.2 Merge Compatibility Check (`#1052` + `#561` vs Our 6 Perf PRs)

Tested via `git apply --check` on fresh copies of `qubes-core-admin` (`76417673f49b`) and `qubes-core-admin-client` (`eef200fd55e2`):

- **On `main` alone:** Both `#1052` (`1052_ON_MAIN_CLEAN`) and `#561` (`561_ON_MAIN_CLEAN`) apply cleanly.
- **`qubes-core-admin` (`#1046`, `#1047`, `#1049`, `#1050`, `#1051` + `#1052`):**
  - `#1046`, `#1047`, `#1049`, `#1050` have **zero conflict** with `#1052`.
  - **`#1051` + `#1052` has a trivial 2-hunk conflict:**
    1. `qubes/api/admin.py:156` (`vm_list`): `#1051` removes the redundant `sorted(domains)` call (`for vm in domains`), while `#1052` refactors `vm_list` to call `_vm_line(vm)` with `for vm in sorted(domains)` and adds `vm_get_all_data` right below it. Trivial resolution for Arm F: keep `#1052`'s `_vm_line(vm)` and `vm_get_all_data()`, keeping `#1051`'s removal of redundant `sorted()` on `domains` (since `self.app.domains` is already sorted by `sort_key` and `fire_event_for_filter` preserves order).
    2. `qubes/tests/api_admin.py:244`: pure adjacency conflict right after `test_002_vm_list_filter` (expanded by `#1051`, followed by `#1052`'s `test_003_get_all_data` / `test_004_get_all_data_policy`).
- **`qubes-core-admin-client` (`#541` + `#561`):**
  - **`#541` + `#561` has a trivial 1-hunk conflict** in `qubesadmin/app.py:106`: `#561` extracts the loop body of `VMCollection.refresh_cache()` into `VMCollection._update_vms(self, headers)`, while `#541` inserts 4 lines (`# pylint: disable=protected-access` and `elif existing_vm._power_state_cache is None: existing_vm._power_state_cache = power_state`) inside that same loop.
  - Trivial resolution for Arm F: place `#541`'s 4 lines inside `#561`'s `_update_vms()` so **both** `refresh_cache()` and `prefetch_properties()` refill empty `_power_state_cache` fields on existing `QubesVM` objects. **This resolution is functionally essential for `QubesUpdater`**: without `#541` inside `_update_vms()`, `prefetch_properties()` leaves `_power_state_cache = None` on all 306 existing `QubesVM` objects after `connection-established`, causing `303x admin.vm.CurrentState` RPCs in Arm E-wired!

---

## 3. Environment, Versions, KSM=0 Proof & Round-1 Parity

- **Host:** bare-metal OVH Intel Xeon 6527P (48 threads, 125 GiB RAM), `hostname=xenlab`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, **`host_ksm=0`** verified before boot (`prep.log`, `host-env-record.txt`) and after VM removal.
- **Nested Qubes OS R4.4 VM:** fresh unattended install from signed weekly ISO `Qubes-devel.202612182300-x86_64.iso` (`SHA256=9d4e80093097d383c31c5ab99861cdadaa645b473c511940ce529d53ca0911cc`, PGP `VALIDSIG 9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB`), launched with `-machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off -cpu host,+vmx,+invtsc -smp 12 -m 32768`, real Xorg `:0` + Xfce logged in as `user`.
- **Dom0 state:** `dom0_boot_id=b4ecbdc7-6265-431c-84d0-751bb27eade4`, `Qubes release 4.4.1 (Rdevel)`, kernel `6.18.68-1.qubes.34.fc41.x86_64`, Xen `4.22.0` (`nr_cpus=12`, `total_memory=32767 MiB`, `free_memory=20107 MiB` with 15 qubes running), **`dom0_ksm=0`** verified before and after benchmarks, LVM `qubes_dom0/vm-pool` `<116.96g`, `Data%=6.25%`, `Meta%=15.25%`.
- **Exact RPM versions (10/10 identical to Round 1):**
  - `qubes-release-4.4-0.1.9.fc41.noarch`
  - `qubes-desktop-linux-manager-4.4.0-1.47.fc41.noarch`
  - `qubes-core-dom0-4.4.1-1.101.fc41.noarch` (upgraded from `1.99` via `qubes-dom0-current-testing`)
  - `qubes-core-dom0-linux-4.4.1-1.32.fc41.x86_64`
  - `python3-qubesadmin-4.4.3-1.69.fc41.noarch` / `qubes-core-admin-client-4.4.3-1.69.fc41.noarch`
  - `qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64`
  - `gtk3-3.24.43-2.fc41.x86_64`, `python3-gobject-3.48.2-3.fc41.x86_64`, `python3-gbulb-0.6.6-3.4.fc41.noarch`
  - SHA256 parity check confirmed `6/6` target files (`qubes/api/admin.py`, `qubes/ext/admin.py`, `qubes/app.py`, `qubesadmin/app.py`, `qubesadmin/base.py`, `qubesadmin/tools/qvm_ls.py`) matched upstream `main` (`7641767` / `eef200f`) byte-for-byte.
- **Exact 306-qube workload composition (identical to Round 1):**
  - `290` `AppVM`s (`bench-vm-001`..`bench-vm-283` + 7 default AppVMs), `13` `DispVM`s (`bench-disp-001`..`010` named disposables with `auto_cleanup=False`, `sys-firewall`, plus 2 preloaded Paused disposables `disp2777` & `disp9024`), `2` `TemplateVM`s (`fedora-44-xfce`, `bench-tmpl-2`), `1` `AdminVM` (`dom0`).
  - `15` running (`dom0`, `sys-net`, `sys-firewall`, `disp2777`, `disp9024`, `bench-vm-001`..`010` -> exact `12` running derived qubes shown in `SummaryPage`), `291` halted.
  - Setup note: `netvm=None` was set on halted `bench-vm-151`..`bench-vm-283` so `sys-firewall`'s QubesDB `/connected-ips` stays below QubesDB's 3072-byte value limit during `qvm-start bench-vm-001` (`qubesdb.Error: (25, 'Inappropriate ioctl for device')` when >250 VMs share one netvm). This does not affect `derived_vms`, `is_running()`, `auto_cleanup`, or `QubesUpdater`.

---

## 4. Paired Live Benchmark Results (`N=306`, 15 Running, `KSM=0`, Working `EventsDispatcher`)

All runs used `profile_updater_gui_r2.py --fix-events-loop` (matching Round 1's `--fix-events-loop` harness so `EventsDispatcher` connects and delivers `connection-established` -> `_invalidate_cache_all()`, exercising the real post-update `Next` path). Every single trial across all arms listed the exact same **`12` running derived qubes** on `SummaryPage`.

### 4.1 Warm `qubesd` Latency, GTK Freeze & RPC Summary (1 Updated Template: `fedora-44-xfce`, unless noted)

| Arm | Stack & Mode | Trials | Startup Median `[min..max]` (ms) | `next_clicked()` Median `[min..max]` (ms) | GTK Max Freeze Gap (ms) | `<100 ms`? | Total Next RPCs | `GetAllData` (cnt / ms / bytes) | `vm.List` (cnt / ms) | `property.GetAll` (cnt / ms) | `CurrentState` (cnt / ms) | `feature.Get` (cnt / ms) |
|---|---|---:|---:|---:|---:|---|---:|---|---|---|---|---|
| **Arm A** | Stock R4.4 (baseline re-check) | 3 | 1,580.0 `[1,516.7..2,291.2]` | **1,126.6** `[1,090.1..1,152.0]` | 1,134.3 | No | 637 | — | 1 / 79.2 | 305 / 565.3 | 303 / 410.4 | 28 / 13.7 |
| **Arm D** | Our 6 PRs (`#1046-#1051` + `#541`) | 3 | 1,001.7 `[989.6..1,411.8]` | **482.9** `[478.9..510.8]` | 490.3 | No | 334 | — | 1 / 71.2 | 305 / 354.6 | **0 / 0.0** | 28 / 6.4 |
| **Arm E-verbatim** | `#1052` + `#561` ONLY (unmodified `QubesUpdater`) | 3 | 1,605.7 `[1,500.7..2,313.5]` | **1,247.6** `[1,150.6..1,275.5]` | 1,254.8 | No | 637 | **0** *(not called)* | 1 / 84.2 | 305 / 613.9 | 303 / 444.0 | 28 / 15.4 |
| **Arm E-wired** | `#1052` + `#561` ONLY + `--prefetch-next` | 5 | 1,729.8 `[1,653.7..2,886.6]` | **1,197.1** `[1,127.9..1,317.6]` | 1,205.1 | **No (12x)** | **332** | 1 / 595.0 / 645 KB | **0 / 0.0** | **0 / 0.0** | **303 / 532.8** | 28 / 18.1 |
| **Arm E-wired (2 tmpl)** | `#1052` + `#561` ONLY + `--prefetch-next` (2 templates) | 2 | 1,747.9 `[1,592.1..1,903.6]` | **1,215.4** `[1,024.9..1,406.0]` | 1,223.8 | No | 332 | 1 / 677.0 / 645 KB | 0 / 0.0 | 0 / 0.0 | 303 / 467.4 | 28 / 16.0 |
| **Arm F-verbatim** | `#1052` + `#561` + our 6 PRs (unmodified `QubesUpdater`)* | 3 | 1,495.0 `[1,017.8..2,695.7]` | **481.6** `[479.4..1,020.8]`* | 490.1 | No | 334 | **0** *(not called)* | 1 / 72.7 | 305 / 359.0 | 0 / 0.0 | 28 / 6.9 |
| **Arm F-wired** | **`#1052` + `#561` + our 6 PRs + `--prefetch-next`** | **5** | **1,081.7** `[1,072.5..1,655.4]` | **395.6** `[361.2..410.4]` | **395.8** | **No (4.0x)** | **29** | **1 / 341.5 / 646 KB** | **0 / 0.0** | **0 / 0.0** | **0 / 0.0** | **28 / 8.2** |
| **Arm F-wired (2 tmpl)** | `#1052` + `#561` + our 6 PRs + `--prefetch-next` (2 templates) | 2 | 1,234.0 `[1,213.3..1,254.6]` | **404.6** `[401.8..407.3]` | 413.2 | No (4.0x) | 29 | 1 / 344.1 / 646 KB | 0 / 0.0 | 0 / 0.0 | 0 / 0.0 | 28 / 10.1 |
| **Arm G-E** | `#1052` + `#561` ONLY + `--prefetch-next` + `PermissionDenied` | 3 | 1,990.4 `[1,540.6..3,136.1]` | **1,540.8** `[1,308.9..1,700.0]` | 1,549.2 | No | 638 | 1 err (`PermissionDenied`) | 1 / 91.5 | 305 / 788.5 | 303 / 509.7 | 28 / 15.3 |
| **Arm G-F** | `#1052` + `#561` + our 6 PRs + `--prefetch-next` + `PermissionDenied` | 3 | 1,100.5 `[1,086.7..1,596.5]` | **524.9** `[519.0..534.3]` | 533.7 | No (5.2x) | 335 | 1 err (`PermissionDenied`) | 1 / 73.2 | 305 / 393.3 | 0 / 0.0 | 28 / 7.0 |
| **Arm G-F-QrexecDeny** | `#1052` + `#561` + our 6 PRs + `--prefetch-next` + `QubesDaemonAccessError` | 3 | 1,060.1 `[1,045.7..1,109.5]` | **505.8** `[499.1..508.4]` | 514.4 | No (5.1x) | 335 | 1 err (`QubesDaemonAccessError`) | 1 / 64.5 | 305 / 369.4 | 0 / 0.0 | 28 / 7.2 |

*\*Note on Arm F-verbatim:* `t1` (`1,020.8 ms`) ran immediately after `systemctl restart qubesd` (cold); warm `t2` and `t3` were **`481.6 ms`** and **`479.4 ms`**, matching Arm D (`482.9 ms`).
*Note on `--prefetch-startup` logs (`prof_arm{E,F}_wired_both_t*.json`):* In `profile_updater_gui_r2.py`, `updater_mod.parse_args()` ran before `--prefetch-startup` and already initialized `qapp.domains`, so `prefetch_properties()` returned as a no-op during startup (`931` startup RPCs unchanged); those trials confirm the `Next`-click results (`Arm E`: `1,428.2 ms` med, `Arm F`: `467.9 ms` med).

### 4.2 Cold `qubesd` Restart Results (First Run Immediately After `systemctl restart qubesd`, `N=306`)

| Arm | Stack & Mode | Startup (ms) | `next_clicked()` (ms) | GTK Max Freeze Gap (ms) | Next RPCs | Per-Service Breakdown (`count / ms`) |
|---|---|---:|---:|---:|---:|---|
| **Arm A (cold)** | Stock R4.4 | 3,766.1 | **1,993.7** | 2,002.0 | 637 | `GetAll` 305/1188.5, `CurrentState` 303/604.5, `List` 1/102.5, `feature.Get` 28/30.9 |
| **Arm D (cold)** | Our 6 PRs (`#1046-#1051` + `#541`) | 2,208.0 | **816.0** | 825.1 | 334 | `GetAll` 305/680.6, `List` 1/66.3, `feature.Get` 28/16.7 |
| **Arm E-verbatim (cold)** | `#1052` + `#561` ONLY (unmodified) | 3,948.4 | **2,058.0** | 2,066.4 | 637 | `GetAll` 305/1279.4, `CurrentState` 303/586.5, `List` 1/93.9, `feature.Get` 28/31.8 |
| **Arm E-wired (cold)** | `#1052` + `#561` ONLY + `--prefetch-next` | 3,990.2 | **1,324.2** | 1,332.3 | 332 | `CurrentState` 303/676.6, `GetAllData` 1/560.1, `feature.Get` 28/37.0 |
| **Arm F-wired (cold)** | `#1052` + `#561` + our 6 PRs + `--prefetch-next` | 2,489.6 | **756.6** | 765.6 | 29 | `GetAllData` 1/377.6, `feature.Get` 28/332.3 |
| **Arm G-E (cold)** | `#1052` + `#561` ONLY + `PermissionDenied` | 4,503.7 | **2,495.2** | 2,503.4 | 638 | `GetAllData` 1 err, `GetAll` 305/1470.0, `CurrentState` 303/801.9, `List` 1/120.9, `feature.Get` 28/38.9 |
| **Arm G-F (cold)** | `#1052` + `#561` + our 6 PRs + `PermissionDenied` | 2,494.0 | **951.1** | 959.4 | 335 | `GetAllData` 1 err, `GetAll` 305/762.2, `List` 1/118.3, `feature.Get` 28/15.9 |

### 4.3 `next_clicked()` Client Subphase Breakdown (Warm Medians, `N=306`)

| Arm | `prefetch_properties` (ms) | `derived_vms` (ms) | `is_running` (ms) | `restart_row_init` (ms) | `select_rows` (ms) | `summary_show` (ms) | Total `next_clicked()` (ms) |
|---|---:|---:|---:|---:|---:|---:|---:|
| **Arm A (Stock)** | — | 689.0 | 413.4 | 1.6 | 12.1 | 1.6 | 1,126.6 |
| **Arm D (Our 6 PRs)** | — | 472.8 | 0.1 | 0.9 | 5.7 | 1.6 | 482.9 |
| **Arm E-wired** | **640.8** *(595.0 RPC + ~45.8 parse)* | 0.3 | **537.5** | 1.9 | 16.6 | 1.7 | 1,197.1 |
| **Arm F-wired** | **383.4** *(341.5 RPC + ~41.9 parse)* | 0.3 | **0.1** | 1.0 | 7.2 | 1.7 | **395.6** |
| **Arm G-F (`PermissionDenied`)** | 0.0 *(caught)* | 513.2 | 0.1 | 1.2 | 6.2 | 1.9 | 524.9 |
| **Arm G-F (`QubesDaemonAccessError`)** | 0.0 *(caught)* | 487.8 | 0.1 | 1.0 | 6.5 | 1.8 | 505.8 |

---

## 5. In-Process `qubesd` Server Profile (`Arm E-wired` vs `Arm F-wired`) & Why `GetAllData` Still Exceeds `100 ms`

Measured via `profile_qubesd_server.py` (wrapping `decode_vm`, `QubesAdminAPI.__init__`, and `QubesAdminAPI.execute` in `qubesd`):

| `qubesd` Metric (`N=306`) | Arm E-wired (`#1052` + `#561` ONLY) | Arm F-wired (`#1052` + `#561` + our 6 PRs) | Speedup / Mechanism |
|---|---:|---:|---|
| `admin.vm.GetAllData` `exec_wall_med` (`n=2`) | `578.65 ms` `[533.58..623.72]` | **`326.39 ms`** `[308.67..344.11]` | **1.77x faster** (`-252.3 ms`): `#1046` + `#1051` eliminate O(N log N) sorting in internal `app.domains[...]` lookups during property serialization |
| `admin.vm.GetAllData` `exec_cpu_med` (`n=2`) | `345.21 ms` | **`182.14 ms`** | **1.90x less CPU** |
| `decode_vm()` median (`n=17606` vs `16394`) | `0.1473 ms` (sum `2,966.1 ms`) | **`0.0113 ms`** (sum `350.7 ms`) | **13.0x faster** (`#1046`) |
| `admin.vm.List` `exec_wall_med` (`n=8`) | `117.73 ms` | **`68.35 ms`** | **1.72x faster** (`#1051` + `#1046`) |
| `admin.vm.property.GetAll` `init_med` / `exec_wall_med` (`n=1239`) | `0.319 ms` / `1.53 ms` | **`0.062 ms`** / **`1.03 ms`** | `init` **5.1x** faster; `exec` **1.49x** faster |
| `admin.deviceclass.List` `exec_wall` (`n=1`) | `6.54 ms` | **`0.15 ms`** | **43.6x faster** (`#1050`) |

**Key takeaway on dom0 vs non-dom0 interface qubes (GuiVM):**
- In **dom0** (over local Unix socket `/var/run/qubesd.sock`), once `#1046` fixes `decode_vm`, per-RPC socket/dispatch overhead across 305 calls is only `~80–90 ms`. Collapsing `1x List + 305x GetAll` into `1x GetAllData` therefore saves **`~87 ms`** (`482.9 -> 395.6 ms` warm), because `qubesd` still spends **`326 ms`** serializing ~17,000 properties across all 306 qubes (291 of them halted) and the client spends **`~42 ms`** unescaping/parsing the 645.5 KB payload.
- In a **non-dom0 interface qube (GuiVM)** over qrexec (`QubesRemote`), each per-VM RPC spawns `qrexec-client-vm` + vchan setup, so `admin.vm.GetAllData` would avoid 305 qrexec round trips **only where policy allows `admin.vm.GetAllData`**; where policy denies it (the default in `#1052`'s `91-admin-default-deny.policy`), `#561` falls back to `admin.vm.List` + per-VM `GetAll` (even slower than dom0's `483–525 ms`). Either way, the delay stays well above `100 ms` at `N=306`.

---

## 6. Normal-Use Sanity Check (`qvm-ls`) & Real Policy Evaluation (`#1052`)

### 6.1 `qvm-ls` Parity & Latency (`N=306`, 3 Warm Trials per Arm)

| Stack & Mode | `qvm-ls` Wall Median `[min..max]` (ms) | Total RPCs | RPC Breakdown | Output Lines | Output SHA256 Matches Stock? |
|---|---:|---:|---|---:|---|
| **Arm A (Stock)** | 722.4 `[715.0..756.2]` | 307 | `1x List` (71.0 ms) + `306x GetAll` (594.7 ms) | 307 | Baseline (`03e46976...4ae8`) |
| **Arm E (`#1052`+`#561`, allowed)** | **617.9** `[579.2..628.6]` | **1** | `1x GetAllData` (544.3 ms, 645.5 KB) | 307 | **Exact match (`diff` empty)** |
| **Arm E (`#1052`+`#561`, `PermissionDenied`)** | 759.7 `[737.0..762.7]` | 308 | `1x GetAllData` (err) + `1x List` + `306x GetAll` | 307 | **Exact match (`diff` empty)** |
| **Arm F (`#1052`+`#561`+6 PRs, allowed)** | **452.3** `[383.4..478.5]` | **1** | `1x GetAllData` (304.4 ms, 645.5 KB) | 307 | **Exact match (`diff` empty)** |
| **Arm F (`#1052`+`#561`+6 PRs, `PermissionDenied`)** | 523.2 `[518.8..543.9]` | 308 | `1x GetAllData` (err) + `1x List` + `306x GetAll` | 307 | **Exact match (`diff` empty)** |

### 6.2 Real R4.4 `qrexec.policy.parser.FilePolicy` Check

With `#1052`'s `91-admin-default-deny.policy` and `90-admin-default.policy` entry installed in dom0, evaluating `Request(service="admin.vm.GetAllData", argument="+", source="bench-vm-001", target="dom0")` via R4.4's `qrexec.policy.parser.FilePolicy` raised:
```text
qrexec.exc.AccessDenied: denied by policy /etc/qubes/policy.d/91-admin-default-deny.policy:8
```
confirming that non-dom0 qubes are denied `admin.vm.GetAllData` by default with `notify=no` (`logs/real_policy_eval.log`).

---

## 7. Cleanup & Raw Artifacts Index (`R/BENCH-9849-BEN-R2-20261222/`)

- **Cleanup verified:** Stock site-packages and policies restored in dom0 before shutdown; QEMU VM `qubes-BENCH-9849-R2` (PID `2406985`) stopped via QMP `quit`; `/srv/e2e/BENCH-9849-R2` removed completely; `pgrep -a qemu` returned `NO_QEMU_RUNNING`; host `/sys/kernel/mm/ksm/run == 0`.
- **Logs (`logs/`):**
  - `logs/host-env-record.txt`, `logs/prep.log`, `logs/install.info`, `logs/pool306.log`, `logs/start_rest.log`, `logs/r2_bench_host.log`, `logs/real_policy_eval.log`, `logs/r2_results.tar.gz.sha256` (`3b19c682b129837a41044e26de6e9059e7b54725e470cba8b0fcc41fe2d80683`)
  - `logs/raw/dom0-env-record.txt`, `logs/raw/r2_bench.log`
  - `logs/raw/bench9849r2/results/prof_*.json` (all 47 individual trial JSON profiles across Arms A, D, E-verbatim, E-wired, F-verbatim, F-wired, G-E, G-F, G-F-QrexecDeny)
  - `logs/raw/bench9849r2/results/qubesd_{armE_wired,armF_wired}.jsonl` (in-process `qubesd` server traces)
  - `logs/raw/bench9849r2/results/qvmls_*.{json,txt}` (`qvm-ls` parity and timing logs)
- **Scripts (`scripts/`):**
  - `scripts/profile_updater_gui_r2.py`, `scripts/run_r2_benchmarks.sh`, `scripts/test_qvm_ls_and_policy.py`, `scripts/create_qubes_pool.py`, `scripts/profile_qubesd_server.py`, `scripts/91-admin-default-deny.policy.pr1052`, `scripts/pr1052.patch`, `scripts/pr561.patch`
