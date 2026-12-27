# Independent Cross-Family Code & Shape Review (Round 2) - W2-3-01 (`QubesOS/qubes-desktop-linux-manager`)

- **Reviewer:** Gemini 4 Neon (independent cross-family code & shape review)
- **Writer:** Claude Sonnet 5.6
- **Date:** 2026-12-27
- **Repository (read-only inspected):** `/tmp/deep-races-20261227/fix-w2-3-01-u2f-policy/repo` (branch `fix/u2f-policy-scope-and-revocation`)
- **Base (`origin/main`):** `29328b587ebcd80ad524d02ff3253600e35747ee`
- **Reviewed Commit 1:** `8cd59c5060dedc6d20f52e0bdcc4f89e072b180d` (`HEAD~1^{tree}`: `602f5bdcf2b9f80e0737cf77cbac16803e1863cb`)
- **Reviewed Commit 2 (`HEAD`):** `0999e33a101db952f92a1879c3ceea977a87474a` (`HEAD^{tree}`: `605fc5f4275c7a02052bc080f5329d85d0823227`)
- **Code Review Verdict:** **`SHIP`**
- **Removal-Only Shape Verdict:** **`ship`**

---

## 1. Git Hygiene, Patch Replay, Tests, Linters & Style Checks

### Git & Patch Metadata
- `git status --porcelain -uall --ignored`: clean (empty; zero tracked, untracked, or ignored `__pycache__/*.pyc` files in repo).
- `git ls-tree -r --name-only HEAD~1` and `HEAD`: zero `__pycache__`, `*.pyc`, or `*.pyo` entries; zero matches in `patches/*.patch`.
- Author & committer on both commits: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`.
- Trailers (`%(trailers)`): empty on both commits (zero `Co-authored-by` or `Signed-off-by` lines).
- Clean 2-commit split:
  - Commit 1 (`global config: scope U2F policy to enabled qubes`): `qubes_config/global_config/usb_devices.py` (+89/-64) and the 4 pre-existing exact-string policy save assertions in `qubes_config/tests/test_usb_devices.py` (+22/-7) so Commit 1 builds and passes on its own.
  - Commit 2 (`global config: test U2F policy scope and revocation`): `qubes_config/tests/test_usb_devices.py` (+218/-0) only.
- Exported patches in `/tmp/deep-races-20261227/fix-w2-3-01-u2f-policy/patches/`:
  - `0001-global-config-scope-U2F-policy-to-enabled-qubes.patch` sha256 `e14dfb74af82cf72a518cbddc47b24330e2b0033db87210d26206d7a2eee4b2e`
  - `0002-global-config-test-U2F-policy-scope-and-revocation.patch` sha256 `d20129a8fa2e773cd7c6221031fa42b55ed2aaba381b2f206edd06d8a733da74`
- Fresh `/tmp` scratch clone `git am` replay onto `29328b587ebcd80ad524d02ff3253600e35747ee`:
  - Patch 1 tree: `602f5bdcf2b9f80e0737cf77cbac16803e1863cb` (bit-for-bit match with `HEAD~1^{tree}`).
  - Patch 2 (`HEAD`) tree: `605fc5f4275c7a02052bc080f5329d85d0823227` (bit-for-bit match with `HEAD^{tree}`).

### 3-Arm Tests & Full Suite (`localhost/rv3dlm-f41:latest`, `xvfb-run -a`, `PYTHONDONTWRITEBYTECODE=1`, `PYTHONPATH` to `qubes-core-admin-client` + `qubes-core-qrexec`)
- **Arm 1a (`origin/main` + Commit 2 patch via `git apply --3way`):** `8 failed, 36 passed` in 6.61s (exit 1). Fails on `test_u2f_save_roundtrip_scoped_to_enabled_vms`, `test_u2f_register_some_not_inherited_by_new_vm`, `test_u2f_register_some_list_cleared_when_registration_disabled`, `test_u2f_unexpected_rule_reported[u2f.Register * fedora-35 sys-usb allow]`, `test_u2f_unexpected_rule_reported[u2f.Authenticate * fedora-35 sys-usb allow]`, `test_u2f_usb_qube_guess_ignores_register_argument_target`, `test_u2f_remove_vm_revokes_authenticate`, and `test_u2f_save_without_access_to_registered_arguments`.
- **Arm 1b (`origin/main` production + `HEAD` `test_usb_devices.py`):** `12 failed, 32 passed` in 6.17s (exit 1; adds the 4 updated existing save tests).
- **Arm 2 (Commit 1 alone via `git am`):** `29 passed` in 4.10s (exit 0).
- **Arm 3a (`HEAD` `test_usb_devices.py`):** `44 passed` in 5.77s (exit 0). Also verified `44 passed` across `PYTHONHASHSEED` values `0`, `1`, `42`, and `999`.
- **Arm 3b (`HEAD` full `./run-tests.sh`):** `463 passed, 1 skipped` in 57.34s (exit 0).

### Linters & `style-check`
- `black -l88 --diff --check --extend-exclude artifacts/ .` (in `localhost/rv3dlm-f41:latest`, black 26.12.0): exit 0 (`122 files would be left unchanged`).
- `python3 -m pylint --rcfile=.pylintrc qui qubes_config` (pylint 4.2.0 / astroid 4.4.1): exit 0 (`10.00/10`, 0 errors/warnings).
- `mypy` (mypy 1.16.0): exit 0 (`Success: no issues found in 32 source files`).
- `style-check --kind commit-msg --repo QubesOS/qubes-desktop-linux-manager`:
  - Commit 1: `0 failures, 0 warnings` (subject 48 chars).
  - Commit 2: `0 failures, 0 warnings` (subject 51 chars).
- `style-check --kind shape --git <replay> --repo QubesOS/qubes-desktop-linux-manager --base 29328b587ebcd80ad524d02ff3253600e35747ee`:
  - `0 failures, 5 warnings` (`size`, `same-stmt` x3, `old-tests`), tree `605fc5f4275c7a02052bc080f5329d85d0823227`. All 5 warnings are justified and documented in `SUMMARY-R2.md`.

---

## 2. Empirical Re-Test of All Round-1 Adversarial Security Defects

All probes ran against the replayed `HEAD` tree (`605fc5f4275c7a02052bc080f5329d85d0823227`) inside `localhost/rv3dlm-f41:latest` under `xvfb-run -a` using real `U2FPolicyHandler`, real `global_config.glade`, `MockQubesComplete` (plus `GlobalConfig`'s `VMCollection`), and real `qrexec.policy.parser.StringPolicy`.

| Round-1 Defect | Empirical Re-Test Result on `605fc5f4275c7a02052bc080f5329d85d0823227` | Status |
|---|---|---|
| **Defect 1:** Silent `register_some` -> `register_all` flip and `u2f.Register` privilege escalation to newly enabled qubes | Probe 1a/1b: Saving `register_some=[vault]` reloads `register_some_radio=True`, `register_all_radio=False`, `selected_vms=['vault']`, `get_unsaved()==''`, `errors=[]`. Saving `register_all` with `[vault]` also reloads conservatively as `register_some=[vault]`. Enabling `fedora-35` afterward and saving yields `u2f.Register + fedora-35 sys-usb -> Deny` and `policy.RegisterArgument +u2f.Authenticate sys-usb fedora-35 -> Deny`. Legacy `@anyvm` reload keeps `register_all_radio=True` with `get_unsaved()==''`. | **RESOLVED** |
| **Defect 2:** Unchecked `policy.RegisterArgument` acceptance, vacuous empty-set subset, and silently hidden stale `u2f.Register` / `u2f.Authenticate` allow rules | Probe 3/3b/3d: All 9 invalid `policy.RegisterArgument` rules (`+qubes.RootShell`, wildcard `*`, deny with non-`@anyvm` source/target, allow from non-USB qube, allow to unknown qube, `ask` action) report `errors=1`. Empty `initially_enabled_vms` sets `enable=False`, `reg=False`, `all=False` and flags stale `u2f.Register`. Stale `u2f.Register * fedora-35 sys-usb allow` and `u2f.Authenticate * fedora-35 sys-usb allow` each report `errors=1`. Switching USB qube from `test-standalone` to `sys-usb` flags both `policy.RegisterArgument` and `u2f.Register` for `test-standalone`. | **RESOLVED** |
| **Defect 3:** `_initialize_data()` `policy_candidates` polluted by `policy.RegisterArgument` client target | Probe 4: With `usb_qubes` containing both `sys-usb` and `vault` in both insertion orders (`{sys_usb, vault}` and `{vault, sys_usb}`), `sys-usb` is always selected with `errors=0`. `test_u2f_usb_qube_guess_ignores_register_argument_target` passes across all tested `PYTHONHASHSEED` values. | **RESOLVED** |
| **Defect 4:** `save()` missed `60-registered-arguments.policy` frontends absent from `qapp.domains` (deleted-recreated VMs & DispVMs) | Probe 5a/5c/5f: Combined `50-config-u2f` + `60-registered-arguments` policy evaluates `Allow` for still-enabled `vault` and `Deny` for removed `fedora-35`, deleted-recreated `work-recreated`, finished DispVM `disp1234`, and `other-service-check`; reload has `errors=[]` and `get_unsaved()==''`. Missing `60-registered-arguments`, `PolicyAdminException` fallback, and `GlobalConfig.VMCollection` all work cleanly. Verified in `qubes-core-qrexec` (`lib/qubes-rpc-multiplexer` + `qubes-rpc-dom0/policy.RegisterArgument`) that `policy.RegisterArgument` requires `QREXEC_REQUESTED_TARGET_TYPE=name`, so `@type:`/`@tag:`/`@dispvm:` keywords cannot be written there by `policy.RegisterArgument`. | **RESOLVED** |
| **Defect 5:** Stale `register_some_handler._initial_vms` corrupting `reset()` | Probe 2a/2b/2c: `register_some_handler.save()` runs unconditionally after clearing/populating. Disabling registration or loading legacy `@anyvm` resets `_initial_vms` to `[]`, so `reset()` never resurrects old entries. | **RESOLVED** |
| **Defect 6:** Combined policy test coverage, explicit `Deny`/`Allow` assertions, and Commit 2 subject prefix | Commit 2 evaluates `50-config-u2f` + `60-registered-arguments` in qrexec order with explicit `Allow`/`Deny` checks (Arm 1a catches 8 failures including the real `60-registered-arguments` `Allow` bypass on `origin/main`). Commit 2 subject (`global config: test U2F policy scope and revocation`) passes `style-check --kind commit-msg --repo QubesOS/qubes-desktop-linux-manager` with `0 failures, 0 warnings`. | **RESOLVED** |

### Non-Blocking Observations (No Action Required to Ship)
1. **Hand-edited `policy.RegisterArgument` rules targeting non-enabled existing VMs:** `load_rules_for_usb_qube()` accepts `policy.RegisterArgument` allow rules where `rule.target in self.qapp.domains` (matching Round-1 guidance) rather than requiring `self.qapp.domains.get(rule.target) in self.initially_enabled_vms` or checking `action.target`. In normal operation Global Config never emits a `policy.RegisterArgument` rule without matching `u2f.Register`/`ctap.*` rules (which are flagged if a qube loses `service.qubes-ctap-proxy`), and untrusted qubes cannot write `50-config-u2f`, so this only affects manually crafted `50-config-u2f` files.
2. **Switching USB qubes while keeping a client qube enabled:** If a system has two USB qubes (`usb1`, `usb2`) and switches Global Config from `usb1` to `usb2` while keeping `vault` enabled, `50-config-u2f` does not emit a `u2f.Authenticate * vault usb1 deny` rule for pre-existing `60-registered-arguments` credentials on `usb1`. Out of scope for this change; worth noting only if multi-USB-qube revocation is ever tracked separately.
3. **Pre-existing `origin/main` quirks confirmed unchanged:** (a) `reset()` calling `register_all_radio.set_active(False)` does not re-activate `register_some_radio` (verified identically on `origin/main`); (b) reloading `deny_all_policy` after disabling U2F still flags `ctap.GetInfo`/`ctap.ClientPin` `@anyvm` deny rules; (c) `enable_check=True` with empty `enabled_vms` falls through after `show_error` (now still safely denying `u2f.Authenticate`, `u2f.Register`, and `policy.RegisterArgument`).

---

## 3. Strict Removal-Only Shape Review (C5.5 - Exact Tree `605fc5f4275c7a02052bc080f5329d85d0823227`)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   - Production diff in `qubes_config/global_config/usb_devices.py` is 89 insertions / 64 deletions (net +25 lines). Every hunk directly serves W2-3-01 scoping/revocation or fixes a direct consequence of per-qube `policy.RegisterArgument` rules (`_initialize_data` USB-qube discovery, `load_rules_for_usb_qube` validation and reload sync). Commit 1 updates only the 4 pre-existing exact-string save assertions in `test_usb_devices.py` (+22/-7) so Commit 1 passes alone; Commit 2 adds focused regression tests (+218/-0).
2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing:**
   - **Owner:** `U2FPolicyHandler` (`qubes_config/global_config/usb_devices.py`).
   - All Round-1 duplication was eliminated: rule-source lookup + enabled check + `error_handler.add_error(rule)` lives in one helper (`_get_enabled_source`), register deny-all rules in `save()` are derived from `self.deny_all_policy` rather than spelled twice, and `register_some_handler.clear()` / `.save()` appear once each under `assert self.register_some_handler`. The only remaining two list filters (`register_some_handler.selected_vms` and `blanket_handler.selected_vms` against `enabled_vms`) filter distinct UI widgets in 1-3 lines each.
3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   - Searched `qubes_config/global_config/` (`usb_devices.py`, `policy_manager.py`, `policy_handler.py`, `vm_flowbox.py`, `global_config.py`, `updates_handler.py`), `qubes_config/tests/` (`conftest.py`, `test_usb_devices.py`), `qubes-core-admin-client/qubesadmin/app.py`, and `qubes-core-qrexec/qubes-rpc-dom0/policy.RegisterArgument`.
   - Reuses existing APIs cleanly: `PolicyManager.get_rules_from_filename`, `text_to_rules`, `new_rule`, `save_rules`, `PolicyAdminException` (with its `policy_manager.py` `ImportError` fallback), `ErrorHandler.add_error`, `VMFlowboxHandler.clear`/`save`, `qapp.domains.get(..., None)` (matching `updates_handler.py:406-407` and `qubesadmin.app.VMCollection.get`), `logging.getLogger("qubes-global-config")`, `MockQubesComplete`, `TestPolicyClient`, and `real_builder`.
4. **Hunks, branches, and tests to delete:**
   - None. Every branch and test covers real behavior verified by the 3-arm tests and adversarial probes.
5. **Changes beyond the bug:**
   - None. Zero unrelated files, zero formatting churn, zero packaging/version edits, zero bytecode artifacts.

---

## 4. Final Verdict

- **Verdict:** **`SHIP`**
- **Removal-Only Shape Review:** **`ship`**
- **Reviewed Commit 1:** `8cd59c5060dedc6d20f52e0bdcc4f89e072b180d` (tree `602f5bdcf2b9f80e0737cf77cbac16803e1863cb`)
- **Reviewed Commit 2 (`HEAD`):** `0999e33a101db952f92a1879c3ceea977a87474a` (tree `605fc5f4275c7a02052bc080f5329d85d0823227`)
- **Note on end-to-end proof:** Containerized functional/security verification with real `U2FPolicyHandler`, real `global_config.glade`, and real `qrexec.policy.parser.StringPolicy` is complete and green; live dom0 end-to-end proof remains the responsibility of the downstream proof/judge step before upstream PR submission.
