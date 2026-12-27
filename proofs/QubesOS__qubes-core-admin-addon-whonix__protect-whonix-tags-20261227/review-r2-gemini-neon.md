# Independent Cross-Family Code & Shape Review (Round 2) — W3-2-03

- **Verdict:** `SHIP`
- **Shape Review Verdict:** `ship`
- **Reviewer:** Gemini 4 Neon (independent cross-family review of Claude Sonnet 5.6's Round-2 revision)
- **Date:** 2026-12-27
- **Repository:** `/tmp/deep-races-20261227/fix-w3-2-03-whonix-tags/repo` (`QubesOS/qubes-core-admin-addon-whonix`, read-only verified)
- **Base (`origin/main`):** `cc2b3689c8e0b1f7776dd377043887e4b9302dff` (tree `1eb29a1bc63df5434026ee4c323cae26bd3e01aa`)
- **Reviewed Branch:** `fix/protect-whonix-tags-and-features`
- **Exact Reviewed Commits & Tree Hashes (Clean 2-Commit Split):**
  - Commit 1 (production fix + minimal pylint stubs): `6d27646c471fb34f7d9241b94ddd7a4610c7b1a4` — **Commit 1 tree:** `05dc134fe272ae2fffab1d427f4ce358d2e2ea35` (`Protect Whonix tags and features`)
  - Commit 2 (`HEAD`, tests only): `48dccefba8031fc4f5936b8a982402cd81be6648` — **`HEAD^{tree}`:** `721b80eda0878c3632e21af403173fc5746a4d37` (`Add tests for Whonix tag and feature guards`)

---

## 1. Executive Summary

`SHIP`. Every Round-1 blocker is cleanly resolved on exact `HEAD^{tree}` `721b80eda0878c3632e21af403173fc5746a4d37`:

1. **`on_features_request()` (`qubeswhonix/__init__.py:299-327`)** no longer blocks on `vm.features.get("qrexec", False)` and now enforces all four required gates: `TemplateVM` with `created-by-dom0` tag, neither `backup-restore-in-progress` nor `restored-from-backup-*`, none of `("os-distribution", "qubes-agent-version", "vmexec")` already in `vm.features`, and explicit `== "1"` value validation. Verified against real `qubes-core-admin` (`TemplateVM`, `Features`, `CoreFeatures`, `WindowsFeatures`, `ServicesExtension`, `SupportedFeaturesExtension`, `fire_event_async`) that fresh `qvm-template install whonix-gateway-*` / `whonix-workstation-*` (where `qvm_template_postprocess.py:232` sets `qrexec=True` before `qubes.PostInstall`) **succeeds**, while post-install Fedora/Debian templates, paranoid-restored templates, delegated-`ManagementVM` templates, `AppVM`s, and non-`"1"` values are all **rejected**.
2. **Dead `.lstrip("+-")` removed** from both `on_tag_set_or_remove()` and `on_feature_set_or_remove()`, matching `qubes/ext/admin.py:88,116`; bogus `"+"`/`"-"` test cases removed from `test_000`.
3. **Clean 2-commit split verified:** Commit 1 (`6d27646`) passes `PYTHONPATH=test-packages python3 -m pylint qubeswhonix` (`10.00/10`), `import qubeswhonix`, `black -l80 --check`, `mypy --ignore-missing-imports`, and `setup.py build` on its own; Commit 2 (`48dccef`) contains tests only.
4. **Fresh-clone `git am` replay, packaging, and `style-check` verified:** Replaying `patches/0001-*.patch` and `patches/0002-*.patch` onto `cc2b3689c8e0b1f7776dd377043887e4b9302dff` reproduces bit-for-bit identical Commit 1 tree (`05dc134fe272ae2fffab1d427f4ce358d2e2ea35`) and `HEAD^{tree}` (`721b80eda0878c3632e21af403173fc5746a4d37`); `setup.py install --root=...` installs only `qubeswhonix/__init__.py` and `egg-info`; `style-check --kind commit-msg` and `--kind shape` report `0 failures`.

---

## 2. Git Hygiene, Replay, Build, Test & Style-Check Audit

All verification commands ran read-only against `/tmp/deep-races-20261227/fix-w3-2-03-whonix-tags/repo` and fresh `/tmp/rev-r2-*` scratch clones with `PYTHONDONTWRITEBYTECODE=1`.

| Check | Result | Exact Observed Evidence |
|---|---|---|
| Clean `git status --porcelain=v1 --ignored` (at review start) | **PASS** *(see note)* | Empty output at review start (`22:23Z`); zero `.mypy_cache`, `.pytest_cache`, `__pycache__`, `*.pyc`, `build/`, or `*.egg-info` in `repo/`. *(Note: at `2026-12-27T22:29:29Z`, another concurrent process outside this read-only lane ran `pytest` directly inside `repo/`, creating git-ignored `.pytest_cache/`; tracked commits and trees are completely untouched.)* |
| Author / Committer identity | **PASS** | Both commits (`6d27646`, `48dccef`): `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. |
| Zero trailers (`Co-authored-by` / `Signed-off-by` / etc.) | **PASS** | Verified via `git log --format=%B cc2b3689..HEAD`. |
| Clean 2-commit split | **PASS** | C1 (`6d27646`): `qubeswhonix/__init__.py` + `test-packages/qubes/{exc.py,ext.py,vm/adminvm.py}` (`71+, 4-`); C2 (`48dccef`): `qubeswhonix/tests/{__init__.py,test_whonix.py}` (`124+, 0-`). |
| Fresh `/tmp` clone `git am patches/*.patch` onto `cc2b3689` | **PASS** | `git am` exited `rc=0`; bit-for-bit identical trees: C1 `05dc134fe272ae2fffab1d427f4ce358d2e2ea35`, `HEAD^{tree}` `721b80eda0878c3632e21af403173fc5746a4d37`. |
| Arm 1 (base `cc2b3689` code + HEAD stubs & tests) | **PASS** (expected fail) | `pytest -v -p no:cacheprovider qubeswhonix/tests/test_whonix.py`: `rc=1`, `3 failed in 0.03s` (`test_000`, `test_001`, `test_002`). |
| Arm 2 (**Commit 1 alone**, `6d27646`) | **PASS** | `PYTHONPATH=test-packages python3 -m pylint qubeswhonix`: `rc=0` (`10.00/10`); `PYTHONPATH=test-packages python3 -c 'import qubeswhonix'`: `rc=0`; `black -l80 --check qubeswhonix test-packages`: `rc=0` (`8 files would be left unchanged`); `mypy --ignore-missing-imports qubeswhonix`: `rc=0` (`Success: no issues found in 1 source file`); `python3 setup.py build`: `rc=0`. |
| Arm 3 (`HEAD`, `48dccef`) | **PASS** | `pytest`: `rc=0` (`3 passed in 0.01s`); `unittest`: `rc=0` (`Ran 3 tests ... OK`); `pylint qubeswhonix`: `rc=0` (`10.00/10`); `black -l80 --check qubeswhonix test-packages`: `rc=0` (`10 files would be left unchanged`); `mypy --ignore-missing-imports qubeswhonix`: `rc=0` (`Success: no issues found in 3 source files`); `python3 setup.py build`: `rc=0`. |
| Packaging check (`setup.py install --root=... --no-compile`) | **PASS** | Installs only `qubeswhonix/__init__.py` and `qubeswhonix-4.4.0-py3.12.egg-info/*`; `qubeswhonix/tests/` is NOT installed into site-packages (matches `rpm_spec/qubes-core-admin-addon-whonix.spec.in`). |
| `style-check --kind commit-msg --repo QubesOS/qubes-core-admin-addon-whonix` | **PASS** | C1: `rc=0` (`0 failures, 0 warnings`; INFO subject 32 chars, low INFO S3); C2: `rc=0` (`0 failures, 0 warnings`; INFO subject 43 chars). |
| `style-check --kind shape --base cc2b3689 --repo QubesOS/qubes-core-admin-addon-whonix` | **PASS** (`0 failures`) | `rc=0`, `0 failures, 1 warnings` (`WARN size: 75 changed non-test code lines`, justified under C3.1 by the 4 required security guards + 10 lines of pylint stubs; `INFO test-ratio: 82 test code lines for 29 non-test lines`; `INFO tree: 721b80eda0878c3632e21af403173fc5746a4d37`). |

---

## 3. Real `qubes-core-admin` Template-Install & Adversarial Security Verification

Executed directly against real `qubes-core-admin` (`qubes.vm.templatevm.TemplateVM`, `qubes.vm.appvm.AppVM`, `qubes.vm.adminvm.AdminVM`, `qubes.features.Features`, `qubes.events.Emitter`, `CoreFeatures`, `WindowsFeatures`, `ServicesExtension`, `SupportedFeaturesExtension`) + replayed `qubeswhonix.QubesWhonixExtension`:

1. **Real `qvm-template install whonix-gateway-18` & `whonix-workstation-18` flow (PASS):**
   - Verified `qvm_template_postprocess.py:288` (`app.add_new_vm('TemplateVM', ...)` via `qubesd` from `dom0` -> `qubes/api/admin.py:1734` adds `created-by-dom0`), line 232 (`vm.features['qrexec'] = True`), and `qubes.PostInstall` ordering (`10-qubes-core-agent-features.sh` and `30-whonix-ws.sh` stage keys without `--commit`; `90-qubes-core-agent.sh` runs `qvm-features-request --commit` once).
   - Verified `qubes/events.py:306-315` runs synchronous `QubesWhonixExtension.on_features_request` before asynchronous `CoreFeatures.qubes_features_request`.
   - Observed result on both `whonix-gateway-18` and `whonix-workstation-18` with `qrexec="1"` pre-set: `whonix-gw` / `whonix-ws` set to `"1"`, `whonix-updatevm` added to `vm.tags`, and `CoreFeatures` immediately records `os-distribution="whonix"`, `qubes-agent-version="4.3"`, and `vmexec="1"`.
2. **Post-install template self-promotion blocked (PASS):**
   - Already-initialized `fedora-42-xfce` (and minimal template where `vmexec="0"`, stored as `""` in `Features` while remaining a key in `vm.features`) rejected when subsequently sending `whonix-gw=1` / `whonix-ws=1`.
3. **Paranoid-restored, delegated-`ManagementVM`, and untagged `TemplateVM`s blocked (PASS):**
   - All 7 variants tested with empty `vm.features` (omitted `qrexec`): `created-by-disp-backup-restore` (with `backup-restore-in-progress`, with `restored-from-backup-at-2026-12-27`, and bare), `created-by-mgmtvm`, `created-by-dom0` + `backup-restore-in-progress`, `created-by-dom0` + `restored-from-backup-at-2026-12-27`, and untagged `TemplateVM` — all rejected.
4. **Non-`TemplateVM` and non-`"1"` feature values blocked (PASS):**
   - `AppVM` with `created-by-dom0` and empty features rejected.
   - Values `"0"`, `""`, `"true"`, `"True"`, `" 1"`, `"1 "`, `"2"` all rejected without setting features or `whonix-updatevm`.
5. **Real `admin-permission` dispatch (PASS):**
   - Non-`AdminVM` caller (`mgmtvm`) raises `qubes.exc.PermissionDenied` for `admin.vm.tag.Set`/`.Remove` on all 5 `PROTECTED_TAGS` (`anon-gateway`, `sdwdate-gui-server`, `anon-vm`, `sdwdate-gui-client`, `whonix-updatevm`) and for `admin.vm.feature.Set`/`.Remove` on both `PROTECTED_FEATURES` (`whonix-gw`, `whonix-ws`, including empty-string strip attempts).
   - `AdminVM` (`dom0`) succeeds for all protected tags and features.
   - Non-protected names including leading `+/-` (`work`, `-anon-vm`, `+anon-vm`, `qrexec`, `-whonix-ws`, `+whonix-ws`) are permitted (confirming `.lstrip("+-")` over-blocking is gone).
6. **`set_ws_dispvm()` template hijack guard (PASS):**
   - Non-Whonix `TemplateVM` (`whonix-ws` absent or `""`) keeps its existing `default_dispvm`; Whonix `TemplateVM` (`whonix-ws="1"`) updates `default_dispvm` as intended.

### Non-Blocking Observations (Informational Only)
- **Windows `TemplateVM` edge case:** A `dom0`-created Windows `TemplateVM` (`created-by-dom0`) initialized only via `qubes.NotifyTools` receives `os="Windows"`, `rpc-clipboard="1"`, `gui="1"`, `gui-emulated="1"`, `qrexec="1"`, without Linux's `os-distribution`/`qubes-agent-version`/`vmexec`, so a compromised Windows `TemplateVM` could still call `qubes.FeaturesRequest`. Not a blocker here: Windows templates are not shipped in Qubes 4.3, checking `"os"` unconditionally would race with synchronous `WindowsFeatures` on Linux templates, and removing guest-driven `whonix-*` advertisement altogether belongs in `qvm-template-postprocess`/`template.conf` (out of scope for this repo).
- **Pre-existing upstream bug on `main` (out of scope, C3.8(c)):** `qubeswhonix/__init__.py:178` (unchanged from base `cc2b3689`) calls `template_default_dispvm.features.check_with_template("whonix-ws")` without a `None` default, raising `KeyError` on real `qubes.features.Features` if `whonix-ws` is absent. Correctly not folded into this security PR.

---

## 4. Removal-Only Shape Review on Exact Final `HEAD^{tree}` (`721b80eda0878c3632e21af403173fc5746a4d37`)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   - Diff is `6 files changed, 195 insertions(+), 4 deletions(-)` (`qubeswhonix/__init__.py` `61+/2-`; `test-packages/qubes/{exc.py,ext.py,vm/adminvm.py}` `10+/2-`; `qubeswhonix/tests/{__init__.py,test_whonix.py}` `124+/0-`).
   - Production hunks implement only the four required W3-2-03 security guards (`on_tag_set_or_remove`, `on_feature_set_or_remove`, `set_ws_dispvm` template guard, `on_features_request` setup/restore/value gates) plus the minimum pylint stubs required by CI.
2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing (file and line):**
   - Owner: `QubesWhonixExtension` in `qubeswhonix/__init__.py`.
   - `on_tag_set_or_remove` (`qubeswhonix/__init__.py:46-58`) and `on_feature_set_or_remove` (`qubeswhonix/__init__.py:60-72`) mirror `qubes/ext/admin.py:85-123` with distinct sets (`PROTECTED_TAGS`, `PROTECTED_FEATURES`) and error messages; no redundant helper or repeated computation.
   - `set_ws_dispvm` (`qubeswhonix/__init__.py:177`) adds one predicate to the existing branch.
   - `on_features_request` (`qubeswhonix/__init__.py:304-327`) checks each gate once in order.
   - `style-check --kind shape` reports zero `prod-copy`, `same-stmt`, or `test-copy` warnings.
3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   - Searched `qubeswhonix/__init__.py`, `test-packages/qubes/`, `qubes-core-admin/qubes/ext/{admin.py,core_features.py,windows.py,services.py,supported_features.py}`, `qubes-core-admin/qubes/api/{admin.py,misc.py,__init__.py}`, `qubes-core-admin/qubes/features.py`, and `qubes-core-admin-client/qubesadmin/{tools/qvm_template_postprocess.py,backup/dispvm.py,backup/restore.py}`.
   - Properly reuses `qubes.ext.handler`, `qubes.exc.PermissionDenied`, `qubes.vm.adminvm.AdminVM`, `qubes.vm.templatevm.TemplateVM`, direct `arg in ...` checks matching `qubes/ext/admin.py`, and the repo's `test-packages/qubes/` pylint stub layout.
4. **Hunks, branches, and tests to delete:**
   - **None.** Every Round-1 removal item (`.lstrip("+-")`, broken `qrexec` gate and inaccurate comment, bogus `"+"`/`"-"` test loop, unused stub attributes, extra third commit) has been removed. The sole `style-check --kind shape` warning (`WARN size: 75 changed non-test code lines`) is justified under C3.1 by the four security guards plus minimal pylint stubs, and `test-ratio` (`82` test lines for `29` non-test lines) is INFO only.
5. **Changes beyond the bug:**
   - **None.** `version`, `rpm_spec/qubes-core-admin-addon-whonix.spec.in`, `setup.py`, `.gitlab-ci.yml`, `.pylintrc`, and `qubes-rpc-policy/80-whonix.policy` are untouched.

- **Shape Verdict:** `ship` on exact `HEAD^{tree}` `721b80eda0878c3632e21af403173fc5746a4d37`.
- **Overall Verdict:** `SHIP` (Commit 1 `6d27646c471fb34f7d9241b94ddd7a4610c7b1a4` / tree `05dc134fe272ae2fffab1d427f4ce358d2e2ea35`; Commit 2 `HEAD` `48dccefba8031fc4f5936b8a982402cd81be6648` / `HEAD^{tree}` `721b80eda0878c3632e21af403173fc5746a4d37`).
