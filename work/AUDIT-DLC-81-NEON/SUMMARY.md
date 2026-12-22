# Summary: AUDIT-DLC-81-NEON

- **Target:** `QubesOS/qubes-desktop-linux-common#81` ("Serve menu templates to GUIVMs from dom0", base `992d022cd39b`, head `496945d1cec977c2660b83a8d3ca480451595a98`, 4 commits) and companion `QubesOS/qubes-core-admin-client#534` (merged, head `02e525b17b89`).
- **Requested by:** `@marmarek` (22 Dec 2026 18:07 UTC, maintainer priority).
- **Result:** `done: 2 security, 6 bugs/regressions, 8 clean-checked (pr81 head 496945d1ce)`.
- **Verdict:** Do not merge PR #81 as-is. Tar wire framing (`templates_archive` / `extract_templates`), shell `-- "$1"` argument handling, and companion PR #534 are clean, but PR #81 introduces 2 security findings (`[sec:mid]`) and 6 functional/concurrency/hardening bugs (`1 [bug:high]`, `2 [bug:mid]`, `3 [bug:low]`).

## Key Findings

1. **F1 `[sec:mid]` (`qubesappmenusext/__init__.py:314-338`, `qubes-core-admin/qubes/ext/admin.py:30-35`):** `on_feature_set_menu_update_pending` + `update_pending()` does not check `target.guivm == vm`, and `menu-update-pending-for` is not in `PROHIBITED_FEATURES`. Under standard GuiVM Salt policy (`template-gui.jinja`: `admin-local-rwx` on self and `@tag:guivm-<guivm>`), a compromised GuiVM can immediately trigger `qubes.UpdateAppMenusFor` in `dom0` or another running GuiVM, mutate a stopped GuiVM's `menu-update-pending-for` feature, crash `on_domain_start` via `'dom0'` (`AttributeError: 'AdminVM' object has no attribute 'guivm'`), or launch unbounded concurrent update tasks that block `on_domain_shutdown`.
2. **F2 `[sec:mid]` (`qubesappmenus/90-default-appmenus.policy:6`, `qubesappmenus/__init__.py:903-942, 981, 994-1009`):** Installing `qubes.GetAppMenuTemplates * @anyvm dom0 allow` by default plus `qube.name != caller` in `templates_allowed()` allows any non-GuiVM AppVM/DispVM (even with no GuiVM configured) to: (a) fetch its own, its `template`, its disposable-template, and reassigned next-template archives (confirmed live on `perf3bm`: non-GuiVM AppVM `default-dvm` received `rc=0`, 552,960 bytes, 121 files for `fedora-44-xfce`); (b) probe arbitrary qube existence via an O(N) uncached `qubesd` timing oracle (live KSM-free `perf3bm`, 30 domains: `qubesd` scan 8.23 ms vs 25.18 ms [3.1x, zero overlap]; full process 195.6 ms vs 213.1 ms [+17.4 ms delta]); and (c) amplify dom0 CPU/`qubesd`/RAM via `templates_archive()` double-buffering (`io.BytesIO()` + `data.getvalue()`).
3. **F3 `[bug:high]`:** `fetch_templates()` in GuiVM wipes `qubes-start.desktop` and all locally synced `SyncAppMenus` templates/icons of StandaloneVMs and AppVMs on the second `qvm-appmenus` run, because `SyncAppMenus` targets `sys-gui` (leaving dom0's store empty) and `create_on_disk` never runs `--init` in dom0.
4. **F4 `[bug:mid]`:** Named `DispVM` in GuiVM whose disposable template is managed by dom0 gets zero base-template menus because `hasattr(dvm, 'template')` swallows `QubesPropertyAccessError` and never traverses to the base TemplateVM.
5. **F5 `[bug:mid]`:** Non-atomic double `os.rename()` swap in `fetch_templates()` without locking allows concurrent GuiVM processes on a shared template to observe missing `apps.templates` (causing `_appmenus_create_onedir` to uninstall appmenus) or fail with `ENOTEMPTY`.
6. **F6 `[bug:low]`:** `prepare_store()` runs stale `migrate_templates()` on `create_on_disk` / `clone_disk_files` (inheriting leftover dom0 home templates on name reuse) and follows symlinks on `path`/`old_dir` as root (dom0 hardening, not a QSB boundary in default Qubes).
7. **F7 `[bug:low]`:** Cross-repo regression: `qubes-desktop-linux-manager` (`qubes-new-qube`) hardcodes `~/.local/share/qubes-appmenus/{template}/apps.tempicons/` and will miss dom0 icons for new templates/apps unless updated.
8. **F8 `[bug:low]`:** Minor robustness/perf/packaging items (`app.local_name == 'dom0'` vs `qubesd_connection_type == 'socket'`, O(N^2) `queue_guivm_updates`, silent exit 0 for empty `qubes` group in `qubes.GetAppMenuTemplates`, `qubes-artwork` not declared in `Requires`).

## Deliverables

All artifacts synced to `aws:/srv/qubes-lab/runs/completion-20261212/AUDIT-DLC-81-NEON/`:
- `FINDINGS.md` — full executive summary, ranked findings with exact `file:line`, security grounds, observed test traces, recommended designs, and 8-item verified-safe checklist
- `scripts/verify_pr81_findings.py` — 14 deterministic verification tests (all passing, 0.085s)
- `logs/pr81_unittests.log` — PR #81 own unit test suite (40/40 passed)
- `logs/pr534_unittests.log` — companion PR #534 unit tests (89/89 passed)
- `logs/verify_pr81_findings.log` — targeted verification suite output (14/14 passed)
- `logs/perf3bm_live_e2e.log`, `logs/perf3bm_live_stock_dom0.log`, `logs/perf3bm_live_policy_and_icons.log` — live read-only checks on KSM-free bare-metal Qubes 4.3.2 (`perf3bm`, `BOOT_ID=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `KSM=0`)
- `logs/packaging_check.log`, `logs/make_install_check.log` — shell syntax, git modes, packaging spec consistency, and `make install DESTDIR=...` verification
- `SUMMARY.md`, `STATUS`

## Constraints & Provenance

- No upstream fix patches written; no GitHub or Matrix posts made; no pushes; `/srv/qubes-lab/repos/` untouched; `perf3bm` read-only with all temp files removed; no subagents started.
- **Model provenance (verified from session transcript `PI_SESSION_FILE`):**
  - Code audit & cross-component analysis: `ai-gateway/gemini/gemini-4-neon` (xhigh)
  - Verification script authoring & test execution: `ai-gateway/gemini/gemini-4-neon` (xhigh)
  - Live read-only `perf3bm` verification & measurements: `ai-gateway/gemini/gemini-4-neon` (xhigh)
  - Internal audit report (`FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (xhigh)
  - Refusal fallbacks: none (all 41+ assistant messages on `ai-gateway/gemini/gemini-4-neon`).
