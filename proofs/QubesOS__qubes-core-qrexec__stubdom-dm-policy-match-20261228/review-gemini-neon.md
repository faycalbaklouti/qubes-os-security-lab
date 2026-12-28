# Independent Cross-Family Code & Removal-Only Shape Review: W7-2-01 (`QubesOS/qubes-core-qrexec`)

- **Reviewer:** Gemini 4 Neon (read-only cross-family review + removal-only shape review)
- **Date:** 2026-12-28
- **Repository:** `/tmp/deep-races-20261227/fix-w7-2-01-dm-qrexec/repo` (`fix/stubdom-dm-policy-match`)
- **Base (`origin/main`):** `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` (tree `91aeb9e1215c33073f19b513241135b1c946d93f`)
- **Commit 1 (fix only):** `6e3ab46e6dc9fec65cc6b2d132d01ad14180746b` (tree `463e82f24a308ea8ea7ab33dadb3ecfa6ea57859`)
- **Commit 2 / `HEAD` (tests only):** `c8c97de3b2f5adbf896f9200bf890a3e3052aaf3`
- **Exact `git rev-parse HEAD^{tree}`:** `d57f5561f23668c072a34e8bd5f851f435bfbc1c`
- **References checked:** `/tmp/deep-races-20261227/w7/triage-w7-2-neon.json`, `/root/.omo/agent/skills/qubes-code-quality/SKILL.md`, `/root/.omo/agent/skills/qubes-code-quality/references/repos/qubes-core-qrexec.md`, `/root/.omo/agent/skills/qubes-code-quality/references/families/qrexec-ipc.md`
- **Verdict:** `SHIP` (shape review verdict: `ship`)

## 1. Line-by-Line Commit & Hygiene Audit

### Commit 1: `6e3ab46e6dc9fec65cc6b2d132d01ad14180746b`
- **Subject:** `policy: don't match stubdomains with @anyvm or *` (48 chars; imperative, lowercase after `policy:`, no trailing period, no `[kind:priority]` tag).
- **Body:** Max line length 72 chars; clearly states root cause (`<name>-dm` not in `system_info`, bypassing name/`@type:`/`@tag:` deny rules above `@anyvm`/`*` allow rules), exact-name preservation (`usb-proxy`), and parent-qube GuiVM lookup on notify instead of `KeyError`.
- **Identity & trailers:** Author and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Zero `Co-authored-by` or `Signed-off-by` trailers.
- **Files touched (production ONLY, zero test files):**
  - `qrexec/policy/parser.py` (+3/-3):
    - Updates comment on `WildcardVM` (`parser.py:469`).
    - `WildcardVM.match` (`parser.py:481`): changes `return True` to `return not other.endswith("-dm")`.
    - `AnyVM.match` (`parser.py:530`): changes `return not is_dom0(other)` to `return not is_dom0(other) and not other.endswith("-dm")`.
  - `qrexec/tools/qrexec_policy_exec.py` (+10/-7):
    - Adds `_get_source_guivm(domains: utils.SystemInfo, source: str) -> Optional[str]` (`qrexec_policy_exec.py:39-42`), returning `info["guivm"] if info else None` where `info = domains.get(source) or domains.get(source.removesuffix("-dm"))`.
    - `NotifyAllowedResolution.execute` (`qrexec_policy_exec.py:132-134`): replaces the 2021 `try/except KeyError: guivm = None` workaround with `_get_source_guivm(self.request.system_info["domains"], self.request.source)` so allow notifications with `notify=yes` reach the parent qube's GuiVM instead of being silently suppressed.
    - `handle_request` `except exc.AccessDenied` (`qrexec_policy_exec.py:402`): replaces direct `system_info["domains"][source]["guivm"]` indexing with `_get_source_guivm(system_info["domains"], source)` so denied stubdomain calls notify the parent qube's GuiVM (or skip cleanly if absent) instead of raising an uncaught `KeyError` in `qrexec-policy-daemon`.
- **Non-test diff size:** 13 insertions, 10 deletions (23 changed non-test lines; under the C3.1 30-line bar; `git diff --check` clean).

### Commit 2: `c8c97de3b2f5adbf896f9200bf890a3e3052aaf3`
- **Subject:** `tests: cover policy calls from stubdomains` (42 chars; imperative, lowercase after `tests:`, no trailing period, no `[kind:priority]` tag).
- **Identity & trailers:** Author and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Zero `Co-authored-by` or `Signed-off-by` trailers.
- **Files touched (tests ONLY, zero production files):**
  - `qrexec/tests/policy/parser.py` (+18/-0):
    - Adds `("*", "@default", True)` and `("*", "@dispvm:default-dvm", True)` to `TC_00_VMToken.test_100_match_single` (`parser.py:603-604`), guarding the modified `WildcardVM.match` against regressing non-domain target tokens.
    - Adds `TC_40_evaluate.test_002_stubdomain_source` (`parser.py:1652-1666`), verifying that an exact `test-vm1-dm` allow rule still matches while `@anyvm` and `*` deny `test-vm1-dm` (both to `test-vm3` and `dom0`) and cannot bypass its parent qube's `@tag:tag1` deny rule.
  - `qrexec/tests/tools/qrexec_policy_exec.py` (+28/-2):
    - Adds default parameter `source="source"` to `notify_call` (`qrexec_policy_exec.py:183,195`) so stubdomain tests reuse the existing helper.
    - Adds `test_005_allow_notify_stubdomain` (`qrexec_policy_exec.py:286-294`) verifying `source-dm` allow notification resolves parent `source`'s GuiVM (`gui`).
    - Adds parametrized `test_023_deny_stubdomain` (`qrexec_policy_exec.py:442-453`) verifying `source-dm` notifies parent GuiVM (`gui`) and `gone-dm` (missing parent) returns `result=deny` with zero calls and no `KeyError`.

### Security & Behavioral Correctness Check
- **All `VMToken` source subclasses audited:** `VMToken` (`match_strings` exact string equality only), `WildcardVM` (now excludes `-dm`), `AdminVM` (`is_dom0`), `AnyVM` (now excludes `dom0` and `-dm`), `TypeVM`/`TagVM` (require `other in info`, false for `-dm`), `DispVMTemplate`/`DispVMTag` (require `isinstance(other, DispVMTemplate)`). No wildcard or group token can match `<name>-dm`.
- **Target tokens preserved:** `IntendedTarget.verify()` validates existing targets (Qubes forbids VM names ending in `-dm`), `@default`, `@dispvm`, `@dispvm:<template>`, `@adminvm`, and `uuid:*`; none end in `-dm`, so target matching for normal VMs is unchanged.
- **`AgentAskResolution.execute()` (`qrexec/tools/qrexec_policy_exec.py:65`) intentionally untouched:** Unlike `triage-w7-2-neon.json`'s initial sketch, leaving `AgentAskResolution.execute()` untouched is the right choice here. First, `@anyvm`/`*` `ask` rules can no longer match `-dm`, eliminating the stock-policy `KeyError` DoS path (`qubes.Filecopy`, `qubes.ConnectTCP`, `80-whonix.policy`). Second, even if an admin manually added an explicit `<name>-dm ... ask target=<target>` rule, routing `AgentAskResolution` through `_get_source_guivm` would still fail inside `qrexec-policy-agent` (`qrexec/tools/qrexec_policy_agent.py:258`, `VMListModeler.apply_icon` raises `ValueError("The specified source qube does not exist!")` because `<name>-dm` is absent from `icons`), and `ask` without `target=` already raises `KeyError` earlier in `AbstractPolicy.collect_targets_for_ask` (`qrexec/policy/parser.py:1902`). Keeping `AgentAskResolution` untouched avoids scope creep and avoids sending a malformed `policy.Ask` RPC.

## 2. Removal-Only Shape Review (C5.5 — Five Questions)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   Yes. Commit 1 changes 23 non-test lines across the exact two files owning the defects (`qrexec/policy/parser.py` +3/-3; `qrexec/tools/qrexec_policy_exec.py` +10/-7). `WildcardVM.match` and `AnyVM.match` exclude `-dm` in one expression each, and `_get_source_guivm` is a 4-line helper replacing two inline `domains[...]["guivm"]` lookups. Commit 2 adds 29 test code lines directly covering each modified path and regression boundary. Nothing extraneous is present.

2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing (with file and line):**
   - Wildcard token matching is owned by `WildcardVM.match` (`qrexec/policy/parser.py:474-481`) and `AnyVM.match` (`qrexec/policy/parser.py:523-530`). `other.endswith("-dm")` appears in 0 places on base and 2 places on head (`parser.py:481`, `parser.py:530`). Because `WildcardVM` and `AnyVM` are sibling `(Source, Target)` classes 49 lines apart, repeating the single-expression suffix predicate matches `parser.py`'s existing inline `startswith("uuid:")` / `startswith("@dispvm:")` style and is smaller than adding a new helper or inheritance edge.
   - Source GuiVM lookup for notifications is owned by `_get_source_guivm` (`qrexec/tools/qrexec_policy_exec.py:39-42`), which holds the single `source.removesuffix("-dm")` fallback (`qrexec_policy_exec.py:41`) and is called by both `NotifyAllowedResolution.execute` (`qrexec_policy_exec.py:132-134`) and `handle_request` (`qrexec_policy_exec.py:402`) — consolidating 2 inline notification lookups on base into 1 shared owner on head.

3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   Searched the entire repository with `git grep` for `guivm`, `system_info["domains"]`, `-dm`, `stubdom`, `is_dom0`, `def match(`, `FullSystemInfo`/`SystemInfo`, `removesuffix`, `.match(`, `WildcardVM`, `AnyVM`, and `request.source`. No pre-existing stubdomain helper, `-dm` constant, or GuiVM lookup helper exists in `qubes-core-qrexec`. The patch reuses `is_dom0()` (`parser.py:530`), `utils.SystemInfo` (`qrexec_policy_exec.py:39`), existing test classes `TC_00_VMToken` and `TC_40_evaluate` (`self.gen_req()`, `parser.StringPolicy`) in `qrexec/tests/policy/parser.py`, and existing pytest fixtures (`policy`, `agent_service`, `system_info`) plus the existing `notify_call()` helper in `qrexec/tests/tools/qrexec_policy_exec.py`.

4. **Hunks, branches, and tests to delete:**
   None. Every production hunk is required for either the wildcard bypass fix or the notification `KeyError`/suppression fix; `_get_source_guivm` has two callers (not a single-caller wrapper); every new test in Commit 2 either fails on unpatched `origin/main` (4/4 new test cases confirmed failing in the three-arm check) or protects the modified `WildcardVM.match` against `@default`/`@dispvm:*` regressions (`test_100_match_single`).

5. **Changes beyond the bug:**
   None. No version/changelog edits, no untouched-file formatting churn, no C/wire/protocol changes, no public API breaks, and no new dependencies.
   - **Explanation for the single `style-check --kind shape` WARN (`old-tests: 2 lines removed from existing test files`):** The 2 modified lines in `qrexec/tests/tools/qrexec_policy_exec.py` (`notify_call` signature and `"source"` field) add a backwards-compatible `source="source"` default parameter so the new stubdomain tests reuse `notify_call()` instead of duplicating its mock call dictionary.

## 3. Independent Test, Lint & Edge-Case Verification

All runs used clean local clones / detached scratch worktrees outside `/tmp/deep-races-20261227/fix-w7-2-01-dm-qrexec/repo` (target repo verified untouched and clean at `HEAD^{tree} = d57f5561f23668c072a34e8bd5f851f435bfbc1c`).

### Full Test Suite Runs
- **Fedora 41 CI container (`localhost/w7201-qrexec-ci:f41`, Python 3.13.9, `xvfb-run -a`, `SKIP_SOCKET_TESTS=1`; runs GTK `gtkhelpers`/`rpcconfirmation`, `server`, `qrexec_policy_daemon`, `qrexec_policy_exec`, `policy/parser`, `policy/admin`, `policy/utils`, and all other tools tests):**
  - **Commit 1 alone (`6e3ab46e6dc9`):** `284 passed, 128 skipped, 4 warnings in 24.72s` (`rc=0`, 0 failures).
  - **`HEAD` (`c8c97de3b2f5`):** `288 passed, 128 skipped, 4 warnings in 25.18s` (`rc=0`, 0 failures; all 4 new stubdomain tests passed).
  - *Note on C vchan-socket tests:* Zero C files were modified by this branch. Building `libqrexec`/`agent`/`daemon` with `BACKEND_VMM=socket` and running the 128 C socket tests inside rootless podman timed out at 120s (container-environment limitation, unrelated to the Python policy diff).
- **Host Python 3.12.3 (`pytest 7.4.4`, `SKIP_SOCKET_TESTS=1`, excluding 4 files requiring optional `gi.events`/`gbulb`/`pytest_asyncio` not installed on host):**
  - **`origin/main` (`e0e9458a9e3a`):** `174 passed, 134 skipped, 0 failed`.
  - **Commit 1 alone (`6e3ab46e6dc9`):** `174 passed, 134 skipped, 0 failed`.
  - **`HEAD` (`c8c97de3b2f5`):** `178 passed, 134 skipped, 0 failed`.
  - **`python3 -m unittest -v qrexec/tests/policy/parser.py`:** Commit 1 `Ran 103 tests ... OK`; `HEAD` `Ran 104 tests ... OK`.
- **Three-arm verification (Commit 2 tests against unpatched `origin/main` production files):**
  - `4 failed, 128 passed` (`rc=1`):
    - `TC_40_evaluate::test_002_stubdomain_source`: `AssertionError: AccessDenied not raised`
    - `test_005_allow_notify_stubdomain`: `AssertionError: assert [] == [call('gui', ...)]`
    - `test_023_deny_stubdomain[source-dm-calls0]`: `KeyError: 'source-dm'` at `qrexec_policy_exec.py:399`
    - `test_023_deny_stubdomain[gone-dm-calls1]`: `KeyError: 'gone-dm'` at `qrexec_policy_exec.py:399`

### Independent Edge-Case Verification Matrix (PASS on BOTH Commit 1 and `HEAD`)
1. `50-usb-proxy-*.policy` exact-name `-dm` allow (`qubes.USB +1-2 anon-hvm-dm sys-usb allow` allowed; other port `+1-3` and other stubdomain `test-vm1-dm` denied): **PASS**.
2. Stock `qubes.GetDate` (`@tag:anon-vm` deny above `@anyvm @default allow target=dom0`): normal VM allowed (`target=dom0`), `anon-hvm` denied, `anon-hvm-dm` denied: **PASS**.
3. Name, `@type:StandaloneVM`, and `uuid:*` deny above `@anyvm`/`*` allow across targets `test-vm1`, `dom0`, `@default`, `@dispvm`, `@dispvm:default-dvm`: `anon-hvm-dm` denied for all: **PASS**.
4. `@default`, `@dispvm`, and `@dispvm:default-dvm` target matching with `*` and `@anyvm` for normal VMs (both via `StringPolicy.evaluate` and direct `VMToken.match`): **PASS**.
5. `_get_source_guivm` edge cases (`anon-hvm` -> `"gui-vm"`, `anon-hvm-dm` -> `"gui-vm"`, `no-gui-hvm` -> `None`, `no-gui-hvm-dm` -> `None`, `nonexistent-dm` -> `None`, `nonexistent` -> `None`, `"-dm"` -> `None`, `""` -> `None`, `anon-hvm-dm-dm` -> `None`, `uuid:2222...` -> `"gui-vm"`): **PASS** (zero `KeyError`).
6. End-to-end `handle_request()` with `anon-hvm-dm` allow (`notify=yes` -> notifies `gui-vm`), `anon-hvm-dm` deny (`notify=yes` -> notifies `gui-vm`), `no-gui-hvm-dm` deny (0 calls, `result=deny`), and `orphan-dm` deny (0 calls, `result=deny`): **PASS**.

### Lint & Type Checks
- **`black -l80 --check --diff qrexec` (host `black 26.12.0`):** `rc=0` (`43 files would be left unchanged`) on `origin/main`, Commit 1, and `HEAD`. *(Container's older `black 24.4.2` reformats 6 untouched `origin/main` files due to multiline string wrapping; our changes match `origin/main`'s `black 26.x` formatting cleanly.)*
- **`pylint qrexec`:** Identical 2 pre-existing warnings (`W0718` in `qrexec_policy_exec.py` `notify()`, `W1508` in `qubes_policy_admin.py`) on `origin/main`, Commit 1, and `HEAD`; **0 new warnings or errors**.
- **`mypy qrexec`:** Identical 42 pre-existing errors on `origin/main`, Commit 1, and `HEAD` (only line-number shifts in `qrexec_policy_exec.py`); **0 new errors**.

## 4. Mechanical `style-check` Results

- **Commit 1 (`--kind commit-msg --repo QubesOS/qubes-core-qrexec`):**
  - `rc=0`, `result: 0 failures, 0 warnings` (subject 48 chars; 2 low INFO hints).
- **Commit 2 (`--kind commit-msg --repo QubesOS/qubes-core-qrexec`):**
  - `rc=0`, `result: 0 failures, 0 warnings` (subject 42 chars).
- **Branch shape (`--kind shape --repo QubesOS/qubes-core-qrexec --git /tmp/deep-races-20261227/fix-w7-2-01-dm-qrexec/repo --base origin/main`):**
  - `rc=0`, `result: 0 failures, 1 warnings` (`INFO tree: d57f5561f23668c072a34e8bd5f851f435bfbc1c`, `INFO size: 23 changed non-test code lines`, `INFO test-ratio: 29 test code lines for 8 non-test lines`, `WARN old-tests: 2 lines removed from existing test files` — explained in Section 2 item 5 above).

## 5. Final Verdict

**`SHIP`** — Both commits are minimal, idiomatic, properly split (production fix in Commit 1, tests in Commit 2), identity-clean, `style-check`-clean (`0 failures`), lint-clean, and independently verified across Commit 1, `HEAD`, three-arm checks, and edge cases on tree `d57f5561f23668c072a34e8bd5f851f435bfbc1c`.
