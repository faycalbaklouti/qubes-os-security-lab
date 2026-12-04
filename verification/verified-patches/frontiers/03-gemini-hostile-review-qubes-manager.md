# Hostile Opposite-Model-Family Review — Lane 4 (`lane4-dom0-menu-mgr`)

- **Reviewer model:** `gemini/gemini-4-carbon` (opposite model family)
- **Date:** 2026-12-03
- **Audited lane:** `/srv/qubes-lab/runs/frontiers-20261203/lane4-dom0-menu-mgr/`
- **Compared upstream repos:** `/srv/qubes-lab/repos/qubes-manager` (`main` `d7d1016f`, `v4.3.25-1` `15f8d8e1`), `/srv/qubes-lab/repos/qubes-core-admin-client` (`main` `1b6f6908`, `v4.3.36` `57a4b6c6`), plus `qubes-desktop-linux-menu`, `qubes-core-admin-addon-kicksecure`, `qubes-mgmt-salt-dom0-virtual-machines`, `qubes-mgmt-salt-dom0-qvm`, `qubes-core-admin` (`v4.3.53`), and `qubes-core-agent-linux` (`v4.3.48`).
- **Workspace & safety:** All work and temporary files stayed strictly inside `/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-lane4/` on AWS. `/srv/qubes-lab/vm`, `dom0`, local `/tmp`, `virtgpu*`, `/srv/qubes-lab/repos/*`, and `lane4-dom0-menu-mgr/*` were **not** modified.

---

## 1. Executive Verdict

| Area | Verdict | Summary in Plain English |
|---|---|---|
| **Threat-model placement (`report.md`)** | **AGREE (Non-QSB -> `02-outside-threat-model-worth-fixing`)** | None of Lane 4's findings meets the QSB bar. Findings #1–#2 cross real untrusted-qube -> dom0 GUI boundaries (UI/link spoofing, plus ASCII-channel Unicode RLO spoofing via numeric HTML entities `&#x202e;` that we additionally proved), and #3–#7 are dom0-local firewall GUI bugs. All belong in `02-outside-threat-model-worth-fixing`. |
| **Rich-text escaping hunks (`utils.py`, `backup.py`, `restore.py`, `qvm_template_gui.py`)** | **PASS (with 1 optional i18n hardening note)** | Survived hostile payloads: pre-escaped HTML entities (`&lt;a...&gt;`, `&amp;`, `&quot;`), numeric Unicode RLO entities (`&#x202e;`, `&#8238;`), unclosed tags, local `<img src=...>`, multiline `\n`, `{0}`/`{missing}` format braces, `%s`/`50%`, and cancel exceptions (`BackupCanceledError` vs `BackupCancelledError`). |
| **Firewall patch hunks (`firewall.py`, `settings.py`)** | **CHANGES REQUESTED (8 adversarial test failures across 3 flaws, incl. 1 new regression)** | Do **not** promote `patches/qubes-manager.patch` to `/srv/qubes-lab/patches/` yet. We broke `firewall.py` in 8 deterministic pytest cases: (1) existing `dst4=0.0.0.0/0` / `dst6=::/0` rules from `qubesd` are still silently widened to dual-stack `action=accept` when saving any unrelated rule; (2) clicking Qube Settings **Apply** and later **OK** bypasses the F3 fix (re-granting expired full access) **and introduces a new regression** where unchecking -> Apply -> re-checking -> OK silently drops the new grant; (3) shortening temporary full access (e.g. `60 min` -> `1 min`) without editing another rule is silently ignored, a bug masked by `model.append_child(...)` in Lane 4's `test_f3c`. |

A minimal, pylint-clean (`10.00/10`) follow-up diff (`verify-gemini-lane4/proposed-followup-firewall.diff`) was built and verified in an isolated copy (`verify-gemini-lane4/repaired-main`): **67/67 passed** (`52` hostile tests + `15` Lane 4 tests) and **321/321 passed** on the upstream `qubes-manager` suite.

---

## 2. Baseline Verification of Lane 4's Claims & Test Runner

1. **Patch integrity & clean application:**
   - `patches/qubes-manager.patch` (`sha256: 33d9a617a7fdcc7987c4796ab8b2fc24bbe6531b3406142a19ae418af2f30731`) applies cleanly (`git apply --check`) to `/srv/qubes-lab/repos/qubes-manager` `main` (`d7d1016f4cfc72b372456ec4bc69424d2f6fb6fd`).
   - `patches/qubes-manager-r4.3.patch` (`sha256: 35ab4f44564d3b9e68c45f4270a82038288f35e3dfe7d020d87565a8c2d5f8d5`) matches `v4.3.25-1` (`15f8d8e193098c703ccc703bbf59cc2861ac139f`).

2. **Re-running all 9 Lane 4 targets (`verify-gemini-lane4/run-tests.sh`):**

| Target | Result | Log |
|---|---|---|
| `chain` | `7 passed in 0.13s` | `logs/chain.log` |
| `pre-r4.3` | `14 failed, 1 passed in 0.20s` | `logs/pre-r4.3.log` |
| `pre-main` | `14 failed, 1 passed in 0.20s` | `logs/pre-main.log` |
| `post-r4.3` | `15 passed in 0.14s` | `logs/post-r4.3.log` |
| `post-main` | `15 passed in 0.14s` | `logs/post-main.log` |
| `upstream-pre-r4.3` | `306 passed, 1 failed in 9.30s` (`test_01_tint` stub) | `logs/upstream-pre-r4.3.log` |
| `upstream-post-r4.3` | `306 passed, 1 failed in 9.39s` (`test_01_tint` stub) | `logs/upstream-post-r4.3.log` |
| `upstream-pre-main` | `321 passed, 1 failed in 9.94s` (`test_01_tint` stub) | `logs/upstream-pre-main.log` |
| `upstream-post-main` | `321 passed, 1 failed in 9.98s` (`test_01_tint` stub) | `logs/upstream-post-main.log` |

3. **Source cross-check accuracy notes on `lane4/report.md`:**
   - **Restore data-stage path (`v4.3.36` vs `main`):** `lane4/report.md` §3.1 states that `restore_do` logs `_restore_vm_data` errors at `ERROR` level (L2022) rather than raising. That is exact on shipped `qubes-core-admin-client v4.3.36`, whereas on `qubes-core-admin-client main` (`1b6f6908`, `qubesadmin/backup/restore.py` L2046–2065) `restore_do` catches `QubesException` into `extract_error` and **raises** `QubesException('Error extracting data, restored qubes may be incomplete: {}'.format(extract_error))`. Because Lane 4 escaped both `RestoreThread.run()` (`M1a`) and `RestoreVMsWindow.update_log()` (`M1c`), both branches are protected.
   - **Additional spoofing primitive prevented by Lane 4's rich-text fix:** Even though `qubes/backup.py` `_monitor_process` (L799–803) and `qvm_template.py` `qrexec_repoquery` (L616) strip non-ASCII bytes (`0x20..0x7e` only), unpatched Qt HTML rendering decoded numeric character references like `&#x202e;` and `&#8238;` into live Unicode Right-to-Left Override (`U+202E`) in dom0 dialogs (`test_edge9` fails pre-patch, passes post-patch).
   - **Other Lane 4 repos (`qubes-desktop-linux-menu`, `qubes-core-admin-addon-kicksecure`, Salt formulas):** Confirmed against `/srv/qubes-lab/repos/`. Every `set_markup` in `qubes-desktop-linux-menu` escapes via `GLib.markup_escape_text`, `Gio.Subprocess.new` uses argv lists without a shell, and `qubeskicksecure` lacks `domain-feature-{set,delete}:kicksecure` handlers with no security impact.

---

## 3. How We Broke the Proposed Patch (3 Concrete Flaws / 8 Failing Tests)

All 8 failures below reproduce identically on **both** `post-main` and `post-r4.3` (`logs/hostile-post-main.log`, `logs/hostile-post-r4.3.log`).

### Break 1 — Existing `dst4=0.0.0.0/0`, `dst6=::/0`, and `dsthost=` rules from `qubesd` are still silently widened/preserved on unrelated GUI edits (`test_break1` [3 cases], `test_break1b`)

- **What goes wrong in plain English:** If a qube already has an IPv4-only `dst4=0.0.0.0/0` (or IPv6-only `dst6=::/0`) rule in `qubesd` — for example set via the Admin API, restored from a backup `firewall.xml`, or created once `qubes-core-admin-client` fixes `/0` — opening Qube Settings and adding/editing **any other rule** still silently strips `dst4=0.0.0.0/0` and widens the rule to **all IPv4 and all IPv6**.
- **Root cause in the patch:**
  - `qubesd` (`qubes/firewall.py` `DstHost.rule` L170–172) accepts and emits `dst4=0.0.0.0/0` and `dst6=::/0`.
  - When `qubesadmin.firewall.Rule("action=accept dst4=0.0.0.0/0")` parses that rule from `qubesd`, `rule.dsthost` is `DstHost("0.0.0.0/0")` (not `None`), with `type == 'dst4'` and `prefixlen == 0`.
  - Unlike `proto == 'icmp'` (which Lane 4 blocked in `QubesFirewallRulesModel.get_firewall_conf()`), Lane 4 placed the `prefixlen == 0` and empty-address checks **only** inside `NewFwRuleDlg.try_to_create_rule()`.
  - `get_firewall_conf()` therefore loads the `/0` rule as editable (`get_column_string` displays `0.0.0.0/0`), and `write_firewall_conf()` re-serializes all `self.children` through `qubesadmin.firewall.Rule.rule`, which omits `dsthost` when `prefixlen == 0`:
    - `'action=accept dst4=0.0.0.0/0'` -> saved as `'action=accept'`
    - `'action=accept dst6=::/0'` -> saved as `'action=accept'`
    - `'action=accept dst4=0.0.0.0/0 proto=tcp dstports=443-443'` -> saved as `'action=accept proto=tcp dstports=443-443'`
  - Likewise (`test_break1b`), an existing `'action=accept dsthost='` is accepted by `get_firewall_conf()` and re-saved rather than making the tab read-only.

### Break 2 — Qube Settings `Apply` button + `OK` button desynchronizes `fw_model`, re-granting expired full access AND introducing a brand-new regression (`test_break2a`, `test_break2b`, `test_break2c`)

- **What goes wrong in plain English:** Qube Settings has **Apply**, **Cancel**, and **OK** buttons (`ui/settingsdlg.ui` L2158; `settings.py` L204–206 connects `Apply` to `self.apply()`, which calls `fw_model.apply_rules(...)` while keeping the dialog open). Because `apply_rules()` never updates `self.temp_full_access_expire_time`, `self.temp_full_access_minutes`, `self.allow`, or `self.fw_changed` after saving:
  1. **Bypass `test_break2a` (newly ticked temp access -> Apply -> wait 1h -> OK):** User ticks `"Allow full access for 5 min"` and clicks **Apply** at `T0` (writes `expire=T0+300`). An hour later (`T0+3600`, 55 min after expiry), user clicks **OK**. `apply_rules()` still sees `self.temp_full_access_expire_time == 0` and `self.fw_changed == True`, so it writes `action=accept expire=2000003900` — **silently re-granting expired full access**.
  2. **Bypass `test_break2b` (duration edit `5 -> 10 min` -> Apply -> wait 1h -> OK):** User changes `5 min` to `10 min` + adds a rule, clicks **Apply** at `T0` (`expire=T0+600`), then clicks **OK** at `T0+3600`. Because `self.temp_full_access_minutes` remained `5 != 10` and `self.fw_changed` remained `True`, clicking **OK** writes `action=accept expire=2000004200` — **re-granting expired full access**.
  3. **NEW PATCH REGRESSION `test_break2c` (PASSES on unpatched `v4.3.25-1`/`main`, FAILS on patched `r4.3`/`main`):** Qube has active 5-min temporary access (`T0+300`). At `T0+10`, user **unchecks** `"Allow full access"` and clicks **Apply** (revoking access). At `T0+600`, user **re-checks** `"Allow full access for 5 min"` and clicks **OK**. Because `self.temp_full_access_expire_time` stayed `T0+300` and `self.temp_full_access_minutes` stayed `5`, patched `apply_rules()` matches `5 == 5`, reuses stale `T0+300 <= now`, and **silently drops the user's newly requested temporary access grant**.

### Break 3 — Explicitly shortening (or extending) temporary full access duration without editing another rule is silently ignored; masked by `test_f3c` (`test_break3`)

- **What goes wrong in plain English:** If a qube currently has 60 minutes of temporary full access and the user opens Qube Settings, **shortens the spinbox from `60 min` to `1 min`** (without adding or deleting a rule in the table), and clicks **OK**, nothing is saved and the 60-minute full-access window remains open.
- **Root cause & why Lane 4's test missed it:**
  - `apply_rules()` (patched `firewall.py` L418–420) only sets `self.fw_changed = True` when `self.allow != allow` or `(self.temp_full_access_expire_time != 0) != temp_full_access`. Changing `temp_full_access_time` from `60` to `1` while `temp_full_access` stays `True` leaves `self.fw_changed == False`, so `write_firewall_conf()` is skipped (`vm.firewall.saved is None`).
  - Lane 4's `test_f3c_explicitly_changed_duration_is_still_applied` (`tests/test_lane4_qubes_manager.py` L377–385) masked this because line 382 called `model.append_child(Rule("action=accept dsthost=example.com"))` right before `model.apply_rules(False, True, 30)`, artificially setting `model.fw_changed = True`.

### Optional Hardening Note — `QvmTemplateWindow.refresh()` translation newline fragility (`test_edge11`)

- In `qubesmanager/qvm_template_gui.py` L802–806, `QMessageBox.warning` receives `self.tr('Failed to fetch template list: \n') + stderr`.
- Confirmed `lane4/report.md` §4.2: in English, `QtCore.Qt.mightBeRichText(...)` is `False` because Qt stops looking for HTML tags at the first `\n`. However, `test_edge11` proves that if any translation of `'Failed to fetch template list: \n'` omits the trailing `\n`, `mightBeRichText` becomes `True` and UpdateVM `stderr` renders clickable links in dom0. Passing that message through `utils.plain_text_as_rich_text(...)` removes reliance on translators preserving `\n`.

---

## 4. Adversarial Edge Cases Tested Where the Patch Held (`44/44` PASS)

1. **`/0` and blank-address variants in `NewFwRuleDlg` (`test_edge1`, 9 cases):** `0.0.0.0/0`, `::/0`, non-zero host bits `192.0.2.0/0`, `10.137.0.1/0`, `2001:db8::/0`, `fe80::1/0`, `0.0.0.0/00`, `""`, and `"   "` are all rejected with a `QMessageBox.warning` without setting `fw_changed`.
2. **Valid CIDRs, bare IPs, and hostnames create + Edit Rule round-trip (`test_edge2`, 8 cases):** `192.168.1.0/24`, `192.0.2.10/32`, bare `192.0.2.10`, bare `0.0.0.0` (`/32`), `2001:db8::/64`, `2001:db8::1/128`, bare `::` (`/128`), and `sub.example.com` all create and round-trip cleanly through `populate_edit_dialog()` -> `try_to_create_rule()`.
3. **`dstports` round-trips & protocol switching (`test_edge3`–`test_edge5`, 6 cases):**
   - `/etc/services`-named ports (`443 (https)`, `53 (domain)`), port ranges (`1024-1234`), and unnamed ports (`55555`) round-trip through Edit Rule despite `serviceComboBox`'s validator.
   - Switching a `TCP/443` rule to `Any` protocol in Edit Rule (`on_any_radio_toggled`) clears `serviceComboBox` edit text and saves `action=accept dst4=192.0.2.10/32` without `ValueError`.
   - Opening a CLI-created all-ports TCP rule (`action=accept proto=tcp dst4=192.0.2.10/32`) in Edit Rule and clicking OK is refused by `NewFwRuleDlg.accept()` rather than widening to all protocols.
4. **Complex CLI rules with `proto=icmp`, `specialtarget=dns`, and `expire=` (`test_edge6`, 13 cases):** Host-scoped IPv4/IPv6 ICMP, commented ICMP, `icmptype=8`, `drop proto=icmp`, expiring ICMP, `drop specialtarget=dns`, host-scoped `specialtarget=dns`, commented/expiring `specialtarget=dns`, temporary `drop`, per-host `expire=`, and per-port `expire=` all raise `FirewallModifiedOutsideError` (read-only tab).
5. **Real `QSpinBox` (`0..99`) clamping in `settings.py` `set_fw_model` (`test_edge7`):** Sub-minute remaining (`45s` -> `0 min` displayed) and `>99 min` remaining (`7200s` -> `99 min` clamped) both preserve their exact original `expire` timestamp when other rules are saved.
6. **Dialog cancellations (`test_edge8`, `test_edge10`):**
   - Opening `Edit rule` on row 0, submitting invalid `0.0.0.0/0` (warning), clicking `Cancel`, and then opening `New rule` leaves row 0 untouched and resets `current_row = None` so the new rule appends cleanly.
   - Canceling `RestoreVMsWindow` and `BackupVMsWindow` on `commit_page` (including when `admin.backup.Cancel` raises `QubesException` or `RestoreThread` catches `qubesadmin.backup.restore.BackupCanceledError` [one `l`] vs `qubesadmin.exc.BackupCancelledError` [two `l`s]) cleans up temporary profiles and escapes all messages.
7. **HTML entities, ASCII-channel Unicode RLO references, format braces, and VM names (`test_edge9`, 4x6 = 24 sink checks + `validate_name` audit):**
   - Pre-escaped entities (`&lt;a href=...&gt;`, `&amp;`, `&quot;`) are rendered literally (neither parsed into links nor double-unescaped).
   - Numeric character references (`&#x202e;`, `&#8238;`) do **not** decode into `U+202E` RLO post-patch.
   - `{0}`, `{missing}`, `%s`, `50%`, quotes, `<img src=...>`, unclosed `<a href=...>`, and multiline `\n` render literally across all 6 patched sinks.
   - Confirmed in `qubes/vm/__init__.py` (`validate_name` L44–95) and `clone_vm.py` that VM names are restricted to `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z` and `QubesValueError` messages do not echo invalid names.

---

## 5. Verified Minimal Follow-Up Fix (`proposed-followup-firewall.diff`)

Tested in `/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-lane4/repaired-main` on top of `lane4`'s `patches/qubes-manager.patch`:

```diff
--- a/qubesmanager/firewall.py
+++ b/qubesmanager/firewall.py
@@ -344,6 +344,15 @@
                 raise FirewallModifiedOutsideError(
                     self.tr("Rule type unknown!"))
 
+            if rule.dsthost is not None and (
+                    not str(rule.dsthost) or
+                    (rule.dsthost.type != 'dsthost' and
+                     rule.dsthost.prefixlen == 0)):
+                # qubesadmin omits a /0 destination on save (widening to both
+                # IP families), and an empty dsthost breaks name resolution
+                raise FirewallModifiedOutsideError(
+                    self.tr("Rule type unknown!"))
+
             if (rule.dsthost is not None or rule.proto is not None) \
                     and rule.expire is None:
                 if rule.action == 'accept':
@@ -418,6 +427,10 @@
         if self.allow != allow or \
                 (self.temp_full_access_expire_time != 0) != temp_full_access:
             self.fw_changed = True
+        elif self.temp_full_access_expire_time and temp_full_access \
+                and not allow \
+                and temp_full_access_time != self.temp_full_access_minutes:
+            self.fw_changed = True
 
         conf = {"allow": allow,
                 "rules": []
@@ -425,6 +438,7 @@
 
         conf['rules'].extend(self.children)
 
+        active_expire = 0
         if temp_full_access and not allow:
             now = int(datetime.datetime.now().strftime("%s"))
             if self.temp_full_access_expire_time and \
@@ -435,11 +449,18 @@
             else:
                 expire = now + temp_full_access_time * 60
             if expire > now:
+                active_expire = expire
                 conf["rules"].append(qubesadmin.firewall.Rule(
                     None, action='accept', expire=expire))
 
         if self.fw_changed:
             self.write_firewall_conf(self.__vm, conf)
+            self.allow = allow
+            self.temp_full_access_expire_time = active_expire
+            self.temp_full_access_minutes = (
+                temp_full_access_time if active_expire else None
+            )
+            self.fw_changed = False
```

### Verification Results Matrix (`test_hostile_gemini_lane4.py` — 52 cases)

| Code Under Test | Hostile Suite (`52` cases) | Lane 4 Suite (`15` cases) | Upstream Suite (`main`: `322` / `r4.3`: `307`) | `pylint` (`.pylintrc`) |
|---|---|---|---|---|
| Unpatched `v4.3.25-1` (`pre-r4.3`) | `26 failed, 26 passed` | `14 failed, 1 passed` | `306 passed, 1 stub fail` | — |
| Unpatched `main` (`pre-main`) | `26 failed, 26 passed` | `14 failed, 1 passed` | `321 passed, 1 stub fail` | — |
| Lane 4 patched `r4.3` (`post-r4.3`) | **`8 failed, 44 passed`** | `15 passed` | `306 passed, 1 stub fail` | `0` new msgs |
| Lane 4 patched `main` (`post-main`) | **`8 failed, 44 passed`** | `15 passed` | `321 passed, 1 stub fail` | `0` new msgs |
| Lane 4 + follow-up fix (`repaired-main`) | **`52 passed, 0 failed`** | **`15 passed, 0 failed`** | **`321 passed, 1 stub fail`** | **`10.00/10` (`0` msgs)** |

---

## 6. Verbatim Failure Log Excerpt on Lane 4's Patched Code (`logs/hostile-post-main.log`)

```text
FAILED test_hostile_gemini_lane4.py::test_break1_existing_slash0_rule_from_server_widened_on_unrelated_edit[action=accept dst4=0.0.0.0/0-action=accept]
  AssertionError: Unrelated edit widened 'action=accept dst4=0.0.0.0/0' -> ['action=accept', 'action=accept dsthost=example.com', 'action=accept specialtarget=dns', 'action=accept proto=icmp', 'action=drop']

FAILED test_hostile_gemini_lane4.py::test_break1_existing_slash0_rule_from_server_widened_on_unrelated_edit[action=accept dst6=::/0-action=accept]
  AssertionError: Unrelated edit widened 'action=accept dst6=::/0' -> ['action=accept', 'action=accept dsthost=example.com', 'action=accept specialtarget=dns', 'action=accept proto=icmp', 'action=drop']

FAILED test_hostile_gemini_lane4.py::test_break1_existing_slash0_rule_from_server_widened_on_unrelated_edit[action=accept dst4=0.0.0.0/0 proto=tcp dstports=443-443-action=accept proto=tcp dstports=443-443]
  AssertionError: Unrelated edit widened 'action=accept dst4=0.0.0.0/0 proto=tcp dstports=443-443' -> ['action=accept proto=tcp dstports=443-443', 'action=accept dsthost=example.com', 'action=accept specialtarget=dns', 'action=accept proto=icmp', 'action=drop']

FAILED test_hostile_gemini_lane4.py::test_break1b_existing_empty_dsthost_preserved_on_unrelated_edit
  AssertionError: ['action=accept dsthost=', 'action=accept dsthost=example.com', 'action=accept specialtarget=dns', 'action=accept proto=icmp', 'action=drop']

FAILED test_hostile_gemini_lane4.py::test_break2a_apply_button_then_ok_regrants_expired_full_access
  AssertionError: Apply followed by OK re-granted expired access: ['action=accept dst4=192.0.2.10/32', 'action=accept expire=2000003900', 'action=accept specialtarget=dns', 'action=accept proto=icmp', 'action=drop']

FAILED test_hostile_gemini_lane4.py::test_break2b_apply_button_after_duration_change_then_ok_regrants
  AssertionError: Apply followed by OK re-granted expired access: ['action=accept dst4=192.0.2.10/32', 'action=accept dsthost=example.com', 'action=accept expire=2000004200', 'action=accept specialtarget=dns', 'action=accept proto=icmp', 'action=drop']

FAILED test_hostile_gemini_lane4.py::test_break2c_uncheck_apply_then_recheck_ok_drops_new_grant
  AssertionError: Re-checking after Apply silently dropped new grant: ['action=accept dst4=192.0.2.10/32', 'action=accept specialtarget=dns', 'action=accept proto=icmp', 'action=drop']

FAILED test_hostile_gemini_lane4.py::test_break3_explicit_duration_reduction_without_other_edits_is_ignored
  AssertionError: Duration reduction 60->1 min was silently ignored: None

========================= 8 failed, 44 passed in 0.53s =========================
```

## 7. Artifacts in `/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-lane4/`

- `report.md` — this hostile review and verification report
- `run-tests.sh` — isolated runner reproducing all 9 Lane 4 targets without writing outside `verify-gemini-lane4/`
- `tests/test_hostile_gemini_lane4.py` — 52-case adversarial pytest suite (`8` break tests + `44` edge-case/regression tests)
- `proposed-followup-firewall.diff` — minimal follow-up diff on top of `lane4`'s `firewall.py`
- `repaired-main/` — isolated copy verifying `lane4` patch + `proposed-followup-firewall.diff` (`67/67` + `321/321` + pylint `10.00/10`)
- `logs/` — full verbatim logs for all baseline, hostile pre/post, repaired, and pylint runs
