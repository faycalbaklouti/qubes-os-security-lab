# EXP-U7-02 Cross-Provider Verification & Maintainer-View Review (Gemini 4 Carbon)

## Verdict: BUG CONFIRMED, PATCH REJECTED (THRASHING / PRELOAD INVALIDATION CONFIRMED LIVE) — HOLD TRACKER-ONLY

### 1. Upstream Thread & Overlap Check (`QubesOS/qubes-issues#11372` & `QubesOS/qubes-core-admin#1015`)
- Checked live on 2026-12-12 via GitHub API:
  - `QubesOS/qubes-issues#11372` (*"Preloaded disposables keep stale firewall rules and tags after template changes [bug:mid]"*, open, labels `C: core`, `P: default`, `needs diagnosis`, `pr submitted`, `affects-4.3`): 0 comments.
  - `QubesOS/qubes-core-admin#1015` (*"dispvm: refresh preloads on template firewall or tag change [bug:mid]"*, open, head `cf724bf8`): 0 maintainer reviews or comments (only `codecov[bot]`).
- `#1015` already modifies the exact same functions and test cases (`DispVM.is_preload_outdated()` in `qubes/vm/dispvm.py`, `DVMTemplateMixin` in `qubes/vm/mix/dvmtemplate.py`, and `TC_00_DispVM.test_024_is_preload_outdated` in `qubes/tests/vm/dispvm.py`).

### 2. Adversarial Challenge of `EXP-U7-02`'s Strict Feature Comparison Patch
Line-by-line review across all installed `qubes.ext` entry points on `aws4-lab-dom0` (`qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-addon-whonix-4.3.7-1.fc41`, `qubes-desktop-linux-common-4.3.1-1.fc41`, `qubes-manager`) and live testing on real preloaded disposables (`fedora-44-xfce` and `whonix-workstation-18`) confirmed **two live permanent preload-invalidation cases** plus **unnecessary preload reboots on dom0-only UI changes**:

1. **Whonix `gui-events-max-delay` permanent preload invalidation (confirmed live on `aws4-lab-dom0`):**
   - `QubesWhonixExtension.apply_tags_and_features()` (`qubeswhonix/__init__.py:194-198`, hooked on `domain-add`) sets `vm.features["gui-events-max-delay"] = 100` on every newly created Whonix-Workstation qube (including every preloaded `DispVM`) whenever `"gui-events-max-delay" not in vm.features`.
   - When an admin unsets `gui-events-max-delay` on a Whonix disposable template (`qvm-features --unset <whonix-dvm> gui-events-max-delay`), every preloaded `DispVM` spawned from it still receives `gui-events-max-delay = '100'` on `domain-add`.
   - Live result on `aws4-lab-dom0` (`part-a-u7-02.log`, section `3b`):
     - `e2e-u7v-wdvm` features: `{'menu-items': '...', 'preload-dispvm-max': '1', 'preload-dispvm': 'disp1868'}`
     - paused preload `disp1868` features: `{'menu-items': '...', 'gui-events-max-delay': '100', 'preload-dispvm-in-progress': '', 'internal': '1', 'preload-dispvm-completed': '1'}`
     - `EXP-U7-02` strict `differed_features`: `['gui-events-max-delay']`
   - Under `EXP-U7-02`'s patch, **every preloaded disposable for that Whonix template is immediately considered outdated**, silently breaking preloading: every `qvm-run --dispvm` discards the waiting preload, cold-boots a fresh disposable, and spawns another preload that will also be discarded.

2. **`qvm-appmenus` `menu-items` permanent preload invalidation & dom0 UI churn (confirmed live on `aws4-lab-dom0`):**
   - On `domain-create-on-disk`, `AppmenusExtension.create_on_disk` invokes `qvm-appmenus --update --force --quiet -- dispXXXX`. Inside `qubesappmenus/__init__.py:604-614` (`appmenus_init`), if `default-menu-items` is present on the DVM template (or `vm-whitelisted-appmenus.list` exists in its appmenus directory) and `menu-items` is unset on the DVM template, `qvm-appmenus` writes `dispvm.features['menu-items'] = src.features['default-menu-items']` on the preloaded `DispVM` while the DVM template still lacks `menu-items`.
   - Live result on `aws4-lab-dom0` (`part-a-u7-02.log`, section `2b`):
     - `e2e-u7v-fdvm` features: `{'preload-dispvm-max': '1', 'preload-dispvm': 'disp1722', 'default-menu-items': 'org.xfce.terminal.desktop'}`
     - paused preload `disp1722` features: `{'default-menu-items': 'org.xfce.terminal.desktop', 'preload-dispvm-in-progress': '', 'internal': '1', 'menu-items': 'org.xfce.terminal.desktop', 'preload-dispvm-completed': '1'}`
     - `EXP-U7-02` strict `differed_features`: `['menu-items']`
   - Even on a stock DVM template where `menu-items` and `appmenus-dispvm` are set, changing which `.desktop` shortcuts appear in dom0's application menu (or `qubesmanager.maxmem_value` in `qubesmanager/settings.py:1263`) modifies `appvm.features` without changing anything inside a running disposable; strict comparison kills and cold-reboots all waiting preloads on every menu edit.

3. **Additional edge cases found in maintainer-view review:**
   - `QubesWhonixExtension.set_ws_dispvm()` (`qubeswhonix/__init__.py:145-161`) overrides `dispvm.default_dispvm` on `domain-add` if a Whonix DVM template's `default_dispvm` points to a non-Whonix DVM template, causing `dispvm.default_dispvm != appvm.default_dispvm` on every preload.
   - `CoreFeatures.set_servicevm_feature()` (`qubes/ext/core_features.py:238`) sets `dispvm.features["servicevm"] = 1` when `provides_network=True` even if `servicevm` was unset on `appvm`.
   - `EXP-U7-02` also left `default_dispvm` ignored in `on_dvmtemplate_property_changed()`, so changing `default_dispvm` does not proactively refresh preloads after 30 s (stalling the user's next disposable launch with a cold boot), and early-returned on `differed["features"]` instead of collecting all differed categories like `#1015`.
   - Dynamic runtime features (`os-version`, `supported-service.*`, `supported-feature.*`, `meminfo-writer`, `gui-videoram-*`, `updates-available`) were verified NOT to thrash on normal Fedora/Whonix preloads (`part-a-u7-02.log` sections `2` and `3` had `differed_features == []`), because template-level `features-request` handlers ignore template-based VMs and `meminfo-writer`/`gui-videoram-*` write to QubesDB rather than `vm.features`. However, an AppVM-local `qubes.FeaturesRequest` (`supported-rpc.*`) inside a preload before pause would also diverge from `appvm.features`.

### 3. Disposition: HOLD TRACKER-ONLY (Do Not Comment on `#11372` / `#1015` Yet)
- Because strict all-features comparison causes real permanent preload invalidation on Whonix (`gui-events-max-delay`) and `qvm-appmenus` (`menu-items`) and unnecessary preload reboots on dom0 UI menu edits, any upstream fix for features in `is_preload_outdated()` requires a maintainer design decision (for example, comparing only guest-visible feature prefixes such as `service.*`, `vm-config.*`, `net.*`, `custom-persist.*`, or expanding the ignore list to dom0 UI/extension-managed features) and Whonix `default_dispvm` coordination.
- `#1015` / `#11372` already cover the core `is_preload_outdated()` gap (firewall rules and tags) and have not yet received maintainer review. Per rules 7d and 7e (avoid piling follow-up churn onto unreviewed PRs), we hold `EXP-U7-02` in the lab/tracker record rather than adding comment noise to `#11372` right now.
