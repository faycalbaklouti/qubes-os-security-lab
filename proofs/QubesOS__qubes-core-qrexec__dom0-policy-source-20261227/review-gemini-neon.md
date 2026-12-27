# Independent Cross-Family Code & Shape Review (Round 1) - W3-3-01

- **Verdict:** `SHIP`
- **Reviewer:** Gemini 4 Neon (independent cross-family review of Claude Sonnet 5.6 fix; target repo kept strictly read-only)
- **Date:** 2026-12-27
- **Target:** `QubesOS/qubes-core-qrexec` (`/tmp/deep-races-20261227/fix-w3-3-01-policy-source-dom0/repo`, branch `fix/dom0-policy-source`)
- **Reviewed Base (`HEAD~2`):** `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`
- **Reviewed Commit 1 (`HEAD~1`):** `b300137a399b70066a7576f991dfeb30ff8e1d09`
  - **Commit 1 `^{tree}`:** `65d42efc576465884b88dc997ae3721816d27bd4`
- **Reviewed Commit 2 (`HEAD`):** `711ae41a78bcc55d39bde8c177c9fdd67e64f812`
  - **`HEAD^{tree}`:** `ed0bfcef6c411751220024c3ab9f039f25c58909`

---

## 1. Git Hygiene, Commit Split, Identity & Trailers

| Check | Observed Result | Status |
|---|---|---|
| Working tree cleanliness (`git status --porcelain -uall`) | Empty (`rc=0`) | PASS |
| Tracked or on-disk `__pycache__` / `*.pyc` / `*.pyo` / compiled binaries | 0 of 194 tracked files; 0 on disk in repo (only gitignored `.mypy_cache`/`.pytest_cache`) | PASS |
| Base ancestry (`git merge-base e0e9458a... HEAD`) | Exact match (`e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`) | PASS |
| Clean 2-commit split | Commit 1: `qrexec/policy/parser.py` (`+2/-0`) only; Commit 2: `qrexec/tests/policy/parser.py` (`+57/-0`) only | PASS |
| Author & committer on both commits | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` | PASS |
| `Co-authored-by` / `Signed-off-by` trailers | None (`trailers=''`, `co-authored=False`, `signed-off=False`) on both commits | PASS |

---

## 2. Fresh `/tmp` Scratch Replay, 3-Arm Tests, Linters & `style-check`

All replays, test runs, linters, and `style-check` runs executed in fresh `/tmp/rev-w3-3-01-*` scratch clones (subsequently deleted), never modifying the reviewed repository.

### Patch Replay & Bit-for-Bit Tree Verification
- Replayed `/tmp/deep-races-20261227/fix-w3-3-01-policy-source-dom0/patches/0001-policy-include-policy_source-in-dom0-allow-resolutio.patch` and `0002-tests-cover-policy_source-for-RemoteVM-to-dom0-calls.patch` with `git am --whitespace=error` onto `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`: `rc=0`, clean apply.
- Replayed Commit 1 `^{tree}`: `65d42efc576465884b88dc997ae3721816d27bd4` — **bit-for-bit identical** to source repo (`git diff` empty).
- Replayed `HEAD^{tree}`: `ed0bfcef6c411751220024c3ab9f039f25c58909` — **bit-for-bit identical** to source repo (`git diff` empty).

### 3-Arm Test Matrix & Neighboring Suites
- **Arm A (base + Commit 2 only):**
  - `pytest -o python_files=*.py -v qrexec/tests/policy/parser.py -k test_137` -> **FAILED as expected** (`rc=1`, `AssertionError`: missing `policy_source=test-remotevm1` in `target=dom0` allow response).
  - Full `qrexec/tests/policy/parser.py` on Arm A -> `1 failed, 108 passed` (only `test_137` fails).
- **Arm B (Commit 1 alone):**
  - `pytest -o python_files=*.py -q qrexec/tests/policy qrexec/tests/tools --ignore=qrexec/tests/tools/qrexec_policy_daemon.py` -> **PASS** (`rc=0`, `174 passed, 6 skipped`).
- **Arm C (HEAD = base + Commit 1 + Commit 2):**
  - `pytest -o python_files=*.py -v qrexec/tests/policy/parser.py -k test_137` -> **PASS** (`rc=0`, `1 passed`).
  - `pytest -o python_files=*.py -q qrexec/tests/policy qrexec/tests/tools --ignore=qrexec/tests/tools/qrexec_policy_daemon.py` -> **PASS** (`rc=0`, `175 passed, 6 skipped`):
    - `qrexec/tests/policy/parser.py`: `109 passed`
    - `qrexec/tests/policy/admin.py`: `13 passed`
    - `qrexec/tests/policy/admin_client.py`: `8 passed`
    - `qrexec/tests/policy/utils.py`: `1 passed, 6 skipped`
    - `qrexec/tests/tools/qrexec_legacy_convert.py`: `10 passed`
    - `qrexec/tests/tools/qrexec_policy_exec.py`: `20 passed`
    - `qrexec/tests/tools/qrexec_policy_graph.py`: `8 passed`
    - `qrexec/tests/tools/qubes_policy.py`: `3 passed`
    - `qrexec/tests/tools/qubes_policy_admin.py`: `3 passed`
  - **Pre-existing environment-limited suites (verified unrelated to patch):** 4 modules failed collection due to missing optional host Python packages (`gtkhelpers.py` and `rpcconfirmation.py` lack `gi.events`/`gbulb`; `server.py` and `qrexec_policy_daemon.py` lack `pytest_asyncio`), and `qrexec/tests/socket/{agent,daemon}.py` failed because `libvchan` / `vchan-socket` C headers are not installed on this build host.

### Standalone C Consumer Verification (ASan + UBSan)
- Compiled exact `parse_policy_response()` from `daemon/qrexec-daemon.c` and `target_refers_to_dom0()` from `daemon/qrexec-daemon-common.c` with `gcc -Wall -Wextra -Werror -fsanitize=address,undefined` in `/tmp` and fed all 6 emitted `dom0` allow response shapes (direct `dom0`, `@adminvm`, `uuid:0000...`, `target=dom0` redirect, `ask target=dom0`, and non-`RemoteVM` control).
- Result: `rc=0`, **6/6 PASS** with zero warnings or sanitizer errors. `parse_policy_response()` returns `RESPONSE_ALLOW`, sets `policy_source = "test-remotevm1"` on all 5 RemoteVM responses (resolving `source_domain` to `"test-remotevm1"`), and leaves `policy_source = NULL` on the control (falling back to `"test-relayvm1"`).

### Production Linters (Base vs HEAD)
- `black -l80 --check --diff qrexec`: `rc=0` (`43 files would be left unchanged`).
- `pylint qrexec`: `9.99/10` on both base and HEAD; **0 new warnings/errors** (only the 2 pre-existing warnings in untouched `qrexec/tools/qrexec_policy_exec.py:154` `broad-exception-caught` and `qrexec/tools/qubes_policy_admin.py:38` `invalid-envvar-default`).
- `mypy qrexec/policy/parser.py`: 13 pre-existing errors identical to base (shifted by +2 lines after line 819); **0 errors on added lines**.

### `style-check` Results (0 Failures Required)
- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind commit-msg --repo QubesOS/qubes-core-qrexec` (Commit 1): `rc=0`, **0 failures, 0 warnings** (`subject: 55 characters`, repo p90 56).
- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind commit-msg --repo QubesOS/qubes-core-qrexec` (Commit 2): `rc=0`, **0 failures, 0 warnings** (`subject: 53 characters`; 1 low-severity `INFO S2 heavy_subject`).
- `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind shape --repo QubesOS/qubes-core-qrexec --git <dir> --base e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`: `rc=0`, **0 failures, 0 warnings** (`tree: ed0bfcef6c411751220024c3ab9f039f25c58909`, `2 changed non-test code lines`, `23 test code lines for 2 non-test lines`).

---

## 3. Adversarial Security Review of Edge Cases

Verified empirically in a scratch replay clone and by full source tracing across `qrexec/policy/parser.py`, `qrexec/tools/qrexec_policy_exec.py`, `qrexec/tools/qrexec_policy_daemon.py`, `daemon/qrexec-daemon.c`, `daemon/qrexec-daemon-common.c`, and `libqrexec/exec.c`:

1. **Every `dom0` entry path covered:** Verified all 13 `RemoteVM -> dom0` variants — direct `dom0`, `@adminvm`, `uuid:00000000-0000-0000-0000-000000000000`; redirects `target=dom0`, `target=@adminvm`, `target=uuid:0000...`, `@default` / `""` with `target=dom0`; `user=root` with `autostart=no`; `ask` with `target=dom0`, `*` choosing `dom0`, `@adminvm` choosing `dom0`, and `default_target=dom0`. All 13 reach `AllowResolution.execute()`'s `if is_dom0(target):` branch and emit `policy_source=test-remotevm1`.
2. **All `AllowResolution` subclasses and callers:**
   - `LogAllowedResolution` and `NotifyAllowedResolution` (via `qrexec_policy_exec.handle_request()`) delegate via `super().execute()` and preserve `policy_source=test-remotevm1`; missing `"guivm"` on `RemoteVM` entries is handled cleanly via `try/except KeyError`.
   - `qrexec_policy_daemon.handle_client_connection()` end-to-end wire check with `requested_source=test-remotevm1` and `intended_target=dom0` emits `user=DEFAULT\nresult=allow\ntarget=dom0\nautostart=True\nrequested_target=dom0\npolicy_source=test-remotevm1`.
   - `AssumeYesForAskResolution` propagates through `handle_user_response()` -> `AllowResolution.execute()` -> emits `policy_source=test-remotevm1`.
   - `JustEvaluateAllowResolution` overrides `execute()` to return `"result=allow"` (evaluation-only, no execution path).
3. **Downstream `dom0` transport and identity propagation:**
   - `handle_execute_service_child()` (`daemon/qrexec-daemon.c:1214-1255`) assigns `source_domain = policy_source` while still passing `remote_domain_id` (the relay VM's real Xen domid) to `run_qrexec_to_dom0()` for vchan transport.
   - Executable `dom0` services receive `QREXEC_REMOTE_DOMAIN=<remotevm>` via `exec_qubes_rpc2()` (`libqrexec/exec.c:152`), and socket services (`qubesd`) receive `<svc+arg> <remotevm> <type> <target>\0` via `find_qrexec_service()` (`libqrexec/exec.c:870-873`).
4. **No spoofing or local-call regression:**
   - `Request.__init__()` (`qrexec/policy/parser.py:1051-1069`) validates `requested_source` before overwriting `self.source`, rejecting `dom0`, `@adminvm`, local AppVMs, RemoteVMs belonging to another relay, and unknown domains with `RequestError`.
   - Both `requested_source=""` and `requested_source=None` omit `policy_source=`, preserving exact wire compatibility for local VMs and relays calling `dom0` on their own behalf.
5. **Pre-existing out-of-scope observations (correctly excluded from W3-3-01 per C3.3 / C3.8(c)):**
   - `Request.__init__()` accepts `requested_source="uuid:<remotevm-uuid>"` (because `system_info["domains"]` indexes `uuid:` keys) and sets `self.source = self.requested_source` without resolving `uuid_to_name()`, so all 4 `AllowResolution.execute()` branches emit `policy_source=uuid:<uuid>` verbatim. This is pre-existing on `main` across all targets and properly outside W3-3-01.
   - `daemon/qrexec-daemon.c`'s `qrexec-policy-exec` fallback omitting `requested_source` is tracked separately under `#11487` / PR `#271`.
   - `daemon/qrexec-daemon.c:894` does not clear `*policy_source = NULL` at entry to `parse_policy_response()` (harmless for valid responses because `handle_execute_service_child()` initializes it to `NULL`); pre-existing C code outside this fix.

---

## 4. Removal-Only Shape Review (5 Questions, C5.5)

1. **State owner & smallest change:**
   - `AllowResolution.execute()` in `qrexec/policy/parser.py` is the single owner that formats `result=allow` responses across all target kinds (`dom0`, `@dispvm:`, `RemoteVM`, and regular VMs).
   - Commit 1 adds 2 lines (`+2/-0`) inside `if is_dom0(target):`. This is the smallest possible correct fix and does only what fixes the bug.
2. **Duplicated logic:**
   - `if request.requested_source: lines.append(f"policy_source={request.source}")` appears in 3 branches on base (`qrexec/policy/parser.py:836-837`, `876-877`, `889-890`) and 4 branches on HEAD (+ `819-820`).
   - Keeping the existing early-return branch structure instead of refactoring all 4 branches into a single return avoids rewriting ~60 untouched lines of `AllowResolution.execute()`, matching C3.1/C1.4 and the `qubes-core-qrexec` guide.
   - In Commit 2 (`qrexec/tests/policy/parser.py`), shared setup is factored into `_execute_dom0_policy_source` and a 5-case `subTest` loop rather than repeating test boilerplate.
3. **Existing helpers, constants, and fixtures (searched `qrexec/policy/parser.py`, `qrexec/utils.py`, `qrexec/tools/qrexec_policy_exec.py`, `qrexec/tests/policy/parser.py`):**
   - Production code reuses existing `is_dom0(target)`, `request.requested_source`, `request.source`, and `lines`.
   - Test code lives in existing `TC_40_evaluate(ParserTestCase)` after `test_136_*` and reuses `self.system_info`, `test-relayvm1`, `test-remotevm1`, and `test-vm2`.
   - Minor non-blocking note on Commit 2: `ParserTestCase.gen_req` (`qrexec/tests/policy/parser.py:235`) could replace `parser.Request(...)` in `_execute_dom0_policy_source` (though neighboring `requested_source` tests `test_125`–`test_130` also call `parser.Request(...)` directly), and the 3rd element `requested_target` in `cases` equals `target` in all 5 rows. Neither affects clarity, maintainability, or `style-check` (23 test code lines, 0 warnings).
4. **Anything removable:**
   - Production commit (`b300137a399b70066a7576f991dfeb30ff8e1d09`): **nothing removable** (2/2 lines strictly required).
   - Test commit (`711ae41a78bcc55d39bde8c177c9fdd67e64f812`): all 6 tested scenarios exercise distinct paths (`dom0`, `@adminvm`, `uuid:0...` kept unexpanded by `Allow.evaluate`, `target=dom0` redirect, `ask target=dom0` via `from_ask_resolution`, and empty-`requested_source` control). No hunks, branches, or tests need deletion; the minor tuple/helper trim noted in Q3 is purely cosmetic and does not justify a rework round.
5. **Changes beyond the bug:**
   - **None.** Only `qrexec/policy/parser.py` (`+2/-0`) and `qrexec/tests/policy/parser.py` (`+57/-0`) are touched; no version/changelog edits, no unrelated formatting, no behavioral drift.

---

## Final Verdict

**`SHIP`**

- Reviewed Commit 1: `b300137a399b70066a7576f991dfeb30ff8e1d09` (tree `65d42efc576465884b88dc997ae3721816d27bd4`)
- Reviewed Commit 2 (`HEAD`): `711ae41a78bcc55d39bde8c177c9fdd67e64f812` (`HEAD^{tree}` `ed0bfcef6c411751220024c3ab9f039f25c58909`)
