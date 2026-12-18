# Page 36, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "Saving any change in the Firewall tab of Qube Settings can silently give a qube full network access again after its temporary access has ...". The plain version says whose access comes back and when; the cut stacks words before "access".
1. Accepted with a change: REPLACE "It can also turn some restricting rules into `accept`, or save an empty address that blocks all of the qube's traffic.", applied as "It can also turn some restrictive rules into `accept`, or save an empty address that blocks all traffic for the qube.". "some" stays: only rules with `/0`, host-scoped `icmp` or temporary `drop` are rewritten.
2. Rejected: DELETE "Hostile reviews placed all of them below the QSB bar.". The verdict says who judged the findings; the brief asks each page to say plainly why they are not vulnerabilities.
3. Rejected: DELETE "They are still worth fixing: a user who saves an unrelated change can give a qube more network access than they chose, with nothing on sc...". The brief asks each page to say why it is still worth fixing.
4. Accepted: REPLACE "This also happened across **Apply** followed by **OK**, or **Apply** twice, while the dialog stayed open.".
5. Accepted with a change: REPLACE "With the fix, an expired deadline is never granted again unless the user asks for it.", applied as "With the fix, expired access is granted again only when the user asks for it.". "With the fix" keeps it clear that this is the patched behaviour, and "granted again" says what the fix prevents.
6. Accepted: REPLACE "Saving a rule with an empty address field wrote an empty `dsthost`.".
7. Accepted: REPLACE "With the fix, the Firewall tab marks a ruleset that contains".
8. Rejected: DELETE ", such as `sys-usb`,". The example names the qube that holds a USB backup drive in a default setup, where USB devices attach to `sys-usb`.
9. Accepted with a change: REPLACE "The fix HTML-escapes the text from qubes and wraps it in explicit rich-text tags, so `&lt;` and entities show literally as plain characters.", applied as "The fix HTML-escapes the text from qubes and wraps it in explicit rich-text tags, so `&lt;` and entities display literally.". "the text from qubes" instead of "qube text", which could mean text about qubes.
10. Accepted: DELETE "After you save in Qube Settings, `expire=` should appear in `qvm-firewall <vm> list` only when you asked for temporary full access.".
11. Accepted: DELETE "The `/0` problem affects the command line too.".
12. Accepted: REPLACE "To allow all of IPv4 without IPv6, or the other way round, split `/0` into two `/1` rules:".
13. Accepted: REPLACE "The full upstream CI suite was unchanged: on `main`, `406` passed with `6` pre-existing stub failures, and on `r43`, `389` passed with `6...".
14. Accepted with a change: REPLACE "There the upstream suite gives 422 passed and 1 skipped before and after, and 80 of 80 lab regression tests pass after the fix, against 5...", applied as "On that base, the upstream suite gave 422 passed and 1 skipped before and after the fix. All 80 lab regression tests passed after the fix, and 50 of them failed before.". The cut said "before and after the rebase fix", which mixes the rebase with the fix. The new wording says the suite ran on the rebased base, before and after the fix.
15. Accepted: REPLACE "They passed two further reviews in offscreen container tests, listed under [Review records](#review-records).".
16. Accepted: REPLACE "A separate check asked whether untrusted input from other qubes could take control of the instruction pointer (`RIP`) or trigger hidden s...".
17. Accepted: REPLACE "The file name still says LOW from an earlier rating, so that links keep working. The firewall-editor items are rated MEDIUM.".

## Reader

The reader restated the lead. Answer 5: (a) Shortening a grant and Apply then OK: the page says the fix never grants an expired deadline again, and that six real-window tests press Apply then OK. The records don't say that the ignored shortening of the duration is fixed, so the page makes no such claim (follow-up in SUMMARY.md). (b) Temporary `drop` rules also carry `expire=`, which the workaround didn't account for. It now tells the reader to look for an `action=accept` rule with `expire=`. (c) Repairing an empty address in a read-only ruleset concerns the patched editor, which no release has; not covered. (d) Live tests: the status table and the Fix section say that all tests ran offscreen; no live dom0 run is recorded.

## Other changes after this round

The workaround change under answer 5. Round 2 reviews the result.
