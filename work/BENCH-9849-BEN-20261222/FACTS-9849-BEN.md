# Technical Facts: `QubesOS/qubes-issues#9849` on Qubes OS R4.4 with 300+ Qubes

Live reproduction, source-level root-cause analysis, `qubesd` RPC profiling, open perf PR impact benchmarks, and live X11 double-click verification for `QubesOS/qubes-issues#9849` ("GUI updater is unresponsive when evaluating which qubes need to be restarted"), answering `@ben-grande`'s request (`#issuecomment-7930035093`, 21 Dec 2026 23:19 UTC).

This is an internal technical fact sheet for a writer lane. No upstream fix code or public prose was written or posted.

---

## 0. Executive Summary (Key Findings on R4.4 at N=306 Qubes, KSM=0)

1. **Surprise live R4.4 bug found (`EventsDispatcher` dead on every launch under `gbulb`):**
   - In shipped `qubes-desktop-linux-manager-4.4.0-1.47.fc41` (`qui/updater/updater.py:105-108`, `560-567`), `QubesUpdater.__init__()` sets `qapp.cache_enabled = True` via `EventsDispatcher(qapp)` and schedules `self.loop.create_task(self.dispatcher.listen_for_events())` **before** `app.run()` (`Gtk.Application.run()`).
   - Because Fedora 41 ships `python3-gobject-3.48.2` (no `gi.events`), `updater.py` falls back to `python3-gbulb-0.6.6`. When `app.run()` pumps the GLib `MainContext` before `loop.run_until_complete()` starts, `Task-1` runs while `asyncio._get_running_loop()` is `None`, and `EventsDispatcher.listen_for_events()` (`qubesadmin/events/__init__.py:165`) immediately crashes with `RuntimeError: no running event loop`.
   - Every other `qui` tool (`qui/tray/updates.py:316-322`, `qui/tray/domains.py:1442-1446`, `qui/devices/device_widget.py:880-883`, `qui/clipboard.py:598-599`) schedules `listen_for_events()` **after** `app.run()`.
   - **Consequences verified live on R4.4:**
     - **Stale-cache correctness bug:** `qapp.cache_enabled` stays `True` forever with no event listener running. Starting `bench-vm-006` after `QubesUpdater` opened left `vm.is_running() == False` (`_power_state_cache == "Halted"`), so newly started qubes are silently omitted from the restart list (and newly halted qubes stay listed).
     - **Accidental masking on shipped R4.4:** Only because `listen_events_task` died before receiving `connection-established`, the caches populated during `perform_setup()` (`2.32-2.38 s` startup at `N=306`, 932 RPCs) were never invalidated, making `next_clicked()` appear fast (`21.9-34.5 ms`, 16 `feature.Get` calls) while returning stale state.
2. **Real R4.4 freeze once `EventsDispatcher` actually runs (as intended by commit `5bcf944`, and on PyGObject >= 3.50 `gi.events`):**
   - As soon as `listen_for_events()` runs inside the asyncio loop, `qubesd` delivers `connection-established` right after `perform_setup()`, calling `qapp._invalidate_cache_all()` (`qubesadmin/app.py:889-915`) and wiping `_properties_cache`, `_power_state_cache`, `features`, and `domains._initialized` for all 306 qubes.
   - Clicking **Next** after a TemplateVM update succeeds (`UpdateStatus.Success`) then runs `SummaryPage.populate_restart_list()` synchronously on the GTK main thread, freezing GTK (measured via a 10 ms `GLib.timeout_add` heartbeat) for:
     - **`1.27-1.90 s` warm `qubesd` / `2.22-2.50 s` cold `qubesd`** at `N=306` qubes on a fast bare-metal Xeon 6527P (12 vCPUs to nested VM, `KSM=0`). On slower laptop CPUs or with 500+ qubes, this scales linearly/superlinearly into multi-second stalls.
     - **637 synchronous Admin API RPCs** during `next_clicked()`: `1x admin.vm.List` (`53-84 ms`), **`305x admin.vm.property.GetAll`** (`609-1062 ms` warm, inside `template.vm.derived_vms` scanning all 291 halted VMs too), **`303x admin.vm.CurrentState`** (`445-693 ms` warm / `1363 ms` cold, inside `vm.is_running()`), and `28x admin.vm.feature.Get` (`14-47 ms`).
     - Ironically, for 1 updated template at `N=306`, working `EventsDispatcher` (`1.27-1.90 s`) is **slower** than `cache_enabled=False` (`0.96-1.05 s`) because `cache_enabled=True` promotes each `domain.template` read inside `derived_vms` into a full `admin.vm.property.GetAll` (~55 properties per VM) instead of a single `admin.vm.property.Get+template`.
3. **Impact of existing open performance PRs at `N=306` (`KSM=0`, working `EventsDispatcher`, warm `qubesd`):**
   - **Arm A (Stock R4.4 `core-admin 4.4.1-1.101` + `client 4.4.3-1.69`):** `1275 ms` post-arms median (`1267-1364 ms`) / `1841 ms` pre-arms median (`1709-1895 ms`); `2440 ms` cold; `637` RPCs; startup `1722-2410 ms`.
   - **Arm B (`+ qubes-core-admin-client#541` only):** `811 ms` warm median (`776-846 ms`); `334` RPCs (**-47.6%**). Eliminates all `303` `admin.vm.CurrentState` calls (`is_running()` drops from `450-697 ms` to **`0.07-0.09 ms`**).
   - **Arm C (`+ qubes-core-admin #1046, #1047, #1049, #1050, #1051`, stock client):** `838 ms` warm median (`809-907 ms`); startup drops to **`1126 ms`**. In-process `qubesd` profiling confirms `decode_vm()` drops **15.1x** (median `0.1508 ms -> 0.0100 ms`), cutting per-RPC `QubesAdminAPI.__init__` overhead **5.5x** (`0.324-0.340 ms -> 0.058-0.060 ms`) because `#1046` stops sorting all 306 VMs on every RPC lookup.
   - **Arm D (`+ client#541` + all 5 `core-admin` perf PRs):** **`507 ms` warm median (`475-596 ms`)**, `1059 ms` cold, `334` RPCs, startup **`1139 ms`** — a **60-72% reduction** in `next_clicked()` freeze time vs stock.
   - **Why a `qubes-desktop-linux-manager` fix is still required even with all 6 open perf PRs merged:** Even in Arm D, `next_clicked()` still blocks the GTK main loop for ~`500 ms` warm / `1059 ms` cold because `template.vm.derived_vms` still fires `305x admin.vm.property.GetAll` across all halted VMs on the UI thread, and `button_next` is never disabled nor replaced by a loading indicator. (By contrast, a read-only diagnostic check querying `admin.vm.List` once and walking `.template` only for the 14 running AppVM/DispVM candidates finished in **`84.4 ms`** even on unpatched stock `qubesd`!)
4. **Live verification of the double-click hazard and missing spinner on dom0 `:0`:**
   - Visually verified across 7 full-screen `1280x800` screenshots (`raw/shots/01-*.png`..`07-*.png`): during `next_clicked()`, `button_next.get_sensitive()` remains `True`, only one toplevel window (`['Qubes OS Update']`) exists (no loading dialog or `Gtk.Spinner`), and GTK stops repainting for the full `1.22-1.90 s`.
   - **All three accidental double-activation paths reproduced live with real QMP X11 input at `N=306`:**
     - **Mouse double-click at `button_next` `(1094, 750)`:** Even though `summary_page.show()` calls `cancel_button.show()` (which *eventually* lays out `Back` at `(1094, 750)` on the next frame), GTK3 defers resize/relayout to the frame clock, which has lower priority than queued X11 input events. The queued 2nd click at `(1094, 750)` therefore hits `button_next` **`0.81 ms`** after Call #1 returns (while `button_next` still occupies `(1094, 750)` and `summary_page.is_visible` is already `True`), immediately triggering `_restart_phase()` (`sys-net`, `sys-firewall`) and hiding the window before `summary_page` paints a single frame.
     - **Click `Next` + press `Return` during freeze:** Call #2 fires **`2.66 ms`** after Call #1 returns -> `_restart_phase()` triggered immediately.
     - **Click `Next` + press `Space` during freeze:** Call #2 fires **`1.88 ms`** after Call #1 returns -> `_restart_phase()` triggered immediately.

---

## 1. Environment, Versions, KSM State, and Verification Hygiene

- **Lab host:** bare-metal OVH Intel Xeon 6527P (24 cores / 48 threads, 125 GiB DDR5 ECC RAM), Ubuntu Linux `6.8.0-155-generic`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, host KSM **off** (`/sys/kernel/mm/ksm/run == 0` verified before boot and after cleanup).
- **Nested Qubes OS R4.4 VM:** fresh unattended install from signed weekly ISO `Qubes-devel.202612182300-x86_64.iso` (`size=8562198528`, `SHA256=9d4e80093097d383c31c5ab99861cdadaa645b473c511940ce529d53ca0911cc`, PGP `VALIDSIG 9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB` "Qubes OS Weekly Builds Signing Key").
- **QEMU launch:** `-machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off -cpu host,+vmx,+invtsc -smp 12 -m 32768` with emulated VT-d, `e1000e` user-net, `virtio-tablet-pci`, real Xorg `:0` + Xfce logged in as `user`, QMP + VNC sockets.
- **Dom0 state (upgraded from `qubes-dom0-current-testing` before benchmarks):**
  - `dom0_boot_id=3f3fe640-3373-482e-add5-f7bc4f85417a`
  - `/etc/qubes-release`: `Qubes release 4.4.1 (Rdevel)`
  - Kernel: `6.18.68-1.qubes.34.fc41.x86_64`, Xen: `4.22.0` (`nr_cpus=12`, `total_memory=32767 MiB`, `free_memory=19718 MiB` with 15 qubes running)
  - Dom0 KSM: **off** (`/sys/kernel/mm/ksm/run == 0`)
  - LVM thinpool `qubes_dom0/vm-pool` at 306 qubes: `116.96 GiB`, `Data%=7.66%`, `Meta%=16.30%`
- **Installed RPM versions (matching upstream `origin/main` byte-for-byte):**
  - `qubes-release-4.4-0.1.9.fc41.noarch`
  - `qubes-desktop-linux-manager-4.4.0-1.47.fc41.noarch` (matches `main` `e6af4d5c4268`, changelog head `3b77f21` 16 Dec 2026)
  - `qubes-core-dom0-4.4.1-1.101.fc41.noarch` (upgraded from `1.99` via `qubes-dom0-current-testing`; matches `main` `7641767`, includes `#859` stats TTL cache `1ebd95a6` 21 Dec 2026)
  - `qubes-core-dom0-linux-4.4.1-1.32.fc41.x86_64`
  - `python3-qubesadmin-4.4.3-1.69.fc41.noarch` / `qubes-core-admin-client-4.4.3-1.69.fc41.noarch` (matches `main` `eef200fd55`, includes `#445`, `#544`-`#548` 19 Dec 2026)
  - `qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64`
  - `gtk3-3.24.43-2.fc41.x86_64`, `python3-gobject-3.48.2-3.fc41.x86_64`, `python3-gbulb-0.6.6-3.4.fc41.noarch`
  - SHA256 verification confirmed 13/13 patched target files in dom0 `/usr/lib/python3.13/site-packages/` matched upstream `qubes-core-admin:main` (`7641767`) and `qubes-core-admin-client:main` (`eef200f`) byte-for-byte before PR arm overlays.
- **306-qube workload composition:**
  - `290` `AppVM`s (`sys-net`, `default-dvm`, `default-mgmt-dvm`, `personal`, `work`, `untrusted`, `vault`, plus `bench-vm-001`..`bench-vm-283` based on `fedora-44-xfce`)
  - `13` `DispVM`s (`sys-firewall`, preloaded `disp2692` & `disp4323`, plus `bench-disp-001`..`bench-disp-010` named disposables with `auto_cleanup=False` based on `default-dvm`)
  - `2` `TemplateVM`s (`fedora-44-xfce` + `bench-tmpl-2` for 2-template tests)
  - `1` `AdminVM` (`dom0`)
  - Running at `N=306` (`15` total, `12` derived from `fedora-44-xfce` with `auto_cleanup=False` or `AppVM`): `dom0`, `sys-net`, `sys-firewall`, `disp2692` (Paused, `auto_cleanup=True`, skipped), `disp4323` (Paused, `auto_cleanup=True`, skipped), `bench-vm-001`..`bench-vm-010` (`256 MiB` each). `291` qubes halted.
- **Cleanup verified:** Stock site-packages restored before VM shutdown; QEMU PID `22700` powered off cleanly (`NO_BENCH9849_PROCS`), `/srv/e2e/BENCH-9849` removed completely, host `KSM=0`, `789 GiB` free on `/srv`.

---

## 2. Source-Level Root Cause Analysis (R4.4 `main`)

### 2.1 Post-Update "Next" Click Path (`qui/updater/`)

1. **`qui/updater/updater.py:144-145, 281-323` — `QubesUpdater.next_clicked()`:**
   - One shared `Gtk.Button` (`button_next`, defined in `qui/updater.glade:758-771`) serves all three pages (`_Update` on `list_page`, `_Next` on `progress_page`, and `_Finish` / `_Finish and restart/shutdown N qubes` on `restart_page`), connected to `self.next_clicked`.
   - When `self.progress_page.is_visible` is `True` (`updater.py:287-320`), `next_clicked()` runs **synchronously on the GTK main thread**:
     - Calls `self.summary_page.populate_restart_list(restart=True, vm_updated=self.progress_page.vms_to_update, settings=self.settings)` (`updater.py:289-293`).
     - Calls `self.reboot_required` (`updater.py:312`, `373-378`), which calls `get_boolean_feature(self.qapp.domains["dom0"], "reboot-required")`.
     - Calls `self.summary_page.show(...)` (`updater.py:308-313`), which switches `main_stack` to `restart_page`, shows `cancel_button` relabeled to `_Back`, and calls `self.refresh_buttons()` (which relabels `button_next` to `_Finish and restart/shutdown N qubes`).
   - **Never disables `self.next_button` (`set_sensitive(False)` is never called)** and **never shows an intermediate loading/spinner dialog or offloads work off the GTK main thread** — unlike `SummaryPage.restart_selected_vms()` (`qui/updater/summary_page.py:239-269`), which already awaits a background task with `timeout=0.1` and displays a non-deletable `Gtk.Spinner()` dialog (`"Applying updates to qubes"`), and `qubes_config/global_config/global_config.py:589-615`.

2. **`qui/updater/summary_page.py:194-228` — `SummaryPage.populate_restart_list()`:**
   - Filters `self.updated_tmpls` to rows with `bool(row.status)` (true **only** for `UpdateStatus.Success`, per `qui/updater/utils.py:217`; `UpdateStatus.NoUpdatesFound` is falsy and skips restart evaluation) and `QubeClass[row.vm.klass] == QubeClass.TemplateVM`.
   - **Bottleneck 1 (`summary_page.py:203-205` -> `qubesadmin/vm/__init__.py:450-482`):**
     ```python
     possibly_changed_vms = set()
     for template in self.updated_tmpls:
         possibly_changed_vms.update(template.vm.derived_vms)
     ```
     `QubesVM._get_derived_vms(vm)` iterates over **every domain in `vm.app.domains`** (all 306 qubes, including all 291 halted qubes and qubes based on unrelated templates) and accesses `domain.template`.
     - When `qapp.cache_enabled` is `True` and `domain._properties_cache` is empty (`qubesadmin/base.py:251-252`, `310-346`), reading `.template` calls `domain._fetch_all_properties()` -> **`admin.vm.property.GetAll`**, serializing all ~55-60 properties per VM in `qubesd` (`qubes/api/admin.py:260-289`) and unescaping them byte-by-byte in Python on the client.
     - With `cache_enabled=False`, reading `.template` calls `admin.vm.property.Get+template` per domain **per updated template `T`** (`T * N` RPCs — doubled from `333` to `639` `property.Get` calls when going from 1 to 2 templates at `N=306`).
     - Notice also `qubes-core-admin-linux/vmupdate/vmupdate.py:515` (`get_derived_vm_to_apply`) uses the exact same `template.derived_vms` loop in CLI `qubes-vm-update`.
   - **Bottleneck 2 (`summary_page.py:209-211` -> `qubesadmin/vm/__init__.py:200-237, 285-293`):**
     ```python
     for vm in possibly_changed_vms:
         if vm.is_running() and (vm.klass != "DispVM" or not vm.auto_cleanup):
             self.list_store.append_vm(vm)
     ```
     `vm.is_running()` calls `vm.get_power_state()`.
     - After `EventsDispatcher` receives `connection-established`, `qapp._invalidate_cache_all()` (`qubesadmin/app.py:889-915`) sets `vm._power_state_cache = None` on all existing `QubesVM` objects in `domains._vms` and clears `domains._initialized = False`.
     - When `derived_vms` iterates `vm.app.domains`, `VMCollection.refresh_cache()` (`qubesadmin/app.py:103-134`) calls `admin.vm.List` (which already includes `state=` for every VM), **but in stock `python3-qubesadmin-4.4.3-1.69` does NOT refill `existing_vm._power_state_cache`** when `existing_vm` is already in `self._vms`.
     - Consequently, `vm.is_running()` falls through to **`303x` sequential `admin.vm.CurrentState` RPCs** (one for every derived VM, halted and running alike). This is the exact bug fixed by open PR **`QubesOS/qubes-core-admin-client#541`**.
   - **Bottleneck 3 (`qubesd` server side, `qubes/api/__init__.py:142-164` -> `qubes/app.py:833-853`):**
     - On every single `admin.vm.*` RPC, `AbstractQubesAPI.__init__()` calls `decode_vm(src, app.domains)` and `decode_vm(dest, app.domains)`, which executes `app.domains[name]`.
     - In stock `qubes-core-dom0-4.4.1-1.101`, `VMCollection.__getitem__(str)` iterates `for vm in self:`, which invokes `VMCollection.vms` -> `sorted(self._dict.values())` — **sorting all 306 VMs on every lookup (twice per RPC)**, producing `O(N^2 log N)` total work across `N` RPCs. This is fixed by open PRs **`QubesOS/qubes-core-admin#1046`** and **`#1051`**.
   - **Small per-running-VM work (`summary_page.py:211-238`, `360-420`):**
     - For each running derived VM (`R=12` in our test), `RestartRowWrapper.__init__` calls `load_icon(vm.icon)` and inserts into `Gtk.ListStore`, and `select_rows()` / `refresh_buttons()` read `servicevm` and `restart-after-update` features (`admin.vm.feature.Get`, cached after 1st read when `cache_enabled=True`). At `R=12`, this takes only `~15-30 ms` total (`~1.5-2.5 ms` per running VM) — negligible compared to the `N`-scaled `derived_vms` and `is_running()` loops.

### 2.2 Live R4.4-Specific Bug: `QubesUpdater.listen_events_task` Silently Dies on Launch

- **`qui/updater/updater.py:105-108`:**
  ```python
  self.dispatcher = qubesadmin.events.EventsDispatcher(qapp)
  self.listen_events_task = self.loop.create_task(
      self.dispatcher.listen_for_events()
  )
  ```
- **`qui/updater/updater.py:559-567`:**
  ```python
  loop = asyncio.get_event_loop()
  app = QubesUpdater(qapp, cliargs, loop)
  app.run()
  ...
  if not app.exit_future.done():
      loop.run_until_complete(app.exit_future)
  ```
- On Fedora 41 (`python3-gobject-3.48.2`, `python3-gbulb-0.6.6`), `from gi.events import GLibEventLoopPolicy` raises `ModuleNotFoundError`, so `updater.py:34-37` installs `gbulb`.
- `loop.create_task(...)` schedules `Task-1` via `GLib.idle_add` before `loop.run_until_complete()` runs. `app.run()` (`Gio.Application.run()`) pumps the GLib `MainContext` directly in C without setting Python's running asyncio loop (`asyncio._get_running_loop() is None`).
- When GLib dispatches `Task-1` during `app.run()`, `EventsDispatcher.listen_for_events()` (`qubesadmin/events/__init__.py:165`) calls `asyncio.create_task(self._listen_for_events(vm))` -> **`RuntimeError: no running event loop`**.
- `self.listen_events_task` finishes immediately with that unretrieved exception. Because `EventsDispatcher.__init__` already set `qapp.cache_enabled = True`, `QubesUpdater` runs for its entire lifetime with a **frozen startup cache and zero event updates**.
- **Live proof on R4.4 (`dom0`):**
  ```text
  listen_events_task: <Task finished name='Task-1' coro=<EventsDispatcher.listen_for_events() done, defined at /usr/lib/python3.13/site-packages/qubesadmin/events/__init__.py:149> exception=RuntimeError('no running event loop')>
  BEFORE start: qapp thinks bench-vm-006.is_running() = False cache = Halted
  AFTER qvm-start: REAL state = Running | QubesUpdater thinks is_running() = False cache = Halted
  ```
- **Why this matters for `#9849`:**
  - On shipped R4.4 today (Fedora 41 + `gbulb`), the dead event listener *accidentally* hides the `next_clicked()` freeze (by never running `connection-established` -> `_invalidate_cache_all()`) at the cost of stale restart lists and a `2.3-2.6 s` startup pause (`Settings.__init__` + `IntroPage.populate_vm_list`).
  - As soon as `listen_for_events()` is scheduled properly (after `app.run()`, as in `qui-updates`, `qui-domains`, `qui-devices`, and `qui-clipboard`), or on PyGObject >= 3.50 (`gi.events`), `connection-established` fires right after `perform_setup()`, wiping all startup caches and **immediately re-exposing the full `1.3-2.5 s` GTK freeze on "Next"**!
  - Note also that even if `listen_for_events()` is started *before* `perform_setup()` (or waits for `connection-established` before `perform_setup()` populates caches) to avoid the double-fetch on normal startup, any `qubesd` reconnect (`connection-established`) or a fresh `derived_vms` scan without warm caches still triggers the full freeze unless `populate_restart_list()` avoids scanning halted VMs and runs asynchronously with a loading indicator.

### 2.3 Startup Cost at `N=306` (Related Multi-Qube Delay in `qubes-update-gui`)

Measured via `verify_startup_breakdown.py` on stock R4.4 (`N=306`, `KSM=0`):
- **Total `perform_setup()` startup:** **`2021.9 ms`** (range across all stock `N=306` trials: `1680-2609 ms` warm, `4462-5489 ms` cold `qubesd`; `932` Admin API RPCs).
  - `Settings.__init__()` (`qui/updater/updater_settings.py:139-152`): **`1455.9 ms` (72.0% of startup)** — eagerly iterates all 306 qubes, reads `vm.auto_cleanup` (triggering `GetAll`), reads `restart-after-update` feature for every AppVM/named DispVM (`~300` `feature.Get` calls), and constructs `VMFlowboxHandler` (`self.exceptions`) even if the user never opens Updater Settings.
  - `IntroPage.populate_vm_list()` (`qui/updater/intro_page.py:100-115`): **`445.0 ms` (22.0% of startup)**, dominated by `415.4 ms` spawning `qubes-vm-update --quiet --dry-run --update-if-stale 7` synchronously via `subprocess.check_output()` (standalone 3-trial timing: `384.8 / 449.4 / 503.6 ms`).

### 2.4 Note on `@askoa`'s Comment (`#issuecomment-2813676914`)

`@askoa` reported seeing the progress bar reach 100% and `Next` become enabled while an individual qube still looked incomplete (April 2025). On current `main` (`qui/updater/progress_page.py:163-267`):
- `next_button.set_sensitive(True)` is only scheduled at line 176 **after** `await self.update_selected(...)` returns (i.e., after `qubes-vm-update` has exited and both stdout/stderr pipes hit EOF).
- However, `update_selected()` unconditionally calls `GLib.idle_add(self.set_total_progress, 100)` on line 206 as soon as `do_update_selected()` returns even if a row never emitted a `<name> done <status>` line (or failed to parse progress before commit `c0e223a`, which fixed infinite progress values), and `handle_err_line()` (lines 253-258) computes `total_progress` before `GLib.idle_add(rows[name].set_update_progress, progress)` runs. That is a separate progress-reporting edge case from `#9849`'s Next-click freeze and double-click hazard.

---

## 3. Live Scaling Measurements on Qubes OS R4.4 (`KSM=0`)

All measurements ran on live Qubes OS 4.4.1 (Rdevel), real Xorg `:0` display, host `KSM=0`, QEMU `mem-merge=off`, dom0 `KSM=0`. Values show median `[min, max]` across trials.

### 3.1 Scaling from `N=12` to `N=306` Qubes (Stock R4.4 `core-admin 4.4.1-1.101` + `client 4.4.3-1.69`)

| Mode / Scenario | Total Qubes `N` (Running) | Templates Updated | Trials | Startup `perform_setup()` (ms) | `next_clicked()` Wall (ms) | GTK Max Heartbeat Gap / Freeze (ms) | `next_clicked` RPCs | `GetAll` (count / ms) | `CurrentState` (count / ms) | `property.Get` (count / ms) | `vm.List` (ms) | `feature.Get` (count / ms) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Shipped stock (dead listener, stale cache) | 12 (5) | 1 | 3 | 321.0 [305.7, 412.7] | 14.1 [13.9, 15.7] | 21.3 [21.2, 22.1] | 6 | 0 / 0.0 | 0 / 0.0 | 0 / 0.0 | 0.0 | 6 / 8.2 |
| Shipped stock (dead listener, stale cache) | 50 (10) | 1 | 3 | 465.6 [461.9, 469.6] | 20.6 [12.8, 20.8] | 27.4 [20.6, 27.8] | 11 | 0 / 0.0 | 0 / 0.0 | 0 / 0.0 | 0.0 | 11 / 13.6 |
| Shipped stock (dead listener, stale cache) | 150 (15) | 1 | 3 | 990.4 [975.2, 1009.3] | 16.1 [15.4, 25.4] | 24.7 [24.3, 34.3] | 16 | 0 / 0.0 | 0 / 0.0 | 0 / 0.0 | 0.0 | 16 / 12.0 |
| Shipped stock (dead listener, stale cache) | 306 (15) | 1 | 3 | 2344.0 [2319.5, 2380.2] | 22.6 [21.9, 34.5] | 30.6 [25.5, 34.8] | 16 | 0 / 0.0 | 0 / 0.0 | 0 / 0.0 | 0.0 | 16 / 18.5 |
| Working `EventsDispatcher` (`--fix-events-loop`) | 50 (10) | 1 | 1 | 440.5 | 194.5 | 203.3 | 116 | 49 / 90.1 | 48 / 61.8 | 0 / 0.0 | 21.6 | 18 / 7.3 |
| Working `EventsDispatcher` (`--fix-events-loop`) | 150 (15) | 1 | 3 | 1013.8 [955.9, 1027.1] | 672.0 [640.5, 690.6] | 681.1 [648.9, 699.8] | 326 | 149 / 359.2 | 148 / 223.2 | 0 / 0.0 | 33.9 | 28 / 17.4 |
| Working `EventsDispatcher` (pre-arms warm) | 306 (15) | 1 | 3 | 2409.5 [2382.8, 2533.6] | **1840.9 [1709.4, 1895.2]** | **1849.9 [1718.4, 1901.2]** | **637** | **305 / 1027.4** | **303 / 630.8** | 0 / 0.0 | 66.7 | 28 / 26.1 |
| Working `EventsDispatcher` (post-arms warm) | 306 (15) | 1 | 3 | 1721.6 [1679.5, 3280.2] | **1274.8 [1266.5, 1363.7]** | **1283.5 [1275.5, 1372.6]** | **637** | **305 / 643.0** | **303 / 457.5** | 0 / 0.0 | 67.7 | 28 / 17.0 |
| Working `EventsDispatcher` (2 templates) | 306 (15) | 2 | 2 | 2508.3 [2407.5, 2609.1] | **1757.3 [1729.4, 1785.3]** | **1766.2 [1737.9, 1794.5]** | **636** | **304 / 986.5** | **303 / 602.8** | 0 / 0.0 | 69.5 | 28 / 25.7 |
| Working `EventsDispatcher` (cold `qubesd`) | 306 (15) | 1 | 3 | 5195.4 [4461.7, 5489.0] | **2439.6 [2217.3, 2501.7]** | **2448.7 [2226.4, 2510.7]** | **637** | **305 / 920.6** | **303 / 1363.1** | 0 / 0.0 | 85.0 | 28 / 37.3 |
| `--disable-cache` (R4.2/R4.3 baseline behavior) | 50 (10) | 1 | 1 | 447.8 | 112.0 | 118.8 | 149 | 0 / 0.0 | 48 / 55.7 | 67 / 37.4 | 0.0 | 34 / 14.0 |
| `--disable-cache` (R4.2/R4.3 baseline behavior) | 150 (15) | 1 | 2 | 926.6 [919.4, 933.9] | 395.8 [390.2, 401.3] | 404.5 [399.0, 410.1] | 374 | 0 / 0.0 | 148 / 236.6 | 177 / 119.5 | 0.0 | 49 / 30.9 |
| `--disable-cache` (1 template) | 306 (15) | 1 | 2 | 2077.5 [2030.2, 2124.8] | **1005.8 [962.7, 1048.9]** | **1014.7 [971.6, 1057.8]** | **685** | 0 / 0.0 | **303 / 578.5** | **333 / 347.3** | 0.0 | 49 / 64.6 |
| `--disable-cache` (2 templates) | 306 (15) | 2 | 2 | 2069.3 [2025.6, 2113.0] | **1346.5 [1323.9, 1369.1]** | **1354.4 [1332.5, 1376.3]** | **991** | 0 / 0.0 | **303 / 598.6** | **639 / 677.9** | 0.0 | 49 / 50.5 |

*Note on pre-arms vs post-arms Arm A warm variance (`1840.9 ms` vs `1274.8 ms`):* Pre-arms `N=306` ran right after creating 156 new VMs while background desktop tray widgets (`qui-domains`, `qui-devices`, `qui-updates`) were still processing creation events; post-arms `N=306` ran in the same clean steady state as Arms B, C, and D (`1274.8 ms` warm median, matching the `1214-1586 ms` measured during the live X11 click tests). Both are reported verbatim.

---

## 4. Impact of Existing Open Performance PRs at `N=306` (`KSM=0`)

Tested stacks applied via exact git diffs from `GITHUB-SNAPSHOT/` onto the byte-identical R4.4 `main` site-packages (restored cleanly afterward):
- **Arm A:** Stock `qubes-core-dom0-4.4.1-1.101` + stock `python3-qubesadmin-4.4.3-1.69`
- **Arm B:** Stock `core-admin` + **`QubesOS/qubes-core-admin-client#541`** (Fill empty power state caches from `admin.vm.List`)
- **Arm C:** Stock `client` + **`QubesOS/qubes-core-admin`** **`#1046`**, **`#1047`**, **`#1049`**, **`#1050`**, **`#1051`**
- **Arm D:** **Arm B + Arm C** (all 6 open perf PRs combined)

### 4.1 GUI `next_clicked()` & Startup Comparison (`N=306`, Working `EventsDispatcher`, Warm `qubesd`)

| Arm | Stack | Templates | Trials | Startup (ms) | `next_clicked()` Wall (ms) | GTK Freeze Max Gap (ms) | `derived_vms` (ms) | `is_running` (ms) | `next_clicked` RPCs | `GetAll` (ms) | `CurrentState` (ms) | `vm.List` (ms) |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| **Arm A (post-arms)** | Stock R4.4 | 1 | 3 | 1721.6 [1679.5, 3280.2] | **1274.8** [1266.5, 1363.7] | **1283.5** [1275.5, 1372.6] | 784.7 | 461.9 | 637 | 643.0 (305) | 457.5 (303) | 67.7 |
| **Arm A (pre-arms)** | Stock R4.4 | 1 | 3 | 2409.5 [2382.8, 2533.6] | **1840.9** [1709.4, 1895.2] | **1849.9** [1718.4, 1901.2] | 1167.3 | 635.6 | 637 | 1027.4 (305) | 630.8 (303) | 66.7 |
| **Arm B** | `+client#541` | 1 | 2 warm (3 all) | 2228.0 [1744.3, 2711.7] | **810.8** [776.1, 845.5] *(t1: 1480.5)* | **819.5** [784.5, 854.5] | 789.7 | **0.1** | **334** | 656.6 (305) | **0.0 (0)** | 78.1 |
| **Arm B** | `+client#541` | 2 | 2 | 1815.9 [1763.2, 1868.5] | **845.0** [839.6, 850.3] | **853.4** [848.0, 858.8] | 815.8 | **0.2** | **333** | 684.8 (304) | **0.0 (0)** | 74.5 |
| **Arm C** | `+core-admin #1046-#1051` | 1 | 3 | **1126.0** [1099.3, 2036.2] | **838.0** [809.4, 907.4] | **846.7** [818.3, 916.0] | 505.9 | 324.4 | 637 | 398.8 (305) | 321.0 (303) | 55.3 |
| **Arm C (`--disable-cache`)** | `+core-admin #1046-#1051` | 1 | 1 | **860.0** | **456.0** | **464.8** | 82.7 | 329.9 | 685 | 0.0 (0) | 326.6 (303) | 0.0 |
| **Arm D** | **`+client#541` + `#1046-#1051`** | 1 | 3 | **1138.8** [1066.0, 1270.4] | **507.2** [474.5, 596.0] | **515.9** [483.3, 598.6] | 494.5 | **0.1** | **334** | **364.5 (305)** | **0.0 (0)** | 66.4 |
| **Arm D** | **`+client#541` + `#1046-#1051`** | 2 | 2 | **1149.8** [1079.3, 1220.3] | **503.4** [464.6, 542.2] | **512.2** [473.4, 551.1] | 492.3 | **0.1** | **333** | **373.8 (304)** | **0.0 (0)** | 68.3 |
| **Arm D (cold `qubesd`)** | `+client#541` + `#1046-#1051` | 1 | 1 | 2661.5 | 1058.5 | 1067.5 | 1032.4 | 0.1 | 334 | 905.6 (305) | 0.0 (0) | 75.0 |

### 4.2 In-Process `qubesd` Server-Side Breakdown (`Arm A` vs `Arm D`, `N=306`)

Measured via `profile_qubesd_server.py` (wrapping `qubes.api.decode_vm`, `QubesAdminAPI.__init__`, and `QubesAdminAPI.execute` during cold + warm updater runs and background tray widget reconnects):

| `qubesd` Metric | Arm A (Stock) | Arm D (`+#541` + `#1046-#1051`) | Speedup / Notes |
|---|---:|---:|---|
| `decode_vm()` median / mean (`n=18834` vs `17622`) | `0.1508 ms` / `0.1669 ms` | **`0.0100 ms` / `0.0212 ms`** | **15.1x faster median** (`#1046` eliminates sorting all 306 VMs on every lookup) |
| `admin.vm.property.GetAll` `init_med` / `exec_med` (`n=1849`) | `0.3243 ms` / `1.3613 ms` | **`0.0601 ms` / `0.9019 ms`** | `init` **5.4x** faster; `exec` **1.5x** faster (CPU mean `1.206 -> 0.773 ms`) |
| `admin.vm.CurrentState` `init_med` / `exec_med` (`n=1517` vs `911`) | `0.3401 ms` / `0.8548 ms` | **`0.0596 ms` / `0.8313 ms`** | `init` **5.7x** faster; `#541` eliminates all 303 calls from `qubes-update-gui` |
| `admin.vm.List` `init_med` / `exec_med` (`n=10`) | `0.3075 ms` / `69.12 ms` | **`0.0472 ms` / `64.43 ms`** | `#1051` trims sort comparisons; remaining ~64 ms is `vm.get_power_state()` / formatting for 306 VMs |
| `admin.vm.feature.Get` `init_med` / `exec_med` (`n=2292`) | `0.3270 ms` / `0.0932 ms` | **`0.0581 ms` / `0.0884 ms`** | `init` **5.6x** faster (exceeded `exec` by 3.5x on stock!) |
| `admin.deviceclass.List` `exec` (`n=1`, tray reconnect) | `6.3113 ms` | **`0.1101 ms`** | **57.3x** faster (`#1050` caches entry points) |

### 4.3 Per-PR Attribution for `#9849`

- **`qubes-core-admin-client#541`:** **Directly helps `#9849` strongly.** Cuts `303` `admin.vm.CurrentState` RPCs -> `0` (`-450` to `-697 ms` warm, `-1363 ms` cold) once `EventsDispatcher` works.
- **`qubes-core-admin#1046` & `#1051`:** **Directly help `#9849` and updater startup strongly.** Cut `decode_vm()` 15.1x (`-0.27 ms` per RPC across 637 `next_clicked` RPCs and 932 startup RPCs, plus `-0.46 ms` median per `GetAll`!).
- **`qubes-core-admin#1047`, `#1049`, `#1050`:** Do not sit directly on `populate_restart_list()`'s hot path (`#1047` speeds up block/PCI listings and `#1050` speeds up `admin.deviceclass.List` when `qui-devices` reconnects after `qubesd` restart, indirectly reducing background `qubesd` contention).
- **Still needed in `qubes-desktop-linux-manager` (not solved by any of the 6 open PRs):**
  1. Fix the `EventsDispatcher.listen_for_events()` startup ordering bug (`qui/updater/updater.py:106-108`, `560-567`) so `qubes-update-gui` does not crash `listen_events_task` with `RuntimeError: no running event loop` under `gbulb` and serve stale power-state caches. (And avoid the startup-then-immediate-wipe double fetch by connecting/invalidating before populating or reusing live state.)
  2. Avoid scanning all `N` halted VMs with `template.vm.derived_vms` (`305x admin.vm.property.GetAll`) in `SummaryPage.populate_restart_list()` (`qui/updater/summary_page.py:203-211`): only **running** qubes (`vm.is_running()`) can need a restart, so checking running AppVMs/DispVMs first (from `admin.vm.List`) and walking their `.template` parent chain upward touches only the running subset (and any intermediate disposable template). A read-only diagnostic check on stock `qubesd` at `N=306` took **`84.4 ms`** total (`73.3 ms` for `admin.vm.List` + `11.0 ms` walking the 14 running candidates -> exact same 12 matched qubes) vs `1275-1841 ms` for `derived_vms` + `is_running()`.
  3. Eliminate the UI freeze and accidental double-click hazard in `QubesUpdater.next_clicked()` (`qui/updater/updater.py:287-320`): disable `button_next` immediately on click (and guard against re-entry), offload the blocking `qubesadmin` queries in `populate_restart_list()` off the GTK main thread (e.g., `loop.run_in_executor(...)` as `5bcf944` already did for restart/shutdown!), and show an intermediate loading/spinner indicator (using the same `timeout=0.1` + `Gtk.Spinner()` dialog pattern already in `SummaryPage.restart_selected_vms()` at `summary_page.py:239-269`, or an inline busy/spinner state on the stack/button) before transitioning to `summary_page` and re-enabling `button_next`.
  4. Optional follow-up (separate from `#9849`): lazy-initialize `Settings.available_vms` / `excluded_vms` / `VMFlowboxHandler` (`updater_settings.py:139-152`) when the user opens Settings rather than on every `qubes-update-gui` launch (`1456 ms` of the `2022 ms` startup at `N=306`).

---

## 5. Live X11 Double-Click Reproduction & Visually Verified Full-Screen Screenshots (`N=306`)

All 7 screenshots (`1280x800`, full dom0 `:0` root window, captured via QMP `screendump` -> PNG) were visually inspected and saved in `raw/shots/`:

| Screenshot / Log | Observed State |
|---|---|
| `raw/shots/01-before-next-n306.png` | `Qubes OS Update` on `progress_page`: `"Update finished"`, `100%` bar, `fedora-44-xfce` green check, `Next` button flush bottom-right at `(1094, 750)` (`alloc=[918, 639, 114, 45]`, `origin=[119, 89]`), `Cancel` hidden. |
| `raw/shots/02-mid-freeze-no-spinner-n306.png` | Captured `+0.25 s` after real X11 left-click at `(1094, 750)` while `next_clicked()` blocked GTK for `1214.4 ms` (`gtk_max_gap_ms=1219.3 ms`). Cursor sits on `Next`, window is completely frozen on `progress_page`, `mid_eval_next_sensitive=[True]`, `mid_eval_toplevels=[['Qubes OS Update']]` (zero loading dialog or spinner). |
| `raw/shots/04-summary-after-singleclick-n306.png` | After a single click (`1585.7 ms` freeze, `gtk_max_gap_ms=1596.2 ms`), `summary_page` renders 12 running derived qubes (`bench-vm-001..010`, `sys-firewall`, `sys-net`), relabels `button_next` to `Finish and restart/shutdown 2 qubes`, and shows `Back` at the former `Next` position `(1094, 750)` where the cursor rests. |
| `raw/shots/05-after-mouse-doubleclick-n306.png` + `prof_mouse_dc.json` | Two real X11 clicks at `(1094, 750)` during the freeze: Call #1 (`progress -> summary`) ran `3358.02 -> 4661.37 ms` (`1303.34 ms` freeze, `gtk_max_gap_ms=1305.38 ms`). Call #2 (`summary -> summary`) fired at **`4662.18 ms`** (**`0.81 ms`** after Call #1 returned, `cancel_calls=[]`) because GTK3 dispatches queued X11 input before the deferred relayout frame moves `button_next` left of `Back`. `_restart_phase()` fired at `4662.30 ms` for `["sys-net", "sys-firewall"]`, hiding the window before `summary_page` painted a single frame (screenshot shows bare desktop). |
| `raw/shots/06-after-click-plus-enter-n306.png` + `prof_key_ret.json` | Click `(1094, 750)` + `Return` during freeze: Call #1 `3365.66 -> 4650.25 ms` (`1284.59 ms` freeze); Call #2 fired at **`4652.91 ms`** (`+2.66 ms`) -> `_restart_phase()` at `4653.07 ms` (`["sys-firewall", "sys-net"]`), window immediately hidden. |
| `raw/shots/07-after-click-plus-space-n306.png` + `prof_key_spc.json` | Click `(1094, 750)` + `Space` during freeze: Call #1 `3336.35 -> 4611.48 ms` (`1275.13 ms` freeze); Call #2 fired at **`4613.36 ms`** (`+1.88 ms`) -> `_restart_phase()` at `4613.54 ms` (`["sys-firewall", "sys-net"]`), window immediately hidden. |

---

## 6. Raw Artifacts Index (`R/BENCH-9849-BEN-20261222/raw/`)

- `raw/host-env-record.txt` — bare-metal host CPU/RAM/boot_id/KSM=0 record
- `raw/dom0/bench9849/dom0-env-record.txt` — R4.4 dom0 versions, kernel, Xen, LVM, KSM=0, 306-VM summary
- `raw/dom0/bench9849/prof_*.json` — per-trial client RPC & GTK heartbeat profiles (`N=12, 50, 150, 306`)
- `raw/dom0/bench9849/arms/prof_*.json` — Arms A, B, C, D client profiles at `N=306`
- `raw/dom0/bench9849/arms/qubesd_{armA_stock_fixev,armD_all_fixev}.jsonl` — full in-process `qubesd` server RPC & `decode_vm` traces
- `raw/shots/01-*.png`..`07-*.png` and `raw/shots/prof_*.json` — visually verified full-screen `1280x800` screenshots and JSON records for single-click, mid-freeze, mouse double-click, click+Return, and click+Space tests
- `raw/host-logs/` — `prep.log`, `install.info`, `n150.log`, `n306.log`, `arms_n306.log`, `arms_cd_n306.log`
- `raw/scripts/` — `create_qubes_pool.py`, `profile_updater_gui.py`, `profile_qubesd_server.py`, `run_pr_arms_n306.sh`

---

## 7. Model Record (from Session Transcript)

- **Source inspection, nested R4.4 VM install/setup, live profiling, `qubesd` server tracing, PR arm benchmarks, live X11 double-click/screenshot reproduction, cleanup, and internal fact-sheet authoring:** `ai-gateway/gemini/gemini-4-neon` (primary, 111 assistant turns), with one brief automatic fallback to `ai-gateway/gemini/gemini-4-carbon` (7 assistant turns during initial `N=12`/`N=50` launch).
- **Upstream fix code / public prose written:** None (analysis & benchmarking lane only; ready for a Claude writer lane to draft the reply to `@ben-grande` and/or any follow-up `qubes-desktop-linux-manager` PR).
