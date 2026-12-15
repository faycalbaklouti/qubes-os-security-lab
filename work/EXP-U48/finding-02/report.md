# finding-02: upstream fwupd `qubes-fwupdmgr` always says the UpdateVM "is not running" (all downloads fail)

Status: tracker-only, non-security (functional regression in upstream code that Qubes R4.3.2 does not ship yet).

`FwupdUpdate._check_updatevm()` in `contrib/qubes/src/qubes_fwupd_update.py` starts `xl list -- <updatevm>` with
`Popen` and returns `p.returncode == 0` without waiting. `returncode` is still `None`, so the check is always
False and `download_metadata()` / `download_firmware_updates()` raise `"<updatevm> is not running!!"`. That breaks
`refresh`, `update`, `downgrade`, `install` and `update-heads`.

The wait was removed by `3b632568a` ("ruff: fix F841/RUF059, remove unused variables", 2026-10-07, fwupd PR #11165):
the deleted line `output = p.communicate()[0].decode()` looked unused but was the only call that waited. First
release with it: fwupd 2.1.8 (also 2.1.9, 2.1.10, `main` `d6f859f12d`). Qubes R4.3.2 ships `2.0.16-3`, which still
has the line; a Qubes rebase onto >= 2.1.8 would bring the regression into dom0.

No existing report: GitHub search of fwupd/fwupd for `_check_updatevm` and `"is not running" qubes` finds only
PR #11165 itself and older unrelated PRs.

## Evidence

- Live, nested 4.3.2 lab: upstream `main` dom0 code with a running throwaway UpdateVM:
  `RESULT=refused RuntimeError: e2e-exp-u48-upd is not running!!` (`../finding-01/poc/matrix-run4.log`, ARM=upstream CASE=F1).
- Three-arm unit test with a fake `xl` that takes 0.3 s and exits 0 (`poc/check_updatevm_arms.py`, output
  `poc/three-arms.txt`): baseline False, patched True, patch reverted False.

## Patch

`patch/0001-qubes-wait-for-xl-list-in-_check_updatevm.diff`: one line, `p.communicate()` before the return.
