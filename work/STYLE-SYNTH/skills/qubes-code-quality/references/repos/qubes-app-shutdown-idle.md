# qubes-app-shutdown-idle

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | Python |
| Test | `xvfb-run python3 -m coverage run -m unittest discover -v` |
| Lint | none in CI |
| Reuse | the `IdleWatcher` interface |
| Fixtures | `MonitorTest` with a fake `IdleWatcher` |

Read at `main` 5d99d3b3bfd9 (2026-05-04). Data: 26 PRs (Oct 2018 to Sep 2025; mostly marmarta's original work, then upkeep) and 67 commits, 6 of them since 2024-12-14. Where the window is too small, commit figures use the last 60 non-merge commits. Shared rules are in the family guide.

## 1. What it is

`qubes-idle-watcher` shuts a qube down after it has been idle for a while (`TIMEOUT_SECONDS = 15 * 60`, `idleness_monitor.py:26`). It is mostly used for disposables, which are otherwise left running. It only acts when the qube has the `shutdown-idle` service enabled (`/var/run/qubes-service/shutdown-idle`, `:110`), and the template advertises support with `qvm-features-request supported-service.shutdown-idle=1` (`system-config/30-qubes-idle.sh`). Watchers are plugins: the X window watcher (`idle_watcher_window.py`, xcffib) and the network watcher (`network_watcher.py`), loaded from the `qubes_idle_watcher` entry-point group (`setup.py`).

## 2. Code style

- Python 3 package `qubesidle/`: the monitor (`idleness_monitor.py`), the watcher ABC (`idle_watcher.py`: `async def wait_for_state_change()` and `def is_idle()`), the plugins, and `tests_idleness_monitor.py`. The system files are an autostart `.desktop` file, the post-install script and a `sudoers.d` rule allowing `user` to run `/usr/sbin/poweroff` only.
- 4 spaces and single quotes; not black-formatted (6 of 7 files would change), so match the file. Docstrings are Sphinx style (`:param watcher: ...`, `:return: None`, `idleness_monitor.py:34-51`). Constants are module-level and upper case.
- A new idleness signal is a new `IdleWatcher` subclass registered in `setup.py` under `qubes_idle_watcher`, not a change to the monitor loop. It must handle `asyncio.CancelledError` (the ABC docstring requires it).
- Event loop: created once in `main()` before plugins load (`asyncio.set_event_loop(asyncio.new_event_loop())`, `:114`). marmarek on [#25](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/25): "creating new loop from within a plugin is a bad idea". Use `asyncio.create_task` (DemiMarie's suggestion on [#21](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/21)) and `asyncio.run`.
- Shutdown tries `systemctl poweroff` and falls back to `sudo poweroff` (`:122-124`) for the Whonix and Kicksecure `sysmaint` setup (`933ed3e6d8`).

## 3. Tests and CI

- `checks:tests`: `sudo dnf install -y python3-pytest python3-coverage xorg-x11-server-Xvfb`, `pip3 install -r ci/requirements.txt`, then `xvfb-run python3 -m coverage run -m unittest discover -v` and codecov. The `run-tests` script does the same. Locally on `main`: 6 tests, OK, 58 s. The tests sleep through real 1 to 3 s watcher delays, so they are slow but deterministic in practice. Keep new tests on the fake watchers and short timeouts, and remember that the suite also runs in CI.
- Shared r4.2 and r4.3 VM templates (package builds). The repository has no openQA tests of its own (2 of 26 PRs got an openQA summary from other suites' runs).
- A change adds a `MonitorTest` case with a fake `IdleWatcher`. Changes to the X or network watcher are also tried in a disposable with the `shutdown-idle` service enabled.

## 4. Packaging

- RPM `rpm_spec/qubes-shutdown-idle.spec.in` (noarch; `Requires: python3-xcffib, python3-pyudev`; `Obsoletes: qubes-idle < 1.0.3`, `Provides: qubes-idle`, added at marmarek's request on [#10](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/10) after a rename). Debian `qubes-app-shutdown-idle` with `debian/install` for the system files. No Arch. VM-only.
- `version` and `debian/changelog` are marmarek's (7 of 7 since 2022).

## 5. Commits

- Last 60 non-merge commits: subject median 29.5, p90 55.5 characters; 27% prefixed; 38% with a body.
- Since 2024-12-14: `Initialize asyncio event loop before using it`, `Fix for `sysmaint` systems (Whonix & Kicksecure)`, `Update CI` (Ali Mirjamali), `rpm: use proper macro for provides` (marmarek).
- CI changes go in their own commit (marmarek on [#25](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/25): "split CI update into separate commit please").

## 6. PR descriptions

- Merged norm PRs: 25, visible words median 6 (p75 10). Examples: [#25](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/25) (alimirjamali): one sentence on the Python 3.14 failure and a `Resolves:` line. [#20](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/20) (deeplow): the heuristic in one sentence plus the issue.
- Open since 2023: [#22](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/22) (configurable timeout), marked draft until it uses the qube's features or `vm-config` instead of a file in the qube (marmarta, ben-grande, marmarek).

## 7. What reviewers ask for

- A fix that actually runs on the target Python. marmarek pasted the traceback from Fedora with Python 3.14 ([#25](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/25): "This doesn't work"). Tests are fixed together with the code ([#21](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/21)).
- Settings that dom0 tools can change while the qube is off ([#22](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/22)).
- Narrow privileges: ship a sudo rule for the one command ([#6](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/6)).
- Packaging continuity on renames ([#10](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/10)).
- No need to rebase just to pick up CI fixes: "CI runs PR merged with the target branch" ([#26](https://github.com/QubesOS/qubes-app-shutdown-idle/pull/26)).

## 8. Avoid

- Creating event loops in plugins; blocking calls inside `wait_for_state_change`.
- Shutting down when the service isn't enabled; broad sudo rules.
- CI changes mixed into fixes; version or changelog edits.

## 9. Sources

- Code: `main` 5d99d3b3bfd9; line numbers refer to `qubesidle/idleness_monitor.py` unless named. Local test run: data/ci-local-runs.txt.
- Commits: data/commits-qubes-app-shutdown-idle.json (window and last 150).
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-shutdown-idle.jsonl, 26 PRs); data/prs-qubes-app-shutdown-idle.csv.
