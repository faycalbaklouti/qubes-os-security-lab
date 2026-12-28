# Independent Cross-Family Code & Shape Review (Removal-Only) — W5-3-01

- **Verdict:** `SHIP`
- **Shape Review Verdict:** `ship`
- **Reviewer:** Gemini 4 Neon (independent cross-family review)
- **Date:** 2026-12-28
- **Repository:** `/tmp/deep-races-20261227/fix-w5-3-01-kicksecure/repo` (`QubesOS/qubes-core-admin-addon-kicksecure`, read-only verified)
- **Branch:** `fix/protect-kicksecure-feature`
- **Base (`origin/main`):** `a889f1999fff7f2df297dab444fa265da4e5ffe4`
- **Exact Reviewed Commits & Tree Hashes (Clean 2-Commit Split):**
  - Commit 1 (`HEAD~1`, production fix + minimal CI/pylint stubs, zero test files): `07bd2240535d04202652075c0c739478f8ad2541` (`Protect Kicksecure tags and features`)
    - **`HEAD~1^{tree}`:** `36ec67518158cdf884ebeeafb7dddb960e6274cb`
  - Commit 2 (`HEAD`, tests only): `0a1b21bf3e07d0adbf48d89e254cfe7f642cdf03` (`Add tests for Kicksecure tag and feature guards`)
    - **`HEAD^{tree}`:** `5bcb1ee388bcc731426ab8aba52318642566b28f`

---

## 1. Executive Summary

`SHIP`. Both commits on `origin/main..HEAD` are minimal, idiomatic, properly split, clean against CI and `style-check` (`0 FAIL`), and verified against real `qubes-core-admin` and `qubes-core-admin-addon-whonix` internals:

1. **Strict 2-commit split verified:** Commit 1 (`07bd2240535d04202652075c0c739478f8ad2541`, tree `36ec67518158cdf884ebeeafb7dddb960e6274cb`) contains only `qubeskicksecure/__init__.py` (`+51/-1`) and the minimal `test-packages/qubes/` stubs needed by `pylint` and module import (`exc.py`, `ext.py`, `vm/adminvm.py`, `+10/-2`), with zero test files. Commit 2 (`0a1b21bf3e07d0adbf48d89e254cfe7f642cdf03`, tree `5bcb1ee388bcc731426ab8aba52318642566b28f`) contains only `qubeskicksecure/tests/__init__.py` and `qubeskicksecure/tests/test_kicksecure.py` (`+109/-0`). Each commit builds and passes lint/tests independently.
2. **All security boundaries and edge cases verified:** `on_tag_set_or_remove` and `on_feature_set_or_remove` match `qubes/ext/admin.py` and `qubes-core-admin-addon-whonix#34` exactly (`arg in PROTECTED_*` with `not isinstance(vm, qubes.vm.adminvm.AdminVM)` raising `qubes.exc.PermissionDenied`). `on_features_request` allows fresh `dom0`-created `qvm-template install` `PostInstall` (verified with real `qubes.events.Emitter.fire_event_async` where synchronous `QubesKicksecureExtension.on_features_request` runs before async `CoreFeatures.qubes_features_request` while `qrexec` is pre-set) while rejecting non-`TemplateVM`s, non-`created-by-dom0` templates, restoring/restored templates (`backup-restore-in-progress`, `restored-from-backup-*`), already-initialized templates (`os-distribution`, `qubes-agent-version`, `vmexec`, including `vmexec=False` stored as `""`), and all non-`"1"` feature values.
3. **Zero `style-check` failures:** `style-check --kind commit-msg` passes with `0 failures, 0 warnings` on both commits, and `style-check --kind shape` passes with `0 failures, 1 warnings` (`WARN size: 64 changed non-test code lines`, justified under C3.1 by the two permission handlers, hardened `features-request` gate, and minimal pylint stubs).

---

## 2. Independent Build, Test, Lint & Style-Check Verification

All checks ran read-only against `/tmp/deep-races-20261227/fix-w5-3-01-kicksecure/repo` and fresh `git archive` exports in `/tmp` with `PYTHONDONTWRITEBYTECODE=1`.

| Check | Result | Exact Observed Output |
|---|---|---|
| Repo working tree (`git status --porcelain=v1 --ignored`) | **PASS** | Empty before and after review (no untracked or ignored build/cache files). |
| Author / committer identity & trailers | **PASS** | Both commits: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`; zero `Co-authored-by` or `Signed-off-by` trailers. |
| Commit 1 (`HEAD~1`, `07bd2240`) file list | **PASS** | `M qubeskicksecure/__init__.py` (`51/1`), `A test-packages/qubes/exc.py` (`2/0`), `M test-packages/qubes/ext.py` (`6/2`), `A test-packages/qubes/vm/adminvm.py` (`2/0`). Zero test files. |
| Commit 2 (`HEAD`, `0a1b21bf`) file list | **PASS** | `A qubeskicksecure/tests/__init__.py` (`0/0`), `A qubeskicksecure/tests/test_kicksecure.py` (`109/0`). Tests only. |
| Arm 1 (Base `origin/main` `a889f199` + `HEAD` stubs & tests) | **PASS** (expected fail) | `unittest`: `rc=1`, `Ran 3 tests in 0.002s — FAILED (failures=1, errors=4)`; `pytest`: `rc=1`, `2 failed, 1 passed in 0.02s` (`test_000` missing handlers, `test_002` accepts untrusted template). |
| Arm 2 (Commit 1 alone, `HEAD~1`, tree `36ec67518158cdf884ebeeafb7dddb960e6274cb`) | **PASS** | `.gitlab-ci.yml` pylint (`PYTHONPATH=test-packages python3 -m pylint qubeskicksecure`): `rc=0`, `10.00/10` (0 messages); `import qubeskicksecure`: `rc=0`; `black -l80 --check qubeskicksecure test-packages`: `rc=0` (`7 files would be left unchanged`); `mypy --ignore-missing-imports qubeskicksecure`: `rc=0` (`Success: no issues found in 1 source file`); `python3 setup.py build`: `rc=0`. |
| Arm 3 (Commit 2 / `HEAD`, tree `5bcb1ee388bcc731426ab8aba52318642566b28f`) | **PASS** | `unittest -v`: `rc=0`, `Ran 3 tests in 0.000s — OK`; `pytest -v -p no:cacheprovider`: `rc=0`, `3 passed in 0.01s`; `.gitlab-ci.yml` pylint (`PYTHONPATH=test-packages python3 -m pylint qubeskicksecure`): `rc=0`, `10.00/10` (0 messages; `.pylintrc` has `ignore=tests`); `black -l80 --check qubeskicksecure test-packages`: `rc=0` (`9 files would be left unchanged`); `mypy --ignore-missing-imports qubeskicksecure`: `rc=0` (`Success: no issues found in 3 source files`); `python3 setup.py build`: `rc=0`. |
| Packaging (`setup.py install --skip-build --no-compile --root=...`) | **PASS** | Installs only `qubeskicksecure/__init__.py` and `qubeskicksecure-4.3.2-py3.12.egg-info/*`; `qubeskicksecure/tests/` is excluded by `setup.py` `packages=('qubeskicksecure',)` and matches `rpm_spec/qubes-core-admin-addon-kicksecure.spec.in`. |
| `style-check --kind commit-msg --repo QubesOS/qubes-core-admin-addon-kicksecure` | **PASS** | Commit 1: `rc=0`, `0 failures, 0 warnings` (subject 36 chars, low INFO S3); Commit 2: `rc=0`, `0 failures, 0 warnings` (subject 47 chars). |
| `style-check --kind shape --git ... --base origin/main --repo QubesOS/qubes-core-admin-addon-kicksecure` | **PASS** | `rc=0`, `0 failures, 1 warnings`: `INFO tree: 5bcb1ee388bcc731426ab8aba52318642566b28f`, `WARN size: 64 changed non-test code lines` (justified under C3.1), `INFO test-ratio: 68 test code lines for 27 non-test lines`. |

---

## 3. Edge-Case Audit Against Real `qubes-core-admin` & `qubes-core-admin-addon-whonix`

Independently inspected `qubes-core-admin` (`qubes/api/__init__.py`, `qubes/api/admin.py`, `qubes/api/misc.py`, `qubes/events.py`, `qubes/ext/__init__.py`, `qubes/ext/admin.py`, `qubes/ext/core_features.py`, `qubes/features.py`, `qubes/vm/*.py`), `qubes-core-admin-client` (`qubesadmin/tools/qvm_template_postprocess.py`, `qubesadmin/backup/dispvm.py`), `qubes-core-agent-linux` (`misc/qvm-features-request`), and `qubes-core-admin-addon-whonix` (PR `#34`), and ran a 7-group live-class replay against real `qubes.events.Emitter`, `Features`, `Tags`, `AdminVM`, `TemplateVM`, `AppVM`, `StandaloneVM`, `CoreFeatures`, `WindowsFeatures`, `ServicesExtension`, `SupportedFeaturesExtension`, `QubesWhonixExtension`, and `QubesKicksecureExtension` (all 7 groups `PASS`, `rc=0`):

1. **`admin-permission:admin.vm.feature.Set` and `Remove` (`kicksecure`):**
   - Verified `qubes/api/__init__.py:322` fires `admin-permission:<method>` on `self.src` (`LocalVM` subclass for all local callers, including `AdminVM(LocalVM)`), with `arg=self.arg`, `dest=self.dest`, and `value=value` (for `Set`, `qubes/api/admin.py:1559`), after `_validate_feature_name(self.arg)` (`qubes/api/admin.py:105-115`).
   - Non-`AdminVM` callers (`AppVM`, `TemplateVM`, etc.) raising `qubes.exc.PermissionDenied` for `arg == "kicksecure"` on both `Set` (with `"1"`, `"0"`, and empty-string `""` payloads) and `Remove` — verified.
   - `AdminVM` (`dom0`) passes for both `Set` and `Remove` — verified.
   - Non-protected features (`"qrexec"`, `"+kicksecure"`, `"-kicksecure"`, `"kicksecure-extra"`) pass without over-blocking — verified.
2. **`admin-permission:admin.vm.tag.Set` and `Remove` (`sdwdate-gui-client`):**
   - Verified `qubes/api/admin.py:835-854` runs `Tags.validate_tag(self.arg)` (`[a-zA-Z0-9_-]+`) before `fire_event_for_permission()`.
   - Non-`AdminVM` callers raise `qubes.exc.PermissionDenied` for `arg == "sdwdate-gui-client"` on both `Set` and `Remove`; `AdminVM` and unrelated tags (`"work"`, `"sdwdate-gui-client-extra"`) pass — verified.
   - Verified simultaneous registration with `QubesWhonixExtension` (PR `#34`): both handlers run without conflict (`AdminVM` passes both; non-`AdminVM` raises `PermissionDenied`), and keeping the handler in `qubeskicksecure` keeps `sdwdate-gui-client` protected even when deployed before `qubes-core-admin-addon-whonix#34`.
3. **`on_features_request` gates:**
   - **Fresh `qvm-template install kicksecure-*` (`qubes.PostInstall`):** Verified `qvm_template_postprocess.py:232,288,346-353` creates a `TemplateVM` from `dom0` (adding `created-by-dom0` at `qubes/api/admin.py:1734`), sets `vm.features['qrexec'] = True`, never imports `os-distribution`/`qubes-agent-version`/`vmexec`, and runs `qubes.PostInstall`. In `qubes/events.py:296-302`, synchronous `QubesKicksecureExtension.on_features_request` runs before asynchronous `CoreFeatures.qubes_features_request` during the single `qvm-features-request --commit` (`90-qubes-core-agent.sh`), so fresh `kicksecure="1"` succeeds (`vm.features["kicksecure"] == "1"`, `vm.tags` unchanged) and `CoreFeatures` immediately records `os-distribution`, `qubes-agent-version`, and `vmexec`.
   - **Already-initialized templates (`os-distribution`, `qubes-agent-version`, `vmexec`):** Subsequent `features-request` calls from Fedora/Debian/minimal templates (including `vmexec=False`, which `qubes.features.Features.__setitem__` stores as `""` while remaining present for `in vm.features`) are rejected.
   - **Non-`TemplateVM`, non-`created-by-dom0`, and restore tags (`backup-restore-in-progress`, `restored-from-backup-*`):** `AppVM`, `StandaloneVM`, untagged `TemplateVM`, `created-by-disp-backup-restore`, `created-by-mgmtvm`, `created-by-dom0` + `backup-restore-in-progress`, and `created-by-dom0` + `restored-from-backup-*` (matching `qubesadmin/backup/dispvm.py:136,264-272`) are all rejected even when `vm.features` is empty.
   - **Value check (`== "1"`) and no-clear invariant:** `"0"`, `""`, `"true"`, `"True"`, `" 1"`, `"1 "`, `"2"`, `"yes"`, and missing `"kicksecure"` are all ignored; an already-set `kicksecure="1"` template cannot clear itself via `"0"` or `""`.
   - **Existing `apply_tags` behavior:** Verified `apply_tags` continues to add `sdwdate-gui-client` for Kicksecure-based AppVMs, discard it on retemplate to non-Kicksecure, and leave Whonix-based qubes untouched.

---

## 4. Five Removal-Only Shape Questions on Exact `HEAD^{tree}` (`5bcb1ee388bcc731426ab8aba52318642566b28f`)

1. **(a) Owner of state:**
   - `QubesKicksecureExtension` in `qubeskicksecure/__init__.py` is the single owner of the `kicksecure` template feature and Kicksecure's `sdwdate-gui-client` policy tag lifecycle (`apply_tags`, `on_features_request`, `on_domain_add`, `on_domain_load`, `on_property_set_template`). Both untrusted boundaries (`admin-permission` and `features-request`) are enforced directly in this owner.
2. **(b) Duplicated logic:**
   - None. `on_tag_set_or_remove` (`qubeskicksecure/__init__.py:36-48`) and `on_feature_set_or_remove` (`qubeskicksecure/__init__.py:50-62`) mirror `qubes/ext/admin.py:85-123` and `qubeswhonix/__init__.py:46-72` with distinct protected sets (`PROTECTED_TAGS`, `PROTECTED_FEATURES`), events, and error messages. `on_features_request` (`qubeskicksecure/__init__.py:88-111`) evaluates each gate once with early returns. `style-check --kind shape` reports zero `prod-copy`, `same-stmt`, or `test-copy` warnings.
3. **(c) Existing helpers, constants, and fixtures reused:**
   - Searched `qubeskicksecure/__init__.py`, `test-packages/qubes/`, `qubes-core-admin/qubes/ext/admin.py`, `qubes/api/{__init__.py,admin.py,misc.py}`, `qubes/events.py`, `qubes/features.py`, and sibling `qubes-core-admin-addon-whonix`. Properly reuses `qubes.ext.handler`, `qubes.exc.PermissionDenied`, `qubes.vm.adminvm.AdminVM`, `qubes.vm.templatevm.TemplateVM`, direct `arg in ...` checks, and the repository's `test-packages/qubes/` stub layout.
4. **(d) Anything removable or over-engineered:**
   - **No blocking items to remove.** All production hunks (`qubeskicksecure/__init__.py` `+51/-1`) and `test-packages/qubes/` stubs (`+10/-2`) are minimal and necessary. `WARN size: 64 changed non-test code lines` in `style-check --kind shape` is justified under C3.1 by the two permission handlers, the four `on_features_request` gates, and the 10 lines of core-admin stubs needed for CI pylint and imports.
   - *Non-blocking nit (informational only):* In `qubeskicksecure/tests/test_kicksecure.py:10-27`, `FakeFeatures.check_with_template` and `FakeVM.name` / `FakeTemplateVM.name` (5 lines carried over from sibling `test_whonix.py`) are not exercised by the three unit tests; harmless and well under `test-ratio` (`68` test code lines, `INFO` only).
5. **(e) Any change beyond the bug:**
   - **None.** `version`, `rpm_spec/qubes-core-admin-addon-kicksecure.spec.in`, `setup.py`, `.gitlab-ci.yml`, `.pylintrc`, `Makefile`, `README.md`, and all existing tagging methods (`apply_tags`, `on_domain_add`, `on_domain_load`, `on_property_set_template`) are untouched.

---

## 5. Final Verdict & Recorded Tree Hashes

- **Verdict:** `SHIP`
- **Shape Verdict:** `ship`
- **`origin/main`:** `a889f1999fff7f2df297dab444fa265da4e5ffe4`
- **Commit 1 (`HEAD~1`):** `07bd2240535d04202652075c0c739478f8ad2541` — **`HEAD~1^{tree}`:** `36ec67518158cdf884ebeeafb7dddb960e6274cb`
- **Commit 2 (`HEAD`):** `0a1b21bf3e07d0adbf48d89e254cfe7f642cdf03` — **`HEAD^{tree}`:** `5bcb1ee388bcc731426ab8aba52318642566b28f`
