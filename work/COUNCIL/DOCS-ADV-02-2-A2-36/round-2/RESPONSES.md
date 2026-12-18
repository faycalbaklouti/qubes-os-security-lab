# Page 36, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "Hostile reviews placed all of them below the QSB bar.". The verdict says who judged the findings; the brief asks each page to say plainly why they are not vulnerabilities.
1. Rejected: DELETE "They are still worth fixing: a user who saves an unrelated change can give a qube more network access than they chose, with nothing on sc...". The brief asks each page to say why it is still worth fixing.
2. Rejected: DELETE "| Shown by | Offscreen PyQt6 tests against the source of dom0's `v4.3.25-1` and of `main` |". Every page of this folder has a Shown by row, so readers can compare pages at a glance.
3. Rejected: DELETE "| Workaround | Check `qvm-firewall <vm> list` after saving in Qube Settings |". Every page of this folder ends its status table with a Workaround row.
4. Accepted: REPLACE "This also happened with **Apply** then **OK**, or **Apply** twice, in the same open dialog.".
5. Accepted: REPLACE "Shortening the duration in the spinbox without editing another rule was ignored.".
6. Rejected: REPLACE "With the fix, expired access is granted again only when the user asks for it.". As in round 1: "With the fix" marks the patched behaviour, and "granted again" says what the fix prevents.
7. Accepted: DELETE " instead of rewriting it".
8. Rejected: DELETE ", such as `sys-usb`,". As in round 1: the example names the qube that holds a USB backup drive in a default setup.
9. Accepted: REPLACE "The tests found these bugs in `v4.3.25-1`, the version of dom0's `qubes-manager-4.3.25-1.fc41.noarch`.".
10. Accepted: REPLACE "An `action=accept` rule with `expire=` should appear only when you intentionally asked for temporary full access; a temporary `drop` rule...".
11. Rejected: DELETE "The dialog fixes change `backup.py`, `restore.py`, `qvm_template_gui.py` and `utils.py`, and the firewall fixes change `firewall.py` and ...". The sentence tells maintainers which files each fix touches without opening the patches.
12. Accepted: REPLACE "On that base, the upstream suite gave 422 passed and 1 skipped before and after the fix. All 80 lab regression tests passed after the fix...".
13. Accepted with a change: REPLACE "The reasons for each patch are in the [record of unsent patches of 12 December 2026]", applied as "The [record of unsent patches of 12 December 2026]". "See the …" reads as an order; the sentence now says what the record holds: the full reasons.
14. Rejected: REPLACE "To re-run it from a clone of this repository:". "a repository clone" stacks two nouns, and pages 28, 30, 34 and 35 use the same sentence before this kind of command.
15. Accepted: DELETE "The firewall editor bugs are MEDIUM.".
16. Rejected: REPLACE "On 12 December 2026 the page added the upstream status of each patch, from the [record of unsent patches]". The cut turns the sentence into a label; the full sentence reads more easily.
17. Rejected: REPLACE "The finding IDs are `F3` and `QM-1` (the re-granted temporary access) and `F5` (the empty address).". Label-and-colon lines; the sentence reads more easily and matches the other pages' review records.

## Reader

The reader restated the lead. Answer 5: (a) Whether the original expiry survives repeated saves, whether a grant can still be shortened, and whether ordinary rules stay editable: the records don't say beyond the 73 offscreen tests, so the page makes no claim (follow-up in SUMMARY.md). (b) Live dom0 test: none is recorded, and the page says the tests ran offscreen. (c) The `/0` workaround: it follows from `qubesadmin.firewall.DstHost` dropping `/0`; no test of the two `/1` rules is recorded (follow-up).

## Other changes after this round

This round was clean, so it is the last one for this page.
