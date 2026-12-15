# J3 judge: kits i-8 (qubes-manager) and i-3 (qubes-anaconda-addon), 12 Dec 2026

Nothing was posted. One kit should go out as an issue only, the other as an issue plus a pull request once its first-boot run passes.

| Kit | Verdict | Title tag | Form | Blocking before it goes out |
|---|---|---|---|---|
| i-8 Qube Settings: OK after Apply starts a new full-access period | ISSUE_ONLY | `[low priority]` | qubes-issues ticket, no patch link, no PR | One re-run of the written steps on the stock package, and the text changes below |
| i-3 Initial setup ignores "Automatically accept USB keyboard" | SEND issue + PR | none | qubes-issues ticket and a one-statement PR | The nested install + first boot run (stock and patched), and the text changes below |

The account has 81 open QubesOS pull requests and 59 qubes-issues tickets (GitHub search, 12 Dec). That is the background for both decisions.

## i-8: issue only, `[low priority]`

The bug is real. With the shipped qubes-manager 4.3.25-1 on a live dom0, Apply with "Allow full access for 1 min" and a later OK saved a new `expire=` rule 59 seconds into the future, after the first one had ended. `main` (55a87fe) has the same code.

I ran the kit's patch against six more click sequences (real `VMSettingsWindow`, mock qubesd, the kit's container). The patch is not ready for a pull request:

| After Apply with 1 min ticked | `main` | kit patch |
|---|---|---|
| OK or Apply, nothing changed | saves again, new 1 min | no save (the fix) |
| set 10 min, then OK or Apply | saves 10 min | **not saved**, access still ends after 1 min |
| delete an allowed address, then OK | saves again, new 1 min | saves again, new 1 min (**not fixed**) |
| untick, then OK | saved without `expire` | same |

So the patch removes something that works today (changing the duration after Apply) and still leaves one way to restart the period. Fixing it properly means choosing between resetting the model, reloading the tab after Apply, or tracking the duration. That is the maintainer's choice; she wrote the "do not save firewall if unchanged" commit (863125b). On `qubes-desktop-linux-manager#362` the same maintainer called the bug a good catch, found that our patch broke existing behaviour, and replaced it with her own fix. A short issue costs her a minute; a second such PR costs more than it gives.

Why low priority: nothing in a qube can trigger it. It needs the user's own second click in a window they left open, the extra access is N more minutes per click, and it goes to a qube that had just been given the same access. The box is still ticked when the user clicks OK, so a maintainer may also call it intended. The ticket should be short enough that this costs nothing.

Other things the kit gets wrong or leaves open:

- The live "after" run used the installed 4.3.25 package plus one hunk, imported from a temp directory. The PR would target `main`, which is 4.4.0 and differs in `settings.py` and `firewall.py`. The kit's sentence that this is "the same code an RPM rebuild would install" is not correct for that PR.
- The issue says the result was checked with `qvm-firewall` after each step. The log lines come from the Python API. `qvm-firewall <qube> list` prints a table; the `expire=` text only appears in raw output. The steps were not run as written.
- The test qube was never started, so "the qube has full network access again" was not observed at the firewall qube.
- The clicks were scripted calls on a window built by a test script, not clicks in a window opened with `qubes-vm-settings`.
- The pre-fix test log was made with an earlier wording of the test than the one in the patch.

Screenshots: I looked at all six. They are real and readable. The key pair shows the box ticked with "0 min" before and unticked with "5 min" after. They have no title bar and no qube name. They are not needed for an issue without a patch.

Required before sending:

1. Re-run the four written steps once on the stock package: window opened with `qubes-vm-settings`, pointer clicks, the exact `qvm-firewall` commands that end up in the issue, a neutral qube name. Better with the qube running, plus one look at the rules in the firewall qube after OK.
2. Use `i-8-issue-proposed.md` as the text (1.5 KB): tag in the title, release line `Qubes OS 4.3.2 (qubes-manager 4.3.25-1)`, the commands as run, "a new rule is saved" unless the firewall qube was checked, no link to a patch, one link to the published log.
3. No pull request. Record in the tracker why.

Is an RPM built from the branch and installed in dom0 on bare metal required? For the issue, no: the evidence is already the shipped RPM on a live system. For any pull request or patch link, the RPM is required, because the patched-copy run tested neither the PR head nor a shipped package. Bare metal adds nothing technically for this pure-Python dialog, but `perf2bm` is the only dom0 where installing a test package is approved, so that is where it would run. Lane L2-e2e-gui already builds the qubes-manager RPM from `main`.

A pull request becomes reasonable only if a maintainer asks for the patch. It would then need the duration case fixed and tested, the rule-edit case fixed or named, and the RPM run.

## i-3: issue + PR, no tag, after the first boot run

`apply()` on current `main` (d19b7de, also `release4.3`) saves the mouse box and not the keyboard box. The line has been missing since the option was added in `qubes-anaconda-addon#15` (January 2023). The service defaults the value to "a USB keyboard was detected", so unticking the box does nothing and initial setup still enables the pillar that writes `qubes.InputKeyboard * sys-usb dom0 allow`.

This is worth both an issue and a PR. The design intent is clear from `qubes-issues#7674` and from the text on the screen itself. The fix is one statement next to the mouse line. The issue is needed on its own, because installs made before the fix keep `allow` and users have to check their policy file.

Why no `[low priority]` tag: the installer silently replaces an explicit security choice with the less safe setting. Why not more than that: no isolation mechanism is broken, an attack still needs a compromised sys-usb, and only users who untick the box with a keyboard-class device attached are affected. The text should say exactly that and nothing stronger.

Live on GitHub: no duplicate. `qubes-issues#10337` (closed, machine without VT-d, both boxes ticked) is a different problem. Addon PRs #27 and #29 are open, unreviewed, and do not add the missing line. #27 changes how greyed-out boxes behave; the kit's commit applies on top of it.

One thing the PR text understates. I ran the kit's harness on stock, the fix, #27, and #27 plus the fix:

| Sequence with a USB keyboard detected | 4.3.4 | with the fix |
|---|---|---|
| untick the keyboard box | saved on | saved off (the fix) |
| change nothing | saved on | saved on |
| untick sys-usb, leave, come back, tick sys-usb | saved on, box ticked | saved off, box shown unticked |

The last row is new: on a machine with only a USB keyboard, that sequence now ends without a keyboard in dom0 unless the user ticks the box again. The box and the warning text are visible, and the mouse box already works this way, so the one-line fix is still the right one. The PR must say it in plain words. It is the same result with #27 applied.

Required before sending:

1. The nested install and first boot, stock and patched: untick the box, finish, read `/etc/qubes/policy.d/50-config-input.policy`. Also one run with the box left ticked. The fix installed as an RPM built from the branch, or as the one changed file with checksums in the log.
2. VNC screenshots of the real screen and of the policy file. The kit's screenshot is a real GTK rendering from a stub on the lab dom0 and must not be shown as a first boot.
3. The edits in `i-3-text-changes.md`: both texts lead with the first-boot result and drop the stub-service description, the "wireless receiver" claim goes, the workaround stays only if it was run, the PR names the changed sequence, and the issue gets under 2,200 bytes.

If the first boot cannot be completed, send the issue with the kit's "I did not run a full first boot" sentence and hold the PR.

## Not done

- No second-model review of these verdicts.
- I did not run anything on a live dom0. Everything I ran myself is harness tier.
- I did not rewrite the PR texts. The proposed i-8 issue text and the i-3 edit list still need the prose step.

## Files

All under `/srv/qubes-lab/runs/completion-20261212/J3-judge/`:

- `verdict.json`: one entry per kit with checks, probe results, problems, required changes, and proof still needed.
- `i-8-issue-proposed.md`, `i-3-text-changes.md`.
- `probe/`, `logs/`: my probe tests and their output (`probe-stock.log`, `probe-fix.log`, `probe2-*.log`, `i3-probe.log`).
- `src/`: lane-local clones (about 10 MB), safe to delete.
