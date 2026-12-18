# Round 1 (plan): responses (author Claude Opus 5.5)

One critic answered: GPT 6.3 Astra, 5 blocking and 7 non-blocking points. Every point is accepted; PLAN.md version 2 carries the changes.

## Blocking

1. Opt-in status as a ground. Accepted. "An opt-in setup" is removed from the list of grounds. Each finding's verdict now follows its demonstrated effect and the boundary it crosses (D4.1a). Where the evidence shows the default installation is unaffected, the page says "The default configuration is not affected" as a limit, and the folder placement is explained in its own sentence. Page 24 (this audit's pull request now carries `[sec:low]`) gets the four grounds in its first lines.
2. QSB-119 exception. Accepted. "Inside one qube" is used only after checking that the code is not Qubes code meant to process untrusted input from another qube; where it is, the page says so instead.
3. Preservation rule. Accepted. Commands, paths, link destinations and quoted evidence stay exact. Standalone internal labels (audit IDs such as `M2-01`) leave the prose; an ID that is part of a path or link target stays. Each changed factual claim (state, tag, date) is reconciled against its source and listed in SUMMARY.md. Besides the script comparison, every visible sentence is compared by hand against the old page for reversed conclusions and lost qualifiers.
4. Control-flow wording. Accepted. The section says what was checked ("No tested case did"), names the scope (components, harness, static analysis, no live run where none ran), and keeps the recorded verdict (`PC_CONTROLLED = 0`) as evidence. "They never execute attacker code" becomes the bounded form.
5. Rendering. Accepted. A page passes only after its render was viewed at desktop and phone width in light and dark, with folds closed and open, and `--check` has no ERROR. A table that still scrolls sideways becomes short paragraphs. `style-check --kind issue` has no FAIL outside verbatim blocks, and each WARN is answered in SUMMARY.md.

## Non-blocking

1. Accepted: "No workaround has been verified" where only that is known.
2. Accepted: the status table separates the tracker's severity, this audit's tag and the upstream decision, and gives a row per finding where outcomes differ; each state carries its source date.
3. Accepted: the summary section is optional and left out where it repeats the lead.
4. Accepted: identifiers a reader must recognise or type stay visible; the trade-off sentence now says "The identifiers remain in the Markdown source".
5. Accepted: every renamed heading keeps its old anchor, the control-flow heading included.
6. Accepted: the model line names the actual writer and reviewers from the records; council and host history stay in internal notes.
7. Accepted: a page whose council is unresolved after round 3 is held, not passed; the whole set is checked once for terminology and cross-references.
