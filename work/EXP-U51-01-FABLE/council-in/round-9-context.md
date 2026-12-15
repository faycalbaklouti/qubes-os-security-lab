# Context for council round 9 (prose: the qubes-issues ticket as it will be posted, confirmation round)

## What is decided

Round 7 (plan) chose to file a short ticket on QubesOS/qubes-issues first and to open the PR on QubesOS/qubes-mgmt-salt-dom0-virtual-machines afterwards, with `Fixes QubesOS/qubes-issues#N` in its commit message and its text. All three critics chose this. The ticket has no `PR:` line and gets no later edit: GitHub links the PR from the `Fixes` line in the PR text. The code, the proof and the PR text were cleared in rounds 2 to 6 and are not the subject of this round.

Round 8 judged the ticket and was clean (0 blocking points from three critics). Its non-blocking points are answered in `round-8/RESPONSES.md`, which is in this round's context. This round confirms the revised ticket. If it is clean, exactly these bytes are posted: `issue-title.txt` as the title and `issue-body.md` as the body.

## Changed since round 8

- Title: `sys-gui keeps global write access after its permissions are lowered to ro [sec:low]` (73 characters before the tag; the repeated "global" is gone).
- Brief summary, sentence 2: "This affects users who opt into sys-gui and lower its permissions after the first setup." The variants are no longer named, because they were rendered, not set up. The PR text says so.
- Brief summary, sentence 3: "I reproduced this with the stock package on Qubes OS 4.3.2."
- Additional information: "The lines also stay after you remove `admin-global-permissions` from pillar to get the limited `sys-gui` that #11323 describes." Then a new sentence: "In that case, also delete any `sys-gui` lines from `admin-global-ro`."

Nothing else changed: the release line, the steps, Expected, Actual, the workaround line, the `main` sentence, the test-record link, the fold and the trailer lines are the bytes of round 8.

## Fixed by the executors, not open in this round

- Template: "Bug report (Markdown template)". For a title ending `[sec:low]`, `post_apply.py` (`qubes_issues_template()`) accepts only this template; it gives the Minor template only to `[bug:low]`.
- No `component:` prefix in the title; the body ends with the `Models used:` line and `Written with AI assistance.`, one line each.
- No @ben-grande mention (D3.10): 8 of the last 12 commits to `qvm/template-gui.jinja` are marmarek's and none are ben-grande's; the topic is not disposables.

## Where each claim can be checked (the published test record, tracker commit 001b2a06)

The ticket links https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md (fetched anonymously on 15 Dec, byte-identical to the local copy in this round's context). Local copies of the published files are in the context:

- `README.md`: the result table (stock package and `main`: both calls work, 11 of 15 checks fail); the "Must keep working" row "Removing the key and applying", which fails without the fix; the steps of the report and the control.
- `ticket-steps.log`: the report's steps on the stock package; the fold copies it line for line.
- `ro-first.log`: the control (`ro` before the first setup, `Request refused`, exit code 126), which Expected cites.
- `run-stock-4.3.19.log`: the complete stock run. Step 4 ("Remove admin-global-permissions from the pillar and apply", lines 425-458) shows that after `rwx`, then `ro`, then removing the key, both include files keep three `sys-gui` lines. The new sentence about `admin-global-ro` rests on this. The global property call (`admin.property.Set+stats_interval`) is in the same log and in the README.
- The comment the ticket cites: https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918 (marmarek: "if you want limited sys-gui, then you can disable `admin-global-permissions` and then sys-gui should get only permissions necessary to use the system (but not modify its configuration, including devices)").
- Step 3's template: `qvm/sys-gui.sls` lines 9-10 and 32 on `release4.3` and `main` install `fedora-44-xfce` and use it as the template of `sys-gui`, so step 1 provides it.

## Style check of the body as posted

`style-check --kind issue --repo QubesOS/qubes-issues --sec` with the title: 0 failures, 1 warning. The warning is S6 on the `Models used:` line, which stays one line (D2.1; the executors look for a line starting `Models used:`). INFO notes: W7 ("This affects users", whose antecedent is the previous main clause) and W3 ("has the complete runs").
