# IF4-dlm-missing-device-rules-10896: held for spacing, re-queued (judge JQ-IF4, 2026-12-13 01:30 UTC)

Not posted. Every quality gate passes with the judged body. The only failed gate is the per-repository spacing rule.

## Failed gate: spacing
JQ-IF6 claimed its desktop-linux-manager item at 01:03:53 UTC, four seconds before this judge's claim. It opened QubesOS/qubes-desktop-linux-manager#368 (qubes-issues#10117) at 2026-12-13 01:24:31 UTC. A second PR of ours in the same repo has to wait 24 hours. Re-queued as `items/IF4-dlm-missing-device-rules-10896-spaced.json` with not_before 2026-12-14T01:24:31Z.

## Gates that pass
1. Issue: QubesOS/qubes-issues#10896 by tetrahedras, a user report. It is open and unassigned, labelled P: default, ux, needs diagnosis, affects-4.3, C: core and C: Qubes GUI tools. ben-grande clarified "Device Assignment" vs "Device Attachment Policy", andrewdavidwong commented on blank issue templates, and the reporter confirmed. There is no PR or commit by anyone else and nobody working on it.
2. Maintainer view, against device_attachments.py on main 364dc8a9:
   - For a missing device, qubesadmin's `DeviceAssignment.device` returns `UnknownDevice(port, device_id=...)`. Its `is_device_id_set` is True, so the Edit dialog's "This device is not currently connected" box never showed. When several plugged devices match one rule it raises `ProtocolError`, and the old fallback left the device as None with a blank label.
   - `validate()` compared `device_description()` strings. Saving with false duplicates doesn't drop rules, because `save()` saves every changed row. The impact is the false error dialog plus rows that can't be told apart.
   - The change adds `rule_device_key()` (backend, devclass, port, device id) for the duplicate check, prepends the device ID to UnknownDevice labels, adds an UnknownDevice/None check in both Edit dialogs, and escapes labels with `GLib.markup_escape_text`.
   - `rule_device_key()`'s `self.changed` branch is redundant (`self.device.port` gives the same port on every path traced). It is correct, so it stays as is because the live run covers this exact code. A maintainer may ask to simplify it.
   - No collision with #368, which touches qui/updater only. EXP-U14-01 is covered in its own section below.
   - The commit `4218b29d7c806ea2c3734dc97f1e4e87dfc65098` is unchanged (tree `316cc4134e49951a2d1c9a99d3eb16f916553a6d`, author faycalbaklouti). It cherry-picks cleanly onto release4.3 (abed7864). No backport PR.
   - marmarta asked on #366 and #362 for testing on an actual Qubes OS system "with a human looking at it", with screenshots. The PR carries full-screen dom0 screenshots and says plainly that a script drove the GUI. Nothing pretends a human tested it.
3. Proof:
   - The live run used 4.3.26 plus the fix, installed as an RPM in dom0 (nested 4.3.2, KSM on at L0). The two screenshots are 1280x800 full-screen captures, checked by eye. Before: two identical rows plus the Duplicate rules dialog. After: rows showing device IDs, no error. Both render from the raw permalinks via LFS.
   - The judge reran the unit tests on aws4 (boot f5499e3c, fedora:41 container, PYTHONPATH set as in the repo CI). The two new tests fail on main. A throwaway Edit-dialog check on main prints `unknown_box_visible=False dev_combo_sensitive=True`. With the fix, 37 tests pass and the throwaway check passes. black 26.5.1 `--check` is clean.
   - The rerun log is `/srv/qubes-lab/runs/completion-20261212/JQ-IF4/evidence/judge-unit-rerun-10896.log`. It is not in the tracker, but its output is in the judged body's unit fold.
4. Maintainer answer: matrix-inbox.jsonl has no message from an invisiblethingslab.com account after 2026-12-13 00:25 UTC.

## Interaction with EXP-U14-01 (checked 2026-12-13 01:34 UTC)
EXP-U14-01 is tracker-only: it comes from code analysis, hasn't been verified live, and no user has reported it. It says `AttachmentHandler.assignment_id()` groups assignments without mode, backend and devclass. Its patch also changes `AssignmentWrapper.save()` (the read-only option), `AttachmentDescriptionRow.update()` (row validity) and three places in device_widgets.py.

Conclusion: the two fixes don't conflict, and nothing about them needs handling together. The IF4 PR stays as judged, without mentioning the finding.
- Lines: the patches share no lines.
  - IF4 changes main lines 32, 53, 335, 536, 675-682, 746-753 and 859-860 of device_attachments.py.
  - EXP-U14-01 changes lines 772-775, 875-876 and 955-960, plus device_widgets.py, which IF4 doesn't touch.
  - The nearest changes are at least 14 unchanged lines apart: IF4's `validate()` vs EXP's `update()`, and IF4's `device_description()`/`rule_device_key()` vs EXP's `save()`.
- Merge: tested in a fedora:41 container on aws4 (boot f5499e3c).
  - IF4 then EXP-U14-01, and the reverse order, both apply cleanly and give the same tree (49c6bb20).
  - With both applied, 42 tests pass: 35 upstream, IF4's 2 and EXP-U14-01's 5 PoC tests.
  - With IF4 alone the 5 PoC tests still fail. With EXP-U14-01 alone IF4's 2 tests still fail.
  - So the bugs are independent and neither fix hides or breaks the other. Log: `JQ-IF4/evidence/exp-u14-01-interplay.log`.
- Design: the two identity tuples answer different questions and should stay separate.
  - IF4's `rule_device_key()` (backend, devclass, port, device id) asks whether two rows can exist for one qube at all. It mirrors qubesd's own notion of the same assignment: core-admin's `DeviceAssignment.__eq__` compares port and device_id, `Port.__eq__` compares backend, port_id and devclass, and `assign()` raises DeviceAlreadyAssigned for an equal assignment whatever its mode. So mode and options must stay out of that key.
  - `assignment_id()` decides which saved assignments share one row. That key does need mode and options, which is EXP-U14-01's point.
  - A single shared helper would be wrong for one of the two uses, so a maintainer gains nothing from a combined change.
- Shared scenario: both changes touch the case of two identical devices plugged into two ports.
  - IF4 handles the rule row. The `ProtocolError` path now shows the device ID, and Edit shows the "not currently connected" notice with the controls disabled. That notice is imprecise when both twins are plugged in. On main, though, this path dereferences a None device in `run_for_existing()` (`device.device.is_device_id_set`). A maintainer may ask about the notice wording here.
  - EXP-U14-01 handles the device list inside the dialog.
  - Different code, no conflict.
- If EXP-U14-01 is ever verified and sent, it should be split per bug, since it bundles five fixes across two files. It applies on top of the IF4 commit, as tested here.

## Priority call: [bug:mid]
It is user-reported and hits a common setup: assigned USB drives that are unplugged. Global Config shows a false error claiming that rules will be dropped, and the user can't tell the rules apart. Nothing is lost and there is no security impact. Triage left the issue at P: default.

## Title and body changes against the lane draft
The title is now "global config: don't flag rules for missing devices as duplicates [bug:mid]", matching the repo's "global config:" commit style and saying what the user gets. In the body:
- rewrote the lead in plain words and named the two smaller fixes (Edit notice, markup escaping) as such;
- added the blank-label case for ambiguous matches;
- marked the Edit-dialog "before" cell as a unit test on main, since no live trace covers it;
- moved the real-duplicate check out of the before/after table into one after-state sentence, since nothing traced its before state;
- said that a script drove the GUI;
- showed one copy of the GUI logs, which repeat twice, and said so;
- replaced the 100-line pylint report with the score line and added the judge's fail-on-main unit output.

Judged files: `/srv/qubes-lab/runs/completion-20261212/JQ-IF4/planned/pr-10896-title.judged.txt` and `pr-10896-body.judged.md`.

## What unblocks it
Time (not_before 2026-12-14T01:24:31Z) with no negative maintainer reaction to #368, or marmarek saying "continue" in the status room. The release checks are in the spaced manifest.
