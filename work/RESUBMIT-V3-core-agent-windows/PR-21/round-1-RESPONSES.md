# Round 1 (plan) responses, QubesOS/qubes-core-agent-windows#21 reply

Critic: GPT 6.3 Astra (another family than the author, Claude Opus 5.5). Choice B (ask first) agreed.

## Blocking

1. "works with UAC on" and "a per-user list that the first run can always write" overstate untested options (W4, T7): accepted. The fact sheet presents both as proposals: QWT setup could write the machine-wide list (untested; and setup would need to see the user's handlers, not only have the right to write the key), or the list could be per user and built on first use. Only the first-run result with UAC on is stated as observed.
2. "handlers installed after QWT open in the text editor until the next QWT update" goes beyond omeg's proposal, which also lets the user change the list and doesn't promise a rebuild on update: accepted. Reworded as: new associations take effect only when the user or a QWT update changes the list.

## Non-blocking

- Lead with the observed consequence (the prototype couldn't save the list under HKLM with UAC on; the PDF opened in Notepad): accepted, it is the first fact of the sheet.
- Distinguish initialization time from storage scope; per-user storage is a new proposal that gives each user a separate list: accepted.
- "the current head is safe (no file runs)" claims more than the runs show: accepted. The decision record now says the current head passes received files to the configured editor (Notepad by default); that line stays out of the reply.
- Keep the reply to the design question, without review history, counts, harness failures or internal records; end with the models that drafted and checked it: accepted.
- Record the acceptance criteria for the later revision (EWDK build; installed component tested with UAC on; approved documents and the editor fallback; saved edits return after a launcher exits, which runs 2 and 4 don't show): accepted, recorded in DECISION.md under "Next revision"; kept out of the reply.
- "The decision is his": the evidence is omeg's own two options in his comment; palainp's post supports asking first but says nothing about his storage preference: accepted, PLAN.md cites the comment.

Choice: B, one comment with one question, setup first (it keeps the configuration place omeg named), per-user storage as the alternative.
