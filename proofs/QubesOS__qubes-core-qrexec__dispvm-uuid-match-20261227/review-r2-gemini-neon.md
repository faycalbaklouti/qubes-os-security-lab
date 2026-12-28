# Independent Cross-Family Code & Shape Review (Round 2 Final Sign-off) - W3-3-02

- **Verdict:** `SHIP`
- **Shape Sub-verdict:** `ship` (on exact `HEAD^{tree}` `16cfb843f3b1696a9c6ea7413064d81637ae468a`)
- **Reviewer:** Gemini 4 Neon (independent cross-family code and removal-only shape review; read-only against target repo)
- **Writer:** Claude Sonnet 5.6
- **Date:** 2026-12-27
- **Repository:** `QubesOS/qubes-core-qrexec` (`/tmp/deep-races-20261227/fix-w3-3-02-dispvm-uuid/repo`, unmodified)
- **Guide read:** `qubes-core-qrexec` (`2026-12-27 UTC`)

## Reviewed Commits & Exact Tree Hashes

| Role | Commit Hash | Tree Hash | Subject |
|---|---|---|---|
| Base (`origin/main`) | `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` | `91aeb9e1215c33073f19b513241135b1c946d93f` | Merge remote-tracking branch 'origin/pr/262' |
| Commit 1 (prod) | `8dcc0ebeb0e96b083ab7c0a0fa8f6bf0b53e7ee2` | `738a3033cbe78d3d1e4c0c858b550e2e32e60543` | `policy: match @dispvm:uuid rules against @dispvm targets` |
| Commit 2 (`HEAD`, tests) | `80a8e59df397b0636939b6ec7e214818475224e7` | `16cfb843f3b1696a9c6ea7413064d81637ae468a` | `tests: cover @dispvm:uuid rules matching @dispvm targets` |

Both Round-1 blocking findings are cleanly resolved with zero regressions, exact patch replay, clean lint/type/style checks, and minimal removal-only shape on `HEAD^{tree}` `16cfb843f3b1696a9c6ea7413064d81637ae468a`.

---

## Resolution of Round-1 Blockers

### 1. `mypy` type regression in Commit 1 (`qrexec/policy/parser.py:645`) - RESOLVED

- `DispVMTemplate.match()` now annotates `other: Optional[str]`, matching the contravariant override already used by `AdminVM.match()` at `qrexec/policy/parser.py:510` against `VMToken.match()`.
- Verified in fresh scratch clones:
  - Base (`e0e9458a9e3a`): `Found 42 errors in 9 files (checked 22 source files)`
  - Commit 1 (`8dcc0ebe`): `Found 42 errors in 9 files (checked 22 source files)`
  - `HEAD` (`80a8e59d`): `Found 42 errors in 9 files (checked 22 source files)`
  - Line-by-line unified diff of `mypy qrexec` output vs base shows only the `-9` line-number shift in `qrexec/policy/parser.py` (**0 new errors**, **0 altered diagnostics**).

### 2. Non-discriminating SubTest 5 (`test-no-dvm`) in Commit 2 (`qrexec/tests/policy/parser.py:1883-1914`) - RESOLVED

- `TC_40_evaluate.test_056_eval_dispvm_uuid_rule_above_anyvm` now explicitly asserts `self.assertEqual(policy.find_matching_rule(req), policy.rules[expected_rule])` across all 5 subtests before `policy.evaluate(req)`, and removes the Round-1 ad-hoc `expected_target` ternary and redundant `expected` action string.
- SubTest 5 (`("deny", "test-no-dvm", match_uuid, 1, None)`) asserts `policy.find_matching_rule(req) == policy.rules[1]` (confirming Rule 0 neither crashes nor falsely matches `default_dispvm=None`) and `with self.assertRaises(exc.AccessDenied): policy.evaluate(req)`.
- Independently mutation-tested in a scratch clone: monkey-patching `DispVMTemplate.match()` to falsely return `True` for `source == "test-no-dvm"` causes SubTest 5 to fail immediately (`AssertionError: <Rule ... source='test-no-dvm' target='@dispvm:uuid:f3e538bd-...' action=<Deny>> != <Rule ... source='@anyvm' target='@dispvm' action=<Allow ...>>`).

---

## Verification Ledger (All Commands Run Independently in Fresh `/tmp` Scratch Clones)

### 1. Target Repo Hygiene & Metadata (Read-Only)
- `git status -s`: empty (clean working tree; `--ignored` lists only gitignored `.mypy_cache/` and `.pytest_cache/`).
- `__pycache__` / `*.pyc` / `*.pyo` check (`find` on working tree and `git ls-files`): `[]` (ZERO tracked, committed, or working-tree bytecode files).
- Clean 2-commit split on `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`:
  - Commit 1 (`8dcc0ebeb0e96b083ab7c0a0fa8f6bf0b53e7ee2`): `qrexec/policy/parser.py` only (`2 insertions(+), 11 deletions(-)`).
  - Commit 2 (`80a8e59df397b0636939b6ec7e214818475224e7`): `qrexec/tests/policy/parser.py` only (`33 insertions(+)`).
- Author & Committer (both commits): `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`.
- Trailers (`Co-authored-by`, `Signed-off-by`, `Reviewed-by`): ZERO in commits and patch files.

### 2. Fresh Scratch Clone `git am` Replay & Exact Tree Verification
- Replayed `patches/0001-policy-match-dispvm-uuid-rules-against-dispvm-target.patch` and `patches/0002-tests-cover-dispvm-uuid-rules-matching-dispvm-target.patch` onto `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`: `git am --quiet` exited `0`.
- Replayed Commit 1 tree: `738a3033cbe78d3d1e4c0c858b550e2e32e60543` -> **EXACT MATCH** with `HEAD~1^{tree}`.
- Replayed `HEAD` tree: `16cfb843f3b1696a9c6ea7413064d81637ae468a` -> **EXACT MATCH** with `HEAD^{tree}`.

### 3. 3-Arm Test Verification (C4.2) & Individual SubTest Probe

Ran `python3 -m unittest -v qrexec.tests.policy.parser.TC_40_evaluate.test_056_eval_dispvm_uuid_rule_above_anyvm` across all arms:

| Arm | State | Result | Details |
|---|---|---|---|
| Arm 1 (pre-fix) | Base `e0e9458a` + Commit 2 test only | **FAIL** (`rc=1`, `failures=3`) | Cases 1, 2, 3 (`deny`/`ask`/`allow` on `test-vm3` + `match_uuid`) fail `find_matching_rule(req) == policy.rules[0]`; Cases 4 & 5 pass non-match guards (`rules[1]`) |
| Arm 2 (prod only) | Commit 1 `8dcc0ebe` alone | **PASS** (`rc=0`) | Full non-socket pytest suite: `174 passed, 134 skipped` (matches unmodified base `174 passed, 134 skipped`) |
| Arm 3 (full fix) | `HEAD` `80a8e59d` (Commit 1 + Commit 2) | **PASS** (`rc=0`, `OK`) | All 5 subtests pass (`rules[0]` for Cases 1-3, `rules[1]` for Cases 4-5); full non-socket pytest suite: `175 passed, 134 skipped` (+1 test, 0 regressions) |
| Arm 4 (reverted fix) | `HEAD` with Commit 1 reverted (`git revert --no-commit HEAD~1`) | **FAIL** (`rc=1`, `failures=3`) | Fails on exact same 3 regression cases (Cases 1, 2, 3) |

Per-subtest verification on `HEAD`:
- Case 1 (`deny`, `test-vm3`, `match_uuid`): `find_matching_rule` -> `rules[0]`; `evaluate` -> `AccessDenied('denied by policy __main__[in-memory]:1')`.
- Case 2 (`ask`, `test-vm3`, `match_uuid`): `find_matching_rule` -> `rules[0]`; `evaluate` -> `AskResolution(rule=rules[0])`.
- Case 3 (`allow`, `test-vm3`, `match_uuid`): `find_matching_rule` -> `rules[0]`; `evaluate` -> `AllowResolution(rule=rules[0], target='@dispvm:default-dvm')`.
- Case 4 (`deny`, `test-vm3`, `mismatch_uuid`): `find_matching_rule` -> `rules[1]`; `evaluate` -> `AllowResolution(rule=rules[1], target='@dispvm:default-dvm')`.
- Case 5 (`deny`, `test-no-dvm`, `match_uuid`): `find_matching_rule` -> `rules[1]`; `evaluate` -> `AccessDenied("policy define 'allow' action to @dispvm at __main__[in-memory]:2 but no DispVM base is set for this VM")`.

### 4. Full Non-Socket Pytest Suite, Linters, Adversarial Matrix & `style-check`
- **Full runnable non-socket pytest suite** (`SKIP_SOCKET_TESTS=1 python3 -m pytest -o python_files=*.py -q --ignore=qrexec/tests/gtkhelpers.py --ignore=qrexec/tests/rpcconfirmation.py --ignore=qrexec/tests/server.py --ignore=qrexec/tests/tools/qrexec_policy_daemon.py qrexec/tests`):
  - Base (`e0e9458a`): `174 passed, 134 skipped` (`rc=0`)
  - Commit 1 (`8dcc0ebe`): `174 passed, 134 skipped` (`rc=0`)
  - `HEAD` (`80a8e59d`): `175 passed, 134 skipped` (`rc=0`)
  - Pre-existing environment skips/collection blocks (identical on unmodified base): `gtkhelpers.py`, `rpcconfirmation.py`, `server.py`, `tools/qrexec_policy_daemon.py` (`gi`/`gbulb` and `pytest_asyncio` absent on host) and `SKIP_SOCKET_TESTS=1`.
- **`mypy qrexec`:** `42 errors in 9 files` on base, Commit 1, and `HEAD` (**0 new errors**).
- **`pylint qrexec/policy/parser.py`:** `10.00/10` (`rc=0`, 0 messages; statements analyzed `856 -> 853`).
- **`pylint qrexec`:** Identical diagnostics to base (`rc=4`, pre-existing `9.99/10 < 10` fail-under threshold; 0 new warnings; statements analyzed `2654 -> 2651`).
- **`black -l80 --check --diff qrexec`:** `rc=0` on base, Commit 1, and `HEAD` (`43 files would be left unchanged`).
- **24-case adversarial `DispVMTemplate.match()` matrix** (named source, `uuid:` source with `patch_system_info(_SYSTEM_INFO)`, mismatched/unknown UUID, `default_dispvm=None`, nonexistent source, `source=None`, deleted `default_dispvm`, non-template `default_dispvm`, `other=None`, plain strings, `AdminVM`, `DefaultVM`, `IntendedTarget`, non-UUID `@dispvm:<name>`, and `DispVMTemplate`-vs-`DispVMTemplate` pairs): only the intended `@dispvm:uuid:<match>`-vs-`DispVM("@dispvm")` cases change from `False` to `True`; zero regressions.
- **`style-check --kind commit-msg --repo QubesOS/qubes-core-qrexec`:**
  - Commit 1 (`8dcc0ebe`): `result: 0 failures, 0 warnings` (`rc=0`; subject 56 chars; 2 low-severity INFO notes).
  - Commit 2 (`80a8e59d`): `result: 0 failures, 0 warnings` (`rc=0`; subject 56 chars).
- **`style-check --kind shape --repo QubesOS/qubes-core-qrexec --git <clone> --base e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`:**
  - `result: 0 failures, 0 warnings` (`rc=0`; tree `16cfb843f3b1696a9c6ea7413064d81637ae468a`, 13 changed non-test code lines, 24 test code lines).

---

## Removal-Only Shape Review (C5.5) on Exact `HEAD^{tree}` (`16cfb843f3b1696a9c6ea7413064d81637ae468a`)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   Yes. `qrexec/policy/parser.py` is `+2 / -11` (net `-9` lines): `other: Optional[str]` keeps typing sound for `other = other.get_dispvm_template(source, system_info=system_info)`, which then falls through to the existing `isinstance(other, DispVMTemplate)` guard and single `match_strings(system_info["domains"], self[8:], other[8:])` call. Nothing can be removed without breaking the fix or reintroducing the mypy regression.
2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing:**
   Owner is `DispVMTemplate.match()` (`qrexec/policy/parser.py:643-655`). In `qrexec/policy/parser.py`: `match_strings(` drops from **4 places on base** (`:231`, `:370`, `:657`, `:664`) to **3 places on `HEAD`** (`:231`, `:370`, `:655`; inside `DispVMTemplate.match()`, `2 -> 1`). `get_dispvm_template(` stays at **7 places on base, 7 on `HEAD`**. Zero duplicated logic introduced.
3. **Existing helper, constant, or fixture reused, and what was searched:**
   Searched `qrexec/` for `\.match\(`, `match_strings`, `get_dispvm_template`, `uuid:`, `DispVMTemplate`, `DispVM`, and `DispVMTag`. Reuses `DispVM.get_dispvm_template()`, `match_strings()`, the `AdminVM.match()` (`parser.py:510`) `other: Optional[str]` signature, and the `DispVMTag.match()` (`parser.py:688-695`) fallthrough idiom. Test reuses `TC_40_evaluate`, `self.gen_req()`, `parser.StringPolicy()`, `policy.find_matching_rule()`, and `policy.rules[...]` assertions.
4. **Hunks, branches, and tests to delete:**
   None. Production diff is minimal (`+2 / -11`); the ad-hoc `expected_target` ternary from Round 1 was removed; all 5 subtests cover distinct required behaviors without redundancy.
5. **Changes beyond the bug:**
   None. No version/changelog edits, no unrelated formatting churn, no new helpers or dependencies, no trailers.

**Final Verdict:** `SHIP` (Commit 1 `8dcc0ebeb0e96b083ab7c0a0fa8f6bf0b53e7ee2` / tree `738a3033cbe78d3d1e4c0c858b550e2e32e60543`; Commit 2 / `HEAD` `80a8e59df397b0636939b6ec7e214818475224e7` / tree `16cfb843f3b1696a9c6ea7413064d81637ae468a`).
