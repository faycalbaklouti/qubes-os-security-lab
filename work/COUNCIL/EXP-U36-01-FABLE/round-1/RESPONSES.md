# Responses to council round 1 (plan), EXP-U36-01-FABLE

Author: Claude Fable 5.2. Critics: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5. All three chose option A.
Outcomes: accepted (with the change), or rejected (with the reason and its evidence).

Evidence gathered after the round, used below:
- This lane's own live run on Qubes OS 4.4.1 (development), `qubes-core-dom0-4.4.1-1.96.fc41` as installed, dom0 boot_id ca2bc4c4 (log `lab/out/arm-1-stock.log`). In the same running guest: `qrexec-client-vm @default qubes.GetDate` goes from `Request refused` to `2026-12-14T22:10:58+00:00` after `qvm-prefs anon-whonix template fedora-44-xfce`, while `qubesdb-read /qubes-base-template` still says `whonix-workstation-18`; in a running Fedora qube, `qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck` goes from `Request refused` to `y` after `qvm-prefs work template whonix-workstation-18`.
- The same run lists what an Admin API client receives on unmodified code: `property-set:active_template` arrives before `property-set:template`, and it carries `oldvalue=fedora-44-xfce`, the new template.
- `NetVMMixin.on_property_pre_set_netvm` (`qubes/vm/mix/net.py:596-618`, ben-grande) records `deferred-netvm-original` in a pre-set handler.
- Labels on earlier reports of wrong Whonix tags: QubesOS/qubes-issues#7276 (open, "Switching qube to Whonix template fails to add `anon-vm`") and #10645 (closed): type Bug, `P: default`, `community template`, no `security` label.

## GPT 6.3 Astra

Blocking
1. Security classification settled before this lane reproduced it. Accepted. The stock run above shows the same running guest gaining two calls. The patched and reverted runs follow before anything is queued; if the fix did not stop it, nothing is queued.
2. Template and notification. Accepted in part. `@ben-grande` goes under Additional information. Template: rejected as worded. `post_apply.py` (`qubes_issues_template()`) takes the Minor template only for a `[bug:low]` title and refuses any other template than "Bug report (Markdown template)" for a `[sec:...]` title; `templates.md` words both rows for "bugs". A `[sec:low]` issue therefore names the Bug report template, and the item's notes tell the judge about the two readings.

Non-blocking
3. The plan overstates Marek's comment. Accepted. PLAN.md now calls it design context: the ordering he suggested for crash consistency, not approval of this patch, and adds the netvm handler as the in-repo pattern.
4. "It changes the order of two events a client sees." Accepted, the claim was wrong and is removed: the stock run shows clients already get `property-set:active_template` first. What changes is what handlers on `LocalVM` read during `property-set:template`.
5. Helper arguments without defaults. Rejected: the helper keeps the signature of its sibling `template_changed(vm, oldvalue=None, newvalue=None)` in the same file, which the handlers call the same way (C2.1). The rest of this point is how the patch is written: handler signatures unchanged, the disposable refusal before the call, the reset still in `property-set:template`, nothing else touched.
6. A later refusal. Accepted: no rollback code; the limitation is recorded in PLAN.md, and the refusal branch of `defer_tpl()` now asserts that `active_template` is still default. I did not add the "template unchanged" assertion: it tests behaviour this patch doesn't touch.
7. Test details. Accepted: objects are compared, the handler is added to the existing set and removed in a cleanup, the suites and lint ran on base and branch (below), and the live run checks `gui-events-max-delay` after the change back.
8, 9. Wording of the problem and of the option list. Accepted in PLAN.md and for the texts: the observed effect first, the administrator's action and the service named, a prompt kept apart from access, the development-release limit and what was not shown.
10. Issue reference in the commit. Accepted: the commit's last line becomes `Fixes QubesOS/qubes-issues#N` once the issue exists. The tree stays the same; `finalize-pr.sh N` in the lane folder rewrites only the message, rebuilds the bundle and fills the PR text.

## Gemini 4 Neon

Blocking
1. `@ben-grande` mention. Accepted.
2. `Fixes` line in the commit, and the wrong claim about merge commits. Accepted as in GPT 10; the claim is removed (only some merges copy the description).
3. Issue text plan. Accepted: the issue carries the `Models used:` line and `Written with AI assistance.`, names "Qubes OS 4.4 (development)" with the package versions under Qubes OS release, stays short, and the PR says that 4.3 is not affected.
4. Code design.
   (a) Keep the non-default check before `del vm.active_template`. Rejected. `template_changed()` has two callers, both `property-set:template` handlers (`appvm.py`, `dispvm.py`; `grep -rn "template_changed(" qubes`). For a running qube whose template value changes, the pre-set handler has already set the property, in the same synchronous `property.__set__` call (`qubes/__init__.py:251-281`), so the condition would always be true. `defer_tpl()` asserts `assertFalse(qube.property_is_default("active_template"))` after each first change, so a regression there fails the test. A check that can't be false is the defensive code C3.8(d) asks to leave out.
   (b) Return early when `oldvalue` is `None`. Rejected. `main` makes the same assignment with the same optional argument (`appvm.py:72`). `property.__set__` passes `oldvalue` whenever events are on and the property has a value, and a running qube always has a template (`domain_loaded()` asserts it), so the case needs a caller that doesn't exist.
5. Two wrong statements in the trade-offs. Accepted, both corrected in PLAN.md: the event order as in GPT 4, and the refusal case now says what would follow (`apply_deferred_template()` returns early while the two values are equal, so a later change of the halted qube would leave `active_template` on the old template until the next shutdown). No handler can refuse after the new call today.
6. The test replaced the handler set. Accepted: `ext_handlers.add(...)` on the existing set, `self.addCleanup(ext_handlers.discard, ...)`.

Non-blocking
7. (i) Guard the `DispVM` call with `not self.auto_cleanup`. Rejected: the line above refuses a running disposable with `auto_cleanup`, and the helper returns for a halted qube, so the guard would repeat both. (ii) Docstrings. Accepted: `template_changed()` (two lines) and the `DispVM` handler now say what they do. (iii) Pragma on its own line. Rejected: `"""..."""  # pylint: disable=unused-argument` is the file's own form (`appvm.py:182`, `194` on `main`), and pylint (10.00/10) and black pass on the branch. (iv) "qube" instead of "VM". Accepted.
8. Verification items. Accepted. Touched modules on `main`: 57 passed; with the new assertions and without the fix: 2 failed, 55 passed; with the fix: 57 passed. Full suite: the same 14 failures and 36 errors on `main` and on the branch (storage tests that need loop devices). black, pylint and mypy: clean on both. The checker runs on the commit message, the branch, the issue and the PR text before queueing; the proof records the installed packages and repository configuration.
9. In-repo precedent and full links. Accepted (netvm handler; full URLs in PLAN.md).
10. Wording. Accepted for the texts: no audit counts or lane names, shorter sentences, the compromised qube as subject of the opening sentence.

## Claude Opus 5.5

Blocking
1. The tag should be `[bug:low]`. Rejected for now, and put to round 2 as a question with the evidence on both sides.
   For `sec`: the description skill decides the kind by the four grounds (D4.1, D4.1a) and "if a slot can't be filled from evidence, the item is `bug`". All four are filled by this lane's run: a process in a running qube, which controls its own qrexec calls; dom0's policy decision for that qube; an administrator changing its template to one of another role while it runs, on 4.4 development; refused calls answered while the guest is unchanged. None of the D4.2 exclusions fits (not DoS, not in-VM, not dom0 on dom0; the administrator's action is privileged, but its effect on the running system is the opposite of the design). The Expected behaviour is sourced, unlike #11414: QubesOS/qubes-core-admin#870 ("it only applies on the next boot") and the add-on PRs ("the `active_template` should be preferred in favor of the `template` property").
   For `bug`: the administrator chose the new template, so the qube gets these rights at its next start anyway; `qubes.OpenURL` to another qube still asks; and maintainers labelled #7276 and #10645 as plain bugs. Under D4.1a rarity and support status lower the priority, not the kind, and both issues carry `community template`.
   The texts will say both limits in plain words (same rights at the next start; a prompt is not access).
2. Why it may be sent if it is a bug. Recorded: if round 2 settles on `bug`, nothing is queued. Non-security submissions are stopped (lane rules, user decision of 14 Dec), and a review remark by Marek is not a user report; the fix, proof and texts then stay in the tracker.
3. `@ben-grande` mention. Accepted.

Non-blocking
4. Marek's quote. Accepted as in GPT 3.
5. Issue line in the commit; merge-commit claim. Accepted as in GPT 10.
6. `template_changed()` docstring. Accepted.
7. Test inside `defer_tpl()`, objects compared. Accepted.
8. Subject and titles. Accepted: subject "Set active_template before template changes" (43 characters; checker: 0 failures, 0 warnings). Titles follow the tag that round 2 settles.
9. Plan wording. Accepted.
10. Leave options B, C, D out of the PR text. Accepted.
11. Say that Admin API clients now get `property-set:active_template` first. Rejected: they already do on unmodified code (stock run, events listing). The 4.3 sentence is accepted.
12. Short issue. Accepted. The issue is filed first because the commit names it, so it can't link the PR; GitHub links the PR through its `Fixes` line.

## Shortstat

`git diff --shortstat` against `main` a9419362: before the round 3 files, 39 insertions, 5 deletions; after it 3 files, 39 insertions, 6 deletions (tests 14 added, non-test 25 added and 6 removed). The checker warns at 31 changed non-test lines: 14 added and 3 removed lines are code, 8 added and 3 removed are docstring text, and 3 are blank lines around the new function and handler.
