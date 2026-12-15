# Responses to council round 6: EXP-U54-BSD-GUESTS-base-errata

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: blocking (3 valid critiques, 2 blocking points, both from openai/gpt-6.3-astra). ai-gateway/gemini/gemini-4-neon and ai-gateway/gemini/gemini-4-carbon: ready after the non-blocking changes. The slot named anthropic/claude-fable-5-2 failed, and ai-gateway/gemini/gemini-4-carbon stood in for it. The round-6 texts are kept as `advisory-round-6.md` and `contact-request-round-6.md`.

The blocking point on the folds is right: two live folds left out parts of their runs. They now show each run whole, apart from sections that belong to other findings, and the drop 2 fold says how the template was installed. I also took the points that correct a claim or a pointer. The kind point was settled by the arbiter round.

## openai/gpt-6.3-astra

1. Blocking, `[sec:mid]` against `[bug:mid]`. Kept: the arbiter round 5 decided it two to one on the maintainer's SECURITY.md, which lists the network as an attacker and requires no proof of concept (`RESPONSES-round-5.md`). Your dissent is recorded there for the judge.
2. Blocking, incomplete live folds. Fixed: the drop 1 update fold now shows the whole log, including the install and every line of the updater's output; the drop 2 fold shows lines 2-68 and 103-130, leaving out only lines 69-102, which hold checks of other findings; the bare-metal fold shows lines 1-181 and leaves out only a check of another finding. The drop 2 fold says that the template was installed with `qvm-template install --skip-start` after the boots of a first install had been killed by start timeouts, and the proof folder now holds that reinstall as `logs/drop2-reinstall.log`.
3. T1/T2, lead with the update notification. Declined: the arbiter round kept the opening with the missing fix as the security grounds.
4. S2/S6, the long subject of the attacker sentence. Fixed differently: "A malicious net qube can attempt to exploit that overflow in a program in an OpenBSD qube that looks up a name, and so can anyone who forges DNS answers on the network path."
5. W4/T7, "the template never tells dom0". Fixed: the manual check did tell dom0, so the text now says "But the template's update check stays off unless dom0 turns it on, and dom0 doesn't with its default settings. So the template doesn't tell dom0 that updates are waiting."
6. W7/S3, the manual check. Fixed with your wording: "On drop 1, the manual check set `updates-available` to 1."
7. S2/W4, the dom0 code sentence. Fixed with a short subject: "Going by the dom0 code, the update widget shows no notice for the template, and the Qubes Update tool doesn't preselect it. I didn't check that on screen."
8. T2/T7, the errata inventory. Kept in the text, in two sentences: it tells the maintainer which components are behind.
9. D1.3/T7, the table and the static programs. Kept.
10. T2/D1.2, the remedies. Kept, with the agent default and the rebuild first; the documentation changes are now their own paragraph.
11. S3/T5, "So the tester guide is wrong". Declined: the lines say X is only updated with a new template package, and the drop 1 run shows `syspatch` updating X.
12. T4/T5, the contact request. Kept, with the question now "Could you turn on private vulnerability reporting, or tell me where to send the report?"
13. D6/T7, the proof link and disclosure. Kept; POSTING.md item 1.
14. C1.3. Noted.

## ai-gateway/gemini/gemini-4-neon

1. D2.6/T7, lines 36-50 of the drop 2 fold. Fixed, as Astra point 2.
2. D2.6, the commands of the manual check in the drop 1 fold. Fixed: the fold names `qvm-features openbsd-8 updates-available` in dom0 and `/usr/local/libexec/qubes/upgrades-status-notify started-by-init` in the template.
3. W7/T7, "the patches it offers" pointed at the updater. Fixed: "On drop 2 I only listed the patches that `syspatch -c` offers:".
4. The contact request: the button first, the form named, the setting asked for. Fixed: "The Security tab of this repository has no "Report a vulnerability" button, because private vulnerability reporting is switched off. SECURITY.md asks for security reports through that button. On the new-issue page, the "Security problem" link points to the same reporting form. ... Could you turn on private vulnerability reporting, or tell me where to send the report?"
5. S2, two long subjects. Fixed, as Astra points 4 and 7.
6. W7, "they" after "nine ... seven". Fixed: "Besides the resolver, the seven cover ...".
7. D1.5, "A running qube keeps the old files until it restarts". Fixed: removed; it explains how Qubes templates work.
8. T2/W1, "The proof page links the code" and "in my tracker". Fixed: "The proof page linked below lists the lines of code." and "in a public repository".
9. Paragraph 9 and "need a rebuild". Fixed: the documentation suggestions are their own paragraph, and the sentence reads "The static programs should be built against the patched libraries, since `syspatch` leaves them as they are." Paragraph 2 now says "updates are waiting".
10. The model line, the title length, fold 3 and POSTING.md item 7. The model line and the title are kept (the line is the required one-line form; the title names the flaw and the gap). Fold 3 now names `qubes-set-monitor-layout` and is split into short sentences. POSTING.md item 7 now says the report links `7824c4d` and its proof page links both commits.

## ai-gateway/gemini/gemini-4-carbon

1. W7, "they" after "nine ... seven". Fixed, as Neon point 6.
2. D1.5, the sentence "I verified that the shipped resolver lacks the fix in drop 1 and in drop 2." and the lead-in to the table. Declined: the sentence states what was shown for both drops, which the security grounds need in the first paragraph, and the lead-in keeps the drop 1 and drop 2 scope that the round-5 blocking point asked for next to the table.
3. S2, the long subject of the attacker sentence. Fixed, as Astra point 4.
4. D2.6, fold 3. Fixed: the fold names `scripts/drop2-static-checks.sh` and says that the lines with `objdump` are labels the script printed, that the commands it ran also pass `--no-show-raw-insn` and filter with `grep -E`, and that the last label names the relink archive in words.
5. D6 row 9, the reinstall in the proof index. Fixed: the drop 2 table has a row for `logs/drop2-reinstall.log`, "Where the runs ran" links it, and "Names and edits" says which paths it shortens.
6. POSTING.md item 9 and the issue form. Fixed: if `createIssue` refuses the template name, the judge posts the same body without `issueTemplate`. The `Models used:` line already names every model that reviewed the item, Gemini 4 Carbon included.

## Checks

`style-check.txt`: advisory 0 failures, 1 warning (the `Models used:` line); contact request 0 failures, 0 warnings. Proof index: 0 failures, 2 warnings (W11 on the sentence that names the three static programs, S6 on the model line).
