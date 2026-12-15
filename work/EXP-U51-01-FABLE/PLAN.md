# Plan: qubes-mgmt-salt-dom0-virtual-machines, remove an interface qube's global permissions that pillar no longer sets

Target: QubesOS/qubes-mgmt-salt-dom0-virtual-machines `main` at `e0836d5424d984fa4e3ba69509889efd44bb7dfe` (4.4.0), file `qvm/template-gui.jinja`. One commit, one PR, one short qubes-issues ticket filed before the PR (the PR's `Fixes` line links the two), no qubes-doc PR. Title suffix `[sec:low]`. Patch and texts by Claude Fable 5.2 until its provider route failed at 21:08 UTC; the commit-message and text revisions after that are by Claude Opus 5.5 (the tree did not change); the shape review of the final tree by another model family. The plan as the council saw it in round 1 is in `COUNCIL/EXP-U51-01-FABLE/round-1/inputs/PLAN.md`; this file carries the decision and what changed after it.

## Problem

The formula writes the global Admin API permissions of an interface qube (`sys-gui`, `sys-gui-gpu`, `sys-gui-vnc`) with `file.append`, which only adds lines. After `admin-global-permissions` is changed from `rwx` to `ro` or removed in pillar, a state run reports success but the `rwx` entries stay, so the qube keeps global write access (create qubes, set global properties) that the user took away.

## What the code and the data say

- Owner of the state: the `gui_common` macro (`qvm/template-gui.jinja:63-83`) is the only code that writes these entries in `/etc/qubes/policy.d/include/admin-global-ro` and `admin-global-rwx`; its input is pillar `qvm:<name>:admin-global-permissions`. `qvm.sys-gui`, `qvm.sys-gui-gpu` and `qvm.sys-gui-vnc` call it, so one change covers the three. The block is identical on `release4.3`.
- The name the macro receives can come from pillar: `load()` (`qvm/template.jinja:97-101`) updates `defaults` in place, so `qvm:sys-gui:name` renames the qube before `gui_common(defaults.name)` runs (rendered in a 4.3.2 dom0: IDs `gui.test-rpc`, file `50-gui-gui.test.policy`; `plan-checks/pillar-rename.log`). `qvm/sys-audio.sls:63` and `qvm/default-audiovm.sls:4` read the same key. Qube names may contain a dot.
- The include files belong to qubes-core-dom0 (`%config(noreplace)`, root:qubes 0664). `admin-global-ro` starts with `!include include/admin-global-rwx`. The installed `90-admin-default.policy` routes 22 services to `admin-global-rwx` (`admin.vm.Create.*`, `admin.property.Set`, `admin.pool.Add`, `admin.vm.Remove`, `admin.backup.Execute`, ...) and 18 to `admin-global-ro`. Without one of the include files the policy doesn't load (`plan-checks/policy-without-include.log`).
- Seen live on Qubes OS 4.3.2 (package 4.3.19) by two earlier lanes on two model families, and again by this lane before the patch was written (`logs/first-run-stock-4.3.19.log`): after `rwx` to `ro` and a state run with return code 0, three `sys-gui` lines stay in `admin-global-rwx`, and `admin.vm.Create.AppVM` and `admin.property.Set` called from `sys-gui` succeed. The lines also stay after the key is removed, and after the documented revert (`qvm-remove -f`) followed by a new `ro` setup.
- Intended behaviour, marmarek on QubesOS/qubes-issues#11323 (https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918): "if you want limited sys-gui, then you can disable `admin-global-permissions` and then sys-gui should get only permissions necessary to use the system (but not modify its configuration, including devices)". The documentation (https://doc.qubes-os.org/en/latest/user/advanced-topics/gui-domain.html): the GUI domain has "global admin permissions `rwx` but can be adjusted to `ro` [...] in pillar data". The glossary: "Each interface qube can have its own set of privileges, permissions, managed qubes".
- Salt 3007.15 in dom0 (code read there): `file.replace` runs the regular expression over the whole file with `re.MULTILINE`, writes in place (same inode, owner and mode), reports no change when nothing matches and a diff under `test=True`, and leaves a `.bak` copy unless `backup: False`. `file.line` with `mode: delete` removes only the lines equal to its first match and rewrites the file through a rename. The repository already uses `file.replace` (`qvm/usb-keyboard.sls:37-49`, marmarek, `8522468`), `{% set %}` for a value used several times, a loop over a literal list (`qvm/sys-gui-vm.sls:10`) and a state whose body switches on pillar with `{% if %}`/`{% else %}` (`qvm/hide-usb-from-dom0.sls:18-26`). Salt's Jinja has the `regex_escape` filter.
- The `policy.include.List` call of qrexec (what the Policy Editor lists) returns every regular file in `include/`, so a `.bak` copy would appear there with the removed `allow` lines in it.
- No duplicate: nothing in our tracker, queue or ACTIONS covers it; upstream searches found no report (repeated 14 Dec 18:56 UTC). #8154 is an install failure with an old template; #11323 (ours, closed as intended) is about device calls under `rwx` and is where the maintainer described the limited mode; #10025 is the opposite problem (too little policy for sys-gui-vnc). Open PRs #74 (lines 41-53), #98 (32-37), #97 and #101 don't touch lines 55-84. qubes-doc#1779 adds `developer/system/gui-domain.rst` and leaves the user page alone.

## Options for the code

A. One added block at the end of `gui_common`: for each of `ro` and `rwx` that pillar does not name, a `file.replace` state removes the three entries from that include file. About +11 lines, no existing line changes; the pillar lookup is written a third time.
B. The same with `file.line` `mode: delete`, one state per entry (six states in two loops, as the verification lane prototyped). About +16 lines.
C. One loop over `ro` and `rwx` replaces both append blocks: the matching branch appends, the other branch removes, under the existing state IDs. The grant lines and the pillar lookup exist once. +15 -15.
D. Documentation only (the first lane's patch): tell users to delete the lines by hand before lowering the permission.
E. Move the grants out of the shared include files into the formula's own `50-gui-<name>.policy`. It would need the 40 service names spelled out and kept in step with qubes-core-admin, and the old entries would still have to be removed.

## Options for what goes where

1. PR only; the PR text carries the security grounds and the proof.
2. A short qubes-issues ticket plus the PR with `Fixes` (template: last section).
3. Either of them plus a qubes-doc PR for "Reverting sys-gui".

## Trade-offs

- A or B: A is one state per file and matches whole lines only; B needs three states per file because of how `file.line` deletes, and replaces the file by rename.
- A or C: A is purely additive; C touches working lines but leaves each idea in one place. Reviewers here object to repeated logic (Marek on https://github.com/QubesOS/qubes-core-admin/pull/999, "the code generally feels very verbose" on https://github.com/QubesOS/qubes-core-admin/pull/871).
- A or D: D leaves a state run that reports success while the permission stays, and contradicts the maintainer's own advice above.
- 1 or 2: an issue is a second item to triage; it also gives the fix a `Fixes` line that tracks it to `release4.3`, which is how this repository works (59 of 86 merged PRs and 15 of 20 fix commits name a ticket).
- qubes-doc: the page says the permissions "can be adjusted to `ro`" in pillar data and gives the setup and revert commands. After the fix that sentence also holds for a change made after the setup, and a revert followed by a new setup follows pillar again, so the page needs no change. What stays is that `qvm-remove` leaves the policy entries behind, so a qube created later under that name outside the formula gets them; that needs the user to reuse the name by hand and goes into our tracker as a note.

## Decision (after council round 1)

Code: **C**, chosen by two of three critics and by `qubes-code-quality` C3.7; the third critic's objection to A (the repeated pillar lookup) is also met by C. What goes where: **2**, a ticket that only points (symptom in a few sentences, the PR link), then the PR with `Fixes QubesOS/qubes-issues#N`. No qubes-doc PR. (15 Dec: the PR link is not written into the ticket; GitHub adds it from the PR's `Fixes` line. See the last section.) Answers to every point: `COUNCIL/EXP-U51-01-FABLE/round-1/RESPONSES.md`.

The block in `gui_common`, for each of `ro` and `rwx`, state `<name>-admin-global-<value>`: if pillar names this value, `file.append` the three entries as today; otherwise `file.replace` with `pattern: '^<name> (@adminvm|@tag:guivm-<name>|<name>) allow target=dom0$\n?'`, `repl: ''` and `backup: False` (with a one-line comment: policy tools list every file in `include/`). `<name>` in the pattern is the qube name passed through `regex_escape`.

Changed after the round-1 answers: two critics asked for `regex_escape` and the answer rejected it because "the three callers pass literals". That reason was wrong (second bullet above), so the patch escapes the name, and the test has a step with a qube named `sys.gui`. `ignore_if_missing` stays out: a missing include file means a policy that doesn't load.

Behaviour that follows, each stated in the commit body and the PR text:
- An unset key, a disabled pillar top or any other value removes the global entries of an existing setup at the next state run. None of them has ever granted global permissions on a new setup, and the macro already drops the `dummy-modules` policy lines when their key is unset (`qvm/template-gui.jinja:30-35`).
- Lines in the exact form the formula writes are removed, whoever wrote them; any other line stays.
- Systems that already lowered the permission need the state applied again, with its pillar enabled, after the update. No `%post` step (https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/76).

Evidence for the maintainers' preference: the #11323 comment (the pillar decides); fixes belong in the layer that owns the state (https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/38, https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/63); no more code than the problem needs (marmarta: "this literally has a one-line fix", https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362).

## Kind and priority (lane note, not for the PR)

`sec`: an attacker who has compromised an interface qube can still create qubes and change global settings in dom0 after the user limited it; precondition: the opt-in qube, and a permission lowered after the first setup; both calls succeed on the stock package. It is not dom0 acting on dom0, not confined to one qube, not denial of service, and not privileged by design, because the user chose the limited mode. `low`: opt-in feature for advanced users, a rare precondition, a separate compromise is needed, and an interface qube already controls the qubes it shows.

## Test

RPMs built with the source steps of builderv2 and `rpmbuild` in a Fedora 41 container, installed one after another in a private Qubes OS 4.3.2 system: unmodified `main`, the fix, the fix reverted, the fix cherry-picked on `release4.3` (the run on the release users have) and the stock 4.3.19 package. Each run is the same script: new `rwx` setup; dry run; change to `ro` and apply as the documentation says; count the entries in both include files and in `admin-local-rwx`; call `admin.vm.List`, `admin.property.Get`, `admin.vm.Create.AppVM` and `admin.property.Set` from `sys-gui` through qrexec. Must keep working, each with a pass line: `rwx` setups keep global write access; an unchanged second run changes nothing; the key removed; entries of another interface qube, a user's own line, a commented-out line, the header and the `!include` line stay; owner, group and mode of the include files; no extra file in `include/`; a key set again; another value; the pillar top disabled; revert followed by a new `ro` setup; `ro` back to `rwx`; `state.show_sls` of the three callers for each value; a qube named `sys.gui` next to `sys-gui`; the decisions of the policy engine for every Admin API service with `rwx`, `ro` and no key, which also covers an interface qube that is the audio qube (sound itself can't be tested in a virtual machine without a sound device).

## Commit, title, texts

- Commit subject: `Remove stale global permissions of interface qubes` (plain imperative, as 52 of 55 recent subjects here); body: what was wrong, what the change does, the consequences above. Author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned in this lane, no trailer. The ticket is created first; the lane then re-makes the commit with `Fixes QubesOS/qubes-issues#N` as the last line on the same tree and queues the PR (changed on 15 Dec, see the last section: the judge no longer edits the ticket). PR title: the subject plus ` [sec:low]`.
- PR text: sentence 1 states the failure without code names; `Security grounds:` gives the attacker, the effects, the limits (opt-in, only after a later change, `ro` from the start not affected) and what was shown; cause and fix come from the commit body; the users affected include those who reverted as documented and set it up again (check 9); verification names the dom0 part of the setup and one untested item (the two variants were only rendered); the re-apply note says "after updating"; the `release4.3` result. Then four folds, one per run, each with commands and output and a link to its complete log under `<PROOF_DIR>`: unmodified `main`, the fix, regression checks with the fix (steps 3 to 12 without step 6), and the commit cherry-picked onto `release4.3`. The reverted run (same tree as `main`) and the stock run stay in the proof folder. Then `Fixes`, the model line and the disclosure.
- Ticket (as decided on 15 Dec, last section): Bug report template, six headings; the security grounds in Brief summary; three numbered steps (the commands of the recorded run); the three remaining policy lines shown under Actual behavior; under Additional information the workaround, one sentence on the removed key with the #11323 link, one on `main`, and the test-record link; one fold with the observed trace; the title `sys-gui keeps global write access after its global permissions are lowered to ro [sec:low]`. No `PR:` line and no later edit: the `Fixes` line in the PR text links the PR in the ticket.

## Left out

The revert steps and the entries `qvm-remove` leaves (tracker note), `admin-local-rwx` (granted in every mode by design), `%post` migration, version files, `qvm/sys-audio.sls`.

## Round 4 outcome (Claude Opus 5.5, 2026-12-14)
Round 4 judged the PR text, the ticket and the commit message: 6 blocking points from three critics, all accepted (the models line, the visible test scope, "after updating" in the re-apply note). Where the critics disagreed (keep the reverted fold and the stock block, or not; sound in the visible text), D2.6 (one fold per run) and D6 row 5 (one untested item) decided. Answers: `COUNCIL/EXP-U51-01-FABLE/round-4/RESPONSES.md`. Round 5 is the arbiter round on the revised texts.

## Shape of the submission (resume of 2026-12-15, council round 7)

The pre-judge of 14 Dec held the queue item for form only: patch, proof, council, grounds and style passed, but one item bundled a ticket, a PR and a later ticket edit, and the texts still held placeholders. The executors post one submission per item. The proof is published (tracker commit `001b2a06`), so `<PROOF_DIR>` has a real value. What stays open is the shape: one PR, or a ticket and then the PR.

Options:

(a) The PR alone. The security grounds, the cause, the fix and the proof are in its text already; the commit message has no `Fixes` line. One item to triage, posted today.

(b) A short ticket on QubesOS/qubes-issues first, then the PR with `Fixes QubesOS/qubes-issues#N` in the commit message and in its text. Two posts. The PR waits until the ticket number exists, because the commit message carries it (same tree, new commit).

Trade-offs:

- Tracking. The issue-tracking page (https://doc.qubes-os.org/en/latest/introduction/issue-tracking.html, "Backports") lists the states a fix goes through after the PR (merged, testing, stable, backported) and says the issue gets the `current-testing` and `stable` labels as updates are released, and that the infrastructure tries to apply `backport pending`. Users on 4.3.2 are the ones affected, and the fix was tested on `release4.3`; with (a) nothing carries that state, and a maintainer would have to open the ticket.
- This repository: 59 of 86 merged PRs link a ticket (12 with `Fixes`; for example https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/89 and /pull/99), and 23 of the 27 commit bodies since Dec 2024 carry a ticket reference (guide, sections 5 and 6; counted on `origin/main` on 15 Dec).
- ben on qubes-devel (http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06014.html, Nov 2026) values "making a PR for every issue opened"; in the chat on 12 Dec he said an issue is sometimes better explained with a PR. The description skill D3.1 draws the line: the PR carries the explanation, the ticket is a short pointer. marmarek's priority for user-reported issues exempts security issues (msg06016).
- Load: (b) is two items instead of one. The ticket is kept to the symptom, the three steps, the decisive lines, the workaround and the test record.
- Sequencing: the earlier plan had the judge add a `PR:` line to the ticket by an in-place edit, a third post. GitHub links a PR to an issue from a `Fixes` keyword in the PR description (sidebar and timeline), so the ticket needs no edit and no `PR:` line; the commit trailer alone does not create that link, which is why the PR text carries the line too.

Template and mention: the ticket is created with the "Bug report (Markdown template)" (type Bug, `P: default`, `needs diagnosis`). Reasons: the executors' mapping gives that template for every title tag except `bug:low` and `feat`, and they refuse an item whose template differs; the Minor template was added for minor bugs found by AI agents (its reference row says "for bugs the judge rates `:low`"), and this item's kind is `sec`, which rarity lowers in priority, never in kind; maintainers put `P: minor` on 20 of the 21 `[bug:low]` tickets we filed before that template existed and on none of our other tickets, and on our `[sec:low]` ticket qubes-issues#11386 they kept `P: default` and added `C: Gentoo`, `affects-4.3` and `community template` (labels read 15 Dec 10:30 UTC). `qvm/template-gui.jinja` has 8 of its last 12 commits by marmarek and none by ben-grande, and the item is not about disposables, so no @ben-grande mention (D3.10).

Decision: **(b)**, chosen by all three critics of round 7, by the maintainers' own process for a fix that needs a backport. Sequence: queue the ticket now (title `sys-gui keeps global write access after its global permissions are lowered to ro [sec:low]`, body rewritten after round 7 as the pointer D3.1 asks for: the grounds, three steps, Expected and Actual with the decisive lines, the workaround, the test record, the related comment, one fold; judged in round 8); then, once the ticket number exists, re-make the commit with `Fixes QubesOS/qubes-issues#N` as the last line on the same tree `af8ca7f5`, fill the number into the PR text, and queue the PR item (branch `gui-global-permissions`, base `main`, one bundle, head commit and tree hash recorded). No third post.

## Rounds 8 and 9 (15 Dec)

Round 8 judged the ticket and was clean. Four of its non-blocking points made the ticket more exact: the title without the repeated "global", no claim for the two variants that were only rendered, the #11323 sentence that now gives the action to the reader, and the cleanup of `admin-global-ro` after removing the key (stock log, step 4). Round 9 confirmed the revised ticket: clean, every verdict "ready", no change. Item A, `EXP-U51-01-FABLE-issue`, is queued with exactly those bytes. Item B, the PR, follows once the ticket number exists. The tree stays `af8ca7f5`.
