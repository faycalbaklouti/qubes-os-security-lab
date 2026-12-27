# Cross-Family Code & Shape Review (Round 3) — R2-QREXEC-01 (`QubesOS/qubes-core-qrexec`)

- **Reviewer:** Gemini 4 Neon (independent cross-family review; Round-3 revision by Claude Sonnet 5.6 / 5.5)
- **Date:** 2026-12-27
- **Guide read:** `qubes-core-qrexec` (`qubes-code-quality/references/repos/qubes-core-qrexec.md`)
- **Target Repo (read-only, verified untouched):** `/tmp/deep-races-20261227/fix-r2-qrexec-01/repo` (branch `fix/remotevm-policy-fallback`)
- **Base (`origin/main`):** `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` (tree `91aeb9e1215c33073f19b513241135b1c946d93f`)
- **Commit 1:** `e266b22310ecd3f4bae7b8b649712336610b9318` (`daemon: preserve requested source in policy fallback`), tree `84edb52f9bfabf878b5932762c6ff93e14628e95`
- **Commit 2 (`HEAD`):** `2efd0b50f72c0c2e4805c20fab431c2d6d61d5d1` (`tests: cover requested source in policy fallback`), tree `8c577c559db1e7c69b376955218c2dff4062d264`
- **Reviewed `HEAD^{tree}`:** `8c577c559db1e7c69b376955218c2dff4062d264`
- **Shape Review Verdict (C5.5):** `ship`
- **Overall Verdict:** `SHIP`

---

## Verification Results (Fresh `/tmp` Scratch Clones)

### 1. Commit 1 Unchanged
- `git rev-parse HEAD~1^{tree}` is `84edb52f9bfabf878b5932762c6ff93e14628e95`, byte-identical to the previously approved Round-2 Commit 1 (`e266b22310ecd3f4bae7b8b649712336610b9318`; 2 files, `+18/-8`, 26 changed non-test lines).
- Author and committer on both commits: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Zero `Co-authored-by` or `Signed-off-by` trailers; zero leaked lab identifiers in patches.

### 2. Blocker R2-1 Resolved (`test_036_requested_source_leading_dash`)
- `qrexec/tests/tools/qrexec_policy_exec.py:543-555`: removed the 9-line fake `"--assume-yes-for-ask"` domain dict and unused `system_info` parameter, collapsed `def test_036_requested_source_leading_dash(policy, agent_service):` to 66 chars, and switched to `policy.set_ask(["test-vm1", "test-vm2"])`.
- **Formatting & lint:**
  - `black -l80 --check --diff qrexec` passed cleanly with **43 files would be left unchanged** on both `black 26.5.1` and `black 26.12.0` (exact match with base).
  - `pylint --rcfile=.pylintrc qrexec`: `9.99/10`, 0 new warnings (identical 2 pre-existing warnings at `qrexec_policy_exec.py:154` and `qubes_policy_admin.py:38`).
- **Behavior & mutation verification:**
  - **HEAD:** `test_035_requested_source` and `test_036_requested_source_leading_dash` pass (`22 passed in 0.08s`).
  - **Base (Arm 1):** `test_036_requested_source_leading_dash` fails (`SystemExit: 2`, `unrecognized arguments: --requested-source=--assume-yes-for-ask`).
  - **Broken forwarding (`requested_source=None`):** fails (`policy.Ask` invoked instead of `[notify_call("deny")]`).
  - **Simulated flag injection (`requested_source=None` + `assume_yes_for_ask=True`):** fails (`retval` becomes `user=user\nresult=allow...` instead of `result=deny`).
  - **Two-token argv (`["--requested-source", "--assume-yes-for-ask", ...]`):** fails (`SystemExit: 2`, `expected one argument`).
  - *Note on `assume_yes_for_ask=True` alone:* forcing `assume_yes_for_ask=True` while `requested_source="--assume-yes-for-ask"` is still forwarded remains green because `parser.Request.__init__` raises `RequestError` on the unknown requested source before `policy.evaluate()` inspects `assume_yes_for_ask`. That is expected behavior; `test_036` catches every broken-parsing or dropped-forwarding path without using a fake domain fixture.
- **Additional Round-3 Commit 2 cleanups checked:**
  - `qrexec/tests/socket/daemon.py:59`: `[ "$#" -gt 0 ] && shift` resolves the R2 non-blocking `dash` nit.
  - `test_035_requested_source` trimmed to minimal `{"type": "RemoteVM", "relayvm": "source"}` (the two keys read by `parser.Request` at `qrexec/policy/parser.py:1049-1067`; `NotifyAllowedResolution` handles missing `guivm` via `try/except KeyError`), avoiding an extra `test-copy` warning while still failing on base and under `requested_source=None`.

### 3. Patch / `git am` Replay, 3-Arm Tests, and `style-check`
- **Patch replay onto `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`:**
  - `git am 0001-daemon-preserve-requested-source-in-policy-fallback.patch`: `rc=0`, exact tree `84edb52f9bfabf878b5932762c6ff93e14628e95` (matches Commit 1).
  - `git am 0002-tests-cover-requested-source-in-policy-fallback.patch`: `rc=0`, exact tree `8c577c559db1e7c69b376955218c2dff4062d264` (matches `HEAD^{tree}`).
  - `diff -u` against fresh `git format-patch` is empty for both patch files.
- **3-Arm test matrix** (GCC `-Wall -Wextra -Werror` and Clang ASan+UBSan with `ASAN_OPTIONS=leak_check_at_exit=0` matching `run-tests:23`; socket tests run with `-k "not test_run_vm_command_from_dom0_with_local_command"`):
  - **Arm 1 (Base + Commit 2 tests):** GCC build `rc=0` (0 warnings); `qrexec_policy_exec.py` `2 failed, 20 passed, 2 errors` (`test_035`, `test_036`); `socket/daemon.py` `1 failed, 47 passed, 1 deselected` (`test_new_style_request_requested_source` fails, `test_new_style_request` passes).
  - **Arm 2 (Commit 1 alone):** GCC build `rc=0` (0 warnings), `qrexec_policy_exec.py` `20 passed`, `socket/daemon.py` `47 passed, 1 deselected`, broader policy+tools `174 passed, 6 skipped`; Clang ASan+UBSan build `rc=0` (0 C warnings beyond Makefile `-pie` notice), `socket/daemon.py` `47 passed, 1 deselected`, 0 sanitizer logs.
  - **Arm 3 (HEAD):** GCC build `rc=0` (0 warnings), `qrexec_policy_exec.py` `22 passed`, `socket/daemon.py` `48 passed, 1 deselected`, broader policy+tools `176 passed, 6 skipped`; Clang ASan+UBSan build `rc=0`, `socket/daemon.py` `48 passed, 1 deselected`, 0 sanitizer logs.
- **`style-check`:**
  - `--kind commit-msg --repo QubesOS/qubes-core-qrexec` Commit 1: `0 failures, 0 warnings`.
  - `--kind commit-msg --repo QubesOS/qubes-core-qrexec` Commit 2: `0 failures, 0 warnings`.
  - `--kind shape --repo QubesOS/qubes-core-qrexec --base e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`: `0 failures, 2 warnings` (`INFO tree: 8c577c559db1e7c69b376955218c2dff4062d264`, `INFO size: 26 changed non-test code lines`; `WARN test-copy` on `qrexec_policy_exec.py:533-537` matches the module's standard allow-response assertion block; `WARN old-tests` covers the 3 lines of `POLICY_PROGRAM` stub updated to skip options before `--`).

---

## Removal-Only Shape Review (C5.5)

1. **Smallest change fixing the symptom:** Yes — 26 non-test lines (`+18/-8`) in Commit 1, 75 test lines (`+72/-3`) in Commit 2.
2. **State ownership and duplicated logic:** `parser.Request` remains the single owner of `RemoteVM`/`relayvm` validation; zero duplicated production logic and no remaining duplicated test fixture dicts.
3. **Reuse of existing helpers/fixtures:** Reuses `xasprintf()`, `handle_request(..., requested_source=...)`, `TestDaemon.send_trigger_service(..., source_domain_name=...)`, and existing `policy`/`system_info`/`agent_service` fixtures.
4. **Anything to delete:** None.
5. **Changes beyond the bug:** None.

**Verdict:** `SHIP` (exact reviewed `HEAD^{tree}`: `8c577c559db1e7c69b376955218c2dff4062d264`).
