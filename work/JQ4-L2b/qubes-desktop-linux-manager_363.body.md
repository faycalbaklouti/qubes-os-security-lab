Keeps an `inf` progress value from stopping the `qui-updater` progress page.

`ProgressPage.handle_err_line()` converts progress text with `int(float(info))` and catches only `ValueError` (`qui/updater/progress_page.py:274,281`). If `qubes-vm-update` emits `inf` (reachable from a qube's stderr in current `qubes-core-admin-linux` `main`), `int()` raises `OverflowError`, ending `read_stderrs()` and leaving the dialog stuck on *"Update in progress..."* with **Next** disabled.

### Change

- Ignore non-finite progress values (`math.isfinite`) and clamp valid values to `0–100`.

### Verification

- Unit test: `test_handle_err_line_progress_values` fails on `main` with `OverflowError` and passes here (445 tests passing; `pylint` 10.00/10, `mypy`, and `black` clean).
- Widget test: Ran `ProgressPage` against a mock `qubes-vm-update` printing `inf` followed by `50.0` / `done success` for a second qube: `main` stays stuck on *"In progress"*, while this PR finishes cleanly. Also tested live on Qubes OS 4.3.2 `dom0` (screenshots below).
- 4.3: R4.3 has the same conversion in its thread-based updater (`qui/updater/progress_page.py:375,382`), so this commit does not cherry-pick directly; I can send a `release4.3` backport if wanted.

Related: QubesOS/qubes-core-admin-linux#250 (stops `qubes-vm-update` from printing such values).

<details><summary>Live Qubes OS 4.3.2 dom0 screenshots (before / after)</summary>

Before (stock `4.3.26`, `inf` triggers `OverflowError` and leaves both template rows stuck at 25% / 0%):
![before](https://raw.githubusercontent.com/faycalbaklouti/qubes-os-security-lab/c8159c401b72e67da7f9004c2c81331ae29424bc/evidence/screenshots/dlm-363-before.png)

After (with `#363`, `inf` is ignored and both templates finish with green checkmarks):
![after](https://raw.githubusercontent.com/faycalbaklouti/qubes-os-security-lab/c8159c401b72e67da7f9004c2c81331ae29424bc/evidence/screenshots/dlm-363-after.png)

</details>

Written with AI assistance.