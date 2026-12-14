# qubes-disk-password-gui

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | Python |
| Test | `xvfb-run pytest -v disk_password_gui` (CI builds R4.1 and R4.2 only) |
| Lint | `pylint --rcfile=.pylintrc disk_password_gui`; mypy |
| Reuse | the helpers copied from qubes-desktop-linux-manager (`show_error`, `load_icon`); keep them in step with the originals |
| Fixtures | `disk_password_gui/tests/test_disk_password_gui.py` (real window under Xvfb, `xdotool`) |

Read at `c04aa925b5ac` (master, 2024-07-20). PR data: all 4 PRs (2023-11 to 2024-07). No commits since 2024-12-14; commit numbers use the whole history (11 non-version commits). The evidence is thin, so where this guide is silent, follow [qubes-desktop-linux-manager](qubes-desktop-linux-manager.md), which the same maintainer writes in the same style.

## 1. What it is

A small GTK 3 tool, `disk-password-change`, that changes the disk encryption passphrase in dom0 through UDisks2 over D-Bus (`pydbus.SystemBus()`, `disk_password_gui/disk_password_gui.py:152`; `device.ChangePassphrase(...)`, line 292). It handles the user's disk passphrase, so a change must not log, echo or keep passphrases longer than the call needs.

## 2. Code style

- One module, `disk_password_gui/disk_password_gui.py` (345 lines), a Glade file and light/dark CSS. Not black-formatted (`black -l80 --check` would change 2 of 4 files); single quotes dominate (53 vs 22); lines stay within 80 (`.pylintrc` `max-line-length=80`).
- `.pylintrc` is the desktop-linux-manager one with 80 columns (same disabled checks, even its stale `ignore=qubes_menu/tests`).
- mypy runs on the package (`mypy.ini`: `files = disk_password_gui`, `check_untyped_defs`); 6 of 17 functions are annotated. An `assert` to satisfy mypy is the accepted fix ("Add an assert so mypy is happy", `7fe2f64`).
- Logging: `logger = logging.getLogger('disk-password-gui')` (line 32).
- Helpers are local copies of desktop-linux-manager's: `show_error` says "Copied from qubes-desktop-linux-manager" (lines 35-37), `load_icon` follows (line 74). Keep them in step with the originals in `qubes_config/widgets/gtk_utils.py` rather than diverging.
- GPL-2.0-or-later header as in the other GUI repos.

## 3. Tests and CI

pytest functions in `disk_password_gui/tests/test_disk_password_gui.py`, driving the real window under Xvfb, pressing keys with `xdotool` (line 100) and replacing D-Bus with small hand-written classes (`MockObj`, `MockObjManager`, `MockBus`, lines 117-160). The README says the scripts `setup-luks` and `setup-luks2` exist for manual testing: they format a test device and set throwaway passphrases, so run them only in a scratch VM.

CI (`.gitlab-ci.yml`) includes only the `r4.1` and `r4.2` templates (no `r4.3` or `devel` builds) plus three checks:

    sudo dnf install -y python3-gobject gtk3 python3-pylint python3-pydbus
    python3 -m pylint --rcfile=.pylintrc disk_password_gui            # checks:pylint
    sudo dnf install -y python3-mypy python3-pydbus
    mypy --install-types --non-interactive disk_password_gui          # checks:mypy
    sudo dnf install -y python3-gobject gtk3 python3-pydbus python3-pytest xdotool xorg-x11-server-Xvfb
    xvfb-run pytest -v disk_password_gui                              # checks:tests

marmarta noted on [#4](https://github.com/QubesOS/qubes-disk-password-gui/pull/4) that CI had rotted from disuse; expect red jobs unrelated to a change and show the same failure on `master`.

## 4. Packaging

- `rpm_spec/disk-password-gui.spec.in` lists the module, Glade, CSS, icons and `.desktop` file one by one: new files need a line. Debian: `debian/`.
- `version` (1.0.1), changed only by marmarek's `version X` commits.
- `disk_password_gui/tests/__pycache__/*.pyc` files are committed by mistake; don't add more, and don't fold their removal into an unrelated change.

## 5. Commits

All 11 non-version commits (2023-03 to 2024-05) are by marmarta (5) and marmarek (6). Subjects: median 20, p90 31 characters; one prefixed (`ci:`); 2 of 11 have a body. They are short imperatives naming one fix each: "Remove unused import", "Make pylint happy", "Fix debian packaging", "ci: split mypy into separate job, run unit tests".

## 6. PR descriptions

Too few to measure (2 merged, both by maintainers, 2 and 4 words). Use the desktop-linux-manager pattern: one to three sentences, an issue line, a full-screen screenshot from a real Qubes system for anything visible.

## 7. What reviewers ask for

- The change must run on a real system: "This fails for me with `TypeError: 'disk_password_gui.disk_password_gui' is not a package`" ([#2](https://github.com/QubesOS/qubes-disk-password-gui/pull/2)).
- Whether a feature belongs at all is settled in the issue first: [#4](https://github.com/QubesOS/qubes-disk-password-gui/pull/4) (a Qubes Tools menu entry) was closed after marmarek pointed to a comment in qubes-issues#9348.

## 8. Avoid

- Logging or printing passphrases, or keeping them in attributes after the D-Bus call.
- Calling `cryptsetup` directly instead of UDisks2.
- Running `setup-luks*` anywhere but a throwaway test VM.
- Reformatting the module or mixing CI repairs into a behaviour change.

## 9. Sources

Commit `c04aa925b5ac`; `.gitlab-ci.yml`, `.pylintrc`, `mypy.ini`, `README`, `setup-luks`, `setup-luks2`, `rpm_spec/disk-password-gui.spec.in`, `disk_password_gui/disk_password_gui.py`, `disk_password_gui/tests/test_disk_password_gui.py`. Data: the GitHub PR export the PR export (2026-12-14) (4 PRs), `data/commit_norms_5y_quiet_repos.json`.
