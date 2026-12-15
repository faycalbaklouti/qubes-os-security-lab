# i-8: Qube Settings firewall tab, Apply then OK grants temporary full access again

Recommendation: **SUBMIT (issue + PR)**, with `[low priority]` in the title: **yes**. The bug is real, reproduced live with before/after screenshots, and the fix is small (6 code lines plus one test). The impact is limited: it only extends full network access that the user already granted to the same qube, and only when they press Apply and then Apply/OK again in the same window. Given marmarek's review-load warning, the judge may prefer ISSUE_ONLY. The PR is ready either way.

## Exact user-visible failure

1. The user opens Qube Settings for a qube set to "Limit outgoing connections to ...", ticks "Allow full access for N min" and clicks Apply. `admin.vm.firewall.Set` writes `action=accept expire=now+N`.
2. `apply_rules()` never resets `fw_changed` and never updates `temp_full_access_expire_time` or `allow`. Apply doesn't reload the firewall tab (`settings.py` `apply()` only re-inits the basic and advanced tabs).
3. Any later Apply, or the final OK, saves the firewall again with `expire = now + N`. If the first period has already ended, the qube gets full network access again. Reopening Qube Settings shows "Allow full access" ticked (with "0 min" when less than a minute is left).

Live result in dom0 (Qubes OS 4.3.2 lab; qubes-manager-4.3.25-1, python3-qubesadmin-4.3.36-1, qubes-core-dom0-4.3.53-1; throwaway AppVM `l2-fwtest`, created and removed in the same run, never started):

| Step | Installed 4.3.25 (before) | Same code with the fix (after) |
|---|---|---|
| Apply, 1 min | `expire=` rule, 55 s left | `expire=` rule, 57 s left |
| 75 s later, window still open | no `expire=` rule (expired) | no `expire=` rule |
| OK | **new `expire=` rule, 59 s left** | no `expire=` rule |
| Reopened Qube Settings | **"Allow full access" ticked, 0 min** | unticked |

Logs: `logs/06-live-before-installed-4.3.25.log`, `logs/07-live-after-patched-copy.log`, full run `logs/05-live-run-full.log`. The "after" run copied the installed `qubesmanager` package to a temporary directory and applied exactly the upstream patch's `firewall.py` hunk. The script asserts that the installed `apply_rules` text equals upstream `main`'s. `firewall.py` is pure Python and ships unchanged in the RPM, so the copy runs the same code an RPM rebuild would install. I did not rebuild the RPM itself.

Screenshots (`screenshots/`, real captures of the dom0 X display `:0` with `QScreen.grabWindow(0, ...)`, no screen locker running, all six inspected by eye and readable):
- `before-3-reopened-after-ok.png` vs `after-3-reopened-after-ok.png`: the key pair (ticked "0 min" vs unticked).
- `*-1-ticked-1-minute.png`: the state before Apply. `*-2-window-still-open.png`: the window just before OK. These look identical before and after, as expected.
- The window has no title bar in the captures (the top strip is the XFCE panel clock).

The UI clicks were scripted (`QAbstractButton.click()` on the real Apply/OK buttons of the real `VMSettingsWindow`, run as the GUI user `user`) rather than made with the mouse. The firewall changes went through the real qubesd.

Live normal-use checks (`tests/fwreg.py`, driver `tests/reg.sh`; `logs/08-live-normal-use-regression.log`). These ran on the same throwaway qube, once with the installed code and once with the fix. All six scenarios give **identical results** before and after:
- tick 5 min + OK grants access
- Apply with access, untick, OK revokes it
- Apply "Allow all", back to "Limit", OK restricts again
- delete a rule, Apply, OK keeps it deleted
- open with active access: the box is ticked, and OK without changes leaves the rules unchanged
- Apply "Allow all", OK: this check is marked FAIL in both runs because my expectation was wrong. The manager keeps the allowed-address rules ahead of the final `accept`, which is upstream behaviour and the same before and after.

So the only behaviour change is the bug itself. The throwaway qube was removed after each run, and dom0 temp files were deleted.

## Threat model

No attacker. This is a functional fail-open bug in a dom0 GUI: the user's own time limit on full network access is silently extended for the qube they chose. It is not a security-boundary issue, and the advisory's MEDIUM rating is too high. LOW priority, functional.

## Freshness, duplicates, design

- Upstream `QubesOS/qubes-manager` `main` = `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` (2026-12-08). `apply_rules()` is unchanged from tag `v4.3.25-1` (the installed version). The firewall commits since the audit (#466 besendorf, #468, #469, the flat-button commits) don't touch this logic.
- No duplicate in qubes-issues or qubes-manager issues/PRs (searched "temporary full access", "full access" expire, firewall). Old related issues are closed and different: #1173 and #2423 (expiry not enforced, R3), #8685 and #3661 (crashes).
- Open PRs touching the same files (#473 firewall.py, #474 and #483 test_vm_settings.py) merge cleanly with this commit (`git merge-tree`).
- Not by design: `863125b` (marmarta, "Do not save firewall in VM settings if unchanged") shows the intent is to write only real changes.

## Patch

`patch/0001-settings-do-not-save-the-firewall-again-after-Apply.patch` on `55a87fe`, author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned. It touches `qubesmanager/firewall.py` (+8/-2: compute `expire` once, then reset `fw_changed`, `allow` and `temp_full_access_expire_time` after a successful write) and adds `test_306a_firewall_apply_then_ok` (parametrized: keep ticked, so 1 save; untick after Apply, so a 2nd save without `expire`).

## Verification

Tier: live dom0 plus harness (upstream pytest-qt suite in a Fedora 41 container with Xvfb, `tests/run-in-container.sh`).
- Pre-fix, `main` + new test: `[True]` fails with `assert 2 == 1` (two saves), `[False]` passes (`logs/01-prefix-main-55a87fe-test306a.log`).
- Full suite: `main` 422 passed, 1 skipped (`logs/00-...`). With the fix: 424 passed, 1 skipped (`logs/02-...`).
- pylint 4.2.0 (CI command): 8.44/10 on both `main` and the branch, with no messages in the changed files (`logs/03-*`). The low score is pre-existing; pylint 4.2 is the unpinned CI version.
- black -l88 reports nothing on the new test lines. `firewall.py` isn't black-formatted upstream, so I kept its style.
- #466's retry-after-failed-save test still passes: state is updated only after a successful write.

## The advisory's other items (not sent, and why)

- Rich-text escaping (backup, restore, template manager): the earlier review withdrew it for garbling restore messages, with no security impact shown.
- `0.0.0.0/0` / `::/0` turning into accept-all: this is `qubesadmin.firewall.DstHost` behaviour (the CLI does the same), so it belongs in core-admin-client, not here.
- Host-scoped ICMP and temporary `drop` rules being rewritten: these need rules made with `qvm-firewall` by the dom0 user, plus editing in the GUI. That is niche and not re-verified here.
- Empty address: it fails closed (blocks traffic), not open. Not re-verified on current `main`.

## Upstream texts

`issue.md`, `pr.md` (1.6 KB; replace `<URL>` with tracker permalinks to `screenshots/` and fill in `<ISSUE>`), `commit-msg.txt`.
