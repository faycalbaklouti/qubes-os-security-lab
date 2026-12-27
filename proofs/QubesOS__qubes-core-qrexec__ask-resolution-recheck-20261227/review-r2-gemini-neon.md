# Independent Cross-Family Code & Shape Review (Round 2) — R2-QREXEC-02

- **Reviewer:** Gemini 4 Neon (independent cross-family re-review of Claude Sonnet 5.6 round-2 revision)
- **Date:** 2026-12-27
- **Target repository (read-only):** `/tmp/deep-races-20261227/fix-r2-qrexec-02/repo` (`QubesOS/qubes-core-qrexec`, branch `fix/ask-resolution-recheck`)
- **Base (`HEAD~3`):** `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` (tree `91aeb9e1215c33073f19b513241135b1c946d93f`)
- **Commit 1 (`HEAD~2`, test prep):** `adf33f925321cfa5d133529e6f691b0785027999` (tree `8622af8db7e10a63946f6da584f87e15d4d5d85c`)
- **Commit 2 (`HEAD~1`, production fix):** `311bbc37b542d2bb2525f54abeebef5372c0db9f` (tree `38848aa59171f47b09610dada3bd5a63d9f5baaf`)
- **Commit 3 (`HEAD`, regression tests):** `20246a69de0af6e8cbc1fd78457a1ceb759663be` (tree `755b3d072eacecd860b8b7f08d326c5534a983b4`)
- **Reviewed `HEAD^{tree}`:** `755b3d072eacecd860b8b7f08d326c5534a983b4`
- **Verdict:** **`SHIP`** (shape verdict: `ship` for tree `755b3d072eacecd860b8b7f08d326c5534a983b4`)

---

## Executive Summary

All three round-1 blockers and every round-1 shape cleanup from `review-gemini-neon.md` are resolved cleanly and verified in fresh `/tmp` scratch clones without touching the source repository:

1. **Blocker 1 resolved:** `AgentAskResolution.execute()` now fetches fresh `system_info` and validates that the prompting `guivm` is still `self.request.source`'s current `guivm` immediately after `await call_socket_service(...)` returns — before branching on `"deny"`, `"allow:"`, or invalid/empty responses. Zero `policy.Notify` calls reach a revoked GuiVM on any response path (probes `P1`, `P2`, `P2b`, `P2c`–`P2f`, `P9b`).
2. **Blocker 2 resolved:** Clean C4.7 3-commit split — Commit 1 (`adf33f925321`) relaxes only the existing test fixture and passes on base; Commit 2 (`311bbc37b542`) touches only production files (`qrexec/policy/utils.py`, `qrexec/tools/qrexec_policy_exec.py`, zero test files) and passes the full suite on its own; Commit 3 (`20246a69de0a`) adds the new TOCTOU regression tests, which fail on Commit 1 (`9 failed, 26 passed`), fail when Commit 2 is reverted (`9 failed, 26 passed`), and pass on `HEAD` (`35 passed`).
3. **Blocker 3 resolved:** `AgentAskResolution.policy_cache: Optional[PolicyCache] = None` provides a class default and falls back to `self.rule.policy` when `None`, restoring compatibility for direct callers outside `handle_request()` (probes `P15`, `P15b`, `P15c`, `E9`).
4. **Shape, lint, style, and replay clean:** Unused `ask_resolution_type` argument and redundant `test_043_ask_unchanged_while_asking` were deleted; `black -l80 --check qrexec` leaves all 43 files unchanged; `pylint qrexec` matches base identically with zero new warnings; `style-check` passes with 0 failures on all 3 commit messages and on `--kind shape --base e0e9458a9e3a`; `git am` replay of all 3 patches reproduces every commit tree and `HEAD^{tree}` (`755b3d072eacecd860b8b7f08d326c5534a983b4`) identically.

---

## 1. Round-1 Blocker Verification

### Blocker 1 — Fresh `system_info` & `guivm` check before response branching
- **Code check (`qrexec/tools/qrexec_policy_exec.py:107-136`):** Immediately after `ask_response = await call_socket_service(...)`, `execute()` calls `utils.get_system_info()` (converting `QubesMgmtException` into `AccessDenied(..., notify=False)`) and checks `system_info["domains"].get(self.request.source, {}).get("guivm") != guivm` (raising `AccessDenied(..., notify=False)` on mismatch). Only after this check passes does execution branch on `"deny"`, `"allow:"` (passing the already-fetched `system_info` into `self.reevaluate(system_info, target)`), or invalid/empty response.
- **Scratch-clone probe results on `HEAD` (`755b3d07`):**
  - `P1_deny_after_guivm_revoked_notify_yes` (`ask notify=yes`, `guivm` `sys-gui -> dom0`, answer `"deny"`): `res='result=deny'`, `calls=[('sys-gui', 'policy.Ask', None, None)]` — **PASS** (zero `policy.Notify`).
  - `P2_invalid_resp_after_guivm_revoked_notify_no` (default `ask`, `guivm` `sys-gui -> dom0`, answer `"garbage"`): `res='result=deny'`, `calls=[('sys-gui', 'policy.Ask', None, None)]` — **PASS** (zero `policy.Notify`).
  - `P2b_empty_eof_after_guivm_revoked` (default `ask`, `guivm` `sys-gui -> dom0`, answer `""`): `res='result=deny'`, `calls=[('sys-gui', 'policy.Ask', None, None)]` — **PASS** (zero `policy.Notify`).
  - Extended revocation matrix (`P2c` `guivm -> None`, `P2d` `guivm -> sys-gui-2`, `P2e` source deleted, `P2f` `QubesMgmtException`, `P9b` RemoteVM `guivm` revoked) across all four answers (`"allow:vault"`, `"deny"`, `"garbage"`, `""`): all 20 cases returned `result=deny` with `calls=[('sys-gui', 'policy.Ask', None, None)]` — **PASS**.
  - Unchanged-GuiVM control cases (`P2g` `deny` with `notify=yes`, `P2h` `deny` with `notify=no`, `P2i` invalid response): legitimate `policy.Notify("deny")` behavior preserved — **PASS**.

### Blocker 2 — Clean C4.7 3-commit split
- **Files per commit:**
  - Commit 1 (`adf33f925321`): `M qrexec/tests/tools/qrexec_policy_exec.py` (`+8/-8`) — test fixture prep only.
  - Commit 2 (`311bbc37b542`): `M qrexec/policy/utils.py` (`+2/-2`), `M qrexec/tools/qrexec_policy_exec.py` (`+50/-1`) — production-only, **zero test files**.
  - Commit 3 (`20246a69de0a`): `M qrexec/tests/tools/qrexec_policy_exec.py` (`+175/-0`) — new TOCTOU regression tests only.
- **Per-commit & 3-arm test runs in fresh `/tmp` scratch clone (`TMPDIR=/tmp SKIP_SOCKET_TESTS=1`, ignoring `gtkhelpers.py` and `rpcconfirmation.py` due to missing `gbulb`/`gi.events` identically on base):**

| Tree / Arm | `qrexec/tests/tools/qrexec_policy_exec.py` | Full suite (`qrexec/tests`) |
|---|---|---|
| Base (`e0e9458a9e3a`) | `20 passed` (`rc=0`) | `222 passed, 128 skipped, 42 subtests passed` (`rc=0`) |
| Commit 1 (`adf33f925321`) | `20 passed` (`rc=0`) | `222 passed, 128 skipped, 42 subtests passed` (`rc=0`) |
| Commit 2 (`311bbc37b542`) | `20 passed` (`rc=0`) | `222 passed, 128 skipped, 42 subtests passed` (`rc=0`) |
| Commit 3 / HEAD (`20246a69de0a`) | `35 passed` (`rc=0`) | `237 passed, 128 skipped, 42 subtests passed` (`rc=0`) |
| Arm 1 (`C1 + C3 tests`, no `C2`) | `9 failed, 26 passed` (`rc=1`) | — |
| Arm 3 (`HEAD` with `C2` reverted) | `9 failed, 26 passed` (`rc=1`) | — |
| Bonus (`BASE + C2` without `C1`) | `20 passed, 4 errors` (`rc=1`) | Confirms why Commit 1 fixture prep is required |

- All 9 failing tests on Arm 1 and Arm 3 are the new revocation/TOCTOU tests (`test_040`, `test_041`, `test_042[allow:test-vm1|deny|garbage|""]`, `test_043`, `test_047`, `test_045[test-vm1-deny]`).

### Blocker 3 — Public API compatibility on `AgentAskResolution`
- **Code check (`qrexec/tools/qrexec_policy_exec.py:57-58,149-152`):** `policy_cache: Optional[PolicyCache] = None` is defined on the class; `reevaluate()` calls `self.policy_cache.get_policy(reload=True)` when set and falls back to `self.rule.policy` otherwise.
- **Scratch-clone probe results on `HEAD` (`755b3d07`):**
  - `P15_direct_AgentAskResolution_allow` (`prepare_resolution_types()` + `parser.Request` + `StringPolicy.evaluate()` + `await resolution.execute()` without `handle_request()`): returns `result=allow` for `target=vault` — **PASS**.
  - `P15b_direct_AgentAskResolution_tag_revoked`: source tag cleared mid-prompt raises `AccessDenied` — **PASS**.
  - `P15c_direct_AgentAskResolution_guivm_revoked_notify_false`: GuiVM changed mid-prompt raises `AccessDenied(notify=False)` — **PASS**.
  - `E9_direct_FilePolicy_no_cache`: direct `FilePolicy` evaluation without `PolicyCache` returns `result=allow` — **PASS**.

### Additional Behavioral & Edge-Case Probes (`0` failures across `54` total probe cases)
All remaining round-1 probes and extra edge-case checks passed on `HEAD`:
- Policy & state revocation: `P4` (target removed under `@anyvm`), `P5` (target tag removed), `P5b` (sibling rule target tag removed), `P10` (one-shot new deny file on disk without watcher), `P11` (`autostart=no` target halted mid-prompt), `P12b` (`template_for_dispvms` flipped `True -> False`), `P13` (mid-prompt policy syntax error fails closed without notify), `P13b` (invalid filename in policy dir fails closed), `E7` (`@dispvm` default cleared mid-prompt).
- RemoteVM, `dom0`, special targets, and concurrency: `P9a` (RemoteVM unchanged preserves `policy_source=remote`), `P9c` (RemoteVM `relayvm` changed denied), `P14` (`dom0` as GuiVM), `P14b` (`ask -> allow` applies updated `user=` and `notify=yes`), `P14c`/`E1` (`ask -> allow target=uuid:...` fails closed cleanly even with real `uuid:` keys present in `system_info`), `E2` (`intended_target=uuid:...`), `E3` (empty intended target -> `@default`), `E4`/`E5` (`@adminvm` unchanged and `ask -> allow`), `E6` (`@dispvm` unchanged), `E8a`/`E8b`/`E8c` (`PolicyCache.get_policy(reload=True)` cache hit, forced reload, and syntax error preserving `outdated=True`), `P16` (concurrent async `handle_request()` tasks sharing one `PolicyCache` have zero cross-contamination).

---

## 2. Lint, Style, Metadata & Replay Verification

| Check | Command / Scope | Result |
|---|---|---|
| `black` (26.5.1) | `black -l80 --check --diff qrexec` | **PASS** (`rc=0`; `43 files would be left unchanged`) |
| `pylint` (4.2.1) | `pylint qrexec` (`BASE` vs `HEAD`) | **PASS** (identical `rc=4`, 9.99/10; exact same 2 pre-existing warnings: `W0718` moved `qrexec_policy_exec.py:154 -> 201` and `W1508` at `qubes_policy_admin.py:38`; 0 new warnings, 0 duplicated lines) |
| Author / committer | All 3 commits | **PASS** (`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`) |
| Trailers | Commits + `patches/*.patch` | **PASS** (zero `Signed-off-by`, zero `Co-authored-by`) |
| `style-check --kind commit-msg` | Commit 1 (`adf33f92`, 49 chars) | **PASS** (`rc=0`; `0 failures, 0 warnings`) |
| `style-check --kind commit-msg` | Commit 2 (`311bbc37`, 53 chars) | **PASS** (`rc=0`; `0 failures, 0 warnings`) |
| `style-check --kind commit-msg` | Commit 3 (`20246a69`, 53 chars) | **PASS** (`rc=0`; `0 failures, 0 warnings`) |
| `style-check --kind shape` | `--repo QubesOS/qubes-core-qrexec --base e0e9458a9e3a` on `HEAD` | **PASS** (`rc=0`; `tree: 755b3d072eacecd860b8b7f08d326c5534a983b4`, `0 failures, 2 warnings`: `size: 55` and `old-tests: 8`, both justified in `SUMMARY.md`; `test-ratio: 103 test code lines for 35 non-test lines` is `INFO`, under 3:1) |
| `git am` replay | `patches/0001-*.patch`, `0002-*.patch`, `0003-*.patch` onto fresh `e0e9458a9e3a` clone | **PASS** (`rc=0`; all 3 commit trees match `8622af8d`, `38848aa5`, `755b3d07`; final `HEAD^{tree}` matches `755b3d072eacecd860b8b7f08d326c5534a983b4` identically) |

---

## 3. Removal-Only Shape Review (C5.5 — Five Questions) on `755b3d072eacecd860b8b7f08d326c5534a983b4`

1. **What is the smallest change that fixes the symptom, and does the diff do only that?**
   Yes. The production diff (`+52/-3` across 2 files; 55 changed non-test lines under 80-col `black`) does strictly: (i) `reload=False` parameter on `PolicyCache.get_policy()`, (ii) `policy_cache: Optional[PolicyCache] = None` default on `AgentAskResolution` wired from `handle_request()`, (iii) fresh `utils.get_system_info()` + `guivm` verification immediately after `policy.Ask` returns (ahead of `"deny"`, `"allow:"`, and invalid responses), and (iv) `reevaluate(system_info, target)` evaluating a fresh `Request` (preserving RemoteVM mapping) against the reloaded policy and authorizing only if the chosen target is still allowed. Every round-1 removal request was applied.

2. **Who is the owner of the state, and where in the diff is the same thing computed, filtered, or scheduled more than once?**
   - **Owner:** `AgentAskResolution.execute()` owns the state across the `await call_socket_service(guivm, "policy.Ask", ...)` boundary (`qrexec/tools/qrexec_policy_exec.py:56-168`); `PolicyCache.get_policy()` owns reloading `FilePolicy` (`qrexec/policy/utils.py:100-105`).
   - **Duplication counts (`N` on base, `M` on head):**
     - `utils.get_system_info()` + `except exc.QubesMgmtException`: 1 on base (`qrexec_policy_exec.py:358-362`), 2 on head (`107-112` and `404-408`) — justified because the post-prompt call inside `AgentAskResolution` must raise `AccessDenied(..., notify=False)` rather than returning `"result=deny"` from `handle_request()`.
     - `parser.Request(...)`: 1 on base (`qrexec_policy_exec.py:375-388`), 2 on head (`154-162` and `423-436`) — justified to avoid refactoring `handle_request()` beyond the fix.
     - Zero duplicated policy matching, target filtering, or inotify logic.

3. **What existing helper, constant, or fixture already does part of it, and what was searched?**
   Searched `qrexec/` for `PolicyCache`, `get_policy`, `AgentAskResolution`, `AskResolution`, `handle_request`, and `reevaluate`. The patch reuses `utils.get_system_info()`, `PolicyCache.get_policy()`, `parser.Request`, `policy.evaluate()`, `AskResolution.handle_user_response()`, `exc.AccessDenied`, and the existing `qrexec/tests/tools/qrexec_policy_exec.py` fixtures (`policy`, `system_info`, `agent_service`, `ask_call`, `notify_call`).

4. **Which hunks, branches, or tests should be deleted?**
   None. Round-1 removals (`ask_resolution_type` in `reevaluate()`, redundant `test_043_ask_unchanged_while_asking`) are gone. Every remaining production line and test case covers a distinct behavior (`test-ratio` 103:35 = 2.94:1, `INFO`). (Minor non-blocking note: `test_047_ask_target_removed_while_asking` is placed between `test_043` and `test_044`; pytest runs it cleanly and no churn is warranted.)

5. **Are there changes beyond the bug?**
   No. No version/changelog/packaging edits, no formatting churn outside touched lines, and no out-of-scope fixes folded in.

---

**Final Verdict:** `SHIP` (reviewed `HEAD^{tree}`: `755b3d072eacecd860b8b7f08d326c5534a983b4`)
