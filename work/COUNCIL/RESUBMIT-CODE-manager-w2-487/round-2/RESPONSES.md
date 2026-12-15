# Responses, RESUBMIT-CODE-manager-w2-487 round 2 (patch, commit 7adc9a14, tree a369cb7d)

Author: Claude Opus 5.5 (code author for this revision while Fable 5.2 access is constrained; the PR's code was written by Claude Opus 5.5 in lane EXP-U14-VER-R2). Result of the round: blocking, 3 valid critiques: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (ready after the non-blocking changes), Gemini 4 Carbon (ready after the non-blocking changes). All three are families other than the author's.

`git diff --shortstat` against `main` 55a87fe: before this round (7adc9a14) 2 files changed, 91 insertions(+), 7 deletions(-); after (a0a6da20) 2 files changed, 93 insertions(+), 7 deletions(-). `settings.py` is unchanged (+10/-7, byte-identical to the PR head); the 2 added lines are one assertion in `test_606` (point 9 below).

Evidence files (lane dir `out/PR-487/logs/` on aws2, copied to the lab host): `exp-sameport.log` with its scratch test `exp-sameport-test.py`, `unit-487-candA2.log`, `screenshots-487-candA2.log`, `patch-id-tag-vs-main.txt`.

## Blocking points

1. GPT 6.3 Astra: `settings.py:1704` identifies assignments by port alone, so two devices at the same port inherit each other's selection; with the option on the present device only, the dialog selected both rows, and clearing the present row and Apply wrote nothing.

   Outcome (c): present on `main` as well, so it is its own tracker item, not part of this PR. I reproduced the observation and ran the same case on `main` (`exp-sameport.log`, the fixture's two assignments at `00_04.3`):
   - On `main`, with neither assignment carrying the option, selecting only the present device's row and pressing Apply rewrites both assignments with `no-strict-reset=True`, and the dialog then shows both rows selected. The revision does exactly the same.
   - On `main`, the dialog (`fill_device_list()` maps each row to its port id, `save_and_apply()` stores port ids), `__apply_devices_tab__()` (compares `dev.port_id`) and `define_strict_reset_devices()` all key the option by port. That is the window's existing design, and this PR keeps it. The revision only makes the stored state show up under that same identity.
   - In GPT's case (the option set on one of two assignments at one port by another tool), `main` shows neither row selected and can never clear the option. With the revision both rows show selected, unselecting one row keeps the port in the list (no write), and unselecting both removes the option from both assignments (`exp B2`). Nothing is written that a port-level selection doesn't mean.
   - Two assignments at one port need a device replaced at the same PCI address while its old assignment stays, as in the fixture's orphaned device; the GUI itself only ever writes the option per port.
   Tracking each device's identity would change `device_list.py` and both functions in `settings.py`, beyond QubesOS/qubes-issues#5554 (C3.3). Recorded as tracker note `TRACKER-NOTE-pci-strict-reset-port-identity.md` in the lane dir, with the experiment.

2. GPT 6.3 Astra: `_reopen_with_no_strict_reset()` replaces the fixture's two assignments with one, hiding that failure; add a regression case with both assignments.

   Outcome (c), with point 1. The test GPT asks for would assert a per-device identity that `main` doesn't have and this PR doesn't add; a test of today's port-level behaviour would pin the limitation instead. The helper sends one assignment because that is the state of the report (one device with the option set). The orphaned assignment of the fixture keeps its own tests (`test_600` to `test_602`). Not changed.

## Non-blocking points

3. GPT 6.3 Astra, keep the read rule in `define_strict_reset_devices()`: accepted, no change.
4. GPT 6.3 Astra, keep removing the option on deselection: accepted, no change.
5. GPT 6.3 Astra, keep the copy after a successful Apply: accepted, no change.
6. GPT 6.3 Astra, keep the shared test helpers, `@check_errors` and the updated `Assigned` reply between the Apply operations: accepted, no change.
7. GPT 6.3 Astra, keep one commit, the `settings:` subject, the port example, the version distinction and the final `Fixes` line: accepted, no change.
8. GPT 6.3 Astra (W1, S2, S4, T1), Gemini 4 Neon (S2, S4), Gemini 4 Carbon (S2, W1): the first sentence quoted the button label as if it were the dialog's title (`ui/devicelist.ui` names the dialog "Select devices"). Fixed in the message: it now opens "Qube Settings never showed which PCI devices have no-strict-reset set." and names the dialog as "The dialog behind "Configure strict reset for PCI devices"". Past tense stays: the commit describes behaviour it removes, as the messages of #485 and #486 do; style-check reports no S4 warning on the new message.
9. Gemini 4 Neon: `test_606` asserted only that nothing is selected, so an empty dialog passed it; parametrize it over more values. Partly accepted. The test now first asserts that the dialog lists the device. Arm `candA-empty` (a dialog that lists nothing) passes the old `test_606`; arm `candA2-empty` fails the new one (`unit-487-candA2.log`). Parametrizing over `1`, `yes`, `on`, `0`, `no` and the empty string is rejected: the read rule is one membership test, `"True"` is covered by `test_605`, and `"False"` is the value other tools store (Salt's `pci_strictreset: true`, `qvm-device -o no-strict-reset=False`). More values would test the tuple literal, not another behaviour (C4.3).
10. Gemini 4 Neon (S6, T3, W1): the sentence joining the port id fix, the read rule and a result clause. Fixed: two sentences ("Keep the port id as qubesd sends it." and "Read a stored value the way qubesd does, so that "False" shows as off.").
11. Gemini 4 Neon: say that removing the option matches the new-assignment path. Fixed: "A new assignment already gets the option only when it is on."
12. Gemini 4 Neon (S3, W7, T3), Gemini 4 Carbon (S3), GPT 6.3 Astra (W7, S3, T3): "After Apply, remember what was applied, so that the next change in the same window is compared with it." Fixed: "After Apply, save the applied selection, so that the window can detect a second change."
13. Gemini 4 Carbon (W8), Gemini 4 Neon (W1): the bare version 4.3.54 belongs to qubes-core-admin. Fixed: "qubesd before qubes-core-admin 4.3.54"; the read-rule sentence no longer names a version.
14. Gemini 4 Neon: run `checks:screenshots` and the `release4.3` cherry-pick on the final commit. Done: the screenshots job reports the same result on `main` and on a0a6da20 (`test_settings_screenshots` SKIPPED in both, `screenshots-487-candA2.log`); a0a6da20 cherry-picks cleanly onto `release4.3` 15f8d8e and onto the tag `v4.3.25-1`, where the change has the same patch id as on `main` (`patch-id-tag-vs-main.txt`).
15. GPT 6.3 Astra: the container results don't establish the live GUI result. Accepted: the live three-arm run on Qubes OS 4.3.2 is done on the package built from a0a6da20 on the tag (see the patch round 3 context), and the PR's live claims stand only on that run.

## Results on the revised tree

`unit-487-candA2.log`: CI jobs on a0a6da20: pylint 10.00/10, 424 passed, 1 skipped. `test_605`/`test_606`: `main` with the new tests: `test_605` fails, `test_606` passes (`main` never shows a device as selected); a0a6da20: both pass; each change reverted on its own (`m1` reselect line, `no-portid`, `no-pop`, `no-record`): `test_605` fails; read rule reverted: `test_606` fails; empty dialog: both fail.

Next: patch round 3 on commit a0a6da208cd1cf8f96354453fac155bf1884c703, tree 2fabf53ab5dd9a56394d1d312c5a6bf25d6cf1f5.
