# Independent Cross-Family Code & Shape Review (Round 2 Final Sign-off) - W3-3-03 (`QubesOS/qubes-core-qrexec`)

- **Verdict:** **`SHIP`** (shape verdict: **`ship`**)
- **Reviewer:** Gemini 4 Neon (independent cross-family review of Claude Sonnet 5.6 patchset)
- **Date:** 2026-12-27
- **Target Repository (read-only, untouched):** `/tmp/deep-races-20261227/fix-w3-3-03-ask-adminvm-deny/repo`
- **Branch:** `fix/ask-targets-adminvm-deny`
- **Base Commit:** `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`
- **Approved Commits & Exact Tree Hashes:**
  - **Commit 1 (production fix):** `642ba6baae1c788c170a1347391b8234720d87c6`
    - **Commit 1 tree (`HEAD~1^{tree}`):** `a7a3912a6add6c2cd3147787b041dc2fec634352` (exact match to Round-1 approved tree)
  - **Commit 2 (`HEAD`, test commit):** `309af745678385bea20cabf8b773cd01e1555292`
    - **`HEAD^{tree}`:** `55fdbd4e1a5ff938e717ef8f816548544f4e500c`
- **Guide Read:** `qubes-code-quality/references/repos/qubes-core-qrexec.md` (`2026-12-27 UTC`)

---

## Executive Summary

The Round-1 blocking defect in `TC_20_Policy.test_021_collect_targets_for_ask_adminvm_deny` (`qrexec/tests/policy/parser.py`) is fully resolved. Commit 1 (`642ba6baae1c788c170a1347391b8234720d87c6`, tree `a7a3912a6add6c2cd3147787b041dc2fec634352`) is bit-for-bit unchanged from Round 1. Commit 2 (`309af745678385bea20cabf8b773cd01e1555292`, `HEAD^{tree}` `55fdbd4e1a5ff938e717ef8f816548544f4e500c`) replaces the tautological `@adminvm deny` + `@anyvm ask` case with `* * test-vm1 * ask`, adds the `90-default.policy` redirect pattern (`* * test-vm1 @anyvm ask` + `* * @anyvm @default allow target=dom0`), and wraps every case in `self.subTest(deny=deny, ask_rules=ask_rules)`.

Independent verification in fresh `/tmp` scratch clones confirms:
- Exact `git am` replay identity for Commit 1 tree (`a7a3912a6add6c2cd3147787b041dc2fec634352`) and `HEAD^{tree}` (`55fdbd4e1a5ff938e717ef8f816548544f4e500c`).
- Every single `subTest` case in `test_021` (all 5) plus `test_022` fails individually on unmodified base `e0e9458a9e3a` (and on Arm 3 revert of Commit 1) and passes on `HEAD`.
- `AdminVM.expand()` contract (`['@adminvm']`) is preserved.
- `pytest`, `black`, `pylint`, `mypy`, and `style-check` (`--kind commit-msg` and `--kind shape`) all pass with zero regressions and `0 failures, 0 warnings` on `style-check`.

**Verdict: `SHIP` exact tree `55fdbd4e1a5ff938e717ef8f816548544f4e500c`.**

---

## Verification Ledger (Independent Read-Only Audit)

### 1. Commit Hygiene, Tree Identity & Artifact Cleanliness
- **Base commit:** `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` (`HEAD~2`).
- **Commit 1:** `642ba6baae1c788c170a1347391b8234720d87c6`, tree `a7a3912a6add6c2cd3147787b041dc2fec634352` (`qrexec/policy/parser.py`, `+4/-6`). Matches Round-1 approved tree hash exactly.
- **Commit 2 (`HEAD`):** `309af745678385bea20cabf8b773cd01e1555292`, tree `55fdbd4e1a5ff938e717ef8f816548544f4e500c` (`qrexec/tests/policy/parser.py`, `+53`).
- **Author & committer (both commits):** `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`.
- **Forbidden trailers (`Co-authored-by:`, `Signed-off-by:`):** `0` across commits and patch files.
- **Stray bytecode check (`__pycache__` / `*.pyc` / `*.pyo`):**
  - `git ls-files`: `0` matches.
  - `git log --stat e0e9458..HEAD`: `0` matches.
  - Working tree `find "$REPO"`: `0` matches (`git status --ignored --short` shows only gitignored `.mypy_cache/` and `.pytest_cache/`, working tree clean).
  - `patches/` directory (`0001-policy-normalize-dom0-targets-before-ask-rule-subtra.patch`, `0002-tests-cover-dom0-alias-deny-rules-in-ask-prompts.patch`): `0` matches.
- **Fresh `/tmp` `git am` replay:**
  - Applying `patches/0001-*.patch` onto `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` produced tree `a7a3912a6add6c2cd3147787b041dc2fec634352` == `HEAD~1^{tree}` (**EXACT match**). Standalone Commit 1 `pytest -q qrexec/tests/policy/parser.py`: `108 passed` (exit `0`).
  - Applying `patches/0002-*.patch` on top produced tree `55fdbd4e1a5ff938e717ef8f816548544f4e500c` == `HEAD^{tree}` (**EXACT match**).

### 2. Per-`subTest` Individual Failure on Base vs Pass on HEAD & 3-Arm Proof
All runs executed with `PYTHONDONTWRITEBYTECODE=1` in fresh `/tmp` clones.

#### Per-subcase verification (both `targets_for_ask` and `handle_user_response(True, "dom0")`)

| Subcase | Arm 1: Base `e0e9458` + patch 0002 | Arm 2: Replayed `HEAD` (`55fdbd4e`) | Arm 3: `HEAD` with Commit 1 reverted |
|---|---|---|---|
| `subTest 1`: `@adminvm deny` + `* * test-vm1 * ask` | **FAIL** (`dom0_in_targets=True`, `ALLOW(target=dom0)`) | **PASS** (`dom0_in_targets=False`, `AccessDenied`) | **FAIL** (`dom0` found) |
| `subTest 2`: `@adminvm deny` + `@anyvm ask` + `allow target=dom0` | **FAIL** (`dom0_in_targets=True`, `ALLOW(target=dom0)`) | **PASS** (`dom0_in_targets=False`, `AccessDenied`) | **FAIL** (`dom0` found) |
| `subTest 3`: `dom0 deny` + `@adminvm ask` / `@anyvm ask` | **FAIL** (`dom0_in_targets=True`, `ALLOW(target=dom0)`) | **PASS** (`dom0_in_targets=False`, `AccessDenied`) | **FAIL** (`dom0` found) |
| `subTest 4`: `uuid:00000000-0000-0000-0000-000000000000 deny` + `@adminvm ask` / `@anyvm ask` | **FAIL** (`dom0_in_targets=True`, `ALLOW(target=dom0)`) | **PASS** (`dom0_in_targets=False`, `AccessDenied`) | **FAIL** (`dom0` found) |
| `subTest 5`: `@type:AdminVM deny` + `@adminvm ask` / `@anyvm ask` | **FAIL** (`dom0_in_targets=True`, `ALLOW(target=dom0)`) | **PASS** (`dom0_in_targets=False`, `AccessDenied`) | **FAIL** (`dom0` found) |
| Positive control (no deny, `@adminvm ask` / `@anyvm ask`) | `dom0_in_targets=True`, `target=dom0` | **PASS** (`dom0_in_targets=True`, `target=dom0`) | `dom0_in_targets=True` |
| `test_022_compat40_adminvm_deny` (`!compat-4.0`) | **FAIL** (`dom0` in `{'dom0', 'test-vm2'}`) | **PASS** (`dom0_in_targets=False`) | **FAIL** (`dom0` in `{'test-vm2', 'dom0'}`) |

- **Arm 1 (`python3 -m unittest -v` on `TC_20_Policy.test_021...` & `test_022...`):** `Ran 2 tests ... FAILED (failures=6)` (exit `1`) - all 5 subTests + `test_022` failed individually.
- **Arm 1 (`pytest -vv -rA` targeted):** `2 failed, 108 deselected` (exit `1`).
- **Arm 2 (replayed `HEAD`, `unittest -v` + `pytest -vv -rA` targeted):** `Ran 3 tests ... OK` / `3 passed, 107 deselected` (including `TC_00_VMToken::test_021_Target_expand`, exit `0`).
- **Arm 3 (`git revert --no-edit HEAD~1` on replayed `HEAD`, `unittest -v`):** `Ran 2 tests ... FAILED (failures=6)` (exit `1`) - all 5 subTests + `test_022` fail again.

### 3. `AdminVM.expand()` Contract & Full Test Suite
- **`AdminVM.expand()` contract:**
  - `TC_00_VMToken::test_021_Target_expand`: **PASSED**.
  - Direct check on replayed `HEAD`: `list(parser.AdminVM("@adminvm").expand(system_info=tc.system_info)) == ['@adminvm']` and `list(parser.Target("@adminvm").expand(system_info=tc.system_info)) == ['@adminvm']`.
- **Full `qrexec/tests/policy/parser.py` (`pytest -q`):** `110 passed` (exit `0`).
- **Full `qrexec/tests` suite (`SKIP_SOCKET_TESTS=1 pytest -q -o 'python_files=*.py' qrexec/tests`):**
  - Unfiltered collection hits the exact same 4 pre-existing missing-dependency errors on both base and `HEAD` (`qrexec/tests/gtkhelpers.py` and `qrexec/tests/rpcconfirmation.py` lack `gi.events`/`gbulb`; `qrexec/tests/server.py` and `qrexec/tests/tools/qrexec_policy_daemon.py` lack `pytest_asyncio`).
  - Excluding those 4 pre-existing missing-dependency modules:
    - Base `e0e9458`: `174 passed, 134 skipped, 16 warnings` (exit `0`).
    - Replayed `HEAD`: `176 passed, 134 skipped, 16 warnings` (exit `0`).

### 4. Linters, Static Typing & `style-check`
- **`black -l80 --check --diff qrexec`:** `43 files would be left unchanged` (exit `0`).
- **`pylint qrexec/policy/parser.py`:** `10.00/10` (`0` convention, `0` refactor, `0` warning, `0` error; exit `0`).
- **`pylint qrexec` (base vs replayed `HEAD`):** identical `9.99/10` (exit `4`) with the same 2 pre-existing warnings (`qrexec/tools/qrexec_policy_exec.py:154 broad-exception-caught`, `qrexec/tools/qubes_policy_admin.py:38 invalid-envvar-default`); zero new messages.
- **`mypy qrexec/policy/parser.py` and `mypy qrexec/tests/policy/parser.py` (base vs replayed `HEAD`):** identical `13` pre-existing errors (`diff -u` shows only a `-2` line-number shift on lines `2183..2186 -> 2181..2184` below the production hunk); zero new errors.
- **`style-check --kind commit-msg --repo QubesOS/qubes-core-qrexec`:**
  - Commit 1: `INFO subject: 58 characters; QubesOS/qubes-core-qrexec subjects: median 41, p90 56` -> **`result: 0 failures, 0 warnings`** (exit `0`).
  - Commit 2: `INFO subject: 49 characters; QubesOS/qubes-core-qrexec subjects: median 41, p90 56` -> **`result: 0 failures, 0 warnings`** (exit `0`).
- **`style-check --kind shape --repo QubesOS/qubes-core-qrexec --base e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` (identical on both target repo and replayed clone):**
  - `INFO tree: 55fdbd4e1a5ff938e717ef8f816548544f4e500c`
  - `INFO size: 10 changed non-test code lines (above 30 needs a written reason, C3.1)`
  - `INFO test-ratio: 29 test code lines for 4 non-test lines`
  - **`result: 0 failures, 0 warnings`** (exit `0`).

---

## Removal-Only Shape Review (`qubes-code-quality` C5.5) on Final `HEAD^{tree}` `55fdbd4e1a5ff938e717ef8f816548544f4e500c`

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   - Yes. Commit 1 (`qrexec/policy/parser.py`, `+4/-6`, net `-2` lines) normalizes `is_dom0(target_name)` to `"dom0"` inside `AbstractPolicy.collect_targets_for_ask()` before set subtraction/addition and deletes the now-obsolete post-loop `@adminvm` rewrite, preserving `AdminVM.expand() == ["@adminvm"]`. Commit 2 (`qrexec/tests/policy/parser.py`, `+53`, 29 code lines) adds focused regression coverage in the existing `TC_20_Policy` class for every dom0-alias deny/redirect direction, the positive allowed-dom0 control, and `!compat-4.0`.
2. **Owner of the state and every place in the diff computing, filtering, or scheduling the same thing:**
   - State owner: `AbstractPolicy.collect_targets_for_ask()` (`qrexec/policy/parser.py:1890-1953`).
   - Verified via `git grep -n '\.expand(' -- 'qrexec/' ':!qrexec/tests/'`: `qrexec/policy/parser.py:1913` is the sole `.expand()` caller in all non-test code.
   - Duplication counts (`C3.7`): `is_dom0` in `qrexec/policy/parser.py` changes `10 -> 11` (+1, consolidating the ad-hoc post-loop `"@adminvm"` check into the single expansion loop); `"@adminvm"` in `qrexec/policy/parser.py` changes `10 -> 8` (-2). Zero duplicated logic in production or test code.
3. **Existing helper, constant, or fixture reused, and what was searched:**
   - Searched all non-test files under `qrexec/` for `.expand(`, and `qrexec/tests/` for `subTest` and f-string conventions.
   - Production reuses `uuid_to_name()` (`qrexec/utils.py`) and `is_dom0()` (`qrexec/policy/parser.py:247`).
   - Tests reuse existing `TC_20_Policy`, `self.gen_req()`, `self.system_info`, `parser.StringPolicy`, `parser.Request`, `exc.AccessDenied`, and the file's existing `self.subTest()` and f-string idioms.
4. **Hunks, branches, and tests to delete:**
   - None. Every hunk in Commit 1 (`+4/-6`) and every test case in Commit 2 (`+53`) is minimal, non-tautological, and independently verified to fail without the fix and pass with it.
5. **Changes beyond the bug:**
   - None. No unrelated reformatting, no version/changelog/packaging changes, no public API break.

- **Shape verdict:** **`ship`** (`HEAD^{tree}` `55fdbd4e1a5ff938e717ef8f816548544f4e500c`).
