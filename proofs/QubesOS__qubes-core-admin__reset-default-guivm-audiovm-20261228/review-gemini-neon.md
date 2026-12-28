# Independent Cross-Family Code & Removal-Only Shape Review: W10-5-01

- **Reviewer model:** `ai-gateway/gemini/gemini-4-neon` (cross-family against writer `ai-gateway-anthropic/claude-sonnet-5-5` and prior reviewer `openai/gpt-6.3-astra`)
- **Date:** 2026-12-28
- **Target repository:** `QubesOS/qubes-core-admin` (`[sec:low]`, finding `W10-5-01`)
- **Reviewed checkout:** `/work/repo` (branch `fix/reset-default-guivm-audiovm`, untouched)
- **Base `origin/main`:** `8e45f31d198d5e70a991e77ab38395ea60424ada`
- **Commit 1 (production only):** `d0ecfaf196256034e751ceeb86293a57d85c2d92` (tree `c89ee0dca1dcfceb759611f87e0385467b507084`)
- **Commit 2 (tests only / `HEAD`):** `9b2bad537f559117d4024f0fa57b96beb4562b4b`
- **Reviewed `HEAD^{tree}`:** `ac88ec7cc0844c6c8c2f2d64c94346256336e2e8` (push only this tree)
- **`origin/release4.3`:** `315b21a3a51e7ff2333a7ccccf533ffcb069d481`
- **Verdict:** `SHIP`

## 1. Commit Separation, Identity, Trailers, and Exported Patch Parity

All checks passed on `origin/main..HEAD` (2 commits, clean working tree):

| Check | Commit 1 (`d0ecfaf1`) | Commit 2 (`9b2bad53`) | Result |
|---|---|---|---|
| Scope | `qubes/ext/audio.py` (+9), `qubes/ext/gui.py` (+7) — production only | `qubes/tests/app.py` (+32) — tests only | PASS |
| Tree hash | `c89ee0dca1dcfceb759611f87e0385467b507084` | `ac88ec7cc0844c6c8c2f2d64c94346256336e2e8` | Recorded |
| Author | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` | PASS |
| Committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` | PASS |
| `Co-authored-by` / `Signed-off-by` | 0 | 0 | PASS |
| Version/changelog edits | None | None | PASS |

Exported patch parity (verified on a fresh isolated clone at `origin/main` `8e45f31d198d5e70a991e77ab38395ea60424ada`):

- `patches/0001-Apply-default_guivm-and-default_audiovm-resets-like-.patch` (sha256 `b4e1e90ef4c9e3b37e72a725b1fce5839c7b6ed55a093bdc4bc0bfe395c62099`): byte-identical to `git format-patch origin/main..HEAD`; `git am` produces exact tree `c89ee0dca1dcfceb759611f87e0385467b507084`; zero forbidden trailers.
- `patches/0002-tests-cover-default_guivm-and-default_audiovm-resets.patch` (sha256 `40a4c7cd4efbc22a141ef584fb13f3113a2d4538824b1dc4c7a302c01725da1d`): byte-identical to `git format-patch origin/main..HEAD`; `git am` after patch 1 produces exact `HEAD^{tree}` `ac88ec7cc0844c6c8c2f2d64c94346256336e2e8`; zero forbidden trailers.

## 2. Independent Test Suite, Behavioral Verification, Linters, and `release4.3` Check

All runs executed on an isolated clone (with sibling `qubes-core-qrexec` at `e0e9458a`, `QUBES_TEST=1`); `/work/repo` was not modified.

### Test Suites and Three-Arm Proof

Note: `qubes/tests/ext.py` does not exist in `QubesOS/qubes-core-admin`; all nine extension test modules (`ext_admin.py`, `ext_audio.py`, `ext_core_features.py`, `ext_custom_persist.py`, `ext_gui.py`, `ext_services.py`, `ext_supported_features.py`, `ext_vm_config.py`, `ext_windows.py`) were run instead, together with `qubes/tests/api_internal.py` and `qubes/tests/app.py`.

- **Arm 1 (`origin/main` + Commit 2 tests only):** `2 failed, 60 deselected` (`rc=1`) — both `test_210_default_guivm_reset` (`'guivm-dom0' not found in Tags({'audiovm-dom0', 'guivm-test-alt-dvm'})`) and `test_211_default_audiovm_reset` (`'audiovm-dom0' not found in Tags({'audiovm-test-alt-dvm', 'guivm-dom0'})`) fail as expected.
- **Commit 1 alone (`d0ecfaf1`):** `qubes/tests/ext_*.py`, `qubes/tests/api_internal.py`, `qubes/tests/app.py` -> `177 passed, 1 skipped` (`rc=0`).
- **Arm 2 (`HEAD` `9b2bad53`):**
  - New tests (`test_210_default_guivm_reset`, `test_211_default_audiovm_reset`): `2 passed, 60 deselected` (`rc=0`).
  - Full extension + internal + app suites (`qubes/tests/ext_*.py`, `qubes/tests/api_internal.py`, `qubes/tests/app.py`): `179 passed, 1 skipped` (`rc=0`).
- **Arm 3 (`HEAD` with Commit 1 reverted via `git revert --no-commit d0ecfaf1`):** `2 failed, 60 deselected` (`rc=1`) — identical failures to Arm 1.

### Independent Behavioral Verification (6 Scenarios on `HEAD`)

Executed an independent offline `qubes.Qubes()` verification script against the isolated clone with real `GUI` and `AUDIO` extensions, `SystemInfoCache`, per-VM mocked QubesDB, and event listeners:

1. **`del app.default_guivm` (from `sys-gui`):** default-inheriting `vault` switches `guivm` to `dom0`, removes `guivm-sys-gui`, adds `guivm-dom0`, and invalidates `SystemInfoCache` (`guivm == "dom0"`, `"guivm-dom0"` present, `"guivm-sys-gui"` absent). Explicit-override VMs (`explicit-gui` pinned to `sys-gui`, `headless` pinned to `None`) remain untouched (properties, tags, `SystemInfoCache`, and zero `property-set:guivm` / `property-reset:guivm` events).
2. **`del app.default_guivm` (from `None`):** `vault` regains `guivm-dom0` and `SystemInfoCache` updates to `"dom0"`; explicit-override VMs remain untouched.
3. **`del app.default_audiovm` (from `sys-audio`):** running default-inheriting `vault` switches `audiovm` to `dom0`, removes `audiovm-sys-audio`, adds `audiovm-dom0`, and writes `/qubes-audio-domain-xid` = `"0"` to QubesDB. Running explicit-override VMs (`explicit-audio` pinned to `sys-audio`, `muted` pinned to `None`) remain untouched (properties, tags, zero QubesDB `write`/`rm` calls, zero `property-set:audiovm` / `property-reset:audiovm` events).
4. **`del app.default_audiovm` (from `None`):** `vault` regains `audiovm-dom0` and writes `/qubes-audio-domain-xid` = `"0"`; explicit-override VMs remain untouched.
5. **Stubdom HVM (`audio-model=ich6`, `stubdom-qrexec=True`):** `del app.default_audiovm` schedules `set_stubdom_audiovm_domid("vault", "dom0")` only for the inheriting VM and not for `explicit-audio`.
6. **Idempotent reset (already at `dom0`):** repeating `del app.default_guivm` and `del app.default_audiovm` succeeds cleanly without corrupting tags or explicit overrides.

### Downstream Consumer & Design Verification (Why Firing `property-set:*` Is Correct)

Triage initially suggested firing `property-reset:guivm` / `property-reset:audiovm` per VM, whereas Commit 1 delegates to `on_property_set_default_guivm` / `on_property_set_default_audiovm` and fires `property-set:guivm` / `property-set:audiovm` with `newvalue=app.default_*`. Cross-repo inspection confirms Commit 1's design is strictly better:

- `qubes-desktop-linux-common/qubesappmenusext/__init__.py:184` listens **only** to `property-set:guivm` (removing old appmenus from `oldvalue` and updating on the new GuiVM), not `property-reset:guivm`.
- `qubes-gui-daemon/qubesguidaemon/mic.py:205` listens **only** to `property-set:audiovm` (migrating `/audio-input-config/<vm>`), not `property-reset:audiovm`.
- `qubes-core-admin-client/qubesadmin/tools/qvm_start_daemon.py:1015-1046` accepts both, and using `property-set:audiovm` delivers `newvalue` inline instead of forcing a follow-up `admin.vm.property.Get +audiovm` RPC.
- `qubes/api/internal.py:57-58` (`SystemInfoCache`) and `qubes-desktop-linux-manager/qui/tray/domains.py:987-988` handle both.
- Firing `property-set:*` keeps `qubes-prefs --default default_{gui,audio}vm` behaviorally identical to `qubes-prefs default_{gui,audio}vm dom0` without changing the existing set path.

**Note for the live-verification lane (pre-existing on `main`, out of scope for this PR):** In `qubes/events.py:217-220`, non-pre extension handlers (`AUDIO.on_property_set`, which replaces `audiovm-sys-audio` with `audiovm-dom0`) run before instance handlers (`QubesMgmtEventsDispatcher.vm_handler`, which checks `admin.Events` policy via `qubes/ext/admin.py:160-173`). Because `qubes/ext/audio.py` on `main` does not emit `property-pre-set:audiovm` on `default_audiovm` changes, a tag-scoped `sys-audio` policy (`admin.Events * sys-audio @tag:audiovm-sys-audio allow`) will filter out the post-tag-change `property-set:audiovm` event to `sys-audio` during both `qubes-prefs default_audiovm dom0` and `qubes-prefs --default default_audiovm` (while `dom0`'s unfiltered `qvm-start-daemon` starts `dom0`'s `pacat-simple-vchan` and the guest PipeWire `qubes-pw-module.c` switches audio routing to `dom0` via `/qubes-audio-domain-xid = 0`). The live lane should expect parity with `qubes-prefs default_audiovm dom0` and not assume `sys-audio`'s `qvm-start-daemon` SIGTERMs `pacat-simple-vchan` via `admin.Events` if `sys-audio` only has `@tag:audiovm-sys-audio` permission.

### Linters and Type Checks (`HEAD` vs `origin/main` Baseline)

| Tool | Scope | `origin/main` (`8e45f31d`) | `HEAD` (`9b2bad53`) | Delta |
|---|---|---|---|---|
| `black -l80 --check --diff` | Touched files (`audio.py`, `gui.py`, `app.py`) | `rc=0` (3 unchanged) | `rc=0` (3 unchanged) | Clean |
| `black -l80 --check --extend-exclude artifacts/` | Full `qubes/` | `rc=0` (134 unchanged) | `rc=0` (134 unchanged) | Clean |
| `python3 -m pylint` | Touched files (`audio.py`, `gui.py`, `app.py`) | `rc=0`, 10.00/10, 0 msgs | `rc=0`, 10.00/10, 0 msgs | Clean |
| `python3 -m pylint --reports=n` | Full `qubes/` | `rc=2`, 5 pre-existing msgs (`sphinx` in `dochelpers.py`) | `rc=2`, same 5 msgs | `Added: []`, `Removed: []` |
| `mypy --ignore-missing-imports` | Touched non-test (`audio.py`, `gui.py`) | `rc=0` (0 issues) | `rc=0` (0 issues) | Clean |
| `mypy --ignore-missing-imports --exclude tests/` | Full `qubes/` | `rc=1`, 4 pre-existing errors in 4 untouched files | `rc=1`, same 4 errors | 0 new errors |

### `origin/release4.3` (`315b21a3a51e7ff2333a7ccccf533ffcb069d481`) Apply & Test Check

- `git apply --check patches/0001-*.patch`: **fails (`rc=1`)** at `qubes/ext/gui.py:142` because commit `5dd6b106` ("Order GUI extension methods") relocated `on_property_set_default_guivm` on `main`; the `qubes/ext/audio.py` hunk applies cleanly.
- `git apply --check patches/0002-*.patch`: **passes (`rc=0`)** cleanly.
- `git apply --check patches/release4.3-adapted/0001-production-hunks-for-release4.3.diff` (sha256 `607634d47a998bb7fc19bce916ae0256d26fce02955ffe4aa82eb97a5dd68065`): **passes (`rc=0`)** cleanly.
- Applying `release4.3-adapted/0001-production-hunks-for-release4.3.diff` + `0002-*.patch` on `origin/release4.3` and running `ext_gui.py`, `ext_audio.py`, `api_internal.py`, and the two new tests in `app.py`: **`28 passed` (`rc=0`)**. Per `qubes-core-admin.md`, the PR targets `main` and notes that `release4.3` is affected for cherry-pick/backport by maintainers.

## 3. Removal-Only Shape Review (Five C5.5 Questions)

1. **Smallest change that fixes the symptom, and whether the diff does only that:**
   Yes. Adding `on_property_reset_default_audiovm` (`qubes/ext/audio.py:160-167`, +9 lines) and `on_property_reset_default_guivm` (`qubes/ext/gui.py:145-150`, +7 lines) and delegating to `on_property_set_default_*` with `app.default_*` is the smallest correct change (16 non-test lines, well under the C3.1 30-line threshold). Combining into one decorator with `newvalue=None` (like `default_netvm` in `qubes/app.py:2036-2049`) would break because `default_guivm` and `default_audiovm` default to `dom0` while allowing an explicit `None`, requiring an event-name branch anyway. The diff does nothing beyond hooking those two missing reset events and adding their two unit tests (`qubes/tests/app.py:1533-1562`).

2. **Owner of the state and every place in the diff that computes, filters, or schedules the same thing (with file and line):**
   `Qubes` (`qubes/app.py:1162-1176`) owns `default_guivm` and `default_audiovm`; `QubesVM` (`qubes/vm/qubesvm.py:824-838`) inherits them; `GUI` (`qubes/ext/gui.py:132-150`) and `AUDIO` (`qubes/ext/audio.py:147-167`) own fan-out to inheriting VMs, `guivm-*`/`audiovm-*` tag synchronization, QubesDB `/qubes-audio-domain-xid` updates, and stubdom audio switching. Duplication counts (`base -> HEAD`):
   - Inheriting-VM fan-out loops (`for vm in app.domains` + `hasattr` + `vm.property_is_default(...)`): `2 -> 2` (unchanged; zero duplicated loops or filters).
   - Tag / QubesDB / stubdom update code: unchanged (zero copies).
   - `@qubes.ext.handler(..., system=True)` decorators across both files: `3 -> 5` (`qubes/ext/gui.py:145`, `qubes/ext/audio.py:160`), each registering a distinct system event on its own extension class.
   - Reset-to-set delegating adapters across both files: `2 -> 4` (existing per-VM adapters at `qubes/ext/gui.py:109-112` and `qubes/ext/audio.py:95-98`, plus one new app-level adapter per extension reading a different property on a different extension class).
   No duplicated computation, filtering, or scheduling is introduced.

3. **Existing helper, constant, or fixture that already does part of it, and what was searched:**
   Searched `qubes/` for `property-reset:default_`, `property-set:default_`, `default_guivm`, `default_audiovm`, `property-set/reset:guivm/audiovm`, `qubes/app.py` (all global default handlers), `qubes/api/internal.py`, `qubes/api/admin.py`, `qubes/events.py`, `qubes/tests/{app,ext_gui,ext_audio,api_internal}.py`, and cross-repo listeners in `qubes-core-admin-client`, `qubes-desktop-linux-common`, `qubes-desktop-linux-manager`, and `qubes-gui-daemon`. The patch directly reuses:
   - `GUI.on_property_set_default_guivm` (`qubes/ext/gui.py:133`) and `AUDIO.on_property_set_default_audiovm` (`qubes/ext/audio.py:148`) for fan-out and `property_is_default` filtering;
   - the existing per-VM `on_property_reset` -> `on_property_set` idiom in both files (`qubes/ext/gui.py:109-112`, `qubes/ext/audio.py:95-98`);
   - `SystemInfoCache.get_system_info` (`qubes/api/internal.py:108`) without touching `qubes/api/internal.py`;
   - existing `TC_90_Qubes` fixture (`self.app`, `self.appvm`, `self.appvm_alt` in `qubes/tests/app.py:652-689`), placed directly after `test_209_default_netvm_reset`.

4. **Hunks, branches, and tests to delete:**
   None. Every hunk (`qubes/ext/audio.py:160-167`, `qubes/ext/gui.py:145-150`, `qubes/tests/app.py:30`, `qubes/tests/app.py:1533-1562`) is minimal, idiomatic, and required; `test_211_default_audiovm_reset` uses the narrow `lambda vm: vm is self.appvm` mock so `test-template` cannot satisfy the QubesDB assertion vacuously.

5. **Changes beyond the bug:**
   None. No unrelated refactoring, formatting churn, packaging/version edits, or behavior changes to `property-set:default_*` or explicit-override VMs.

## 4. `style-check` Verification

Independently ran `/root/.omo/agent/skills/qubes-description-quality/tools/style-check`:

- **Commit 1 (`d0ecfaf1`, `--kind commit-msg --repo QubesOS/qubes-core-admin`):**
  `INFO subject: 57 characters; QubesOS/qubes-core-admin subjects: median 44, p90 61`
  `result: 0 failures, 0 warnings` (`rc=0`)
- **Commit 2 (`9b2bad53`, `--kind commit-msg --repo QubesOS/qubes-core-admin`):**
  `INFO subject: 53 characters; QubesOS/qubes-core-admin subjects: median 44, p90 61`
  `result: 0 failures, 0 warnings` (`rc=0`)
- **Branch shape (`--kind shape --repo QubesOS/qubes-core-admin --git .../repo --base origin/main`):**
  `INFO tree: ac88ec7cc0844c6c8c2f2d64c94346256336e2e8`
  `INFO size: 16 changed non-test code lines (above 30 needs a written reason, C3.1)`
  `INFO test-ratio: 23 test code lines for 9 non-test lines`
  `WARN same-stmt: qubes/ext/audio.py:160` and `qubes/ext/gui.py:145` (`@qubes.ext.handler(S, system=True)` written 3 or more times, C3.7) — both are unavoidable per-handler extension decorators registering distinct events on separate classes, already justified in `SUMMARY.md`.
  `result: 0 failures, 2 warnings` (`rc=0`)

## Verdict

**`SHIP`** for tree `ac88ec7cc0844c6c8c2f2d64c94346256336e2e8` (subject to the triage's pre-filing live Qubes OS 4.3.2 end-to-end verification and fresh GitHub duplicate check before upstream submission).
