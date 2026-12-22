# Lane Summary: `BENCH-9849-BEN-20261222`

Live reproduction, source-level root-cause analysis, `qubesd` RPC profiling, open perf PR benchmarking, and live X11 double-click verification for `QubesOS/qubes-issues#9849` on Qubes OS R4.4 with 306 qubes, answering `@ben-grande`'s maintainer request (`#issuecomment-7930035093`, 21 Dec 2026). No upstream fix code or public prose was written; nothing was pushed, posted, or commented on GitHub or Matrix.

## Steps Performed

1. **Source Audit (`qubes-desktop-linux-manager` `e6af4d5`, `qubes-core-admin-client` `eef200f`, `qubes-core-admin` `7641767`, `qubes-core-admin-linux` `vmupdate`):**
   - Traced `QubesUpdater.next_clicked()` (`qui/updater/updater.py:281-323`) -> `SummaryPage.populate_restart_list()` (`qui/updater/summary_page.py:194-228`) -> `QubesVM.derived_vms` / `_get_derived_vms()` (`qubesadmin/vm/__init__.py:450-482`) -> `QubesVM.is_running()` (`qubesadmin/vm/__init__.py:285-293`) -> `SummaryPage.show()`.
   - Confirmed `button_next` is never disabled, no spinner/loading dialog is shown, and the work runs synchronously on the GTK main loop.
   - Inspected `@askoa`'s comment (`#issuecomment-2813676914`) in `qui/updater/progress_page.py` and noted CLI `qubes-vm-update` shares `template.derived_vms` (`vmupdate/vmupdate.py:515`).
2. **Fresh KSM-Free Qubes OS 4.4.1 (Rdevel) Nested Lab on `aws` (`KSM=0` host & dom0, `mem-merge=off`):**
   - Downloaded and PGP/SHA256-verified `Qubes-devel.202612182300-x86_64.iso` (`VALIDSIG 9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB`), installed and completed initial setup with `fedora-44-xfce`, updated `qubes-core-dom0` to `4.4.1-1.101` via `qubes-dom0-current-testing` (matching `origin/main` 13/13 files byte-for-byte), and logged into real Xorg `:0` + Xfce.
   - Scaled from `N=12` -> `50` -> `150` -> `306` real qubes (290 AppVMs, 13 DispVMs including 10 named DispVMs, 2 TemplateVMs, 1 AdminVM; 15 running, 291 halted).
3. **Live R4.4 Bug Discovery (`EventsDispatcher` Dead Under `gbulb`):**
   - Discovered and proved live on shipped `qubes-desktop-linux-manager-4.4.0-1.47` (`python3-gobject-3.48.2`, `python3-gbulb-0.6.6`) that `QubesUpdater.__init__()` schedules `dispatcher.listen_for_events()` before `app.run()`, causing `Task-1` to crash immediately with `RuntimeError: no running event loop` inside `qubesadmin/events/__init__.py:165`.
   - Proved live that starting `bench-vm-006` while `QubesUpdater` is open leaves `vm.is_running() == False` (stale startup cache forever), and that this dead event listener is the only reason shipped R4.4 appears fast on `Next` (`22.6 ms`) by never delivering `connection-established` -> `_invalidate_cache_all()`.
4. **Live Scaling & Open Perf PR Benchmarks (`N=12..306`, `KSM=0`):**
   - With working `EventsDispatcher` (`--fix-events-loop`, matching commit `5bcf944`'s intent / PyGObject >= 3.50 `gi.events`), `connection-established` wipes startup caches and `next_clicked()` freezes GTK at `N=306` for **`1275 ms` (post-arms warm median) / `1841 ms` (pre-arms warm median) / `2440 ms` (cold `qubesd`)** across **637 RPCs** (`305x GetAll` + `303x CurrentState` + `1x List` + `28x feature.Get`).
   - Measured Arms A -> B -> C -> D at `N=306` warm:
     - **Arm B (`+client#541`):** `810.8 ms` (`334` RPCs; `is_running` drops `461.9 -> 0.1 ms`, 303 `CurrentState` -> 0).
     - **Arm C (`+core-admin #1046-#1051`):** `838.0 ms` (`startup` drops `1722-2410 -> 1126 ms`; in-process `qubesd` profiling proves `decode_vm` drops 15.1x from `0.1508 -> 0.0100 ms`).
     - **Arm D (all 6 open perf PRs):** **`507.2 ms`** warm (`475-596 ms`, `1059 ms` cold, `334` RPCs) — a 60-72% freeze reduction, yet ~`500 ms` warm / `1.06 s` cold still remains from `305x admin.vm.property.GetAll` on halted VMs + synchronous UI execution.
   - Confirmed read-only running-only walk (`admin.vm.List` + `.template` walk on the 14 running candidates) completes in `84.4 ms` even on unpatched `qubesd`, and decomposed startup (`2022 ms` total: `1456 ms` in eager `Settings.__init__`, `415 ms` in `qubes-vm-update --dry-run`).
5. **Live X11 Double-Click Reproduction & Visually Verified Full-Screen Screenshots:**
   - Captured and visually inspected 7 full-screen `1280x800` screenshots on dom0 `:0` (`raw/shots/01-*.png`..`07-*.png`), confirming no spinner/loading dialog and `next_button.get_sensitive() == True` mid-freeze.
   - Reproduced accidental `_restart_phase()` launch live via all three double-activation inputs during the `~1.3 s` freeze: **mouse double-click at `(1094, 750)`** (`+0.81 ms` after Call #1 returns, hitting `button_next` before GTK3's deferred relayout moves `Back` into `(1094, 750)`), **click + `Return`** (`+2.66 ms`), and **click + `Space`** (`+1.88 ms`).
6. **Raw Preservation & Complete Cleanup:**
   - Extracted full dom0 raw archive to `R/BENCH-9849-BEN-20261222/raw/` (`SHA256` verified `306c2a87...`), powered off QEMU PID `22700`, deleted `/srv/e2e/BENCH-9849`, and verified `NO_BENCH9849_PROCS` and host `KSM=0`.

## Deliverables in `R/BENCH-9849-BEN-20261222/` on `aws`

- `FACTS-9849-BEN.md` — full technical fact sheet
- `raw/` — all per-trial client JSON profiles, `qubesd` server JSONL traces, 7 full-screen `1280x800` PNG screenshots, profiling scripts, environment records, and host logs
- `SUMMARY.md` — this summary
- `STATUS` — `done: #9849 reproduced and profiled on R4.4 with 300+ qubes (FACTS-9849-BEN.md ready)`

## Models Used (from Session Transcript)

- **Source analysis, nested R4.4 VM setup, live benchmarking, `qubesd` profiling, live X11 double-click & screenshot verification, cleanup, and internal records:** `ai-gateway/gemini/gemini-4-neon` (111 assistant turns), with brief automatic fallback to `ai-gateway/gemini/gemini-4-carbon` (7 assistant turns).
- **Submitted code / public prose:** None.
