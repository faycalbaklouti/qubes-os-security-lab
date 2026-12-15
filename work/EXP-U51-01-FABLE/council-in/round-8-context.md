# Context for council round 8 (prose: the qubes-issues ticket as it will be posted)

## What is decided

Round 7 (plan) chose to file a short ticket on QubesOS/qubes-issues first and to open the PR on QubesOS/qubes-mgmt-salt-dom0-virtual-machines afterwards. The PR's commit message and text will carry `Fixes QubesOS/qubes-issues#N`. All three critics chose this. The ticket has no `PR:` line and gets no later edit, because GitHub links the PR from that line in the PR text. The code, the proof and the PR text were cleared in rounds 2 to 6 and are not the subject of this round. The answers to round 7 are in `COUNCIL/EXP-U51-01-FABLE/round-7/RESPONSES.md`.

## Fixed by the executors, not open in this round

- Template: "Bug report (Markdown template)". For a title ending `[sec:low]`, `post_apply.py` (`qubes_issues_template()`) accepts only this template; it gives the Minor template only to `[bug:low]`. On our `[sec:low]` ticket qubes-issues#11386, maintainers kept `P: default` and added their own labels.
- Title: `sys-gui keeps global write access after its global permissions are lowered to ro [sec:low]`, with no `component:` prefix.
- The body ends with the `Models used:` line and `Written with AI assistance.` on one line each (the executor checks both).
- No @ben-grande mention (D3.10): 8 of the last 12 commits to `qvm/template-gui.jinja` are marmarek's and none are ben-grande's, and the pillar file has 2 commits, both fepitre's.

## Where each claim can be checked (the published test record, tracker commit 001b2a06)

The ticket links https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md. Local copies of the files as published:

- README: `/srv/lanes/EXP-U51-01-FABLE/tmp/proof-001b2a06/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md`. Its result table covers the stock package and `main` (both calls work, 11 of 15 checks fail). Its "Must keep working" table has the row "Removing the key and applying", which fails without the fix. Its last section has the steps of the report and the control run.
- Report steps on the stock package, which the fold copies line for line: `.../ticket-steps.log` in the same folder.
- Control run (`ro` in pillar before the first setup, `Request refused`, exit code 126): `.../ro-first.log` in the same folder.
- The comment the ticket cites: https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918 (marmarek: "if you want limited sys-gui, then you can disable `admin-global-permissions` and then sys-gui should get only permissions necessary to use the system (but not modify its configuration, including devices)").

## Changed since the stopped first attempt of this round

The first attempt of round 8 (10:40 UTC) was killed when the lane session ended; only GPT 6.3 Astra answered, with no blocking point. Its points are answered in `COUNCIL/EXP-U51-01-FABLE/round-8-stopped-early/RESPONSES.md` (a local copy is in this round's context). Two sentences changed since then:

- Brief summary, sentence 3: "I reproduced this with sys-gui and the stock package on Qubes OS 4.3.2." (was "I reproduced this on Qubes OS 4.3.2 with the stock package."), because the test record set up only `sys-gui`; the two variants were rendered.
- Additional information: "The lines also stay after you remove `admin-global-permissions` from pillar, which is how #11323 suggests limiting `sys-gui`." (was "..., as suggested on #11323 for a limited `sys-gui`."), so the sentence can't be read as if the remaining lines were the suggestion.

## Style check of the body as posted

`style-check --kind issue --repo QubesOS/qubes-issues --sec` with the title: 0 failures, 1 warning. The warning is S6 on the `Models used:` line, which stays one line (D2.1; the executors look for a line starting `Models used:`). INFO notes: W7 ("This affects users", whose antecedent is the previous main clause) and W3 ("has the complete runs").
