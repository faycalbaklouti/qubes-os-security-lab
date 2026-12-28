# Independent Cross-Family Code & Removal-Only Shape Review (Round 2): webcam-detach-fix

- **Reviewer:** Gemini 4 Neon (read-only cross-family review)
- **Date:** 2026-12-28
- **Target repo:** `/work/repo` (untouched; verified `git status --short --ignored` clean before and after review)
- **Branch:** `fix/webcam-detach-and-policy-window`
- **Base (`origin/main`):** `7ac36a3ba6eb9e61379267f35018bdad1ffbf6c9`
- **Commit 1 (production only):** `7c59738700514a3ed0301ddc081c1d761c91e6a0` (`tree d0bffc332fde0c97743361a3930a6a438352ebdc`) — `Bound webcam attach and lock the sender state`
- **Commit 2 (tests only / `HEAD`):** `7903a6c8e7ea1a3cc12aa1300349536839fcf6dc` (`tree 28544fc63c66a257f5758f5856ff1cfb081a6896`) — `tests: add unit tests for webcam attach and detach`
- **Reviewed `HEAD^{tree}`:** `28544fc63c66a257f5758f5856ff1cfb081a6896`
- **Verdict:** **SHIP** (code & removal-only shape review pass on exact tree `28544fc63c66a257f5758f5856ff1cfb081a6896`; live Qubes OS 4.3.2 end-to-end verification still required prior to upstream submission, as noted in `SUMMARY-R2.md`)

All five Round-1 blocking defects (F1–F5), both non-blocking defects (F6–F7), and the minor style nits (F8) from `review-gemini-neon.md` are resolved cleanly and verified empirically on isolated clones of Commit 1 and `HEAD`. Commit hygiene, patch exports, CI linters, unit tests (`-X dev -W error`), and `style-check` (`0 failures`) all pass.

---

## 1. Commit Hygiene, Patch Parity & Metadata Audit

| Check | Commit 1 (`7c59738`) | Commit 2 (`7903a6c`) | Result |
|---|---|---|---|
| Production vs test split | `core3ext/qvc/__init__.py` (+117/-21), `sender/service.py` (+2/-2), `sender/webcam.py` (+33/-4); 0 test files | `tests/test_webcam_attach.py` (+327); 0 production files | PASS |
| Author & committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` | PASS |
| Forbidden trailers (`Co-authored-by` / `Signed-off-by`) | None (commit & patch) | None (commit & patch) | PASS |
| `patches/` vs `git format-patch origin/main..HEAD` | Exact byte-for-byte match (`sha256 d669ad0d794240b2c67c98a45e2b46bdcdf1f44aa04c85e1a5e210516b125d88`) | Exact byte-for-byte match (`sha256 3a9bcb1d6c93f77a2319e28339683da4493b64e0bc66e82beab173c9ba9db156`) | PASS |
| `git am` onto `origin/main` (`7ac36a3`) | Reproduces exact tree `d0bffc332fde0c97743361a3930a6a438352ebdc` | Reproduces exact `HEAD^{tree}` `28544fc63c66a257f5758f5856ff1cfb081a6896` | PASS |
| `git diff --check origin/main..HEAD` | Clean (exit 0) | Clean (exit 0) | PASS |
| `style-check --kind commit-msg --repo QubesOS/qubes-video-companion` | `0 failures, 0 warnings` (subject 45 chars; INFO S3 `is detached`) | `0 failures, 0 warnings` (subject 50 chars) | PASS |
| `style-check --kind shape --git <repo> --base origin/main --repo QubesOS/qubes-video-companion` | — | `0 failures, 1 warnings` (`WARN size: 179 changed non-test code lines`, justified; `INFO test-ratio: 263 test code lines for 91 non-test lines`; `INFO tree: 28544fc63c66a257f5758f5856ff1cfb081a6896`) | PASS |

---

## 2. Independent Re-Verification of Every Round-1 Finding

All probes ran on an isolated clone of `HEAD` (`28544fc63c66a257f5758f5856ff1cfb081a6896`) inside a private `unshare -m` mount namespace with a private tmpfs on `/run/qubes` under `python3 -X dev -W error`.

| Round-1 ID | Defect | Revised Mechanism | Independent Empirical Verification | Status |
|---|---|---|---|---|
| **F1 [HIGH]** | Concurrent double `qvc.WebcamDetach` during detach-while-attaching | `PendingAttach.abort()` sets `self.aborted = True`; `on_device_pre_attach_webcam()` `finally:` only calls `on_device_detach_webcam()` when `not pending.aborted and device.attachment == vm` (`core3ext/qvc/__init__.py:464-467`). | Probe D3 (0.15 s async `qvc.WebcamDetach` delay): `qvc.WebcamDetach runs: 1`, `detach: ok`; `test_030` holds async detach via `asyncio.Event` until attach settles and passes `assert_awaited_once_with`. | **CLOSED** |
| **F2 [HIGH]** | Unclosed race window during `await vm.run_service()` | Both `vm.run_service()` and `process.communicate(stdin)` run inside `PendingAttach.run()` under one `asyncio.wait_for(..., ATTACH_TIMEOUT)`; `if self.aborted: self.kill()` executes immediately when `vm.run_service()` returns (`core3ext/qvc/__init__.py:231-248, 449-453`). | Probe D2 (shutdown during `vm.run_service()`): `policy files at shutdown: 0`, `attach: QubesException: Device attach failed:`, `call exit code: -9`. Probe A2 (50x `kill()` -> `communicate(stdin)` under `-X dev -W error`): `0` errors. Probe A3 (detach during `vm.run_service()`): `pol_after_detach=[]`, `proc_rc=-9`, `cache={'dev-video0': None}`, `pending={}`. `test_022` & `test_042` pass. | **CLOSED** |
| **F3 [MED-HIGH]** | Policy file not unlinked synchronously on detach or domain shutdown | `allow_qrexec_call()` yields a single `revoke()` closure (`core3ext/qvc/__init__.py:211-218`), bound to `pending.revoke` synchronously before the first `await`; `PendingAttach.abort()` calls `self.revoke()` synchronously (`:268`). | Probe D6 (sender shutdown), Probe D2 (receiver shutdown), Probe A3 (detach while starting), Probe A4 (unmocked `utils.device_list_change`), `test_030`: `policy files == 0` immediately upon handler return and before `qvc.WebcamDetach` starts. | **CLOSED** |
| **F4 [MED]** | Two frontends concurrently attaching the same webcam port | `self.pending_attaches` is keyed by `(device.backend_domain.name, device.port_id)` (`core3ext/qvc/__init__.py:427-432`); second frontend raises `DeviceAlreadyAttached` before touching `devices_cache` or creating a policy. | Probe D1: `second attach refused: True` (`DeviceAlreadyAttached`), `policy files: 1`, `devices_cache: work`. Probe A8 confirms a different port (`dev-video1`) attaches concurrently (`both_pols=2`) and reattach succeeds after cancel. `test_050` & `test_060` pass. | **CLOSED** |
| **F5 [MED]** | `SIGTERM`-vs-`atexit` regression in `sender/service.py` | `Webcam.record_connect_state()` installs `signal.signal(signal.SIGTERM, lambda *_args: sys.exit(0))` first and registers `atexit.register(self._cleanup_connect_state)` immediately after acquiring the lock and before writing PID/QubesDB state (`sender/webcam.py:196, 217-224`). | Real-process `sender-run.sh` Run C (`qvc.WebcamDetach` during 2 s `Notify.show()`): `stream process exit 0`, `pidfile: (absent)`, `connected-to now: ''`. Independent Probe S2-extra (real subprocess `SIGTERM` during first `qdb.write`): `rc=0`, `pidfile_exists=False`, QubesDB cleared to `''`. `test_030` & `test_031` pass. | **CLOSED** |
| **F6 [LOW-MED]** | Stale `devices_cache` on receiver shutdown after stream start | `on_device_pre_attach_webcam()` `finally:` unconditionally resets `cache[device.port_id] = None` when `not attached` and `cache.get(device.port_id) == vm` (`core3ext/qvc/__init__.py:460-463`). | Probe D4: `devices_cache: None`. Probe A4 with unmocked `utils.device_list_change`: backend shutdown leaves `cache_backend={}` (does not resurrect removed port); frontend shutdown resets `cache_backend={'dev-video0': None}`. | **CLOSED** |
| **F7 [LOW]** | Unstored/unclosed lock fd in `sender/webcam.py` | Stored in `self.pidfile_fd`, closed on `BlockingIOError` (`:206`), closed on `samestat` mismatch (`:214`), and closed immediately after `os.unlink(self.pidfile)` in `_cleanup_connect_state()` (`:189-191`); uses `os.path.samestat(os.fstat(fd), os.stat(self.pidfile))`. | Probe S1: `inheritable=False` (`O_CLOEXEC`), `child_sees_lock=False`, `fds_leaked=set()`. Probe S3 (5 rounds x 6 concurrent real processes): `winners=5`, `anomalies=0`, `overlapping_streams=0`, `final_active=None`. `sender-run.sh` Runs A & B pass. | **CLOSED** |
| **F8 [INFO]** | Style nits (`encoding="ascii"`, redundant pylint comment) | Added `encoding="ascii"` at `core3ext/qvc/__init__.py:208`; removed redundant `# pylint: disable=raise-missing-from`. | `flake8 --max-line-length=80` on all added/modified lines of Commit 1 and all of Commit 2: `0` issues. | **CLOSED** |

### Additional Independent Adversarial Checks (Non-Blocking Notes)

- **Probe A4 (unmocked `utils.device_list_change`), Probe A7 (`open()` failure in `allow_qrexec_call`), Probe A8 (concurrent distinct port + reattach), Probe D5 (300 KB stdout, early closed stdin, external cancel under `-W error`), Probe X1 (simultaneous detach + receiver shutdown):** all passed cleanly with zero leaked policy files, processes, or pending entries.
- **INFO (accepted 1-turn race, Probe A1):** If `PendingAttach.abort()` runs after `self.process` has already exited `0` (either in the 1-event-loop-turn window before `communicate()` resumes, or in a synthetic mock where `vm.run_service()` returns an already-exited-`0` process before `self.kill()`), `PendingAttach.run()` checks `self.process.returncode` without checking `self.aborted` and returns normally (`attached = True`). There is no security impact (the policy is already unlinked synchronously, no subprocess or `pending_attaches` entry leaks, and no stream stays running) and `SUMMARY-R2.md` explicitly documents this accepted 1-turn race under "Not verified". Non-blocking.
- **INFO (minor test-runner fd hygiene, Probe S1):** `TC_00_SenderState.test_010_second_start_fails_and_keeps_state` verifies production `sender/webcam.py` leaks 0 fds on busy exit, but does not invoke the first sender's registered `atexit` callback at test teardown, leaving 1 raw integer fd open in the unittest process until process exit (`delta=1`, zero warnings under `-X dev -W error`; production code verified `fds_leaked=set()`). Non-blocking.

---

## 3. Removal-Only Shape Review (C5.5 — Exact `HEAD^{tree}` `28544fc63c66a257f5758f5856ff1cfb081a6896`)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   Commit 1 changes 179 non-test lines across three files (`core3ext/qvc/__init__.py` +117/-21, `sender/webcam.py` +33/-4, `sender/service.py` +2/-2; 91 significant non-test lines). No 1–5 line fix works because webcam-detach-fix spans both trust domains: the sender needs non-truncating `os.open` + non-blocking `fcntl.flock` + `os.path.samestat` retry + early `SIGTERM`/`atexit` + unlink-before-close fd tracking before UI startup, and the dom0 extension must replace `QubesVM.run_service_for_stdio()` (which leaks the subprocess on cancel/timeout) with a per-port `PendingAttach` bounded by one `asyncio.wait_for(..., ATTACH_TIMEOUT)` covering startup and completion, synchronous policy revocation on detach/shutdown, UUID policy filenames, single-pending-attach-per-port enforcement, and double-detach/cache-reset safety. Every line in Commit 1 serves that fix directly.

2. **Owner of the state and every place computing, filtering, or scheduling the same thing (file & line):**
   - **Sender pidfile, lock fd, and QubesDB `connected-to`:** Owned by `Webcam.record_connect_state()` and `Webcam._cleanup_connect_state()` (`sender/webcam.py:185-224`), called once from `Service.start_service()` (`sender/service.py:40`; `ScreenShare` inherits the base no-op at `:94`). `SIGTERM` handler is set at `sender/webcam.py:196` (closing the pre-`TrayIcon` window) and `sender/tray_icon.py:85` (unchanged, still required for `ScreenShare`).
   - **Runtime policy file:** Owned by `allow_qrexec_call()` (`core3ext/qvc/__init__.py:205-218`, sole caller at `:442-447`), with a single `os.unlink(fname)` inside its `revoke()` closure (`:211-213`), called from `PendingAttach.abort()` (`:268`) and `allow_qrexec_call` `finally:` (`:218`).
   - **Pending attach lifecycle:** Owned by `PendingAttach` (`core3ext/qvc/__init__.py:221-269`), stored in `WebcamDeviceExtension.pending_attaches` (`:276`), keyed by `(backend_name, port_id)`. Inserted at `:438`, deleted only at `:459`, aborted via `PendingAttach.abort()` from `on_device_detach_webcam()` (`:475-479`) and `on_domain_shutdown()` (`:551-553`). `self.process.kill()` lives in one method `PendingAttach.kill()` (`:260-263`, called from `:243`, `:247`, `:269`).
   - **Detach & `devices_cache` reset:** `on_device_pre_attach_webcam()` `finally:` (`:460-467`) resets `devices_cache[backend][port_id]` when still pointing at `vm` and reuses `self.on_device_detach_webcam()` (`:467`) instead of duplicating `qvc.WebcamDetach`.
   - **Independently verified duplication counts (`origin/main` -> Commit 1 across `core3ext/qvc/__init__.py`, `sender/service.py`, `sender/webcam.py`, `sender/tray_icon.py`):**
     - `os.unlink(`: 2 -> 2 (`core3ext/qvc/__init__.py:213`, `sender/webcam.py:189`)
     - `.kill()`: 0 -> 4 (1 `process.kill()` in `PendingAttach.kill()` at `:263`; 3 calls to `self.kill()` at `:243, :247, :269`)
     - `contextlib.suppress(`: 0 -> 2 (`FileNotFoundError` at `:212`, `ProcessLookupError` at `:262`)
     - `os.close(`: 0 -> 3 (`sender/webcam.py:191` post-unlink, `:206` busy exit, `:214` replaced-file retry)
     - `signal.signal(`: 1 -> 2 (`sender/webcam.py:196`, `sender/tray_icon.py:85`)
     - `devices_cache[`: 5 -> 6 (added `:461` failure/abort reset)
     - `on_device_detach_webcam(`: 1 -> 2 (`:467` reuses `:470`)
     - `pending_attaches`: 0 -> 7 (`:276, :428, :431, :438, :459, :475, :551`; single remover `:459`)
     - `record_connect_state(`: 3 -> 3 (`sender/service.py:40, :94`, `sender/webcam.py:193`)
     - `allow_qrexec_call`: 2 -> 2 (`core3ext/qvc/__init__.py:205, :442`)
   - **Tests (`tests/test_webcam_attach.py`):** 263 significant test lines for 91 non-test lines (ratio 2.89:1, within C4.3's 3:1 bound; `style-check` emits zero `prod-copy`, `same-stmt`, or `test-copy` warnings).

3. **Existing helpers, constants, or fixtures searched:**
   Checked `core3ext/qvc/__init__.py`, `sender/{webcam,service,screenshare,tray_icon}.py`, `qubes-rpc/services/qvc.*`, `tests/qvctests/integ.py`, `qubes-core-admin/qubes/{vm/qubesvm.py,devices.py,ext/utils.py}`, and `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py`.
   - Reused: `on_device_detach_webcam()`, `sanitize_stderr_for_log()`, `QVCNotInstalled`, `qubes.exc.DeviceAlreadyAttached`, `os.path.samestat()`, and `qubes-app-linux-usb-proxy`'s `RUNTIME_POLICY_DIR` + `uuid.uuid4().hex` + `open(..., "x", encoding="ascii")` pattern.
   - Confirmed `QubesVM.run_service_for_stdio()` (`qubes/vm/qubesvm.py:2327-2356`) does not terminate/reap on cancel/timeout, and `qubes/devices.py:352-388` (`DeviceCollection.detach`) dispatches `device-pre-detach:webcam` once `connected-to` is visible.
   - Confirmed no existing unit-test suite exists (`tests/qvctests/integ.py` is openQA live-VM only), so `tests/test_webcam_attach.py` (`TC_00_`, `TC_10_`) fits Qubes conventions.

4. **Hunks, branches, and tests to delete:**
   **None.** Every production hunk and test maps directly to webcam-detach-fix or a reproduced Round-1 defect. On `SUMMARY-R2.md`'s explicit C3.8 question regarding moving `atexit.register(self._cleanup_connect_state)` ahead of `os.ftruncate`/`os.write`/`qdb.write` (`sender/webcam.py:217`) and `test_031` (2 lines): keep both — the move is net 0 lines and prevents an orphaned pidfile/QubesDB entry if `SIGTERM` (armed at `:196`) lands while publishing state.

5. **Changes beyond the bug:**
   **None.** `PIDFILE_DIR` and `RUNTIME_POLICY_DIR` are minimal testability constants; no packaging, version, changelog, CI, or unrelated fixes (the pre-existing `attach_and_notify()` bug calling nonexistent `on_device_attach_webcam` was properly kept out of scope).

**Shape verdict:** **SHIP** on exact `HEAD^{tree}` `28544fc63c66a257f5758f5856ff1cfb081a6896`.

---

## 4. Independent Verification Results (Isolated Clones; Target Repo Untouched)

| Target | Command | Result |
|---|---|---|
| Commit 1 (`7c59738`, tree `d0bffc33...`) | `shellcheck -x -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(git ls-files))` | Exit 0 |
| Commit 1 | `PYTHONPATH=ci/test-packages pylint $(find sender receiver scripts -type f -name '*.py')` | `10.00/10`, exit 0 |
| Commit 1 | `PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=core3ext:$CA:$QREXEC python3 -c 'import qvc; qvc.WebcamDeviceExtension()'` | `import qvc ok`, exit 0 |
| Commit 1 | `py_compile` all tracked `.py` files | `py_compile ok 14`, exit 0 |
| Commit 1 | `python3 -X dev -W error -m unittest discover -s tests -v` / `pytest -v tests` | `Ran 0 tests` / `collected 0 items` (exit 5; confirms zero tests in Commit 1) |
| `HEAD` (`7903a6c`, tree `28544fc6...`) | `shellcheck -x -e SC1117 ...` | Exit 0 |
| `HEAD` | `PYTHONPATH=ci/test-packages pylint ...` | `10.00/10`, exit 0 |
| `HEAD` | `flake8 --max-line-length=80` on added/modified lines of Commit 1 and all of `tests/test_webcam_attach.py` | 0 issues, exit 0 |
| `HEAD` | `import qvc` + `py_compile` all tracked `.py` files | `import qvc ok`, `py_compile ok 15`, exit 0 |
| `HEAD` (with qubes modules) | `unshare -m ... python3 -X dev -W error -m unittest discover -s tests -v` | `Ran 16 tests in 0.376s - OK`, exit 0 |
| `HEAD` (without qubes modules) | `unshare -m ... python3 -X dev -W error -m unittest discover -s tests -v` | `Ran 16 tests in 0.039s - OK (skipped=11)`, exit 0 |
| `HEAD` (with qubes modules) | `unshare -m ... pytest -v tests` | `16 passed in 0.55s`, exit 0 |
| `HEAD` (author + independent probes) | `r2-dom0-probes.py`, `sender-run.sh`, independent Probes A1–A8 / S1–S3 | All Round-1 defects (F1–F8) verified closed; exit 0 |
| Commit 1 & Commit 2 messages | `style-check --kind commit-msg --repo QubesOS/qubes-video-companion` | `0 failures, 0 warnings` each, exit 0 |
| Branch shape | `style-check --kind shape --git <repo> --base origin/main --repo QubesOS/qubes-video-companion` | `0 failures, 1 warnings (size: 179)`, tree `28544fc63c66a257f5758f5856ff1cfb081a6896`, exit 0 |
| Target repo post-review check | `git status --short --ignored` & `git rev-parse HEAD^{tree}` | Clean, untouched (`28544fc63c66a257f5758f5856ff1cfb081a6896`) |
