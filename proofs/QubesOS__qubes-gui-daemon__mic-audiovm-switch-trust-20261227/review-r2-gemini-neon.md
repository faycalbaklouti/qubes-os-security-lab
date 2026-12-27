# Independent Cross-Family Code & Shape Review (Round 2) — R3-08 (`qubesguidaemon/mic.py`)

- **Verdict:** `SHIP`
- **Reviewer model / family:** Gemini 4 Neon (independent cross-family round-2 code & shape review of Claude Sonnet 5.6 / 5.5 revision)
- **Reviewed repository (read-only, verified untouched):** `/tmp/deep-races-20261227/fix-r3-08-mic-qdb/repo` (`QubesOS/qubes-gui-daemon`, branch `fix/mic-audiovm-switch-trust`)
- **Base SHA:** `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6` (tree `24c9669c8d74fc048f854c2ee4455211f125ba22`)
- **Commit 1 SHA:** `5687c37b8608668241b008d2ee3f52c17cf6767d` (tree `e0fd9dad64de8f91d95a1228340b11c179700976`)
- **Reviewed `HEAD` SHA:** `b5a44d75f0012ba47f924b20751efb92f71ec84c`
- **Reviewed `HEAD^{tree}`:** `969f8e43f89f1eac37d1bc5215ac98288afb67aa`
- **Guides read:** `qubes-code-quality/SKILL.md` and `qubes-code-quality/references/repos/qubes-gui-daemon.md` (2026-12-27 UTC)

---

## Executive Summary

All three round-1 blockers from `review-gemini-neon.md` are resolved cleanly and verified empirically against a fresh `/tmp` scratch clone replayed from the exported `.patch` files.

Separating dom0's authoritative microphone-authorization record (`/audio-input-allowed/<vm>`, max 52 bytes <= `QDB_MAX_PATH` 64) from dom0's live `pacat-simple-vchan` control key (`/audio-input-config/<vm>`) closes the untrusted AudioVM forgery bug, eliminates the `on_device_list_attached_mic()` split-brain, prevents stale mic resurrection across `audiovm=None` / halted AudioVM / AudioVM restart transitions, handles `property-reset:audiovm`, and avoids duplicate dom0 writes/removes on the default `audiovm == dom0` path.

No blocking code, security, test, formatting, or shape defects remain on `HEAD^{tree}` `969f8e43f89f1eac37d1bc5215ac98288afb67aa`.

---

## 1. Round-1 Blocker Verification (Probes 1–5 + Adversarial Probes 6–12)

All probes ran against the fresh `/tmp` `git am`-replayed tree (`969f8e43f89f1eac37d1bc5215ac98288afb67aa`) with `qubes-core-admin` on `PYTHONPATH`.

### Blocker 1 — Split-brain with `on_device_list_attached_mic()` (`mic.py:115-124`) — **RESOLVED**
- `on_device_list_attached_mic()` no longer reads untrusted `audiovm.untrusted_qdb`. It reads `dom0.untrusted_qdb` at `/audio-input-config/<vm>` when `audiovm == dom0` and `/audio-input-allowed/<vm>` otherwise.
- **Probe 1 (compromised `sys-audio1` writes `"0"` to own QDB after legitimate attach):** `on_device_list_attached_mic()` still reports the mic attached (`len=1`), so `qvm-device mic detach` succeeds and clears both `sys-audio1` and `dom0`; a subsequent switch to `dom0` writes `b"0"` to `dom0:/audio-input-config/work`.
- **Probe 1b (compromised `sys-audio1` writes `"1"` without prior attach):** `on_device_list_attached_mic()` returns `[]`, preventing spoofed `qvm-device mic ls` and `DeviceAlreadyAttached` DoS.

### Blocker 2 — Namespace collision with dom0's live `/audio-input-config/<vm>` & stale mic resurrection — **RESOLVED**
- Attaching a mic while `vm.audiovm != dom0` writes `/audio-input-allowed/<vm> = "1"` in `dom0` and leaves `dom0:/audio-input-config/<vm>` untouched (never armed for another AudioVM).
- `on_property_set()` (`mic.py:216-244`) removes `/audio-input-allowed/<subject>` whenever `not (old_running and new_running)`, disarms `dom0:/audio-input-config/<subject>` (`"0"`) when `oldvalue == dom0`, and writes explicit `"0"` (or `"1"` when legitimately transferred between two running AudioVMs) to `newvalue` only when `new_running`.
- `on_domain_qdb_create()` (`mic.py:292-306`) removes `/audio-input-allowed/<qube>` for both the starting qube and every qube it serves as `audiovm` (preventing stale dom0 state after an AudioVM restarts with a fresh QubesDB), and removes stale `dom0:/audio-input-config/<vm>` when `vm.audiovm != dom0`.
- **Probe 2a (`sa1` attach -> `audiovm=None`):** `dom0:/audio-input-config/work` never armed; after `None`, `dom0` QDB is `{}`.
- **Probe 2b (`None -> dom0`):** `dom0` QDB becomes `{'/audio-input-config/work': b'0'}`, listing `0`.
- **Probe 2c (`None -> sa2`):** `sa2` QDB becomes `{'/audio-input-config/work': b'0'}`, `dom0` QDB `{}`.
- **Probe 2d (`sa2 -> sa3 -> dom0`):** both `sa3` and `dom0` receive `b'0'`; no mic resurrection.
- **Probe 3 (`sa1` attach -> halted `sa2` -> `sa2` starts -> `sa3` / `dom0`):** warning logged, no `AttributeError` crash, `allowed` removed, `sa2` start clears served qube records, and later switches to `sa3` and `dom0` write `b'0'`.
- **Probe 3b (`sa1` attach -> `sa1` halts/crashes -> `dom0`):** `allowed` removed, `dom0` receives `b'0'`, listing `0`.
- **Probe 5 (original R3-08 forgery, no prior attach):** compromised `sa1` pre-writes `/audio-input-config/work = b"1"` -> switches to `dom0` and `sa2` write `b'0'` and keep listing `0`.

### Blocker 3 — Default `audiovm == dom0` single write/remove + dom0 test coverage — **RESOLVED**
- **Probe 4 (`work.audiovm == dom0`):**
  - `on_device_pre_attach_mic`: **1** write to `/audio-input-config/work` (and 1 write to `/audio-input-allowed/work`).
  - `on_device_pre_detach_mic`: **1** write to `/audio-input-config/work` (and 1 write to `/audio-input-allowed/work`).
  - `on_domain_qdb_create`: **1** `rm` of `/audio-input-config/work` (guarded by `if vm.audiovm != dom0:`), plus 1 `rm` each of `/audio-input-allowed/work`, `/audio-input/work`, and `/audio-input-request/work`.
- Commit 2 (`TestAudioVMSwitch.test_002_dom0_audiovm`, plus `test_001` and `test_004`–`test_008`) directly covers `dom0` as `audiovm`, `oldvalue`, and `newvalue`, including exact call-count assertions.

### Additional adversarial probes (Probes 6–12)
- **Probe 6 (`sa1` attach -> `None` -> back to same `sa1`):** explicitly writes `b'0'` to `sa1:/audio-input-config/work`, closing an edge case where `sa1` previously retained its old `"1"`.
- **Probe 7 (`dom0` attach -> `sa1` -> `dom0` -> `None`):** disarms `dom0:/audio-input-config/work = b'0'` whenever `dom0` stops serving `work`, preserves `b'1'` across `dom0 <-> sa1`, and clears `allowed` on `None`.
- **Probe 8 (`property-reset:audiovm`):** verified against `qubes/__init__.py:283-320` (`audiovm` has a default so `oldvalue` is always supplied). Forged `sa1` reset to `dom0` yields `b'0'`; attached `dom0` no-op reset to `dom0` preserves `b'1'` (`newvalue == oldvalue`); reset to `None` disarms `dom0` and clears `allowed`.
- **Probe 9 (`test_260_audio_mic_enabled_switch_audiovm` exact lifecycle replay):** late `audiovm` start -> `domain-qdb-create` -> attach on `sa1` -> switch to `dom0` (`config=b'1'`) -> detach on `dom0` (`config=b'0'`, `allowed=b'0'`) -> switch back to `sa1` (`config=b'0'`). Compatible.
- **Probe 10 (`qubes.AudioInputEnable` / `AudioInputDisable` RPC failure/success):** `CalledProcessError` raises `QubesVMError` before modifying `/audio-input-allowed/<vm>`, keeping dom0 state consistent with the failed RPC.
- **Probe 12 (200,000-step randomized adversarial state-machine fuzzing — 5,000 sequences x 40 ops):** random attach, detach, property-set, property-reset, compromised AudioVM QDB tampering (`0`/`1`/garbage/non-UTF-8/rm), AudioVM halt/start (`domain-qdb-create`), and client VM halt/start/restart. Checked after every step: (1) `dom0:/audio-input-config/work == b"1"` only when `audiovm == dom0` and mic is authorized; (2) `dom0:/audio-input-config/work == b"1"` whenever `audiovm == dom0` and mic is authorized; (3) `on_device_list_attached_mic()` matches ground-truth authorization. **0 violations in 200,000 steps.**

### Non-blocking observations (for PR description accuracy & upstream proof)
1. **Live `qubesd` upgrade nuance (Probe 11):** If a microphone was attached on `dom0` *before* upgrading/restarting `qubesd` (so `dom0` has `/audio-input-config/work = b"1"` but no `/audio-input-allowed/work`), `qvm-device mic ls` and `detach` still work on `dom0`, while switching `dom0 -> sys-audio` before re-attaching fails closed (`mic_allowed = "0"`, disarming both `dom0` and `sys-audio`). That is safe and consistent (no split-brain), so no code change is needed; just avoid stating in the PR body that an already-attached dom0 mic also transfers across an immediate `audiovm` switch after an in-place `qubesd` restart.
2. **Pre-PR live Qubes OS proof:** As `SUMMARY.md` honestly notes, this patch has unit/mock verification only so far. Before opening an upstream PR, run the packaged `qubes-audio-dom0` end-to-end on a live Qubes OS 4.3.2 system (`test_260_audio_mic_enabled_switch_audiovm` sequence + forged AudioVM QDB + `audiovm=None`/halted switch) per standing proof rules.

---

## 2. Commit Split, Metadata, Patch Replay & 3-Arm Unit Tests

| Check | Result |
|---|---|
| Commit 1 (`5687c37b8608668241b008d2ee3f52c17cf6767d`) | `qubesguidaemon/mic.py` only (`49+, 34-`), tree `e0fd9dad64de8f91d95a1228340b11c179700976` — **PASS** |
| Commit 2 (`b5a44d75f0012ba47f924b20751efb92f71ec84c`) | `qubesguidaemon/tests/test_mic.py` only (`153+, 0-`), tree `969f8e43f89f1eac37d1bc5215ac98288afb67aa` — **PASS** |
| Author / Committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` on both commits — **PASS** |
| Trailers (`Co-authored-by` / `Signed-off-by`) | None in commits or `.patch` files — **PASS** |
| `git am` replay on fresh `/tmp` clone of `04fa479dd3b6` | Patch 1 tree `e0fd9dad64de8f91d95a1228340b11c179700976` (**exact match**); Patch 2 tree `969f8e43f89f1eac37d1bc5215ac98288afb67aa` (**exact match**) — **PASS** |
| Patch SHA-256 verification | `0001`: `19d54fbc717b2893ba0ca3d1383580c62f959feb8251f95e230e05125c672ee2`; `0002`: `25110a0dfcc2f0018a7f17dd11f3ee9d669e0fb1a192af04a20a2bdf3837ae75` — **MATCH** |

### 3-Arm (+ Revert) Unit Tests
Command:
```bash
PYTHONPATH=/tmp/deep-races-20261227/repos/qubes-core-admin:. \
  python3 -m unittest discover -s qubesguidaemon/tests -v
```
- **Base unmodified (`04fa479`):** `Ran 9 tests ... OK` (rc=0).
- **Arm 1 (Base + Commit 2 tests only):** `Ran 18 tests ... FAILED (failures=5, errors=4)` (rc=1) — all 9 new tests (`test_000`–`test_008`) fail on base.
- **Arm 2 (Base + Commit 1 only):** `Ran 9 tests ... OK` (rc=0).
- **Arm 3 (Replayed `HEAD` = Commit 1 + Commit 2):** `Ran 18 tests ... OK` (rc=0).
- **Arm 4 (Replayed `HEAD` with Commit 1 reverted):** `Ran 18 tests ... FAILED (failures=5, errors=4)` (rc=1) — all 9 new tests fail again.

---

## 3. Linters & `style-check`

- `black -l80 -v --diff --check --extend-exclude artifacts/ qubesguidaemon` (`black 26.12.0`, exact CI command from `.gitlab-ci.yml`): `rc=0`, `4 files would be left unchanged`.
- `pylint --disable=missing-function-docstring,missing-class-docstring qubesguidaemon/mic.py qubesguidaemon/tests/test_mic.py`: `rc=0`, `10.00/10` (0 errors, 0 warnings, 0 refactor/convention regressions; full `pylint` reports only pre-existing-style `C0115`/`C0116` missing docstrings, and CI skips `pylint` as the repo has no `.pylintrc`).
- `python3 -m py_compile qubesguidaemon/mic.py qubesguidaemon/tests/test_mic.py`: `rc=0`.
- `git diff --check 04fa479dd3b6..HEAD`: `rc=0`.
- Added lines > 80 columns: `0`.
- `style-check --kind commit-msg --repo QubesOS/qubes-gui-daemon`:
  - Commit 1: `0 failures, 1 warnings` (`WARN prefix: 'mic:'`, repo precedent `eca49f0`; subject 51 chars).
  - Commit 2: `0 failures, 0 warnings` (subject 46 chars).
- `style-check --kind shape --repo QubesOS/qubes-gui-daemon --base 04fa479dd3b6`:
  - `INFO tree: 969f8e43f89f1eac37d1bc5215ac98288afb67aa`
  - `WARN size: 83 changed non-test code lines` (`49+, 34-`; 26 of 34 deletions remove dead validation of untrusted AudioVM data; the additions are strictly the lifecycle handlers needed to keep dom0 authoritative without namespace collision).
  - `WARN test-ratio: 120 test code lines for 34 non-test lines (3.5)` (at the 120-line WARN bound, 0 FAIL, 0 lines modified/removed in existing tests).
  - `result: 0 failures, 2 warnings` (`rc=0`).

---

## 4. Removal-Only Shape Review (C5.5 — 5 Questions)

1. **What is the smallest change that fixes the symptom, and does the diff do only that?**
   `qubesguidaemon/mic.py` has 49 insertions and 34 deletions (net +15 lines, after deleting 26 lines of obsolete untrusted-value decoding/validation). Every remaining hunk directly implements the dom0-owned authorization lifecycle across attach, detach, list, `property-set:audiovm`, `property-reset:audiovm`, and `domain-qdb-create`, plus avoiding the halted-`newvalue` crash. No smaller patch preserves all invariants without re-introducing round-1 Blockers 1–3.
2. **Who owns the state, and where in the diff is the same thing computed, filtered, or scheduled (file and line)?**
   `MicDeviceExtension` in dom0 owns trusted microphone authorization in `dom0.untrusted_qdb` under `/audio-input-allowed/<name>`, while `/audio-input-config/<name>` remains each AudioVM's live `pacat-simple-vchan` control key.
   - `/audio-input-config/` occurrences in `qubesguidaemon/mic.py`: **9 on base -> 7 on HEAD** (`mic.py:119,163,201,229,281,301,304`).
   - `/audio-input-allowed/` occurrences in `qubesguidaemon/mic.py`: **0 on base -> 5 on HEAD** (`mic.py:121,165,203,228,298` — one per lifecycle handler: list, attach, detach, switch, qdb-create).
   - No duplicated logic, no duplicate dom0 writes/removes on `audiovm == dom0`, and zero `prod-copy`/`same-stmt`/`test-copy` warnings.
3. **What existing helper, constant, or fixture already does part of it, and what was searched?**
   Searched `qubesguidaemon/mic.py`, `qubesguidaemon/tests/test_mic.py`, `pulse/pacat-simple-vchan.c`, `qubes-core-admin/qubes/ext/audio.py`, `qubes-core-admin/qubes/devices.py`, `qubes-core-admin/qubes/__init__.py`, `qubes-core-admin/qubes/vm/qubesvm.py`, `qubes-core-admin/qubes/vm/adminvm.py`, and `qubes-core-admin/qubes/tests/integ/audio.py`.
   - Reuses `app.domains[0]`, `get_device(app)`, `qubes/ext/audio.py`'s `property-reset:audiovm` delegation pattern and `getattr(qube, "audiovm", None)` domain scan.
   - Commit 2 adds `TestAudioVMSwitch` and `FakeQubesDB` in `qubesguidaemon/tests/test_mic.py` with shared helper methods (`make_audiovm`, `attach_mic`, `detach_mic`, `switch`, `attached`, `assert_mic_forgotten`) and leaves `TestAudioInputRequest` untouched.
4. **Which hunks, branches, and tests should be deleted?**
   None. Every hunk in Commit 1 is required by a tested lifecycle invariant, and every test (`test_000`–`test_008`) in Commit 2 fails on base and covers a distinct security or lifecycle requirement.
5. **Are there any changes beyond the bug?**
   No unrelated file changes, packaging/version edits, or formatting churn. `on_audio_input_request` is appropriately left untouched (rate-limited UI notification only; an AudioVM already controls `/audio-input-request/<vm>`).

---

**Final Verdict:** `SHIP` for exact `HEAD^{tree}` `969f8e43f89f1eac37d1bc5215ac98288afb67aa`.
