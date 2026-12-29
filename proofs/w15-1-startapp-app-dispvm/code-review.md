# Cross-Family Code Review & Removal-Only Shape Review (`cross-family code review`)

- **Reviewer model:** `ai-gateway/gemini/gemini-4-neon` (cross-family review of Claude Sonnet 5.5 writer series)
- **Date:** 2026-12-29
- **Repository:** `QubesOS/qubes-core-agent-linux` (`<workdir>/repo`)
- **Base commit:** `b7b82087aaf33042bae818978a7606c12079c11d`
- **Reviewed HEAD:** `f9ec24035ccb22e6fe91a1826a89914ffbeb3a6b`
- **Exact reviewed tree:** `cd238f2125b764b3744145fc88d5e76fe65f7558`
- **Code review verdict:** `SHIP`
- **Removal-only shape verdict:** `ship`

## Summary

The 3-commit series fixes both `QubesDB byte comparison fix` (broken `bytes == str` check, legacy `b"0"` false-positive enablement, and character-vs-byte QubesDB key length guard in `qubes-rpc/qubes.StartApp`) and `D-Bus activation fix` (bypass of `app-dispvm` XDG overrides via both `dbus-python` and GLib internal D-Bus activation for `DBusActivatable=true` applications) with minimal, idiomatic diffs (20 changed non-test lines total) and cleanly separated unit tests plus RPM spec packaging. No blocking defects were found; the exact tree `cd238f2125b764b3744145fc88d5e76fe65f7558` is ready to ship (pending OpenPGP signing at submission time and the separate live Qubes OS 4.3.2 end-to-end proof).

---

## 1. Correctness & Edge-Case Audit

### Commit 1 (`c2d6733c307fd846d614973fa37df57e33bdab6f`): `qubes.StartApp: compare app-dispvm QubesDB entries as bytes`

- **Diff:** 3 insertions, 3 deletions in `qubes-rpc/qubes.StartApp`.
- **`arg.encode()` vs QubesDB `bytes` and `qubes-core-admin/qubes/ext/services.py`:**
  - Verified against `qubes-core-qubesdb/python/qubesdb.c`: `qdbpy_read()` returns `PyBytes_FromStringAndSize(...)` (`bytes` in Python 3) or `None` on `ENOENT`; `qdbpy_write()` uses `"ss#"` (UTF-8 encoding for Python `str`).
  - Verified against `qubes-core-admin/qubes/ext/services.py` (`update_app_dispvm_entry`, lines 76–82): dom0 computes `base64.urlsafe_b64encode(hashlib.sha256(app_name.encode()).digest()).decode().rstrip("=")` and calls `vm.untrusted_qdb.write(f"/hash-app-dispvm/{app_hash}", app_name)`. Both dom0 and `qubes.StartApp` use UTF-8 (`str.encode()`), so `qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg.encode()` matches identically.
- **`len(arg.encode()) <= 37`:**
  - Verified against `qubes-core-qubesdb/include/qubesdb.h` (`QDB_MAX_PATH 64`) and `client/qdb-client.c:368` / `daemon/db-core.c:104` (`strlen(path) >= QDB_MAX_PATH` fails).
  - `len("/qubes-service/app-dispvm.")` is 26 ASCII bytes; `63 - 26 = 37`. Checking byte length (`len(arg.encode()) <= 37`) guarantees the constructed QubesDB path never exceeds 63 bytes on multi-byte UTF-8 desktop IDs, while `/hash-app-dispvm/<43-byte-hash>` (60 bytes) handles longer names.
- **`== b"1"` on legacy `/qubes-service/app-dispvm.` entry:**
  - Verified against `qubes-core-admin/qubes/ext/services.py` (lines 104–106, 179–181): dom0 writes `str(int(bool(value)))`, so `qvm-service <vm> app-dispvm.<app> on` writes `b"1"` and `off` writes `b"0"` (while removing `/hash-app-dispvm/<hash>`).
  - Matches `vm-systemd/qubes-sysinit.sh` (lines 72–79), which treats `1` as enabled and `0` as disabled. Checking `== b"1"` fixes the bug where `qvm-service ... off` kept `force_open_dvm = True` without breaking legacy dom0 `b"1"` entries.
- **Non-UTF-8 surrogates in `arg`:**
  - Cannot arrive over qrexec from another VM: `qubes-core-qrexec/daemon/qrexec-daemon.c` (`validate_service_name` -> `sanitize_name`) restricts service names/arguments to ASCII `[a-zA-Z0-9_.-+]`.
  - On direct local CLI invocation with raw non-UTF-8 bytes in `argv[1]`, `sys.argv` produces `surrogateescape` code points, which already raised `UnicodeEncodeError` on pre-existing line 20 (`hashlib.sha256(arg.encode())`) and in `qubesdb.c`'s `"s#"` parser. Commit 1 introduces no new failure mode.

### Commit 2 (`8bb2bd4fad129e807a19b2e63350a766d8730a74`): `qubes.StartApp: don't D-Bus activate app-dispvm applications`

- **Diff:** 2 insertions, 1 deletion in `qubes-rpc/qubes.StartApp`; 7 insertions, 4 deletions in `qubesagent/xdg.py`.
- **GLib `Gio.DesktopAppInfo.new_from_keyfile()` verification:**
  - Verified in GLib source across all four target versions in `<workdir>/glib-src/` (2.74.6 Debian 12, 2.80.0 Ubuntu 24.04, 2.82.0 Fedora 41, 2.84.0 Fedora 42 / Debian 13):
    - `g_desktop_app_info_new_from_keyfile()` sets `info->filename = NULL` (`gdesktopappinfo-2.84.0.c:2081`).
    - `g_desktop_app_info_load_from_keyfile()` only populates `info->app_id` inside `if (bus_activatable && info->filename)` (`gdesktopappinfo-2.84.0.c:2021`), with the explicit comment: *"Can only be DBusActivatable if we know the filename, which means that this won't work for the load-from-keyfile case."*
    - `g_desktop_app_info_launch_uris_internal()` (`gdesktopappinfo-2.84.0.c:3326`), called by both `launch_uris_as_manager()` (`wait=True`) and `g_desktop_app_info_launch()` (`wait=False`), checks `if (session_bus && info->app_id)` before D-Bus activation and otherwise falls back to `g_desktop_app_info_launch_uris_with_spawn()`.
  - Confirmed empirically in `dbus-verify.log` on GLib 2.80.0 with a real `dbus-run-session` and real `Gio.Application`: skipping only the Python `dbus.SessionBus()` branch failed (`verify/evidence-brief-design-fails.log`), whereas combining it with the keyfile route prevented D-Bus activation and passed `XDG_DATA_DIRS=/usr/share/qubes/xdg-override` (with `XDG_DATA_HOME` unset) for both `wait=True` and `wait=False`.
- **Edge cases of `make_launcher()` and `launch()`:**
  - `dbus_activate=True` (default): `make_launcher()` and `launch()` preserve existing behavior identically for all existing callers (`app-menu/qubes-desktop-run`, `app-menu/qubes-session-autostart`, `xdg.py __main__`, and non-`app-dispvm` launches in `qubes.StartApp`).
  - `dbus_activate=False` with no drop-ins: falls through to `load_desktop_entry_with_dropins(filename, [])` -> `make_launcher_from_entry()` -> `Gio.DesktopAppInfo.new_from_keyfile()`. Tested against all 11 system `.desktop` files in `/usr/share/applications/` plus synthetic GNOME Nautilus-style entries (localized keys, `[Desktop Action]`, `Exec=env FOO=bar ...`, duplicate keys, comments/Unicode): 0 errors, 0 commandline regressions, `get_filename() is None`.
  - `dbus_activate=False` with drop-ins: `if dbus_activate and not dropins:` is `False`; drop-ins are merged via `load_desktop_entry_with_dropins()` and loaded via `new_from_keyfile()`. Verified empirically that drop-in overrides still apply and `get_filename()` / `get_id()` remain `None`.
  - `filename_or_entry` is a `DesktopEntry` object: `launch()` takes the `else:` branch calling `make_launcher_from_entry(filename_or_entry)`, which already constructs a keyfile launcher (`info->filename == NULL`, `info->app_id == NULL`), and `if activatable and dbus_activate:` skips Python's `dbus.SessionBus()` activation when `dbus_activate=False` while keeping `dbus_activate=True` unchanged.
- **Documented caveats (non-blocking, appropriate for PR description):**
  - `%k` expansion and `GIO_LAUNCHED_DESKTOP_FILE` are omitted when `info->filename` is `NULL` (already the case for drop-ins and `qubes-session-autostart`).
  - A `DBusActivatable=true` entry with no `Exec=` line fails loudly (`Desktop file didn't specify Exec field`) under `app-dispvm` instead of silently bypassing the disposable override via D-Bus.
  - Warm start of an already-running unconfined single-instance `GApplication` forwards to the existing instance (inherent to session-scoped single-instance apps).

### Commit 3 (`f9ec24035ccb22e6fe91a1826a89914ffbeb3a6b`): `tests: cover app-dispvm in qubes.StartApp and launch()`

- **Diff:** `qubesagent/test_startapp.py` (+87), `qubesagent/test_xdg.py` (+58/-2), `rpm_spec/core-agent.spec.in` (+1).
- **Test quality & independent re-run:**
  - Verified full `unittest discover -p 'test_*.py' -v` on a clean `git archive HEAD` with `PYTHONPATH=test-packages`: **53 tests ran, 51 passed, 2 skipped** (pre-existing `test_tools.py::TestFilecopy` skip when C binaries aren't built).
  - Verified 3-arm behavior: copying Commit 3's tests onto base `b7b82087` fails 6 of 9 tests (5 failures + 1 `TypeError`), failing on every claimed bug (`bytes == str`, `b"0"` legacy enablement, 86-byte QubesDB path > 63, `make_launcher(dbus_activate=...)`, `launch(dbus_activate=False)`), while all 3 baseline guards pass.
  - Independently verified the SHA-256 URL-safe base64 hash in `test_00_hash_entry` (`eZmXFcyXKDJU3F5Pq3Stf8LQ4EW-SjbeKrLu8XdmP1A`) matches `services.py`'s formula for `'chrome-' + 'a' * 32 + '-Default'`.
  - `test_startapp.py` properly uses `mock.patch.object(..., 'QubesDB', create=True)` so it works against the empty 0-byte `test-packages/qubesdb.py` stub in CI, runs `qubes.StartApp` in-process via `SourceFileLoader` (so CI `coverage` measures it), and cleans up `os.environ` via `mock.patch.dict`.
- **Packaging & CI verification:**
  - `rpm_spec/core-agent.spec.in`: explicitly lists `%{python3_sitelib}/qubesagent/test_startapp.py*` right after `test_qubes_iptables.py*`. Only one `.spec.in` exists in `rpm_spec/`. RPM packaging will succeed.
  - `debian/qubes-core-agent.install` & `debian/rules`: line 159 uses wildcard `usr/lib/python3/dist-packages/qubesagent/*`; `dh_install --fail-missing` packages `test_startapp.py` automatically.
  - `setup.py` & `Makefile`: `setup.py` declares `packages=('qubesagent',)` and `Makefile`'s `install-common` delegates to `setup.py install`. Verified via `python3 setup.py install -O1 --root <tmpdir>` that `qubesagent/test_startapp.py` is installed alongside all other `qubesagent/test_*.py` modules.
  - `archlinux/PKGBUILD.in`: `package_qubes-vm-core()` calls `make install-corevm DESTDIR="$pkgdir"` -> `install-common` -> `setup.py install`, with no explicit per-file whitelist. Arch packaging will succeed.
  - `.gitlab-ci.yml`: no shell scripts touched (shellcheck unaffected); `python3-gobject-base` and `pyxdg` are installed in CI before `./run-tests`.
- **Minor non-blocking observation:**
  - `test_03_non_ascii_name` creates a file named `'\u00e9' * 30 + '.desktop'`. Under normal Linux/Fedora/Debian/Arch locales and under plain `LC_ALL=C` (where Python 3.7+ PEP 538 coerces to `C.UTF-8`), it passes (`rc=0`). Only when UTF-8 coercion is explicitly disabled (`LC_ALL=C LANG=C PYTHONCOERCECLOCALE=0 PYTHONUTF8=0`, forcing `sys.getfilesystemencoding() == 'ascii'`) does `open()` raise `UnicodeEncodeError`. Not a CI or packaging blocker on Qubes targets.

---

## 2. Removal-Only Shape Review (Exact Tree `cd238f2125b764b3744145fc88d5e76fe65f7558`)

1. **(a) Owner of state (and smallest change that fixes the symptom):**
   - `qubes-rpc/qubes.StartApp:main()` owns evaluating QubesDB entries (`force_open_dvm`) and applying the `XDG_DATA_DIRS` override; Commit 1 fixes all three lookup bugs in 3 lines right there.
   - `qubesagent/xdg.py` (`launch()` and `make_launcher()`) owns loading `.desktop` launchers and choosing D-Bus activation vs direct spawn; Commit 2 threads `dbus_activate=True` cleanly through those two functions and passes `dbus_activate=not force_open_dvm` from `qubes.StartApp`.
   - Total non-test diff is 20 changed lines (12 added, 8 deleted), well below C3.1's 30-line bar; no smaller change fixes both Python and GLib D-Bus activation.
2. **(b) Duplicated logic:**
   - None. `make_launcher()` falls straight through to its existing `load_desktop_entry_with_dropins()` + `make_launcher_from_entry()` path rather than duplicating `GLib.KeyFile` loading. The two `dbus_activate` checks in `xdg.py` (line 38 and line 101) guard two separate activation mechanisms (GLib internal activation vs `dbus-python` activation). `arg.encode()` appears 3 times in `qubes.StartApp` (lines 20, 24, 28), which is a trivial stdlib call and avoids touching untouched line 20. Shared test setup is factored into helpers (`TestStartApp.start_app` / `assert_dispvm_*`, `TestLaunch.launch_dbus_activatable`) with zero `prod-copy`, `same-stmt`, or `test-copy` warnings.
3. **(c) Existing helpers, constants, and fixtures reused:**
   - Reuses `load_desktop_entry_with_dropins()` and `make_launcher_from_entry()` in `qubesagent/xdg.py`.
   - Follows the existing `kwargs.pop('wait', True)` convention for `dbus_activate = kwargs.pop('dbus_activate', True)`.
   - Reuses `TestXdg` fixture (`self.tempdir`) in `qubesagent/test_xdg.py` for `test_02_make_launcher_dbus_activation`, and follows the exact `qubesagent/test_qubes_iptables.py` pattern (`SCRIPT = ...`, `unittest.TestCase`, numbered `test_00_*` methods, `rpm_spec/core-agent.spec.in` registration) for `qubesagent/test_startapp.py`.
4. **(d) Hunks, branches, or tests to delete:**
   - **None.** Every production hunk is strictly necessary; every one of the 7 test methods guards one distinct claimed behavior from the commit messages.
5. **(e) Changes beyond the bug:**
   - **None.** No unrelated reformatting, no quote churn, no version/changelog edits, no `Signed-off-by` or `Co-authored-by` trailers. Author/committer identity is `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Tests are properly isolated in Commit 3 (C4.7).

**Shape review verdict:** `ship`

---

## 3. Mechanical `style-check` Results

Ran `/root/.omo/agent/skills/qubes-description-quality/tools/style-check` directly against `<workdir>/repo` (base `b7b82087aaf33042bae818978a7606c12079c11d`):

| Check | Exit | Failures | Warnings | Exact WARN / INFO details & disposition |
|---|---:|---:|---:|---|
| `--kind shape --repo QubesOS/qubes-core-agent-linux` | 0 | 0 | 2 | `INFO tree: cd238f2125b764b3744145fc88d5e76fe65f7558`; `INFO size: 20 changed non-test code lines`; `WARN test-ratio: 106 test code lines for 11 non-test lines (9.6; WARN above 60, FAIL above 120)` — justified because `qubes.StartApp` had no existing test harness and the production fix is only 11 added lines; `WARN old-tests: 2 lines removed from existing test files` — justified because only 2 import lines in `qubesagent/test_xdg.py` were extended (`mock`, `make_launcher`, `launch`), with no removed or weakened assertions. |
| `--kind commit-msg` Commit 1 (`c2d6733c307f`) | 0 | 0 | 1 | `WARN prefix: 'qubes.StartApp:'` not in top-6 frequent prefixes (justified: exact RPC service name); `INFO subject: 59 chars` (p90 63). |
| `--kind commit-msg` Commit 2 (`8bb2bd4fad12`) | 0 | 0 | 1 | `WARN prefix: 'qubes.StartApp:'` (same justification); `INFO subject: 60 chars` (p90 63); `INFO S2 heavy_subject: [low] line 5` (INFO only). |
| `--kind commit-msg` Commit 3 (`f9ec24035ccb`) | 0 | 0 | 1 | `WARN prefix: 'tests:'` (justified: matches recent upstream commit `b6348647` in this repo); `INFO subject: 54 chars` (p90 63). |

---

## 4. Non-Blocking Pre-Submission Reminders (Not Blocking Code Review)

- Commits are currently unsigned (`%G? = N`); OpenPGP-sign at submission time (preserves tree hash `cd238f2125b764b3744145fc88d5e76fe65f7558`).
- Complete live Qubes OS 4.3.2 end-to-end verification (Fedora + Debian templates with real `qubesdb`, `qrexec`, and GNOME Files / long PWA ID) before opening the upstream PR, as tracked in `summary.json`.
